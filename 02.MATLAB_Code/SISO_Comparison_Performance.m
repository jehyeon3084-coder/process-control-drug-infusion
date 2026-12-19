
clear;
clc;

%% 1. Directories

codeDir = fileparts(mfilename('fullpath'));
projectDir = fileparts(codeDir);

rawDir = fullfile(projectDir,'01.Raw_Data');

resultDir = fullfile(projectDir, ...
    '05.Analysis_Results','폐루프 성능 평가');

%% 2. Experiment conditions

Cases = {
    'SISO_MAP'
    'SISO_CO'
    'MV_SISO'
    };

stepTime = 5;

Initial = [120 130];
Target = [110 160];

Noise_STD = [0.35923 0.32609];

Tolerance2 = 0.02*abs(Target-Initial);

NoiseTolerance = max(Tolerance2,3*Noise_STD);

Active = logical([
    1 0
    0 1
    1 1
    ]);

%% 3. Preallocation

Case = cell(6,1);
Output = cell(6,1);

Controlled = false(6,1);

FinalMean = nan(6,1);
TargetValue = nan(6,1);
TargetDeviation = nan(6,1);
CrossEffect = nan(6,1);

SS_Error = nan(6,1);
IAE = nan(6,1);
ISE = nan(6,1);
ITAE = nan(6,1);

Overshoot = nan(6,1);
SettlingTime2 = nan(6,1);
SettlingTimeNoise = nan(6,1);

TargetReached = false(6,1);

DrugCase = cell(6,1);
DrugName = cell(6,1);

CommandFinal = nan(6,1);
CommandMin = nan(6,1);
CommandMax = nan(6,1);

PostSatFinal = nan(6,1);
PostSatMin = nan(6,1);
PostSatMax = nan(6,1);

LowerClippingPercent = nan(6,1);
UpperClippingPercent = nan(6,1);

%% 4. Output performance

for i = 1:3

    S = load(fullfile(rawDir, ...
        [Cases{i} '_Tracking.mat']));

    t = S.t(:);

    Y = [S.MAP(:),S.CO(:)];

    idx = t>=stepTime;
    tt = t(idx)-stepTime;

    finalIdx = t>=50;

    for j = 1:2

        r = (i-1)*2+j;

        Case{r} = Cases{i};

        if j==1
            Output{r} = 'MAP';
        else
            Output{r} = 'CO';
        end

        Controlled(r) = Active(i,j);

        y = Y(idx,j);

        FinalMean(r) = mean(Y(finalIdx,j));

        TargetValue(r) = Target(j);

        TargetDeviation(r) = ...
            Target(j)-FinalMean(r);

        CrossEffect(r) = ...
            FinalMean(r)-Initial(j);

        % Tracking metrics only for active loops

        if ~Controlled(r)
            continue;
        end

        e = Target(j)-y;

        SS_Error(r) = abs(TargetDeviation(r));

        IAE(r) = trapz(tt,abs(e));
        ISE(r) = trapz(tt,e.^2);
        ITAE(r) = trapz(tt,tt.*abs(e));

        direction = sign(Target(j)-Initial(j));

        Overshoot(r) = 100*max(0, ...
            max(direction*(y-Target(j)))) ...
            /abs(Target(j)-Initial(j));

        %% Conventional 2% settling time

        last = find(abs(e)>Tolerance2(j), ...
            1,'last');

        if isempty(last)

            SettlingTime2(r) = 0;

        elseif last<numel(tt)

            SettlingTime2(r) = tt(last+1);

        end

        %% Noise-adjusted settling time

        last = find(abs(e)>NoiseTolerance(j), ...
            1,'last');

        if isempty(last)

            SettlingTimeNoise(r) = 0;

        elseif last<numel(tt)

            SettlingTimeNoise(r) = tt(last+1);

        end

        % Require at least 5 minutes of observed
        % response within the noise-adjusted band

        TargetReached(r) = ...
            SS_Error(r)<=NoiseTolerance(j) ...
            && isfinite(SettlingTimeNoise(r)) ...
            && tt(end)-SettlingTimeNoise(r)>=5;

    end

    %% 5. Drug input analysis

    names = {'SNP','DPM'};

    for j = 1:2

        r = (i-1)*2+j;

        name = names{j};

        DrugCase{r} = Cases{i};
        DrugName{r} = name;

        cmd = S.Drug.([name '_Command']);
        pre = S.Drug.([name '_PreSat']);
        post = S.Drug.([name '_PostSat']);

        tc = cmd.Time(:);
        uc = cmd.Data(:);

        tp = pre.Time(:);
        up = pre.Data(:);

        ts = post.Time(:);
        us = post.Data(:);

        if numel(uc)==1 && tc(1)==0 && uc(1)==0 && ~Active(i,3-j)
    CommandFinal(r) = uc(1);
