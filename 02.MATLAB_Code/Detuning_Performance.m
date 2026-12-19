
clear;
clc;

%% 1. Project directories

codeDir = fileparts(mfilename('fullpath'));
projectDir = fileparts(codeDir);

rawDir = fullfile(projectDir, ...
    '01.Raw_Data','Detuning_Study');

figureDir = fullfile(projectDir,'04.Figures');

resultDir = fullfile(projectDir, ...
    '05.Analysis_Results','제어기 설계 및 안정성');

%% 2. Load simulation data

load(fullfile(rawDir,'Detuning_All.mat'));

Alpha = Alpha(:);
n = numel(Alpha);

Initial = [120 130];
Target = [110 160];

Noise_STD = [0.35923 0.32609];

Tolerance2 = 0.02*abs(Target-Initial);

NoiseTolerance = max( ...
    Tolerance2,3*Noise_STD);

%% 3. Initialize performance arrays

Final = nan(n,2);
SS_Error = nan(n,2);

IAE = nan(n,2);
ISE = nan(n,2);
ITAE = nan(n,2);

OS = nan(n,2);

Settling2 = nan(n,2);
SettlingNoise = nan(n,2);

Reached = false(n,2);

%% 4. Calculate performance

for i = 1:n

    t = Results(i).t(:);

    Y = [Results(i).MAP(:), ...
         Results(i).CO(:)];

    assert(all(isfinite(t)));
    assert(all(isfinite(Y(:))));
    assert(all(diff(t)>=0));

    idx = t>=stepTime;

    tt = t(idx)-stepTime;

    finalIdx = t>=50;

    Final(i,:) = mean(Y(finalIdx,:),1);

    for j = 1:2

        y = Y(idx,j);

        e = Target(j)-y;

        stepSize = abs(Target(j)-Initial(j));

        direction = sign(Target(j)-Initial(j));

        SS_Error(i,j) = abs( ...
            Target(j)-Final(i,j));

        IAE(i,j) = trapz(tt,abs(e));

        ISE(i,j) = trapz(tt,e.^2);

        ITAE(i,j) = trapz(tt,tt.*abs(e));

        OS(i,j) = 100*max(0, ...
            max(direction*(y-Target(j)))) ...
            /stepSize;

        %% Conventional 2% settling time

        last = find(abs(e)>Tolerance2(j), ...
            1,'last');

        if isempty(last)

            Settling2(i,j) = 0;

        elseif last<numel(tt)

            Settling2(i,j) = tt(last+1);

        end

        %% Noise-adjusted settling time

        last = find(abs(e)>NoiseTolerance(j), ...
            1,'last');

        if isempty(last)

            SettlingNoise(i,j) = 0;

        elseif last<numel(tt)

            SettlingNoise(i,j) = tt(last+1);

        end

        %% Target tracking criterion

        Reached(i,j) = ...
            SS_Error(i,j)<=NoiseTolerance(j) ...
            && isfinite(SettlingNoise(i,j)) ...
            && tt(end)-SettlingNoise(i,j)>=5;

    end

end

%% 5. Performance table

Performance = table( ...
    Alpha, ...
    Final(:,1),Final(:,2), ...
    SS_Error(:,1),SS_Error(:,2), ...
    IAE(:,1),IAE(:,2), ...
    ISE(:,1),ISE(:,2), ...
    ITAE(:,1),ITAE(:,2), ...
    OS(:,1),OS(:,2), ...
    Settling2(:,1),Settling2(:,2), ...
    SettlingNoise(:,1),SettlingNoise(:,2), ...
    Reached(:,1),Reached(:,2), ...
    all(Reached,2), ...
    'VariableNames',{ ...
    'Alpha', ...
    'MAP_Final','CO_Final', ...
    'MAP_Error','CO_Error', ...
    'MAP_IAE','CO_IAE', ...
    'MAP_ISE','CO_ISE', ...
    'MAP_ITAE','CO_ITAE', ...
    'MAP_OS','CO_OS', ...
    'MAP_Settling2','CO_Settling2', ...
    'MAP_SettlingNoise','CO_SettlingNoise', ...
    'MAP_Reached','CO_Reached', ...
    'BothReached'});

disp('===== Detuning Performance =====');

disp(Performance);

%% 6. Baseline verification

baseIdx = find(abs(Alpha-1)<1e-10,1);

assert(~isempty(baseIdx), ...
    'Original PI case not found.');

fprintf('\n===== Baseline Verification =====\n');

fprintf('MAP ITAE: %.4f\n',ITAE(baseIdx,1));
fprintf('CO ITAE: %.4f\n',ITAE(baseIdx,2));

fprintf('MAP Overshoot: %.4f %%\n',OS(baseIdx,1));
fprintf('CO Overshoot: %.4f %%\n',OS(baseIdx,2));

%% 7. Normalized ITAE ranking

Normalized_MAP_ITAE = ...
    ITAE(:,1)/ITAE(baseIdx,1);

Normalized_CO_ITAE = ...
    ITAE(:,2)/ITAE(baseIdx,2);

Score = 0.5*Normalized_MAP_ITAE ...
      + 0.5*Normalized_CO_ITAE;

