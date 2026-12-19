
%% PI Controller Design - ITAE Load Tuning

clc;

%% Project directories
codeDir = fileparts(mfilename('fullpath'));
projectDir = fileparts(codeDir);
rawDir = fullfile(projectDir,'01.Raw_Data');
modelDir = fullfile(projectDir,'03.Simulink_Models');
figureDir = fullfile(projectDir,'04.Figures');
resultDir = fullfile(projectDir,'05.Analysis_Results');
settingDir = fullfile(projectDir,'06.Simulation_Settings');
identDir = fullfile(resultDir,'모델식별 및 검증');
designDir = fullfile(resultDir,'제어기 설계 및 안정성');
closedDir = fullfile(resultDir,'폐루프 성능 평가');


%% 1. Identified FOPDT parameters

% [K, Tau, Theta]

P = [
    -5.9292   0.78975   1.0478
    3.0799   2.4277    1.8000
    11.9590   0.68928   1.0855
    4.9625   5.1635    2.1700
    ];

Names = {
    'G11: SNP to MAP'
    'G12: DPM to MAP'
    'G21: SNP to CO'
    'G22: DPM to CO'
    };

K = P(:,1);
Tau = P(:,2);
Theta = P(:,3);

%% 2. Normalized dead time

Ratio = Theta ./ Tau;

%% 3. ITAE Load PI tuning

Kc = (0.859 ./ K) .* Ratio.^(-0.977);

TauI = (Tau ./ 0.674) .* Ratio.^0.680;

Ki = Kc ./ TauI;

%% 4. Display all controller parameters

PI_Results = table( ...
    Names,K,Tau,Theta,Ratio,Kc,TauI,Ki, ...
    'VariableNames', ...
    {'Path','K','Tau','Theta', ...
    'Theta_Tau','Kc','TauI','Ki'});

disp('===== ITAE Load PI Tuning =====')
disp(PI_Results)

%% 5. Diagonal pairing

disp('===== Diagonal Pairing =====')

disp(PI_Results([1 4],:))

%% 6. Cross pairing

disp('===== Cross Pairing =====')

disp(PI_Results([2 3],:))

%% 7. Save results

save(fullfile(designDir,'PI_tuning.mat'), ...
    'PI_Results','Kc','TauI','Ki','P');

writetable(PI_Results,fullfile(designDir,'PI_parameters.csv'));

disp('PI tuning results saved')
