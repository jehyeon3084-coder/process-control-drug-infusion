# 약물 주입 시스템의 다변수 PI 제어 (MAP · CO)

2026 공정제어 기말 팀 프로젝트 · 3조 (4인 팀) · 공부용 정리

두 약물 **SNP**(sodium nitroprusside, 혈관확장제)와 **DPM**(dopamine, 강심제)의 주입량으로 환자의 **MAP**(평균 동맥압)과 **CO**(심박출량)를 동시에 목표값으로 유지하는 2×2 MIMO 제어 문제를 다뤘다. Simulink 모의환자 모델 `cpc_drug.mdl`을 대상으로 다음 순서로 진행했다.

**모델 식별 → RGA 짝짓기 → ITAE PI 설계 → 폐루프 안정성 → SISO vs MV-SISO → 디튜닝 → 외란 제거 → 비간섭화 검토**

> 모든 결과는 모의환자 모델과 우리가 정한 실험 조건에 한정된다. 실제 임상 적용은 검증하지 않았다.

---

## 핵심 결과 한눈에 보기

| 항목 | 결과 |
|---|---|
| 모델 | 네 경로 모두 FOPDT, 최소제곱 피팅, +5 계단 독립검증 R² ≥ 0.99 |
| 짝짓기 | **Cross** (MAP ← DPM, CO ← SNP). RGA λ = 0.56, Diagonal은 동시 제어 시 불안정 |
| 제어기 | ITAE load PI, 디튜닝 계수 **α = 0.8** |
| 추종 | 목표 MAP 110 / CO 160 → 최종 **110.0005 / 159.9739** |
| 디튜닝 효과 | 감쇠비 0.24 → 0.45, 통합 ITAE −4.96% |
| 외란 (elastance 10%↓) | ITAE MAP −5.37%, CO −4.03% (최대 편차는 증가) |
| 비간섭화 | 정적은 가능하지만 동적 D₁₂에 시간 선행(0.75 min)이 필요해 적용 보류 |

---

## 1. 공정 개요

| 구분 | 변수 | 기준 상태 → 목표 |
|---|---|---|
| 조작변수 (MV) | SNP, DPM | 0 µg/kg/min, 허용 범위 0–10 |
| 제어변수 (CV) | MAP | 120 → **110** mmHg |
| | CO | 130 → **160** mL/kg/min |

- SNP는 MAP을 낮추고 CO를 높인다. DPM은 둘 다 높인다. 한 약물이 두 출력을 함께 바꾸므로 상호작용이 있다.
- 목표 변경: t = 5 min. 외란: t = 60 min에 elastance 10% 감소.
- 모델에는 입력 포화, 시간지연, 측정 노이즈(σ ≈ 0.33–0.36)가 들어 있다.

## 2. 모델 식별 (FOPDT)

한 번에 한 입력만 +1 계단 변화(t = 5 min, 60 min 관찰)를 주고, 전체 데이터의 잔차 제곱합을 `fminsearch`로 최소화해 K, τ, θ를 구했다. 크기가 다른 +5 계단으로 독립검증하고 SOPDT와 비교했다.

$$
G_{ij}(s) = \frac{K_{ij}\, e^{-\theta_{ij} s}}{\tau_{ij} s + 1}
$$

| 경로 | K | τ (min) | θ (min) | 검증 R² | Fit (%) |
|---|---|---|---|---|---|
| G11 · SNP → MAP | −5.9292 | 0.7898 | 1.0478 | 0.9972 | 94.71 |
| G12 · DPM → MAP | 3.0799 | 2.4277 | 1.8000 | 0.9906 | 90.30 |
| G21 · SNP → CO | 11.959 | 0.6893 | 1.0855 | 0.9996 | 98.00 |
| G22 · DPM → CO | 4.9625 | 5.1635 | 2.1700 | 0.9982 | 95.76 |

- RMSE/σ = 1.006–1.034 → 잔차가 측정 노이즈 수준이다.
- SOPDT로 바꿔도 RMSE 개선이 거의 없어서 FOPDT를 선택했다.
- SNP 경로는 빠르고(θ ≈ 1.05 min), DPM 경로는 느리다(θ ≈ 1.8–2.2 min, τ 최대 5.2 min).