Eligible = all(Reached,2);

Ranking = table( ...
    Alpha,Normalized_MAP_ITAE, ...
    Normalized_CO_ITAE,Score,Eligible);

disp('===== Detuning Ranking =====');

disp(Ranking);

candidate = find(Eligible & isfinite(Score));

bestIdx = NaN;
bestAlpha = NaN;

if ~isempty(candidate)

    [~,k] = min(Score(candidate));

    bestIdx = candidate(k);
    bestAlpha = Alpha(bestIdx);

    fprintf('\n===== Selected Controller =====\n');

    fprintf('Selected Alpha: %.2f\n',bestAlpha);

    fprintf('Combined Score: %.4f\n', ...
        Score(bestIdx));

    fprintf('Combined ITAE improvement: %.2f %%\n', ...
        100*(1-Score(bestIdx)));

    fprintf('MAP Kc: %.8f\n', ...
        Results(bestIdx).Settings.Kc_MAP);

    fprintf('MAP Ki: %.8f\n', ...
        Results(bestIdx).Settings.Ki_MAP);

    fprintf('CO Kc: %.8f\n', ...
        Results(bestIdx).Settings.Kc_CO);

    fprintf('CO Ki: %.8f\n', ...
        Results(bestIdx).Settings.Ki_CO);

else

    disp('No eligible controller.');

end

%% 8. Save analysis results

save(fullfile(resultDir, ...
    'Detuning_Performance.mat'), ...
    'Performance','Ranking','Alpha', ...
    'Score','bestIdx','bestAlpha','baseIdx', ...
    'Noise_STD','Tolerance2','NoiseTolerance');

outputFile = fullfile(resultDir, ...
    'Detuning_Performance.xlsx');

writetable(Performance,outputFile, ...
    'Sheet','Performance');

writetable(Ranking,outputFile, ...
    'Sheet','Ranking');

%% 9. Performance trend plots

figure('Color','w', ...
    'Position',[100 100 1100 800]);

subplot(2,2,1);

plot(Alpha,OS(:,1),'bo-', ...
    'LineWidth',1.5);

hold on;

plot(Alpha,OS(:,2),'rs-', ...
    'LineWidth',1.5);

xlabel('Detuning factor');
ylabel('Overshoot (%)');

legend('MAP','CO','Location','best');

grid on;

subplot(2,2,2);

plot(Alpha,Normalized_MAP_ITAE, ...
    'bo-','LineWidth',1.5);

hold on;

plot(Alpha,Normalized_CO_ITAE, ...
    'rs-','LineWidth',1.5);

yline(1,'k--');

xlabel('Detuning factor');
ylabel('Normalized ITAE');

legend('MAP','CO','Original PI', ...
    'Location','best');

grid on;

subplot(2,2,3);

plot(Alpha,SettlingNoise(:,1), ...
    'bo-','LineWidth',1.5);

hold on;

plot(Alpha,SettlingNoise(:,2), ...
    'rs-','LineWidth',1.5);

xlabel('Detuning factor');
ylabel('Settling time (min)');

legend('MAP','CO','Location','best');

grid on;

subplot(2,2,4);

plot(Alpha,Score,'ko-', ...
    'LineWidth',1.5);

hold on;

yline(1,'k--','Original PI');

if isfinite(bestIdx)

    plot(bestAlpha,Score(bestIdx), ...
        'rp','MarkerSize',14, ...
        'MarkerFaceColor','r');

end

xlabel('Detuning factor');
ylabel('Combined normalized ITAE');

grid on;

sgtitle('Detuning Performance Evaluation');

savefig(fullfile(figureDir, ...
    'Detuning_Performance.fig'));

exportgraphics(gcf,fullfile(figureDir, ...
    'Detuning_Performance.png'), ...
    'Resolution',300);

%% 10. Original vs selected controller

if isfinite(bestIdx)

    figure('Color','w', ...
        'Position',[100 100 1000 750]);

    fields = {'MAP','CO'};

    for j = 1:2

        subplot(2,1,j);

        plot(Results(baseIdx).t, ...
            Results(baseIdx).(fields{j}), ...
            'b','LineWidth',1.2);

        hold on;

        plot(Results(bestIdx).t, ...
            Results(bestIdx).(fields{j}), ...
            'r','LineWidth',1.2);

        stairs([0 stepTime stopTime], ...
            [Initial(j) Target(j) Target(j)], ...
            'k--','LineWidth',1.5);

        if j==1

            ylabel('MAP (mmHg)');

        else

            ylabel('CO (ml/min/kg)');
            xlabel('Time (min)');

        end

        legend('Original PI', ...
            sprintf('Selected alpha = %.1f', ...
            bestAlpha), ...
            'Setpoint','Location','best');

        grid on;
        xlim([0 stopTime]);

    end

    sgtitle('Original vs Selected Controller');

    savefig(fullfile(figureDir, ...
        'Detuning_Selected.fig'));

    exportgraphics(gcf,fullfile(figureDir, ...
        'Detuning_Selected.png'), ...
        'Resolution',300);

end

disp(' ');
disp('Detuning performance analysis completed.');
disp('Raw simulation data unchanged.');
