
clear;
clc;
close all;

%% 1. Project directories

codeDir = fileparts(mfilename('fullpath'));
projectDir = fileparts(codeDir);

modelDir = fullfile(projectDir,'03.Simulink_Models');
rawDir = fullfile(projectDir,'01.Raw_Data');
figureDir = fullfile(projectDir,'04.Figures');

resultDir = fullfile(projectDir, ...
    '05.Analysis_Results','폐루프 성능 평가');

%% 2. Experiment settings

models = {
    'cpc_drug_SISO_MAP'
    'cpc_drug_SISO_CO'
    'cpc_drug_closedloop'
    };

Cases = {
    'SISO_MAP'
    'SISO_CO'
    'MV_SISO'
    };

stepTime = 5;
stopTime = 60;

Results = struct([]);

%% 3. Simulation

for i = 1:numel(models)

    mdl = models{i};

    modelFile = fullfile(modelDir,[mdl '.slx']);

    assert(isfile(modelFile), ...
        'Model not found: %s',mdl);

    load_system(modelFile);

    assert(strcmpi(get_param(mdl,'Dirty'),'off'), ...
        'Save model before running: %s',mdl);

    patient = [mdl '/Patient'];

    fprintf('\n===== %s =====\n',Cases{i});

    %% 4. Check baseline settings

    NP_base = get_param( ...
        [patient '/NP, base'],'Value');

    DP_base = get_param( ...
        [patient '/DP, base'],'Value');

    Sum3_signs = get_param( ...
        [patient '/Sum3'],'Inputs');

    Sum4_signs = get_param( ...
        [patient '/Sum4'],'Inputs');

    fprintf('NP base: %s\n',NP_base);
    fprintf('DP base: %s\n',DP_base);
    fprintf('Sum3 signs: %s\n',Sum3_signs);
    fprintf('Sum4 signs: %s\n',Sum4_signs);

    %% 5. Signals to record

    signalBlocks = {
        [patient '/in_1']
        [patient '/in_2']
        [patient '/Sum3']
        [patient '/Sum4']
        [patient '/Saturation']
        [patient '/Saturation1']
        [patient '/Delay']
        [patient '/Delay1']
        };

    signalNames = {
        'SNP_Command'
        'DPM_Command'
        'SNP_PreSat'
        'DPM_PreSat'
        'SNP_PostSat'
        'DPM_PostSat'
        'SNP_ProcessInput'
        'DPM_ProcessInput'
        };

    %% 6. Enable signal logging

    set_param(mdl, ...
        'SignalLogging','on', ...
        'SignalLoggingName','logsout');

    for j = 1:numel(signalBlocks)

        ph = get_param( ...
            signalBlocks{j},'PortHandles');

        port = ph.Outport(1);

        set_param(port, ...
            'DataLogging','on', ...
            'DataLoggingNameMode','Custom', ...
            'DataLoggingName',signalNames{j});

    end

    %% 7. Record model settings

    Settings = struct;

    Settings.Model = mdl;
    Settings.StopTime = stopTime;
    Settings.StepTime = stepTime;
    Settings.NP_base = NP_base;
    Settings.DP_base = DP_base;
    Settings.Sum3_signs = Sum3_signs;
    Settings.Sum4_signs = Sum4_signs;

    Settings.Solver = get_param(mdl,'Solver');
    Settings.RelTol = get_param(mdl,'RelTol');
    Settings.AbsTol = get_param(mdl,'AbsTol');

    Settings.SNP_Lower = get_param( ...
        [patient '/Saturation'],'LowerLimit');

    Settings.SNP_Upper = get_param( ...
        [patient '/Saturation'],'UpperLimit');

    Settings.DPM_Lower = get_param( ...
        [patient '/Saturation1'],'LowerLimit');

    Settings.DPM_Upper = get_param( ...
        [patient '/Saturation1'],'UpperLimit');

    %% 8. Run simulation

    simOut = sim(mdl, ...
        'StopTime',num2str(stopTime), ...
        'ReturnWorkspaceOutputs','on');

    %% 9. Extract original output data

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

    %% 10. Reference values

    MAP_SP = nan(size(t));
    CO_SP = nan(size(t));

    if i == 1 || i == 3

        MAP_SP = 120-10*(t>=stepTime);

    end

    if i == 2 || i == 3

        CO_SP = 130+30*(t>=stepTime);

    end

    %% 11. Extract logged drug signals

    logsout = simOut.get('logsout');

    Drug = struct;

    for j = 1:numel(signalNames)

        element = logsout.getElement( ...
            signalNames{j});

        ts = element.Values;

        Drug.(signalNames{j}).Time = ts.Time(:);

        Drug.(signalNames{j}).Data = ...
            ts.Data(:);

    end

    %% 12. Save original simulation data

    caseName = Cases{i};

    save(fullfile(rawDir, ...
        [caseName '_Tracking.mat']), ...
        't','MAP','CO','MAP_SP','CO_SP', ...
        'Drug','Settings','caseName','logsout');

    %% 13. Export output data as CSV

    T = table(t,MAP,CO,MAP_SP,CO_SP);

    writetable(T,fullfile(rawDir, ...
        [caseName '_Tracking.csv']));

    %% 14. Export drug signals separately

    for j = 1:numel(signalNames)

        sig = Drug.(signalNames{j});

        DrugTable = table( ...
            sig.Time,sig.Data, ...
            'VariableNames',{'Time_min','Value'});

        writetable(DrugTable, ...
            fullfile(rawDir, ...
            [caseName '_' signalNames{j} '.csv']));

    end

    %% 15. Store results for comparison

    Results(i).Case = caseName;
    Results(i).t = t;
    Results(i).MAP = MAP;
    Results(i).CO = CO;
    Results(i).MAP_SP = MAP_SP;
    Results(i).CO_SP = CO_SP;
    Results(i).Drug = Drug;
    Results(i).Settings = Settings;

    %% 16. Steady-state output

    idx = t>=50;

    fprintf('MAP final mean: %.4f\n', ...
        mean(MAP(idx)));

    fprintf('CO final mean: %.4f\n', ...
        mean(CO(idx)));

    fprintf('SNP PostSat min: %.4f\n', ...
        min(Drug.SNP_PostSat.Data));

    fprintf('SNP PostSat max: %.4f\n', ...
        max(Drug.SNP_PostSat.Data));

    fprintf('DPM PostSat min: %.4f\n', ...
        min(Drug.DPM_PostSat.Data));

    fprintf('DPM PostSat max: %.4f\n', ...
        max(Drug.DPM_PostSat.Data));

    % Discard temporary logging modifications.
    % The saved model remains unchanged.

    close_system(mdl,0);