**중간보고서 대비 변경점**: 중간보고서는 0→2 계단에 도식법을 썼다. 교수님 피드백(도식법 의존, 적합도·독립검증 부족)을 반영해 최소제곱 재식별과 +5 독립검증을 추가했다. 두 결과의 이득 차이는 2.3% 이내이다.

## 3. 짝짓기 (RGA · Niederlinski)

| Λ | SNP | DPM |
|---|---|---|
| MAP | 0.4441 | 0.5559 |
| CO | 0.5559 | 0.4441 |

| 조합 | λ | NI | 동시 제어 최대 Re(p) | 판정 |
|---|---|---|---|---|
| Diagonal (MAP←SNP, CO←DPM) | 0.4441 | 2.25 | +0.17735 | 불안정 |
| **Cross** (MAP←DPM, CO←SNP) | 0.5559 | 1.80 | −0.14318 | **안정** |

RGA는 Cross를 근소하게 선호하지만 두 조합 모두 λ가 1에서 멀다. 최종 결정은 폐루프 극점(Padé 3차 근사)으로 내렸다. 개별 SISO 루프 4개는 모두 안정했다.

## 4. PI 제어기 설계 (ITAE load)

$$
K_c = \frac{0.859}{K}\left(\frac{\theta}{\tau}\right)^{-0.977},
\qquad
\tau_I = \frac{\tau}{0.674\,(\theta/\tau)^{-0.680}},
\qquad
K_I = \frac{K_c}{\tau_I}
$$

ITAE는 오래 남는 오차에 큰 벌점을 줘서 감쇠가 좋은 보수적 튜닝이 된다. 측정 노이즈 증폭을 피하려고 D항은 뺐다.

| 최종 루프 (α = 0.8 적용) | Kc | τI (min) | KI |
|---|---|---|---|
| MAP ← DPM | 0.298872 | 2.9389 | 0.101696 |
| CO ← SNP | 0.036871 | 1.3927 | 0.026475 |

(디튜닝 전 값: MAP ← DPM Kc 0.37359, CO ← SNP Kc 0.04609)

## 5. 입력 제약과 SISO vs MV-SISO

- 정상상태 역산 Δu = K⁻¹Δy로 필요 주입량을 구하면 SNP 2.14, DPM 0.88로 허용 범위(0–10) 안에 있다.
- 다만 약물은 음수가 될 수 없다. 예를 들어 MAP 단일 루프로 MAP을 낮추려 하면 DPM 음수 명령이 필요해 목표에 도달하지 못하고, 적분항이 누적(windup)된다.

| 마지막 10분 평균 | MAP | CO |
|---|---|---|
| SISO MAP 루프만 | 120.02 | 129.98 |
| SISO CO 루프만 | 105.01 | 159.98 |
| **MV-SISO** | **109.99** | **159.95** |

단일 루프로는 한쪽 목표만 맞출 수 있고, MV-SISO는 두 목표를 동시에 달성했다.

## 6. 디튜닝 (Detuning)

Kc와 KI에 같은 계수 α를 곱하고 τI는 유지했다. α = 0.3–1.0 후보 중 추종 조건을 만족하면서 통합 정규화 ITAE가 가장 작은 **α = 0.8**을 골랐다(α = 0.9는 지속 정착 조건 미충족).

| 지표 | α = 1.0 | α = 0.8 |
|---|---|---|
| 지배극점 | −0.143 ± 0.579i | −0.232 ± 0.465i |
| 감쇠비 | 0.24 | 0.45 |
| MAP ITAE | 874.20 | 768.96 (−12.0%) |
| CO ITAE | 740.51 | 756.24 (+2.1%) |
| MAP 정착 (min) | 37.08 | 44.68 |
| CO 정착 (min) | 32.50 | 30.84 |

## 7. 외란 제거 (t = 60 min, elastance 10% 감소)

