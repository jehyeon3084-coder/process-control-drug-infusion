%% FOPDT Model Evaluation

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


%% 1. Load data

load(fullfile(identDir,'FOPDT_results.mat'));
Baseline = load(fullfile(rawDir,'Baseline.mat'));

%% 2. Initialize

RMSE = zeros(4,1);
R2 = zeros(4,1);
Fit = zeros(4,1);
Noise_STD = zeros(4,1);
RMSE_Noise = zeros(4,1);

Residual = cell(4,1);

%% 3. Calculate evaluation metrics

for i = 1:4

    yi = Y{i};
    yhat = Y_fit{i};

    e = yi - yhat;
    Residual{i} = e;

    SSE = sum(e.^2);
    SST = sum((yi-mean(yi)).^2);

    RMSE(i) = sqrt(mean(e.^2));

    R2(i) = 1 - SSE/SST;

    Fit(i) = 100 * ...
        (1-norm(e)/norm(yi-mean(yi)));

    if i <= 2
        Noise_STD(i) = Baseline.MAP_std;
    else
        Noise_STD(i) = Baseline.CO_std;
    end

    RMSE_Noise(i) = RMSE(i)/Noise_STD(i);

end

%% 4. Results table

Evaluation = table( ...
    Names(:), ...
    P(:,1),P(:,2),P(:,3), ...
    RMSE,R2,Fit,Noise_STD,RMSE_Noise, ...
    'VariableNames', ...
    {'Path','K','Tau','Theta', ...
     'RMSE','R2','Fit_percent', ...
     'Noise_STD','RMSE_Noise'});

disp('===== FOPDT Model Evaluation =====')
disp(Evaluation)

%% 5. Residual plots

figure('Name','FOPDT Residual Analysis', ...
       'Color','w');

for i = 1:4

    subplot(2,2,i)

    plot(T{i},Residual{i},'b');
    hold on

    yline(0,'k-');

    yline(3*Noise_STD(i),'--r');
    yline(-3*Noise_STD(i),'--r');

    xline(ts,'--k');

    xlabel('Simulation Time');
    ylabel('Residual');

    title(Names{i});

    grid on

end

sgtitle('FOPDT Residual Analysis');

%% 6. Save results

save(fullfile(identDir,'FOPDT_evaluation.mat'), ...
    'Evaluation','Residual', ...
    'RMSE','R2','Fit', ...
    'Noise_STD','RMSE_Noise');

writetable(Evaluation, ...
    fullfile(identDir,'FOPDT_evaluation.csv'));

savefig(gcf,fullfile(figureDir,'FOPDT_residual.fig'));

exportgraphics(gcf, ...
    fullfile(figureDir,'FOPDT_residual.png'), ...
    'Resolution',300);