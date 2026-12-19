
clear;
clc;

%% 1. Project directories

codeDir = fileparts(mfilename('fullpath'));
projectDir = fileparts(codeDir);

modelDir = fullfile(projectDir,'03.Simulink_Models');
rawDir = fullfile(projectDir,'01.Raw_Data');
figureDir = fullfile(projectDir,'04.Figures');

%% 2. Load existing SISO model

mdl = 'cpc_drug_SISO_MAP';

modelFile = fullfile(modelDir,[mdl '.slx']);

assert(isfile(modelFile),'Model not found.');

load_system(modelFile);

assert(strcmp(get_param(mdl,'Dirty'),'off'), ...
    'Model has unsaved changes.');

%% 3. Experiment conditions

stepTime = 5;
stopTime = 60;

initialMAP = 120;
targetMAP = 130;

%% 4. Temporary simulation settings

simIn = Simulink.SimulationInput(mdl);

simIn = simIn.setModelParameter( ...
    'StopTime','60');

simIn = simIn.setModelParameter( ...
    'ReturnWorkspaceOutputs','on');

simIn = simIn.setBlockParameter( ...
    [mdl '/MAP_SP'],'After','130');

%% 5. Run simulation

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

MAP_SP = initialMAP ...
    +(targetMAP-initialMAP)*(t>=stepTime);

%% 6. Record settings

Settings = struct;

Settings.Model = mdl;
Settings.StepTime = stepTime;
Settings.StopTime = stopTime;
Settings.InitialMAP = initialMAP;
Settings.TargetMAP = targetMAP;

Settings.Kc_MAP = get_param( ...
    [mdl '/PI_MAP'],'P');

Settings.Ki_MAP = get_param( ...
    [mdl '/PI_MAP'],'I');

Settings.Solver = get_param(mdl,'Solver');
Settings.RelTol = get_param(mdl,'RelTol');
Settings.AbsTol = get_param(mdl,'AbsTol');

%% 7. Save raw simulation data

save(fullfile(rawDir,'SISO_MAP_Feasible.mat'), ...
    't','MAP','CO','MAP_SP','Settings');

T = table(t,MAP,CO,MAP_SP);

writetable(T,fullfile(rawDir, ...
    'SISO_MAP_Feasible.csv'));

%% 8. Final mean values

idx = t>=50;

MAP_Final = mean(MAP(idx));
CO_Final = mean(CO(idx));

fprintf('\n===== Feasible SISO MAP =====\n');

fprintf('MAP Target: %.4f\n',targetMAP);
fprintf('MAP Final: %.4f\n',MAP_Final);
fprintf('CO Final: %.4f\n',CO_Final);

fprintf('MAP SS Error: %.4f\n', ...
    abs(targetMAP-MAP_Final));

fprintf('Theoretical CO: %.4f\n', ...
    130+4.9625*(10/3.0799));

%% 9. Plot results

figure('Color','w');

subplot(2,1,1);

plot(t,MAP,'b','LineWidth',1.2);
hold on;

stairs([0 5 60],[120 130 130], ...
    'k--','LineWidth',1.5);

ylabel('MAP (mmHg)');
title('Feasible SISO MAP Tracking');

legend('MAP','Setpoint','Location','best');

grid on;
xlim([0 60]);

subplot(2,1,2);

plot(t,CO,'r','LineWidth',1.2);
hold on;

yline(130,'k--','Initial CO');

ylabel('CO (ml/min/kg)');
xlabel('Time (min)');
title('Cross Effect on CO');

grid on;
xlim([0 60]);

savefig(fullfile(figureDir, ...
    'SISO_MAP_Feasible.fig'));

exportgraphics(gcf,fullfile(figureDir, ...
    'SISO_MAP_Feasible.png'),'Resolution',300);

%% 10. Close model without saving

close_system(mdl,0);

disp(' ');
disp('Feasible SISO simulation completed.');
disp('Raw data saved.');
disp('Original model not overwritten.');
