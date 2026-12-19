
clear;
clc;

%% 1. Project directories

codeDir = fileparts(mfilename('fullpath'));
projectDir = fileparts(codeDir);

modelDir = fullfile(projectDir, ...
    '03.Simulink_Models');

settingDir = fullfile(projectDir, ...
    '06.Simulation_Settings');

resultDir = fullfile(projectDir, ...
    '05.Analysis_Results','제어기 설계 및 안정성');

%% 2. Load selected controller

S = load(fullfile(resultDir, ...
    'Detuning_Performance.mat'));

alpha = S.bestAlpha;

assert(abs(alpha-0.8)<1e-10, ...
    'Unexpected detuning factor.');

Kc_MAP = alpha*0.37359;
Ki_MAP = alpha*0.12712;

Kc_CO = alpha*0.046089;
Ki_CO = alpha*0.033094;

%% 3. Model names

OriginalModels = {
    'cpc_drug_closedloop'
    'cpc_drug_disturbance'
};

FinalModels = {
    'cpc_drug_final'
    'cpc_drug_final_disturbance'
};

StopTimes = [60;120];

%% 4. Safety checks

for i = 1:2

    src = fullfile(modelDir, ...
        [OriginalModels{i} '.slx']);

    dst = fullfile(modelDir, ...
        [FinalModels{i} '.slx']);

    assert(isfile(src), ...
        'Original model not found.');

    assert(~isfile(dst), ...
        'Final model already exists.');

    assert(~bdIsLoaded(FinalModels{i}), ...
        'Final model is already loaded.');

end

%% 5. Create final models

for i = 1:2

    src = fullfile(modelDir, ...
        [OriginalModels{i} '.slx']);

    dst = fullfile(modelDir, ...
        [FinalModels{i} '.slx']);

    % Copy original model file

    [ok,msg] = copyfile(src,dst);

    assert(ok,msg);

    mdl = FinalModels{i};

    load_system(dst);

    %% Apply selected PI parameters

    set_param([mdl '/PI_MAP'], ...
        'P',num2str(Kc_MAP,16), ...
        'I',num2str(Ki_MAP,16));

    set_param([mdl '/PI_CO'], ...
        'P',num2str(Kc_CO,16), ...
        'I',num2str(Ki_CO,16));

    set_param(mdl,'StopTime', ...
        num2str(StopTimes(i)));

    %% Save new model only

    save_system(mdl);

    close_system(mdl,0);

    %% Reload and verify saved settings

    load_system(dst);

    P_MAP = str2double(get_param( ...
        [mdl '/PI_MAP'],'P'));

    I_MAP = str2double(get_param( ...
        [mdl '/PI_MAP'],'I'));

    P_CO = str2double(get_param( ...
        [mdl '/PI_CO'],'P'));

    I_CO = str2double(get_param( ...
        [mdl '/PI_CO'],'I'));

    assert(abs(P_MAP-Kc_MAP)<1e-10);
    assert(abs(I_MAP-Ki_MAP)<1e-10);

    assert(abs(P_CO-Kc_CO)<1e-10);
    assert(abs(I_CO-Ki_CO)<1e-10);

    fprintf('\n===== %s =====\n',mdl);

    fprintf('MAP Kc: %.8f\n',P_MAP);
    fprintf('MAP Ki: %.8f\n',I_MAP);

    fprintf('CO Kc: %.8f\n',P_CO);
    fprintf('CO Ki: %.8f\n',I_CO);

    fprintf('Stop Time: %s min\n', ...
        get_param(mdl,'StopTime'));

    disp('Saved controller settings: PASS');

    close_system(mdl,0);

end

%% 6. Save final controller settings

Model = FinalModels;

Alpha = repmat(alpha,2,1);

MAP_Kc = repmat(Kc_MAP,2,1);
MAP_Ki = repmat(Ki_MAP,2,1);

CO_Kc = repmat(Kc_CO,2,1);
CO_Ki = repmat(Ki_CO,2,1);

FinalSettings = table( ...
    Model,Alpha,MAP_Kc,MAP_Ki, ...
    CO_Kc,CO_Ki,StopTimes);

writetable(FinalSettings, ...
    fullfile(settingDir, ...
    'Final_Controller_Settings.xlsx'));

save(fullfile(settingDir, ...
    'Final_Controller_Settings.mat'), ...
    'FinalSettings');

disp(' ');
disp(FinalSettings);

disp('Final models created successfully.');
disp('Original model files not overwritten.');
