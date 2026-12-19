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

%% Settings

distTime = 60;
windowTime = 1;

Path = {'MAP'; 'CO'};
Target = [110; 160];

Noise_STD = [0.35923; 0.32609];

Tolerance_2percent = [0.2; 0.6];

Noise_Tolerance = max( ...
    Tolerance_2percent,3*Noise_STD);

Time = {t_MAP_D(:),t_CO_D(:)};
Output = {y_MAP_D(:),y_CO_D(:)};

MaxDeviation_Filtered = nan(2,1);
PeakTime_Filtered = nan(2,1);
RecoveryTime_Filtered_2percent = nan(2,1);
RecoveryTime_Filtered_Noise = nan(2,1);

%% Figure

figure('Color','w', ...
    'Position',[100 100 1000 700]);

for i = 1:2

    t = Time{i};
    y = Output{i};

    % Time-based moving average
    yf = movmean(y,[windowTime 0], ...
        'SamplePoints',t);

    % Data after disturbance
    idx = t >= distTime;

    tt = t(idx)-distTime;
    yy = yf(idx);

    e = Target(i)-yy;

    % Maximum deviation
    [MaxDeviation_Filtered(i),p] = ...
        max(abs(e));

    PeakTime_Filtered(i) = tt(p);

    % Recovery time: 2% criterion
    last = find( ...
        abs(e)>Tolerance_2percent(i), ...
        1,'last');

    if isempty(last)
        RecoveryTime_Filtered_2percent(i) = 0;
    elseif last < length(tt)
        RecoveryTime_Filtered_2percent(i) = ...
            tt(last+1);
    end

    % Recovery time: noise criterion
    last = find( ...
        abs(e)>Noise_Tolerance(i), ...
        1,'last');

    if isempty(last)
        RecoveryTime_Filtered_Noise(i) = 0;
    elseif last < length(tt)
        RecoveryTime_Filtered_Noise(i) = ...
            tt(last+1);
    end

    %% Plot

    subplot(2,1,i);

    plot(t,y,'Color',[0.7 0.7 0.7]);
    hold on;

    plot(t,yf,'b','LineWidth',1.8);

    yline(Target(i),'k--','Setpoint');

    yline(Target(i)+Noise_Tolerance(i), ...
        'g--');

    yline(Target(i)-Noise_Tolerance(i), ...
        'g--');

    xline(60,'r--','Disturbance');

    xlabel('Time (min)');
    ylabel(Path{i});

    title([Path{i} ' Filtered Disturbance Response']);

    legend('Raw data','Moving average', ...
        'Setpoint','Upper tolerance', ...
        'Lower tolerance','Disturbance', ...
        'Location','best');

    xlim([50 120]);
    grid on;

end

sgtitle('Noise-filtered Disturbance Response');

%% Results

FilteredPerformance = table( ...
    Path,MaxDeviation_Filtered, ...
    PeakTime_Filtered, ...
    RecoveryTime_Filtered_2percent, ...
    RecoveryTime_Filtered_Noise);

disp('===== Filtered Disturbance Performance =====');
disp(FilteredPerformance);

%% Save

save(fullfile(closedDir,'Closedloop_Filtered_Performance.mat'), ...
    'FilteredPerformance');

writetable(FilteredPerformance, ...
    fullfile(closedDir,'Closedloop_Filtered_Performance.xlsx'));

savefig(gcf,fullfile(figureDir,'Closedloop_Filtered.fig'));

exportgraphics(gcf, ...
    fullfile(figureDir,'Closedloop_Filtered.png'), ...
    'Resolution',300);

disp('Filtered evaluation completed');