| 지표 | MAP 기존 → α 0.8 | CO 기존 → α 0.8 |
|---|---|---|
| 최대 편차 | 1.614 → 1.691 | 1.351 → 1.573 |
| ITAE (이동평균) | 555.22 → 525.42 (−5.37%) | 541.92 → 520.08 (−4.03%) |
| 외란 후 평균 | 109.96 → 109.93 | 160.03 → 159.99 |

시간 가중 누적오차는 줄었지만 순간 최대 편차는 늘었다. 1분 이동평균은 분석용이며 제어기에는 적용하지 않았다.

## 8. 비간섭화 검토 (Decoupling)

- 정적 비간섭화: D₁₂ = 1.9251, D₂₁ = −0.4150 → 보상 후 이득 diag(5.54, 21.51)로 정상상태 상호작용 제거 가능.
- 동적 비간섭화: D₁₂(s)에 e^{+0.7522s}(시간 선행)가 필요해 인과적으로 구현할 수 없다. D₂₁(s)은 구현 가능.
- 시간 선행 문제와 입력 제약 때문에 실제 적용은 보류했다.

## 9. 과제 질문에 대한 답

| 질문 | 답 |
|---|---|
| Q1. MV-SISO에서 디튜닝이 필요했나? | 안정성만 보면 필수는 아니었다(α = 1에서도 Cross는 안정). 감쇠비 개선과 ITAE 감소 때문에 α = 0.8을 적용했다. |
| Q2. MV-SISO로 충분한가? | Cross 조합에서는 두 목표를 동시에 추종했다. Diagonal은 불안정했다. |
| Q3. 비간섭화를 써야 하나? | 정상상태 보상은 가능하지만 동적 구현에 시간 선행이 필요하고 입력 제약도 있어 실제 적용은 검증하지 못했다. |
| Q4. 추가 연구가 필요한가? | 입력 포화 대응(anti-windup), 환자별 파라미터 변동에 대한 강건성, 제약을 고려한 제어가 필요하다. |

---

## 폴더 구조

```
01.Raw_Data/              시뮬레이션 원자료 (CSV + MAT)
  Baseline, SNP/DPM_step1(+1 식별), step5(+5 검증)
  Closedloop_Setpoint, Closedloop_Disturbance
  SISO_*, MV_SISO_*       단일 루프 / 동시 제어 추종 (명령·포화 전후·실제 입력)
  Detuning_Study/         α = 0.3–1.0 추종 결과
  Detuning_Disturbance/   α = 0.8, 1.0 외란 결과
  Final_Model_Verification/  최종 모델 재실행 검증
02.MATLAB_Code/           분석 스크립트 (아래 실행 순서 참고)
04.Figures/               보고서·발표 그림 (PNG)
05.Analysis_Results/      식별·설계·폐루프 성능 결과표 (CSV/XLSX/MAT)
06.Simulation_Settings/   제어기·노이즈·포화·계단·필터 설정, MATLAB 환경
07.Reports/               최종보고서 PDF, 중간보고서 PDF
08.Presentation/          12/3 최종 발표 자료 PDF
09.Midterm_Identification/ 중간보고서 단계 도식법 식별 (0→2 계단, 20 min)
10.Personal_Assignment/   개인 자유과제 (정규화 모델 + decoupler, 팀 모델과 별개)
```

### Simulink 모델 (레포에 포함하지 않음)

모의환자 모델 `cpc_drug.mdl`은 강의 자료라서 이 레포에 올리지 않았다. 이 모델을 바탕으로 만든 제어 모델(`.slx`)도 플랜트를 그대로 포함하므로 함께 뺐다. 원자료·결과·그림은 모두 들어 있으므로 분석 스크립트는 그대로 실행할 수 있다. 시뮬레이션을 다시 돌리는 `Run_*`, `Create_Final_Models`, `Verify_Final_Models`, `Export_Simulation_Settings`, 중간보고서 `step_identification.m`은 `03.Simulink_Models/`에 아래 모델이 있어야 한다.

