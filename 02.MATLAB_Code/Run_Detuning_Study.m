
clear;
clc;

%% 1. Project directories

codeDir = fileparts(mfilename('fullpath'));
projectDir = fileparts(codeDir);

modelDir = fullfile(projectDir,'03.Simulink_Models');
rawDir = fullfile(projectDir,'01.Raw_Data');
figureDir = fullfile(projectDir,'04.Figures');

studyDir = fullfile(rawDir,'Detuning_Study');

if ~isfolder(studyDir)
    mkdir(studyDir);
end

%% 2. Load model

mdl = 'cpc_drug_closedloop';

modelFile = fullfile(modelDir,[mdl '.slx']);

assert(isfile(modelFile),'Model not found.');

load_system(modelFile);

assert(strcmp(get_param(mdl,'Dirty'),'off'), ...
    'Model has unsaved changes.');

%% 3. Experiment conditions

Alpha = [1.0 0.9 0.8 0.7 0.6 0.5 0.4 0.3];

Kc_MAP = 0.37359;
Ki_MAP = 0.12712;

Kc_CO = 0.046089;
Ki_CO = 0.033094;

stepTime = 5;
stopTime = 60;

Results = struct([]);

%% 4. Run simulations

for i = 1:numel(Alpha)

    alpha = Alpha(i);

    caseName = sprintf('MV_%03d', ...
        round(alpha*100));

    fprintf('\n===== %s =====\n',caseName);

    simIn = Simulink.SimulationInput(mdl);

    simIn = simIn.setModelParameter( ...
        'StopTime','60');

    simIn = simIn.setModelParameter( ...
        'ReturnWorkspaceOutputs','on');

    %% Temporary PI parameters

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

    %% Simulation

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

    assert(abs(t(end)-stopTime)<1e-6);

    MAP_SP = 120-10*(t>=stepTime);
    CO_SP = 130+30*(t>=stepTime);

    %% Record settings

    Settings = struct;

    Settings.Model = mdl;
    Settings.Alpha = alpha;

    Settings.Kc_MAP = alpha*Kc_MAP;
    Settings.Ki_MAP = alpha*Ki_MAP;

    Settings.Kc_CO = alpha*Kc_CO;
    Settings.Ki_CO = alpha*Ki_CO;

    Settings.StepTime = stepTime;
    Settings.StopTime = stopTime;

    Settings.MAP_Target = 110;
    Settings.CO_Target = 160;

    Settings.Solver = get_param(mdl,'Solver');
    Settings.RelTol = get_param(mdl,'RelTol');
    Settings.AbsTol = get_param(mdl,'AbsTol');

    %% Save raw data

    save(fullfile(studyDir,[caseName '.mat']), ...
        't','MAP','CO','MAP_SP','CO_SP','Settings');

    T = table(t,MAP,CO,MAP_SP,CO_SP);

    writetable(T,fullfile(studyDir, ...
        [caseName '.csv']));

    %% Store results

    Results(i).Case = caseName;
    Results(i).Alpha = alpha;
    Results(i).t = t;
    Results(i).MAP = MAP;
    Results(i).CO = CO;
    Results(i).Settings = Settings;

    fprintf('Alpha: %.2f\n',alpha);

    fprintf('MAP Final: %.4f\n', ...
        mean(MAP(t>=50)));

    fprintf('CO Final: %.4f\n', ...
        mean(CO(t>=50)));

    disp('Raw data saved.');

end

%% 5. Save combined results

save(fullfile(studyDir,'Detuning_All.mat'), ...
    'Results','Alpha','stepTime','stopTime');

%% 6. Plot responses

figure('Color','w', ...
    'Position',[100 100 1100 800]);

colors = lines(numel(Alpha));

labels = arrayfun( ...
    @(a)sprintf('Alpha = %.1f',a), ...
    Alpha,'UniformOutput',false);

subplot(2,1,1);
hold on;

for i = 1:numel(Alpha)

    plot(Results(i).t,Results(i).MAP, ...
        'Color',colors(i,:), ...
        'LineWidth',1.2);

end

stairs([0 5 60],[120 110 110], ...
    'k--','LineWidth',1.5);

ylabel('MAP (mmHg)');
title('MAP Response with Detuning');

legend([labels {'Setpoint'}], ...
    'Location','best');

grid on;
xlim([0 60]);

subplot(2,1,2);
hold on;

for i = 1:numel(Alpha)

    plot(Results(i).t,Results(i).CO, ...
        'Color',colors(i,:), ...
        'LineWidth',1.2);

end

stairs([0 5 60],[130 160 160], ...
    'k--','LineWidth',1.5);

ylabel('CO (ml/min/kg)');
xlabel('Time (min)');
title('CO Response with Detuning');

legend([labels {'Setpoint'}], ...
    'Location','best');

grid on;
xlim([0 60]);

savefig(fullfile(figureDir, ...
    'Detuning_All_Responses.fig'));

exportgraphics(gcf,fullfile(figureDir, ...
    'Detuning_All_Responses.png'), ...
    'Resolution',300);

%% 7. Close model

close_system(mdl,0);

disp(' ');
disp('Detuning simulations completed.');
disp('All raw data saved.');
disp('Original model not overwritten.');
