
%% FOPDT Independent Validation (+5)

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


%% 1. Load validation data

S = load(fullfile(rawDir,'SNP_step5.mat'));
D = load(fullfile(rawDir,'DPM_step5.mat'));

%% 2. Previously identified FOPDT parameters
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

%% 3. Organize experimental data

T = {S.t(:); D.t(:); S.t(:); D.t(:)};

Y = {
    S.MAP(:)
    D.MAP(:)
    S.CO(:)
    D.CO(:)
};

ts = 5;
du = 5;

Noise_STD = [
    0.35923
    0.35923
    0.32609
    0.32609
];

%% 4. Initialize

Y_pred = cell(4,1);

RMSE = zeros(4,1);
R2 = zeros(4,1);
Fit = zeros(4,1);
K_exp = zeros(4,1);

%% 5. Independent prediction

for i = 1:4

    ti = T{i};
    yi = Y{i};

    y0 = mean(yi(ti < ts));

    K = P(i,1);
    tau = P(i,2);
    theta = P(i,3);

    x = max(ti-ts-theta,0);

    Y_pred{i} = y0 + K*du.* ...
        (1-exp(-x./tau));

    e = yi-Y_pred{i};

    RMSE(i) = sqrt(mean(e.^2));

    R2(i) = 1-sum(e.^2) ...
        /sum((yi-mean(yi)).^2);

    Fit(i) = 100*(1-norm(e) ...
        /norm(yi-mean(yi)));

    K_exp(i) = ...
        (mean(yi(ti>=50))-y0)/du;

end

%% 6. Display validation results

Validation_Results = table( ...
    Names,P(:,1),K_exp, ...
    RMSE,R2,Fit,Noise_STD, ...
    RMSE./Noise_STD, ...
    'VariableNames', ...
    {'Path','K_Model','K_Experimental', ...
     'RMSE','R2','Fit_percent', ...
     'Noise_STD','RMSE_Noise'});

disp('===== FOPDT Independent Validation =====')

disp(Validation_Results)

%% 7. Plot validation responses

figure('Name','FOPDT Independent Validation', ...
    'Color','w');

for i = 1:4

    subplot(2,2,i)

    plot(T{i},Y{i}, ...
        'Color',[0.65 0.65 0.65]);

    hold on

    plot(T{i},Y_pred{i}, ...
        'b','LineWidth',2);

    xline(ts,'--k','Step Input');

    xlabel('Simulation Time');

    if i <= 2
        ylabel('MAP (mmHg)');
    else
        ylabel('CO (mL/min/kg)');
    end

    title(Names{i});

    legend('Experimental +5', ...
        'FOPDT Prediction', ...
        'Location','best');

    grid on

end

sgtitle('FOPDT Independent Validation: +5 Input');

%% 8. Save results

save(fullfile(identDir,'FOPDT_validation.mat'), ...
    'Validation_Results','T','Y', ...
    'Y_pred','RMSE','R2','Fit');

writetable(Validation_Results, ...
    fullfile(identDir,'FOPDT_validation.csv'));

savefig(gcf,fullfile(figureDir,'FOPDT_validation.fig'));

exportgraphics(gcf,fullfile(figureDir,'FOPDT_validation.png'), ...
    'Resolution',300);