| 파일 | 용도 |
|---|---|
| `cpc_drug.mdl` | 모의환자 원본 모델 |
| `cpc_drug_SISO_MAP.slx`, `cpc_drug_SISO_CO.slx` | 단일 루프 추종 |
| `cpc_drug_closedloop.slx` | MV-SISO 추종 |
| `cpc_drug_disturbance.slx` | MV-SISO 외란 |
| `cpc_drug_final.slx`, `cpc_drug_final_disturbance.slx` | 최종 제어기(α = 0.8) 추종·외란 |

### 분석 스크립트 실행 순서

MATLAB에서 `02.MATLAB_Code` 폴더의 스크립트를 실행하면, 상대 경로로 레포 루트 아래 폴더를 읽고 쓴다.

| 단계 | 스크립트 |
|---|---|
| 1. 원자료 정리 | `Export_Raw_Data.m`, `Verify_Raw_Data.m` |
| 2. 모델 식별·검증 | `FOPDT_identification.m` → `FOPDT_evaluation.m` → `FOPDT_validation.m` → `SOPDT_identification.m` |
| 3. 짝짓기·설계 | `RGA_analysis.m` → `PI_tuning.m` → `SISO_Stability_analysis.m` → `Stability_analysis.m` → `Feasible_region.m` |
| 4. 폐루프 성능 | `Closedloop_performance.m`, `Closedloop_noise_evaluation.m`, `Closedloop_disturbance_performance.m`, `Closedloop_disturbance_filtered.m` |
| 5. SISO 비교 | `Run_SISO_Comparison.m` → `SISO_Comparison_Performance.m`, `Run_SISO_Feasible.m` |
| 6. 디튜닝 | `Run_Detuning_Study.m` → `Detuning_Performance.m` → `Detuning_Stability.m`, `Run_Detuning_Disturbance.m` → `Detuning_Disturbance_Performance.m` |
| 7. 최종 모델·비간섭화 | `Create_Final_Models.m` → `Verify_Final_Models.m`, `Decoupling_Analysis.m` |
| 8. 설정 기록 | `Export_Simulation_Settings.m` |

`Run_*` 스크립트는 Simulink 시뮬레이션을 다시 돌려 `01.Raw_Data`를 덮어쓴다. 기존 결과만 확인할 때는 분석 스크립트만 실행하면 된다.

## 재현 환경

- MATLAB / Simulink R2026a (Update 5), ode45 가변 스텝, RelTol 10⁻³, AbsTol 10⁻⁶
- 노이즈 seed: MAP 100, CO 231
- 최종 추종·외란 모델을 다시 실행해 시간·MAP·CO가 저장된 원자료와 일치함을 확인했다.

## 참고문헌

**이론 및 방법**
1. E. H. Bristol, "On a new measure of interaction for multivariable process control," *IEEE Trans. Automatic Control*, 11(1), 1966.
2. A. Niederlinski, "A heuristic approach to the design of linear multivariable interacting control systems," *Automatica*, 7(6), 1971.
3. A. M. Lopez et al., "Controller tuning relationships based on integral performance criteria," *Instrumentation Technology*, 14(11), 1967.
4. D. E. Seborg et al., *Process Dynamics and Control*, 4th ed., Wiley, 2017.

**선행연구**
5. H. Kumar et al., "Genetic algorithm based PID controller for blood pressure and cardiac output regulation," *IEEE ICPEICES*, 2016.
6. S. Enbiya et al., "Model reference adaptive scheme for multi-drug infusion for blood pressure control," *J. Integrative Bioinformatics*, 8(3), 2011.
7. S. Westvold et al., "Model reference adaptive control of a circulatory model for combined nitroprusside-dopamine therapy," *IFAC Proc. Vol.*, 25, 1992.
8. C. Yu et al., "Multiple-model adaptive predictive control of mean arterial pressure and cardiac output," *IEEE Trans. Biomed. Eng.*, 39(8), 1992.

**자료 및 도구**
9. U.S. National Library of Medicine, DailyMed — Sodium Nitroprusside / Dopamine Hydrochloride 처방정보.
10. 공정제어 강의자료 및 모의환자 모델 `cpc_drug.mdl`, 2026.
11. The MathWorks, MATLAB 및 Simulink R2026a.
