clear;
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


load(fullfile(rawDir,'Closedloop_Setpoint.mat'));

%% Settings

stepTime = 5;

Path = {'MAP'; 'CO'};

Initial = [120; 130];
Target = [110; 160];

Noise_STD = [0.35923; 0.32609];

Time = {t_MAP(:), t_CO(:)};
Output = {y_MAP(:), y_CO(:)};

Tolerance_2percent = ...
    0.02*abs(Target-Initial);

Tolerance_3sigma = 3*Noise_STD;

Noise_Tolerance = max( ...
    Tolerance_2percent,Tolerance_3sigma);

SettlingTime_Noise = nan(2,1);

%% Calculation

for i = 1:2

    t = Time{i};
    y = Output{i};

    idx = t >= stepTime;

    tt = t(idx)-stepTime;
    yy = y(idx);

    lastOutside = find( ...
        abs(yy-Target(i)) > Noise_Tolerance(i), ...
        1,'last');

    if isempty(lastOutside)

        SettlingTime_Noise(i) = 0;

    elseif lastOutside < length(tt)

        SettlingTime_Noise(i) = ...
            tt(lastOutside+1);

    end

end

%% Results

NoisePerformance = table( ...
    Path,Noise_STD,Tolerance_2percent, ...
    Tolerance_3sigma,Noise_Tolerance, ...
    SettlingTime_Noise);

disp('===== Noise-adjusted Performance =====');
disp(NoisePerformance);

save(fullfile(closedDir,'Closedloop_Noise_Performance.mat'), ...
    'NoisePerformance');

writetable(NoisePerformance, ...
    fullfile(closedDir,'Closedloop_Noise_Performance.xlsx'));

disp('Noise-adjusted evaluation completed');