%% FOPDT Model Identification

clc;
close all;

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


%% 1. Load experimental data

SNP_data = load(fullfile(rawDir,'SNP_step1.mat'));
DPM_data = load(fullfile(rawDir,'DPM_step1.mat'));

%% 2. Experimental conditions

ts = 5;
du = 1;

%% 3. Define four transfer paths

T = {SNP_data.t(:), ...
     DPM_data.t(:), ...
     SNP_data.t(:), ...
     DPM_data.t(:)};

Y = {SNP_data.MAP(:), ...
     DPM_data.MAP(:), ...
     SNP_data.CO(:), ...
     DPM_data.CO(:)};

Names = {'G11: SNP to MAP', ...
         'G12: DPM to MAP', ...
         'G21: SNP to CO', ...
         'G22: DPM to CO'};

%% 4. Initial parameter estimates

% Each row: [K, Tau, Theta]

P0 = [-6, 1, 1;
       3, 2, 2;
      12, 1, 1;
       5, 5, 2];

P = zeros(4,3);
Y_fit = cell(4,1);
Y0 = zeros(4,1);

%% 5. Least-squares fitting

options = optimset( ...
    'Display','off', ...
    'MaxIter',10000, ...
    'MaxFunEvals',10000, ...
    'TolX',1e-8, ...
    'TolFun',1e-8);

for i = 1:4

    ti = T{i};
    yi = Y{i};

    y0 = mean(yi(ti < ts));
    Y0(i) = y0;

    % Positive Tau and Theta
    model = @(q) y0 + q(1)*du .* ...
        (1-exp(-max(ti-ts-exp(q(3)),0) ...
        ./exp(q(2))));

    objective = @(q) ...
        sum((yi-model(q)).^2);

    q0 = [P0(i,1), ...
          log(P0(i,2)), ...
          log(P0(i,3))];

    q = fminsearch(objective,q0,options);

    P(i,:) = [q(1),exp(q(2)),exp(q(3))];

    Y_fit{i} = model(q);

end

%% 6. Display identified parameters

Results = table( ...
    Names(:),P(:,1),P(:,2),P(:,3), ...
    'VariableNames', ...
    {'Path','K','Tau','Theta'});

disp('===== FOPDT Identification =====')
disp(Results)

%% 7. Plot experimental and fitted responses

figure('Name','FOPDT Identification', ...
       'Color','w');

for i = 1:4

    subplot(2,2,i)

    plot(T{i},Y{i}, ...
        'Color',[0.65 0.65 0.65]);
    hold on

    plot(T{i},Y_fit{i}, ...
        'b','LineWidth',2);

    xline(ts,'--k');

    xlabel('Simulation Time');

    if i <= 2
        ylabel('MAP (mmHg)');
    else
        ylabel('CO (mL/min/kg)');
    end

    title(Names{i});
    legend('Experimental','FOPDT', ...
        'Step Input','Location','best');

    grid on

end

sgtitle('FOPDT Model Identification');

%% 8. Save results

save(fullfile(identDir,'FOPDT_results.mat'), ...
    'Results','P','T','Y','Y_fit', ...
    'Y0','ts','du','Names');

writetable(Results,fullfile(identDir,'FOPDT_parameters.csv'));

savefig(gcf,fullfile(figureDir,'FOPDT_identification.fig'));

exportgraphics(gcf, ...
    fullfile(figureDir,'FOPDT_identification.png'), ...
    'Resolution',300);