end

%% 17. Output comparison

colors = lines(3);

figure('Color','w', ...
    'Position',[100 100 1100 800]);

subplot(2,1,1);
hold on;

for i = 1:3

    plot(Results(i).t,Results(i).MAP, ...
        'Color',colors(i,:), ...
        'LineWidth',1.2);

end

stairs([0 5 60],[120 110 110], ...
    'k--','LineWidth',1.5);

xline(5,'k:','HandleVisibility','off');

ylabel('MAP (mmHg)');
title('MAP Response Comparison');
legend([Cases;{'MAP Target'}], ...
    'Location','best');

grid on;
xlim([0 60]);

subplot(2,1,2);
hold on;

for i = 1:3

    plot(Results(i).t,Results(i).CO, ...
        'Color',colors(i,:), ...
        'LineWidth',1.2);

end

stairs([0 5 60],[130 160 160], ...
    'k--','LineWidth',1.5);

xline(5,'k:','HandleVisibility','off');

ylabel('CO (ml/min/kg)');
xlabel('Time (min)');
title('CO Response Comparison');

legend([Cases;{'CO Target'}], ...
    'Location','best');

grid on;
xlim([0 60]);

sgtitle('SISO vs MV-SISO Setpoint Tracking');

savefig(fullfile(figureDir, ...
    'SISO_MVSISO_Comparison.fig'));

exportgraphics(gcf, ...
    fullfile(figureDir, ...
    'SISO_MVSISO_Comparison.png'), ...
    'Resolution',300);

%% 18. Drug input comparison

figure('Color','w', ...
    'Position',[100 100 1200 800]);

drugFields = {
    'SNP_Command'
    'DPM_Command'
    'SNP_PostSat'
    'DPM_PostSat'
    };

plotTitles = {
    'SNP Controller Command'
    'DPM Controller Command'
    'SNP After Saturation'
    'DPM After Saturation'
    };

for j = 1:4

    subplot(2,2,j);
    hold on;

    for i = 1:3

        sig = Results(i).Drug.(drugFields{j});

        plot(sig.Time,sig.Data, ...
            'Color',colors(i,:), ...
            'LineWidth',1.2);

    end

    xline(5,'k:', ...
        'HandleVisibility','off');

    if j>=3

        yline(0,'k--', ...
            'HandleVisibility','off');

        yline(10,'r--', ...
            'HandleVisibility','off');

    end

    title(plotTitles{j});
    xlabel('Time (min)');
    ylabel('Drug input');
    legend(Cases,'Location','best');

    grid on;
    xlim([0 60]);

end

sgtitle('Drug Input and Saturation Comparison');

savefig(fullfile(figureDir, ...
    'SISO_Drug_Comparison.fig'));

exportgraphics(gcf, ...
    fullfile(figureDir, ...
    'SISO_Drug_Comparison.png'), ...
    'Resolution',300);

%% 19. Save comparison results

save(fullfile(resultDir, ...
    'SISO_MVSISO_Comparison.mat'), ...
    'Results','Cases','models', ...
    'stepTime','stopTime');

disp(' ');
disp('SISO and MV-SISO simulations completed.');
disp('Raw data and drug signals saved.');
disp('Comparison figures saved.');
