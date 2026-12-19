
clear;
clc;

%% 1. Project directories

codeDir = fileparts(mfilename('fullpath'));
projectDir = fileparts(codeDir);

modelDir = fullfile(projectDir, ...
    '03.Simulink_Models');

rawDir = fullfile(projectDir, ...
    '01.Raw_Data');

settingDir = fullfile(projectDir, ...
    '06.Simulation_Settings');

verifyDir = fullfile(rawDir, ...
    'Final_Model_Verification');

if ~isfolder(verifyDir)
    mkdir(verifyDir);
end

%% 2. Find reference simulation files

TrackingFiles = dir(fullfile( ...
    rawDir,'**','MV_080.mat'));

DisturbanceFiles = dir(fullfile( ...
    rawDir,'**','Dist_MV_080.mat'));

assert(numel(TrackingFiles)==1, ...
    'Tracking reference file missing or duplicated.');

assert(numel(DisturbanceFiles)==1, ...
    'Disturbance reference file missing or duplicated.');

ReferenceFiles = {
    fullfile(TrackingFiles(1).folder, ...
             TrackingFiles(1).name)
    fullfile(DisturbanceFiles(1).folder, ...
             DisturbanceFiles(1).name)
};

Models = {
    'cpc_drug_final'
    'cpc_drug_final_disturbance'
};

StopTimes = [60;120];

Tolerance = 1e-8;

%% 3. Initialize verification results

TimeError = nan(2,1);
MAP_Error = nan(2,1);
CO_Error = nan(2,1);

ReferenceSamples = nan(2,1);
NewSamples = nan(2,1);

SameSampleCount = false(2,1);
SameTimeGrid = false(2,1);

MAP_Final = nan(2,1);
CO_Final = nan(2,1);

Pass = false(2,1);

%% 4. Re-run final models

for i = 1:2

    mdl = Models{i};

    fprintf('\n===== %s =====\n',mdl);

    %% Load reference data

    R = load(ReferenceFiles{i});

    assert(all(isfield(R, ...
        {'t','MAP','CO'})), ...
        'Unexpected reference data structure.');

    tRef = R.t(:);
    MAPRef = R.MAP(:);
    CORef = R.CO(:);

    %% Load saved final model

    modelFile = fullfile(modelDir, ...
        [mdl '.slx']);

    assert(isfile(modelFile));

    if bdIsLoaded(mdl)

        assert(strcmp(get_param(mdl,'Dirty'), ...
            'off'), ...
            'Model has unsaved changes.');

        close_system(mdl,0);

    end

    load_system(modelFile);

    %% Verify controller parameters

    assert(abs(str2double(get_param( ...
        [mdl '/PI_MAP'],'P')) ...
        -0.298872)<1e-10);

    assert(abs(str2double(get_param( ...
        [mdl '/PI_MAP'],'I')) ...
        -0.101696)<1e-10);

    assert(abs(str2double(get_param( ...
        [mdl '/PI_CO'],'P')) ...
        -0.0368712)<1e-10);

    assert(abs(str2double(get_param( ...
        [mdl '/PI_CO'],'I')) ...
        -0.0264752)<1e-10);

    assert(str2double(get_param( ...
        mdl,'StopTime'))==StopTimes(i));

    %% Run saved model

    simIn = Simulink.SimulationInput(mdl);

    simIn = simIn.setModelParameter( ...
        'ReturnWorkspaceOutputs','on');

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

    assert(abs(t(end)-StopTimes(i))<1e-6);

    %% Compare with previous simulation

    ReferenceSamples(i) = numel(tRef);
    NewSamples(i) = numel(t);

    SameSampleCount(i) = ...
        numel(t)==numel(tRef);

    if SameSampleCount(i)

        TimeError(i) = max(abs(t-tRef));

        SameTimeGrid(i) = ...
            TimeError(i)<=Tolerance;

        if SameTimeGrid(i)

            MAP_Error(i) = ...
                max(abs(MAP-MAPRef));

            CO_Error(i) = ...
                max(abs(CO-CORef));

        end

    end

    %% Final output means

    finalIdx = t>=StopTimes(i)-10;

    MAP_Final(i) = mean(MAP(finalIdx));
    CO_Final(i) = mean(CO(finalIdx));

    %% Verification criterion

    Pass(i) = SameSampleCount(i) ...
        && SameTimeGrid(i) ...
        && MAP_Error(i)<=Tolerance ...
        && CO_Error(i)<=Tolerance;

    %% Save new verification data separately

    MAP_SP = 120-10*(t>=5);
    CO_SP = 130+30*(t>=5);

    if i==1
        Disturbance = zeros(size(t));
    else
        Disturbance = double(t>=60);
    end

    Settings = struct;

    Settings.Model = mdl;
    Settings.Alpha = 0.8;
    Settings.StopTime = StopTimes(i);

    Settings.MAP_Kc = 0.298872;
    Settings.MAP_Ki = 0.101696;

    Settings.CO_Kc = 0.0368712;
    Settings.CO_Ki = 0.0264752;

    Settings.Solver = get_param(mdl,'Solver');
    Settings.RelTol = get_param(mdl,'RelTol');
    Settings.AbsTol = get_param(mdl,'AbsTol');

    save(fullfile(verifyDir, ...
        [mdl '_Verification.mat']), ...
        't','MAP','CO','MAP_SP','CO_SP', ...
        'Disturbance','Settings');

    T = table(t,MAP,CO,MAP_SP,CO_SP, ...
        Disturbance);

    writetable(T,fullfile(verifyDir, ...
        [mdl '_Verification.csv']));

    %% Display results

    fprintf('Reference samples: %d\n', ...
        ReferenceSamples(i));

    fprintf('New samples: %d\n', ...
        NewSamples(i));

    fprintf('Maximum time error: %.12e\n', ...
        TimeError(i));

    fprintf('Maximum MAP error: %.12e\n', ...
        MAP_Error(i));

    fprintf('Maximum CO error: %.12e\n', ...
        CO_Error(i));

    fprintf('MAP final mean: %.4f\n', ...
        MAP_Final(i));

    fprintf('CO final mean: %.4f\n', ...
        CO_Final(i));

    if Pass(i)
        disp('Reproducibility: PASS');
    else
        disp('Reproducibility: REVIEW REQUIRED');
    end

    close_system(mdl,0);

end

%% 5. Save verification report

Verification = table( ...
    Models,StopTimes, ...
    ReferenceSamples,NewSamples, ...
    SameSampleCount,SameTimeGrid, ...
    TimeError,MAP_Error,CO_Error, ...
    MAP_Final,CO_Final,Pass);

disp('===== Final Model Verification =====');

disp(Verification);

writetable(Verification, ...
    fullfile(settingDir, ...
    'Final_Model_Verification.xlsx'));

save(fullfile(settingDir, ...
    'Final_Model_Verification.mat'), ...
    'Verification','Tolerance', ...
    'ReferenceFiles');

%% 6. Overall result

if all(Pass)

    disp(' ');
    disp('ALL FINAL MODELS: PASS');
    disp('Previous simulation results reproduced.');

else

    disp(' ');
    disp('REVIEW REQUIRED.');
    disp('Original data have not been modified.');

end
