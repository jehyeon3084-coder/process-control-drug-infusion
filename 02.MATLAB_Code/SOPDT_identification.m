%% SOPDT Model Identification

clc;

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


%% 1. Load FOPDT results

load(fullfile(identDir,'FOPDT_results.mat'));

%% 2. Initialize

P_SOPDT = zeros(4,4);
Y_SOPDT = cell(4,1);

RMSE_SOPDT = zeros(4,1);
R2_SOPDT = zeros(4,1);
Fit_SOPDT = zeros(4,1);

%% 3. Optimization settings

options = optimset( ...
    'Display','off', ...
    'MaxIter',20000, ...
    'MaxFunEvals',20000, ...
    'TolX',1e-8, ...
    'TolFun',1e-8);

%% 4. SOPDT parameter estimation

for i = 1:4

    ti = T{i};
    yi = Y{i};
    y0 = Y0(i);

    % Initial estimates: [K, Tau1, Tau2, Theta]

    q0 = [P(i,1), ...
          log(P(i,2)), ...
          log(0.1), ...
          log(P(i,3))];

    model = @(q) sopdt_response( ...
        q,ti,ts,du,y0);

    objective = @(q) ...
        sum((yi-model(q)).^2);

    q = fminsearch(objective,q0,options);

    taus = sort(exp(q(2:3)),'descend');

    P_SOPDT(i,:) = [q(1), ...
        taus(1),taus(2),exp(q(4))];

    Y_SOPDT{i} = model(q);

    e = yi-Y_SOPDT{i};

    RMSE_SOPDT(i) = sqrt(mean(e.^2));

    R2_SOPDT(i) = 1-sum(e.^2) ...
        /sum((yi-mean(yi)).^2);

    Fit_SOPDT(i) = 100*(1-norm(e) ...
        /norm(yi-mean(yi)));

end

%% 5. Display results

SOPDT_Results = table( ...
    Names(:), ...
    P_SOPDT(:,1), ...
    P_SOPDT(:,2), ...
    P_SOPDT(:,3), ...
    P_SOPDT(:,4), ...
    RMSE_SOPDT,R2_SOPDT,Fit_SOPDT, ...
    'VariableNames', ...
    {'Path','K','Tau1','Tau2','Theta', ...
     'RMSE','R2','Fit_percent'});

disp('===== SOPDT Identification =====')
disp(SOPDT_Results)

%% 6. Compare response plots

figure('Name','FOPDT vs SOPDT', ...
       'Color','w');

for i = 1:4

    subplot(2,2,i)

    plot(T{i},Y{i}, ...
        'Color',[0.7 0.7 0.7]);
    hold on

    plot(T{i},Y_fit{i}, ...
        'b','LineWidth',2);

    plot(T{i},Y_SOPDT{i}, ...
        '--r','LineWidth',2);

    xlabel('Simulation Time');

    if i <= 2
        ylabel('MAP (mmHg)');
    else
        ylabel('CO (mL/min/kg)');
    end

    title(Names{i});

    legend('Experimental', ...
        'FOPDT','SOPDT', ...
        'Location','best');

    grid on

end

sgtitle('FOPDT vs SOPDT Comparison');

%% 7. Save results

save(fullfile(identDir,'SOPDT_results.mat'), ...
    'SOPDT_Results','P_SOPDT', ...
    'Y_SOPDT','RMSE_SOPDT', ...
    'R2_SOPDT','Fit_SOPDT');

writetable(SOPDT_Results, ...
    fullfile(identDir,'SOPDT_parameters.csv'));

savefig(gcf,fullfile(figureDir,'FOPDT_vs_SOPDT.fig'));

exportgraphics(gcf, ...
    fullfile(figureDir,'FOPDT_vs_SOPDT.png'), ...
    'Resolution',300);

%% Local function

function yhat = sopdt_response(q,t,ts,du,y0)

    K = q(1);
    tau1 = exp(q(2));
    tau2 = exp(q(3));
    theta = exp(q(4));

    x = max(t-ts-theta,0);

    if abs(tau1-tau2) < ...
            1e-5*max(tau1,tau2)

        tau = (tau1+tau2)/2;

        response = 1-(1+x./tau) ...
            .*exp(-x./tau);

    else

        response = 1- ...
            (tau1*exp(-x./tau1) ...
            -tau2*exp(-x./tau2)) ...
            /(tau1-tau2);

    end

    yhat = y0+K*du.*response;

end