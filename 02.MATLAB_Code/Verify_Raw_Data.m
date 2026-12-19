
%% Raw Data Integrity Verification

projectDir = fileparts(fileparts(mfilename('fullpath')));

rawDir = fullfile(projectDir, '01.Raw_Data');
resultDir = fullfile(projectDir, '05.Analysis_Results');

files = {
    'Baseline'
    'SNP_step1'
    'DPM_step1'
    'SNP_step5'
    'DPM_step5'
    'Closedloop_Setpoint'
    'Closedloop_Disturbance'
};

n = numel(files);

Rows_MAT = zeros(n,1);
Rows_CSV = zeros(n,1);
MaxDifference = nan(n,1);
Status = strings(n,1);

% Numerical tolerance for CSV conversion
tol = 1e-10;

for i = 1:n

    name = files{i};

    S = load(fullfile(rawDir, [name '.mat']));
    T = readtable(fullfile(rawDir, [name '.csv']));

    if i <= 5

        original = [S.t(:), S.MAP(:), S.CO(:)];

    elseif i == 6

        original = [S.t_MAP(:), S.y_MAP(:), ...
                    S.MAP_SP(:), S.t_CO(:), ...
                    S.y_CO(:), S.CO_SP(:)];

    else

        original = [S.t_MAP_D(:), S.y_MAP_D(:), ...
                    S.MAP_SP_D(:), S.t_CO_D(:), ...
                    S.y_CO_D(:), S.CO_SP_D(:)];

    end

    exported = table2array(T);

    Rows_MAT(i) = size(original,1);
    Rows_CSV(i) = size(exported,1);

    if isequal(size(original), size(exported)) ...
            && all(isfinite(original(:))) ...
            && all(isfinite(exported(:)))

        difference = abs(original - exported);
        MaxDifference(i) = max(difference(:));

        if MaxDifference(i) <= tol
            Status(i) = "PASS";
        else
            Status(i) = "FAIL";
        end

    else

        Status(i) = "FAIL";

    end

end

%% Verification Results

IntegrityResults = table(string(files), ...
    Rows_MAT, Rows_CSV, MaxDifference, Status, ...
    'VariableNames', {'File', 'Rows_MAT', ...
    'Rows_CSV', 'MaxDifference', 'Status'});

disp('===== Raw Data Integrity Verification =====');
disp(IntegrityResults);

%% Save Verification Results

writetable(IntegrityResults, ...
    fullfile(resultDir, 'Raw_Data_Integrity.xlsx'));

save(fullfile(resultDir, 'Raw_Data_Integrity.mat'), ...
    'IntegrityResults', 'tol');

if all(Status == "PASS")
    disp('All raw data integrity checks PASSED.');
else
    disp('WARNING: Data integrity check failed.');
end
