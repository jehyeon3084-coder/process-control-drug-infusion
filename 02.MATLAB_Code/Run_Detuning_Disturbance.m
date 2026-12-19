
clear;
clc;

%% 1. Project directories

codeDir = fileparts(mfilename('fullpath'));
projectDir = fileparts(codeDir);

modelDir = fullfile(projectDir,'03.Simulink_Models');

rawDir = fullfile(projectDir, ...
    '01.Raw_Data','Detuning_Disturbance');

figureDir = fullfile(projectDir,'04.Figures');

resultDir = fullfile(projectDir, ...
    '05.Analysis_Results','제어기 설계 및 안정성');

if ~isfolder(rawDir)
    mkdir(rawDir);
end

%% 2. Load selected detuning factor

S = load(fullfile(resultDir, ...
    'Detuning_Performance.mat'));

bestAlpha = S.bestAlpha;

assert(isfinite(bestAlpha));

Alpha = [1 bestAlpha];

%% 3. Load disturbance model

mdl = 'cpc_drug_disturbance';

modelFile = fullfile(modelDir,[mdl '.slx']);

assert(isfile(modelFile),'Model not found.');

load_system(modelFile);

assert(strcmp(get_param(mdl,'Dirty'),'off'), ...
    'Model has unsaved changes.');

%% 4. Experiment conditions

Kc_MAP = 0.37359;
Ki_MAP = 0.12712;

Kc_CO = 0.046089;
Ki_CO = 0.033094;

stepTime = 5;
distTime = 60;
stopTime = 120;

Target = [110 160];

Results = struct([]);

%% 5. Verify existing model settings

assert(str2double(get_param( ...
    [mdl '/MAP_SP'],'Time'))==stepTime);

assert(str2double(get_param( ...
    [mdl '/MAP_SP'],'Before'))==120);

assert(str2double(get_param( ...
    [mdl '/MAP_SP'],'After'))==110);

assert(str2double(get_param( ...
    [mdl '/CO_SP'],'Time'))==stepTime);

assert(str2double(get_param( ...
    [mdl '/CO_SP'],'Before'))==130);

assert(str2double(get_param( ...
    [mdl '/CO_SP'],'After'))==160);

assert(str2double(get_param( ...
    [mdl '/Disturbance_Step'],'Time'))==distTime);

assert(str2double(get_param( ...
    [mdl '/Disturbance_Step'],'Before'))==0);

assert(str2double(get_param( ...
    [mdl '/Disturbance_Step'],'After'))==1);

disp('Model settings verified.');

%% 6. Run simulations

