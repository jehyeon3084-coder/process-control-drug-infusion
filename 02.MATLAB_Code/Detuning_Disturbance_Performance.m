
clear;
clc;

%% 1. Project directories

codeDir = fileparts(mfilename('fullpath'));
projectDir = fileparts(codeDir);

rawDir = fullfile(projectDir, ...
    '01.Raw_Data','Detuning_Disturbance');

figureDir = fullfile(projectDir,'04.Figures');

resultDir = fullfile(projectDir, ...
    '05.Analysis_Results','제어기 설계 및 안정성');

%% 2. Load existing simulation data

load(fullfile(rawDir, ...
    'Detuning_Disturbance_All.mat'));

Noise_STD = [0.35923 0.32609];

Tolerance2 = [0.2 0.6];

NoiseTolerance = max( ...
    Tolerance2,3*Noise_STD);

windowTime = 1;
minimumHold = 5;

fields = {'MAP','CO'};

n = numel(Results);
nr = n*2*2;

%% 3. Initialize arrays

Controller = cell(nr,1);
DetuningFactor = nan(nr,1);
Output = cell(nr,1);
DataType = cell(nr,1);

FinalMean = nan(nr,1);
SS_Error = nan(nr,1);

MaxDeviation = nan(nr,1);
PeakTime = nan(nr,1);

IAE = nan(nr,1);
ISE = nan(nr,1);
ITAE = nan(nr,1);

Recovery2 = nan(nr,1);
RecoveryNoise = nan(nr,1);

Recovered = false(nr,1);

Filtered = cell(n,2);

r = 0;

%% 4. Calculate performance

for i = 1:n

    t = Results(i).t(:);

    assert(all(isfinite(t)));
    assert(all(diff(t)>0));

    idx = t>=distTime;
    tt = t(idx)-distTime;

    finalIdx = t>=110;

    for j = 1:2

        y = Results(i).(fields{j});
        y = y(:);

        assert(numel(t)==numel(y));
        assert(all(isfinite(y)));

        %% Trailing moving average

        yf = movmean(y,[windowTime 0], ...
            'SamplePoints',t);

        Filtered{i,j} = yf;

        Signals = {y,yf};

        Types = {'Raw','Filtered'};

        for k = 1:2

            r = r+1;

            yy = Signals{k};

            Controller{r} = Results(i).Case;
            DetuningFactor(r) = Alpha(i);

            Output{r} = fields{j};
            DataType{r} = Types{k};

            e = Target(j)-yy(idx);

            FinalMean(r) = mean(yy(finalIdx));

            SS_Error(r) = abs( ...
                Target(j)-FinalMean(r));

            [MaxDeviation(r),p] = max(abs(e));

            PeakTime(r) = tt(p);

            IAE(r) = trapz(tt,abs(e));

            ISE(r) = trapz(tt,e.^2);

            ITAE(r) = trapz(tt,tt.*abs(e));

            %% Conventional recovery time

            last = find(abs(e)>Tolerance2(j), ...
                1,'last');

            if isempty(last)

                Recovery2(r) = 0;

            elseif last<numel(tt)

                Recovery2(r) = tt(last+1);

            end

            %% Noise-adjusted recovery time

            last = find( ...
                abs(e)>NoiseTolerance(j), ...
                1,'last');

            if isempty(last)

                RecoveryNoise(r) = 0;

            elseif last<numel(tt)

                RecoveryNoise(r) = tt(last+1);

            end

            %% Minimum hold criterion

            Recovered(r) = ...
                isfinite(RecoveryNoise(r)) ...
                && tt(end)-RecoveryNoise(r) ...
                >=minimumHold;

        end

    end

end

%% 5. Performance table

Performance = table( ...
    Controller,DetuningFactor, ...
    Output,DataType, ...
    FinalMean,SS_Error, ...
    MaxDeviation,PeakTime, ...
    IAE,ISE,ITAE, ...
    Recovery2,RecoveryNoise,Recovered);

disp('===== Raw Disturbance Performance =====');

disp(Performance( ...
    strcmp(DataType,'Raw'),:));

disp('===== Filtered Disturbance Performance =====');

disp(Performance( ...
    strcmp(DataType,'Filtered'),:));

%% 6. Compare original and detuned PI

OutputName = cell(4,1);
SignalType = cell(4,1);

MaxDevChange = nan(4,1);
IAEChange = nan(4,1);
ISEChange = nan(4,1);
ITAEChange = nan(4,1);

RecoveryChange = nan(4,1);

r = 0;

