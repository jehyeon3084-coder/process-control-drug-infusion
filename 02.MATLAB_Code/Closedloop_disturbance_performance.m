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


load(fullfile(rawDir,'Closedloop_Disturbance.mat'));

%% Evaluation settings

distTime = 60;

Path = {'MAP'; 'CO'};

Target = [110; 160];

Noise_STD = [0.35923; 0.32609];

Tolerance_2percent = [0.2; 0.6];

Noise_Tolerance = max( ...
    Tolerance_2percent,3*Noise_STD);

Time = {t_MAP_D(:), t_CO_D(:)};
Output = {y_MAP_D(:), y_CO_D(:)};

%% Initialize

MaxDeviation = nan(2,1);
PeakTime = nan(2,1);
RecoveryTime_2percent = nan(2,1);
RecoveryTime_Noise = nan(2,1);

FinalMean = nan(2,1);
SS_Error = nan(2,1);

IAE = nan(2,1);
ISE = nan(2,1);
ITAE = nan(2,1);

%% Performance calculation

for i = 1:2

    t = Time{i};
    y = Output{i};

    % Data after disturbance
    idx = t >= distTime;

    tt = t(idx)-distTime;
    yy = y(idx);

    % Error
    e = Target(i)-yy;

    % Maximum deviation and peak time
    [MaxDeviation(i),peakIdx] = ...
        max(abs(e));

    PeakTime(i) = tt(peakIdx);

    % Recovery time: 2% criterion
    lastOutside = find( ...
        abs(e)>Tolerance_2percent(i), ...
        1,'last');

    if isempty(lastOutside)

        RecoveryTime_2percent(i) = 0;

    elseif lastOutside < length(tt)

        RecoveryTime_2percent(i) = ...
            tt(lastOutside+1);

    end

    % Recovery time: noise-adjusted criterion
    lastOutside = find( ...
        abs(e)>Noise_Tolerance(i), ...
        1,'last');

    if isempty(lastOutside)

        RecoveryTime_Noise(i) = 0;

    elseif lastOutside < length(tt)

        RecoveryTime_Noise(i) = ...
            tt(lastOutside+1);

    end

    % Steady-state performance
    FinalMean(i) = mean(y(t>=110));

    SS_Error(i) = ...
        abs(Target(i)-FinalMean(i));

    % Error integrals
    IAE(i) = trapz(tt,abs(e));
    ISE(i) = trapz(tt,e.^2);
    ITAE(i) = trapz(tt,tt.*abs(e));

end

%% Results table

DisturbancePerformance = table( ...
    Path,Target,MaxDeviation,PeakTime, ...
    RecoveryTime_2percent, ...
    RecoveryTime_Noise, ...
    FinalMean,SS_Error,IAE,ISE,ITAE);

disp('===== Disturbance Rejection Performance =====');

disp(DisturbancePerformance);

%% Save results

save(fullfile(closedDir,'Closedloop_Disturbance_Performance.mat'), ...
    'DisturbancePerformance');

writetable(DisturbancePerformance, ...
    fullfile(closedDir,'Closedloop_Disturbance_Performance.xlsx'));

disp('Disturbance performance evaluation completed');