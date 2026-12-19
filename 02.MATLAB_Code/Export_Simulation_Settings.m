
%% Export Simulation Settings

clear;
clc;

projectDir = fileparts(fileparts(mfilename('fullpath')));

modelDir = fullfile(projectDir, '03.Simulink_Models');
settingDir = fullfile(projectDir, '06.Simulation_Settings');
rawDir = fullfile(projectDir, '01.Raw_Data');
codeDir = fullfile(projectDir, '02.MATLAB_Code');

if ~exist(settingDir,'dir')
    mkdir(settingDir);
end

%% 1. MATLAB Environment

fid = fopen(fullfile(settingDir, ...
    'MATLAB_Environment.txt'),'w');

fprintf(fid,'MATLAB Version: %s\n',version);
fprintf(fid,'MATLAB Release: %s\n',version('-release'));

v = ver('simulink');

fprintf(fid,'Simulink Version: %s\n',v.Version);
fprintf(fid,'Simulink Release: %s\n',v.Release);
fprintf(fid,'Operating System: %s\n',computer);
fprintf(fid,'Export Date: %s\n',char(datetime('now')));

fclose(fid);

%% 2. Model Settings

models = {
    'cpc_drug'
    'cpc_drug_closedloop'
    'cpc_drug_disturbance'
};

extensions = {'.mdl'; '.slx'; '.slx'};

params = {
    'StartTime'
    'StopTime'
    'SolverType'
    'Solver'
    'FixedStep'
    'MaxStep'
    'MinStep'
    'InitialStep'
    'RelTol'
    'AbsTol'
    'SaveTime'
    'TimeSaveName'
    'SaveOutput'
    'OutputSaveName'
    'SignalLogging'
};

rows = cell(0,3);

for i = 1:numel(models)

    mdl = models{i};

    modelPath = fullfile(modelDir, ...
        [mdl extensions{i}]);

    if bdIsLoaded(mdl)
        if get_param(mdl,'Dirty') == "on"
            error('Save or review unsaved model: %s',mdl);
        end
        close_system(mdl,0);
    end

    load_system(modelPath);

    for j = 1:numel(params)

        rows(end+1,:) = {
            mdl
            params{j}
            char(string(get_param(mdl,params{j})))
        }';

    end

end

SimulationSettings = cell2table(rows, ...
    'VariableNames',{'Model','Parameter','Value'});

writetable(SimulationSettings, ...
    fullfile(settingDir,'Simulation_Settings.xlsx'));

%% 3. PI Controller Settings

rows = cell(0,4);

controllers = {'PI_CO','PI_MAP'};

params = {
    'Controller'
    'Form'
    'P'
    'I'
    'D'
    'LimitOutput'
    'UpperSaturationLimit'
    'LowerSaturationLimit'
    'AntiWindupMode'
    'InitialConditionForIntegrator'
    'TimeDomain'
    'SampleTime'
};

for i = 2:numel(models)

    mdl = models{i};

    for j = 1:numel(controllers)

        b = [mdl '/' controllers{j}];

        for k = 1:numel(params)

            rows(end+1,:) = {
                mdl
                controllers{j}
                params{k}
                char(string(get_param(b,params{k})))
            }';

        end

    end

end

ControllerSettings = cell2table(rows, ...
    'VariableNames', ...
    {'Model','Block','Parameter','Value'});

writetable(ControllerSettings, ...
    fullfile(settingDir,'Controller_Settings.xlsx'));

%% 4. Patient Saturation Settings

rows = cell(0,4);

for i = 2:numel(models)

    mdl = models{i};

    blocks = find_system([mdl '/Patient'], ...
        'LookUnderMasks','all', ...
        'FollowLinks','on', ...
        'MatchFilter',@Simulink.match.allVariants, ...
        'BlockType','Saturate');

    for j = 1:numel(blocks)

        b = blocks{j};

        rows(end+1,:) = {
            mdl
            b
            get_param(b,'LowerLimit')
            get_param(b,'UpperLimit')
        }';

    end

end

SaturationSettings = cell2table(rows, ...
    'VariableNames', ...
    {'Model','Block','LowerLimit','UpperLimit'});

writetable(SaturationSettings, ...
    fullfile(settingDir,'Saturation_Settings.xlsx'));

%% 5. Noise Settings

rows = cell(0,5);

noiseBlocks = {
    'Flowmeter Noise'
    'Transducer Noise'
};

for i = 2:numel(models)

    mdl = models{i};

    for j = 1:numel(noiseBlocks)

        b = [mdl '/Patient/' noiseBlocks{j}];

        rows(end+1,:) = {
            mdl
            noiseBlocks{j}
            get_param(b,'Cov')
            get_param(b,'Ts')
            get_param(b,'seed')
        }';

    end

end

NoiseSettings = cell2table(rows, ...
    'VariableNames', ...
    {'Model','NoiseBlock','Cov','SampleTime','Seed'});