for i = 1:numel(Alpha)

    alpha = Alpha(i);

    caseName = sprintf('Dist_MV_%03d', ...
        round(alpha*100));

    fprintf('\n===== %s =====\n',caseName);

    simIn = Simulink.SimulationInput(mdl);

    simIn = simIn.setModelParameter( ...
        'StopTime','120');

    simIn = simIn.setModelParameter( ...
        'ReturnWorkspaceOutputs','on');

    %% Temporary PI settings

    simIn = simIn.setBlockParameter( ...
        [mdl '/PI_MAP'],'P', ...
        num2str(alpha*Kc_MAP,16));

    simIn = simIn.setBlockParameter( ...
        [mdl '/PI_MAP'],'I', ...
        num2str(alpha*Ki_MAP,16));

    simIn = simIn.setBlockParameter( ...
        [mdl '/PI_CO'],'P', ...
        num2str(alpha*Kc_CO,16));

    simIn = simIn.setBlockParameter( ...
        [mdl '/PI_CO'],'I', ...
        num2str(alpha*Ki_CO,16));

    %% Run simulation

    simOut = sim(simIn);

    t = simOut.get('t');
    MAP = simOut.get('MAP');
    CO = simOut.get('CO');

    t = t(:);
    MAP = MAP(:);
    CO = CO(:);

    assert(numel(t)==numel(MAP));
    assert(numel(t)==numel(CO));

    assert(all(isfinite(t)));
    assert(all(isfinite(MAP)));
    assert(all(isfinite(CO)));

    assert(all(diff(t)>=0));
    assert(abs(t(end)-stopTime)<1e-6);

    MAP_SP = 120-10*(t>=stepTime);
    CO_SP = 130+30*(t>=stepTime);

    Disturbance = double(t>=distTime);

    %% Record settings

    Settings = struct;

    Settings.Model = mdl;
    Settings.Alpha = alpha;

    Settings.Kc_MAP = alpha*Kc_MAP;
    Settings.Ki_MAP = alpha*Ki_MAP;

    Settings.Kc_CO = alpha*Kc_CO;
    Settings.Ki_CO = alpha*Ki_CO;

    Settings.StepTime = stepTime;
    Settings.DisturbanceTime = distTime;
    Settings.StopTime = stopTime;

    Settings.MAP_Target = Target(1);
    Settings.CO_Target = Target(2);

    Settings.DisturbanceBefore = 0;
    Settings.DisturbanceAfter = 1;

    Settings.Solver = get_param(mdl,'Solver');
    Settings.RelTol = get_param(mdl,'RelTol');
    Settings.AbsTol = get_param(mdl,'AbsTol');

    %% Save raw data

    save(fullfile(rawDir,[caseName '.mat']), ...
        't','MAP','CO','MAP_SP','CO_SP', ...
        'Disturbance','Settings');

    T = table(t,MAP,CO,MAP_SP,CO_SP, ...
        Disturbance);

    writetable(T,fullfile(rawDir, ...
        [caseName '.csv']));

    %% Store results

    Results(i).Case = caseName;
    Results(i).Alpha = alpha;

    Results(i).t = t;
    Results(i).MAP = MAP;
    Results(i).CO = CO;

    Results(i).Settings = Settings;

    %% Preliminary results

    idx = t>=distTime;
    finalIdx = t>=110;

    fprintf('MAP Final: %.4f\n', ...
        mean(MAP(finalIdx)));

    fprintf('CO Final: %.4f\n', ...
        mean(CO(finalIdx)));

    fprintf('MAP Max Deviation: %.4f\n', ...
        max(abs(MAP(idx)-Target(1))));

    fprintf('CO Max Deviation: %.4f\n', ...
        max(abs(CO(idx)-Target(2))));

    disp('Raw data saved.');

end

%% 7. Save combined results

save(fullfile(rawDir, ...
    'Detuning_Disturbance_All.mat'), ...
    'Results','Alpha','bestAlpha', ...
    'stepTime','distTime','stopTime','Target');

%% 8. Plot disturbance responses

figure('Color','w', ...
    'Position',[100 100 1100 800]);

fields = {'MAP','CO'};

units = {'MAP (mmHg)','CO (ml/min/kg)'};

Noise_STD = [0.35923 0.32609];

for j = 1:2

    subplot(2,1,j);

    plot(Results(1).t, ...
        Results(1).(fields{j}), ...
        'b','LineWidth',1.1);

    hold on;

    plot(Results(2).t, ...
        Results(2).(fields{j}), ...
        'r','LineWidth',1.1);

    yline(Target(j),'k--','Setpoint');

    yline(Target(j)+3*Noise_STD(j), ...
        'g:','HandleVisibility','off');

    yline(Target(j)-3*Noise_STD(j), ...
        'g:','HandleVisibility','off');

    xline(distTime,'k--','Disturbance', ...
        'HandleVisibility','off');

    ylabel(units{j});

    title([fields{j} ' Disturbance Response']);

    legend('Original PI', ...
        sprintf('Detuned PI (alpha=%.1f)', ...
        bestAlpha), ...
        'Setpoint','Location','best');

    grid on;

    xlim([50 120]);

end

xlabel('Time (min)');

sgtitle('Disturbance Rejection Comparison');

savefig(fullfile(figureDir, ...
    'Detuning_Disturbance.fig'));

exportgraphics(gcf,fullfile(figureDir, ...
    'Detuning_Disturbance.png'), ...
    'Resolution',300);

%% 9. Close model without saving

close_system(mdl,0);

disp(' ');
disp('Detuning disturbance simulations completed.');
disp('Raw data and settings saved.');
disp('Original model not overwritten.');
