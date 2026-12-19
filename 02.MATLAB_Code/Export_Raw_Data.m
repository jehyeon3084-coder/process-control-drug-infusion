
%% Raw Data Export
% Export existing simulation data without modifying original MAT files.

projectDir = fileparts(fileparts(mfilename('fullpath')));

rawDir = fullfile(projectDir, '01.Raw_Data');

%% 1. Baseline

S = load(fullfile(rawDir, 'Baseline.mat'));

T = table(S.t(:), S.MAP(:), S.CO(:), ...
    'VariableNames', {'Time_min', 'MAP', 'CO'});

writetable(T, fullfile(rawDir, 'Baseline.csv'));

%% 2. Open-loop Step Tests

stepFiles = {
    'SNP_step1'
    'DPM_step1'
    'SNP_step5'
    'DPM_step5'
    };

for i = 1:numel(stepFiles)

    name = stepFiles{i};
    S = load(fullfile(rawDir, [name '.mat']));

    T = table(S.t(:), S.MAP(:), S.CO(:), ...
        'VariableNames', {'Time_min', 'MAP', 'CO'});

    writetable(T, fullfile(rawDir, [name '.csv']));

end

%% 3. Closed-loop Setpoint Tracking

S = load(fullfile(rawDir, 'Closedloop_Setpoint.mat'));

T = table(S.t_MAP(:), S.y_MAP(:), S.MAP_SP(:), ...
    S.t_CO(:), S.y_CO(:), S.CO_SP(:), ...
    'VariableNames', {'Time_MAP_min', 'MAP', ...
    'MAP_Setpoint', 'Time_CO_min', 'CO', 'CO_Setpoint'});

writetable(T, fullfile(rawDir, 'Closedloop_Setpoint.csv'));

%% 4. Closed-loop Disturbance Rejection

S = load(fullfile(rawDir, 'Closedloop_Disturbance.mat'));

T = table(S.t_MAP_D(:), S.y_MAP_D(:), S.MAP_SP_D(:), ...
    S.t_CO_D(:), S.y_CO_D(:), S.CO_SP_D(:), ...
    'VariableNames', {'Time_MAP_min', 'MAP', ...
    'MAP_Setpoint', 'Time_CO_min', 'CO', 'CO_Setpoint'});

writetable(T, fullfile(rawDir, 'Closedloop_Disturbance.csv'));

%% 5. Verify Exported Files

files = {
    'Baseline.csv'
    'SNP_step1.csv'
    'DPM_step1.csv'
    'SNP_step5.csv'
    'DPM_step5.csv'
    'Closedloop_Setpoint.csv'
    'Closedloop_Disturbance.csv'
    };

fprintf('\n===== Raw Data Export Results =====\n');

for i = 1:numel(files)
    T = readtable(fullfile(rawDir, files{i}));
    fprintf('%-35s %d rows\n', files{i}, height(T));
end

disp('All raw data CSV files exported successfully.');