else
    CommandFinal(r) = mean(uc(tc>=50));
end

        CommandMin(r) = min(uc);
        CommandMax(r) = max(uc);

        if numel(us)==1 && ts(1)==0 && us(1)==0 && ~Active(i,3-j)
    PostSatFinal(r) = us(1);
else
    PostSatFinal(r) = mean(us(ts>=50));
end

        PostSatMin(r) = min(us);
        PostSatMax(r) = max(us);

        % Duration of clipping after step.
        % Left-endpoint approximation using
        % original variable-step timestamps.

        dt = diff(tp);

        duration = max(0, ...
            tp(2:end)-max(tp(1:end-1),stepTime));

        duration = min(duration,dt);

        uLeft = up(1:end-1);

        totalTime = sum(duration);

        if numel(up)==1 && tp(1)==0 && up(1)==0 && ~Active(i,3-j)
    LowerClippingPercent(r) = 0;
    UpperClippingPercent(r) = 0;
elseif totalTime>0

            LowerClippingPercent(r) = ...
                100*sum(duration(uLeft<0))/totalTime;

            UpperClippingPercent(r) = ...
                100*sum(duration(uLeft>10))/totalTime;

        end

    end

end

%% 6. Performance table

Performance = table( ...
    Case,Output,Controlled, ...
    TargetValue,FinalMean,TargetDeviation, ...
    CrossEffect,SS_Error, ...
    IAE,ISE,ITAE,Overshoot, ...
    SettlingTime2,SettlingTimeNoise, ...
    TargetReached);

disp('===== SISO vs MV-SISO Performance =====');

disp(Performance);

%% 7. Drug input table

DrugPerformance = table( ...
    DrugCase,DrugName, ...
    CommandFinal,CommandMin,CommandMax, ...
    PostSatFinal,PostSatMin,PostSatMax, ...
    LowerClippingPercent,UpperClippingPercent);

disp('===== Drug Input Performance =====');

disp(DrugPerformance);

%% 8. Simultaneous target tracking

BothTargetsReached = false(3,1);

for i = 1:3

    rows = (i-1)*2+(1:2);

    BothTargetsReached(i) = all( ...
        abs(TargetDeviation(rows)) ...
        <= NoiseTolerance(:));

end

Summary = table(Cases,BothTargetsReached);

disp('===== Simultaneous Target Tracking =====');

disp(Summary);

%% 9. Save results

save(fullfile(resultDir, ...
    'SISO_Comparison_Performance.mat'), ...
    'Performance','DrugPerformance','Summary', ...
    'Tolerance2','NoiseTolerance','Noise_STD');

outputFile = fullfile(resultDir, ...
    'SISO_Comparison_Performance.xlsx');

writetable(Performance,outputFile, ...
    'Sheet','Output Performance');

writetable(DrugPerformance,outputFile, ...
    'Sheet','Drug Performance');

writetable(Summary,outputFile, ...
    'Sheet','Summary');

disp('SISO comparison analysis completed.');
