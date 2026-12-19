
%% Closed-loop Stability Analysis
% No Control System Toolbox Required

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


load(fullfile(designDir,'PI_tuning.mat'));

%% 1. Initialize

Orders = [1 2 3];

MaxReal = zeros(3,2);
Stable = false(3,2);

Poles_diag = cell(3,1);
Poles_cross = cell(3,1);

%% 2. Stability analysis

for n = Orders

    Num = cell(4,1);
    Den = cell(4,1);

    %% FOPDT models with Pade approximation

    for i = 1:4

        Kp = P(i,1);
        tau = P(i,2);
        theta = P(i,3);

        switch n

            case 1
                nd = [-theta/2 1];
                dd = [theta/2 1];

            case 2
                nd = [theta^2/12 -theta/2 1];
                dd = [theta^2/12 theta/2 1];

            case 3
                nd = [-theta^3/120 theta^2/10 ...
                      -theta/2 1];

                dd = [theta^3/120 theta^2/10 ...
                       theta/2 1];

        end

        Num{i} = Kp*nd;
        Den{i} = conv([tau 1],dd);

    end

    %% Common denominator of plant

    Dall = 1;

    for i = 1:4
        Dall = conv(Dall,Den{i});
    end

    %% Common-denominator numerators

    H = cell(4,1);

    for i = 1:4

        temp = Num{i};

        for j = 1:4
            if j ~= i
                temp = conv(temp,Den{j});
            end
        end

        H{i} = temp;

    end

    %% Determinant numerator of plant

    DetNum = polyadd( ...
        conv(Num{1},Num{4}),0);

    DetNum = conv(DetNum, ...
        conv(Den{2},Den{3}));

    DetCross = conv( ...
        conv(Num{2},Num{3}), ...
        conv(Den{1},Den{4}));

    DetNum = polyadd(DetNum,-DetCross);

    %% PI controller numerators

    C11 = [Kc(1) Ki(1)];
    C12 = [Kc(2) Ki(2)];
    C21 = [Kc(3) Ki(3)];
    C22 = [Kc(4) Ki(4)];

    %% Diagonal pairing

    Q1 = conv([1 0 0],Dall);

    Q2 = conv([1 0],conv(H{1},C11));

    Q3 = conv([1 0],conv(H{4},C22));

    Q4 = conv(DetNum,conv(C11,C22));

    Char_diag = polyadd(Q1,Q2);
    Char_diag = polyadd(Char_diag,Q3);
    Char_diag = polyadd(Char_diag,Q4);

    %% Cross pairing

    Q2 = conv([1 0],conv(H{2},C12));

    Q3 = conv([1 0],conv(H{3},C21));

    Q4 = -conv(DetNum,conv(C12,C21));

    Char_cross = polyadd(Q1,Q2);
    Char_cross = polyadd(Char_cross,Q3);
    Char_cross = polyadd(Char_cross,Q4);

    %% Calculate closed-loop poles

    pd = roots(Char_diag);
    pc = roots(Char_cross);

    Poles_diag{n} = pd;
    Poles_cross{n} = pc;

    MaxReal(n,1) = max(real(pd));
    MaxReal(n,2) = max(real(pc));

    Stable(n,1) = all(real(pd)<0);
    Stable(n,2) = all(real(pc)<0);

end

%% 3. Display results

Stability_Results = table( ...
    Orders', ...
    MaxReal(:,1),Stable(:,1), ...
    MaxReal(:,2),Stable(:,2), ...
    'VariableNames', ...
    {'Pade_Order', ...
     'Diagonal_MaxReal','Diagonal_Stable', ...
     'Cross_MaxReal','Cross_Stable'});

disp('===== Stability Results =====')
disp(Stability_Results)

disp('===== Diagonal Poles: Order 3 =====')
disp(Poles_diag{3})

disp('===== Cross Poles: Order 3 =====')
disp(Poles_cross{3})

%% 4. Pole maps

figure('Color','w');

subplot(1,2,1)
hold on

for n = Orders
    pd = Poles_diag{n};
    plot(real(pd),imag(pd),'x', ...
        'MarkerSize',9,'LineWidth',1.5);
end

xline(0,'k--','HandleVisibility','off');
yline(0,'k:','HandleVisibility','off');

grid on
xlabel('Real Axis');
ylabel('Imaginary Axis');
title('Diagonal Pairing');
legend('Order 1','Order 2','Order 3');

subplot(1,2,2)
hold on

for n = Orders
    pc = Poles_cross{n};
    plot(real(pc),imag(pc),'x', ...
        'MarkerSize',9,'LineWidth',1.5);
end

xline(0,'k--','HandleVisibility','off');
yline(0,'k:','HandleVisibility','off');

grid on
xlabel('Real Axis');
ylabel('Imaginary Axis');
title('Cross Pairing');
legend('Order 1','Order 2','Order 3');

sgtitle('Closed-loop Stability Analysis');

%% 5. Save results

save(fullfile(designDir,'Stability_analysis.mat'), ...
    'Stability_Results', ...
    'Poles_diag','Poles_cross', ...
    'MaxReal','Stable');

savefig(gcf,fullfile(figureDir,'Stability_analysis.fig'));

exportgraphics(gcf, ...
    fullfile(figureDir,'Stability_analysis.png'), ...
    'Resolution',300);

disp('Stability analysis completed');

%% Local function: polynomial addition

function c = polyadd(a,b)

    L = max(length(a),length(b));

    a = [zeros(1,L-length(a)) a];
    b = [zeros(1,L-length(b)) b];

    c = a+b;

end