for j = 1:2

    for k = 1:2

        r = r+1;

        OutputName{r} = fields{j};
        SignalType{r} = Types{k};

        idx1 = abs(DetuningFactor-1)<1e-10 ...
            & strcmp(Output,fields{j}) ...
            & strcmp(DataType,Types{k});

        idx2 = abs(DetuningFactor-bestAlpha)<1e-10 ...
            & strcmp(Output,fields{j}) ...
            & strcmp(DataType,Types{k});

        assert(nnz(idx1)==1);
        assert(nnz(idx2)==1);

        MaxDevChange(r) = 100*( ...
            MaxDeviation(idx2)/MaxDeviation(idx1)-1);

        IAEChange(r) = 100*( ...
            IAE(idx2)/IAE(idx1)-1);

        ISEChange(r) = 100*( ...
            ISE(idx2)/ISE(idx1)-1);

        ITAEChange(r) = 100*( ...
            ITAE(idx2)/ITAE(idx1)-1);

        RecoveryChange(r) = ...
            RecoveryNoise(idx2)-RecoveryNoise(idx1);

    end

end

Comparison = table( ...
    OutputName,SignalType, ...
    MaxDevChange,IAEChange,ISEChange, ...
    ITAEChange,RecoveryChange);

disp('===== Detuning Disturbance Comparison =====');

disp(Comparison);

disp('Positive percentage = increased error');
disp('Negative percentage = decreased error');

%% 7. Save analysis results

save(fullfile(resultDir, ...
    'Detuning_Disturbance_Performance.mat'), ...
    'Performance','Comparison','Filtered', ...
    'Noise_STD','Tolerance2','NoiseTolerance', ...
    'windowTime','minimumHold', ...
    'Alpha','bestAlpha','distTime');

outputFile = fullfile(resultDir, ...
    'Detuning_Disturbance_Performance.xlsx');

writetable(Performance,outputFile, ...
    'Sheet','Performance');

writetable(Comparison,outputFile, ...
    'Sheet','Comparison');

%% 8. Filtered response comparison

figure('Color','w', ...
    'Position',[100 100 1100 800]);

units = {'MAP (mmHg)','CO (ml/min/kg)'};

for j = 1:2

    subplot(2,1,j);

    plot(Results(1).t, ...
        Filtered{1,j}, ...
        'b','LineWidth',1.5);

    hold on;

    plot(Results(2).t, ...
        Filtered{2,j}, ...
        'r','LineWidth',1.5);

    yline(Target(j),'k--','Setpoint');

    yline(Target(j)+NoiseTolerance(j), ...
        'g:','HandleVisibility','off');

    yline(Target(j)-NoiseTolerance(j), ...
        'g:','HandleVisibility','off');

    xline(distTime,'k--','Disturbance', ...
        'HandleVisibility','off');

    ylabel(units{j});

    title([fields{j} ...
        ' Filtered Disturbance Response']);

    legend('Original PI', ...
        sprintf('Detuned PI (alpha=%.1f)', ...
        bestAlpha), ...
        'Setpoint','Location','best');

    grid on;
    xlim([50 120]);

end

xlabel('Time (min)');

sgtitle('Disturbance Rejection: 1-min Trailing Mean');

savefig(fullfile(figureDir, ...
    'Detuning_Disturbance_Filtered.fig'));

exportgraphics(gcf,fullfile(figureDir, ...
    'Detuning_Disturbance_Filtered.png'), ...
    'Resolution',300);

%% 9. Performance comparison plots

figure('Color','w', ...
    'Position',[100 100 1100 800]);

metrics = [MaxDevChange IAEChange ...
           ISEChange ITAEChange];

metricNames = {'Maximum Deviation', ...
    'IAE','ISE','ITAE'};

for j = 1:4

    subplot(2,2,j);

    bar(reshape(metrics(:,j),2,2)');

    hold on;

    yline(0,'k-');

    xticks([1 2]);
    xticklabels({'MAP','CO'});

    ylabel('Change (%)');

    title(metricNames{j});

    legend('Raw','Filtered', ...
        'Location','best');

    grid on;

end

sgtitle('Disturbance Performance Change after Detuning');

savefig(fullfile(figureDir, ...
    'Detuning_Disturbance_Metrics.fig'));

exportgraphics(gcf,fullfile(figureDir, ...
    'Detuning_Disturbance_Metrics.png'), ...
    'Resolution',300);

disp(' ');
disp('Detuning disturbance analysis completed.');
disp('Raw simulation data unchanged.');