writetable(NoiseSettings, ...
    fullfile(settingDir,'Noise_Settings.xlsx'));

%% 6. Step and Setpoint Settings

rows = cell(0,5);

for i = 2:numel(models)

    mdl = models{i};

    blocks = find_system(mdl, ...
        'SearchDepth',1, ...
        'BlockType','Step');

    for j = 1:numel(blocks)

        b = blocks{j};

        rows(end+1,:) = {
            mdl
            b
            get_param(b,'Time')
            get_param(b,'Before')
            get_param(b,'After')
        }';

    end

end

StepSettings = cell2table(rows, ...
    'VariableNames', ...
    {'Model','Block','StepTime','InitialValue','FinalValue'});

writetable(StepSettings, ...
    fullfile(settingDir,'Step_Settings.xlsx'));

%% 7. Disturbance Settings

rows = cell(0,4);

for i = 2:numel(models)

    mdl = models{i};
    patient = [mdl '/Patient'];

    blocks = find_system(patient, ...
        'LookUnderMasks','all', ...
        'FollowLinks','on', ...
        'MatchFilter',@Simulink.match.allVariants, ...
        'BlockType','Gain');

    for j = 1:numel(blocks)

        b = blocks{j};

        if contains(lower(b),'loss') || ...
           contains(lower(b),'elastance')

            rows(end+1,:) = {
                mdl,b,'Gain',get_param(b,'Gain')
            };

        end

    end

    blocks = find_system(patient, ...
        'LookUnderMasks','all', ...
        'FollowLinks','on', ...
        'MatchFilter',@Simulink.match.allVariants, ...
        'BlockType','Switch');

    for j = 1:numel(blocks)

        b = blocks{j};

        rows(end+1,:) = {
            mdl,b,'Criteria',get_param(b,'Criteria')
        };

        rows(end+1,:) = {
            mdl,b,'Threshold',get_param(b,'Threshold')
        };

    end

end

DisturbanceSettings = cell2table(rows, ...
    'VariableNames', ...
    {'Model','Block','Parameter','Value'});

writetable(DisturbanceSettings, ...
    fullfile(settingDir,'Disturbance_Settings.xlsx'));

%% 8. Open-loop Experiment Conditions

stepFiles = {
    'SNP_step1'
    'DPM_step1'
    'SNP_step5'
    'DPM_step5'
};

rows = cell(0,6);

for i = 1:numel(stepFiles)

    S = load(fullfile(rawDir, ...
        [stepFiles{i} '.mat']));

    rows(end+1,:) = {
        stepFiles{i}
        S.delta_u
        S.step_time
        min(S.t)
        max(S.t)
        numel(S.t)
    }';

end

ExperimentConditions = cell2table(rows, ...
    'VariableNames', ...
    {'Experiment','InputChange','StepTime', ...
     'StartTime','StopTime','DataCount'});

writetable(ExperimentConditions, ...
    fullfile(settingDir,'Experiment_Conditions.xlsx'));

%% 9. Moving Average Filter Settings

FilterSettings = table( ...
    ["FilterType"; ...
     "WindowTime_min"; ...
     "Direction"; ...
     "SamplePoints"; ...
     "DisturbanceTime_min"; ...
     "MAP_2percent_Tolerance"; ...
     "CO_2percent_Tolerance"; ...
     "MAP_Noise_STD"; ...
     "CO_Noise_STD"; ...
     "NoiseMultiplier"; ...
     "RecoveryDefinition"; ...
     "Application"], ...
    ["Moving average"; ...
     "1"; ...
     "Backward"; ...
     "Actual simulation time"; ...
     "60"; ...
     "0.2"; ...
     "0.6"; ...
     "0.35923"; ...
     "0.32609"; ...
     "3"; ...
     "First sample after last tolerance violation"; ...
     "Offline post-processing"], ...
    'VariableNames',{'Parameter','Value'});

writetable(FilterSettings, ...
    fullfile(settingDir,'Filter_Settings.xlsx'));

copyfile(fullfile(codeDir, ...
    'Closedloop_disturbance_filtered.m'), ...
    fullfile(settingDir, ...
    'Filter_Source_Code.m'));

%% 10. Save Combined Settings

save(fullfile(settingDir,'All_Simulation_Settings.mat'), ...
    'SimulationSettings', ...
    'ControllerSettings', ...
    'SaturationSettings', ...
    'NoiseSettings', ...
    'StepSettings', ...
    'DisturbanceSettings', ...
    'ExperimentConditions', ...
    'FilterSettings');

%% 11. Export Summary

disp('===== Simulation Settings Export =====');

disp(SimulationSettings);
disp(ControllerSettings);
disp(SaturationSettings);
disp(NoiseSettings);
disp(StepSettings);
disp(DisturbanceSettings);
disp(ExperimentConditions);
disp(FilterSettings);

disp('===== Saved Settings Files =====');

dir(settingDir)

disp('All simulation settings exported successfully.');
