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

%% Performance evaluation settings

stepTime = 5;
settlingRatio = 0.02;

Time = {t_MAP(:), t_CO(:)};
Output = {y_MAP(:), y_CO(:)};

Initial = [120; 130];
Target = [110; 160];

Path = {'MAP'; 'CO'};

RiseTime = nan(2,1);
Overshoot = nan(2,1);
SettlingTime = nan(2,1);
FinalMean = nan(2,1);
SS_Error = nan(2,1);
IAE = nan(2,1);
ISE = nan(2,1);
ITAE = nan(2,1);

%% Performance calculation

for i = 1:2

    t = Time{i};
    y = Output{i};

    idx = t >= stepTime;

    tt = t(idx) - stepTime;
    yy = y(idx);

    delta = Target(i) - Initial(i);

    % Normalized response
    z = (yy - Initial(i))/delta;

    % Rise time: 10% to 90%
    i10 = find(z >= 0.1,1,'first');
    i90 = find(z >= 0.9,1,'first');

    if ~isempty(i10) && ~isempty(i90)
        RiseTime(i) = tt(i90)-tt(i10);
    end

    % Overshoot
    Overshoot(i) = max(0,(max(z)-1)*100);

    % Settling time: 2% of step magnitude
    tolerance = settlingRatio*abs(delta);

    lastOutside = find( ...
        abs(yy-Target(i)) > tolerance, ...
        1,'last');

    if isempty(lastOutside)
        SettlingTime(i) = 0;
    elseif lastOutside < length(tt)
        SettlingTime(i) = tt(lastOutside+1);
    end

    % Steady-state error
    FinalMean(i) = mean(y(t >= 50));

    SS_Error(i) = abs(Target(i)-FinalMean(i));

    % Error integrals
    e = Target(i)-yy;

    IAE(i) = trapz(tt,abs(e));
    ISE(i) = trapz(tt,e.^2);
    ITAE(i) = trapz(tt,tt.*abs(e));

end

%% Results table

Performance = table( ...
    Path,Target,FinalMean,SS_Error, ...
    RiseTime,Overshoot,SettlingTime, ...
    IAE,ISE,ITAE);

disp('===== Closed-loop Performance =====');
disp(Performance);

%% Save results

save(fullfile(closedDir,'Closedloop_Performance.mat'), ...
    'Performance');

writetable(Performance, ...
    fullfile(closedDir,'Closedloop_Performance.xlsx'));

disp('Performance evaluation completed');