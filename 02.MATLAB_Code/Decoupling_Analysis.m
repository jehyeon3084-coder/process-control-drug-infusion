
clear;
clc;

%% 1. Project directories

codeDir = fileparts(mfilename('fullpath'));
projectDir = fileparts(codeDir);

resultDir = fullfile(projectDir, ...
    '05.Analysis_Results','제어기 설계 및 안정성');

figureDir = fullfile(projectDir,'04.Figures');

%% 2. Identified steady-state gain matrix
% Original input order: SNP, DPM
% Output order: MAP, CO

K = [-5.9292 3.0799;
      11.959 4.9625];

% Cross pairing input order: DPM, SNP

Kp = K(:,[2 1]);

%% 3. Static decoupler

D = [1, -Kp(1,2)/Kp(1,1);
    -Kp(2,1)/Kp(2,2), 1];

Kdec = Kp*D;

disp('===== Original Gain Matrix =====');
disp(K);

disp('===== Cross-paired Gain Matrix =====');
disp(Kp);

disp('===== Static Decoupler =====');
disp(D);

disp('===== Decoupled Gain Matrix =====');
disp(Kdec);

%% 4. Verify steady-state decoupling

OffDiagonal = Kdec-diag(diag(Kdec));

ResidualCoupling = norm(OffDiagonal,'fro');

fprintf('Residual coupling: %.12e\n', ...
    ResidualCoupling);

assert(ResidualCoupling<1e-10, ...
    'Static decoupling verification failed.');

%% 5. Required drug inputs

Initial = [120;130];

TargetCases = [110 160;
               130 130;
               120 160;
               110 130;
               130 160];

n = size(TargetCases,1);

Virtual_MAP = nan(n,1);
Virtual_CO = nan(n,1);

Required_SNP = nan(n,1);
Required_DPM = nan(n,1);

Feasible = false(n,1);

for i = 1:n

    dy = TargetCases(i,:)'-Initial;

    % Virtual controller outputs

    v = diag(diag(Kdec))\dy;

    % Physical drug inputs: DPM, SNP

    u = D*v;

    Virtual_MAP(i) = v(1);
    Virtual_CO(i) = v(2);

    Required_DPM(i) = u(1);
    Required_SNP(i) = u(2);

    Feasible(i) = all(u>=-1e-10) ...
        && all(u<=10+1e-10);

    % Verify against original gain matrix

    uOriginal = [u(2);u(1)];

    assert(norm(K*uOriginal-dy)<1e-8);

end

MAP_Target = TargetCases(:,1);
CO_Target = TargetCases(:,2);

Feasibility = table( ...
    MAP_Target,CO_Target, ...
    Virtual_MAP,Virtual_CO, ...
    Required_SNP,Required_DPM,Feasible);

disp('===== Static Decoupling Feasibility =====');

disp(Feasibility);

%% 6. Dynamic interaction review

Tau = [0.78975 2.4277 0.68928 5.1635];

Theta = [1.0478 1.8 1.0855 2.17];

% Exact dynamic decoupler ratios
% D12(s) = -G11(s)/G12(s)
% D21(s) = -G22(s)/G21(s)
%
% Negative effective delay means time advance.

Delay_D12 = Theta(1)-Theta(2);

Delay_D21 = Theta(4)-Theta(3);

disp('===== Dynamic Decoupling Review =====');

fprintf('D12 effective delay: %.6f min\n', ...
    Delay_D12);

fprintf('D21 effective delay: %.6f min\n', ...
    Delay_D21);

fprintf('D12 causal delay: %d\n', ...
    Delay_D12>=0);

fprintf('D21 causal delay: %d\n', ...
    Delay_D21>=0);

%% 7. Save analysis results

save(fullfile(resultDir, ...
    'Decoupling_Analysis.mat'), ...
    'K','Kp','D','Kdec', ...
    'ResidualCoupling','Feasibility', ...
    'Tau','Theta','Delay_D12','Delay_D21');

writetable(Feasibility,fullfile(resultDir, ...
    'Decoupling_Feasibility.xlsx'));

%% 8. Gain matrix comparison

figure('Color','w', ...
    'Position',[100 100 1000 450]);

Matrices = {Kp,Kdec};

Titles = {'Before Static Decoupling', ...
          'After Static Decoupling'};

maxGain = max(abs([Kp(:);Kdec(:)]));

for j = 1:2

    subplot(1,2,j);

    A = Matrices{j};

    imagesc(A);

    clim([-maxGain maxGain]);

    colorbar;

    axis square;

    xticks([1 2]);
    yticks([1 2]);

    if j==1

        xticklabels({'DPM','SNP'});

    else

        xticklabels({'v_MAP','v_CO'});

    end

    yticklabels({'MAP','CO'});

    title(Titles{j});

    for r = 1:2

        for c = 1:2

            text(c,r,sprintf('%.4f',A(r,c)), ...
                'HorizontalAlignment','center', ...
                'FontSize',14, ...
                'FontWeight','bold', ...
                'BackgroundColor','w', ...
                'Color','k');

        end

    end

end

sgtitle('Steady-State Interaction Analysis');

savefig(fullfile(figureDir, ...
    'Decoupling_Analysis.fig'));

exportgraphics(gcf,fullfile(figureDir, ...
    'Decoupling_Analysis.png'), ...
    'Resolution',300);

disp(' ');
disp('Decoupling analysis completed.');
disp('Original models and raw data unchanged.');

clear;
clc;

%% 1. Project directories

codeDir = fileparts(mfilename('fullpath'));
projectDir = fileparts(codeDir);

resultDir = fullfile(projectDir, ...
    '05.Analysis_Results','제어기 설계 및 안정성');

figureDir = fullfile(projectDir,'04.Figures');

%% 2. Identified steady-state gain matrix
% Original input order: SNP, DPM
% Output order: MAP, CO

K = [-5.9292 3.0799;
      11.959 4.9625];

% Cross pairing input order: DPM, SNP

Kp = K(:,[2 1]);

%% 3. Static decoupler

D = [1, -Kp(1,2)/Kp(1,1);
    -Kp(2,1)/Kp(2,2), 1];

Kdec = Kp*D;

disp('===== Original Gain Matrix =====');
disp(K);

disp('===== Cross-paired Gain Matrix =====');
disp(Kp);

disp('===== Static Decoupler =====');
disp(D);

disp('===== Decoupled Gain Matrix =====');
disp(Kdec);

%% 4. Verify steady-state decoupling

OffDiagonal = Kdec-diag(diag(Kdec));

ResidualCoupling = norm(OffDiagonal,'fro');

fprintf('Residual coupling: %.12e\n', ...
    ResidualCoupling);

assert(ResidualCoupling<1e-10, ...
    'Static decoupling verification failed.');

%% 5. Required drug inputs

Initial = [120;130];

TargetCases = [110 160;
               130 130;
               120 160;
               110 130;
               130 160];

n = size(TargetCases,1);

Virtual_MAP = nan(n,1);
Virtual_CO = nan(n,1);

Required_SNP = nan(n,1);
Required_DPM = nan(n,1);

Feasible = false(n,1);

for i = 1:n

    dy = TargetCases(i,:)'-Initial;

    % Virtual controller outputs

    v = diag(diag(Kdec))\dy;

    % Physical drug inputs: DPM, SNP

    u = D*v;

    Virtual_MAP(i) = v(1);
    Virtual_CO(i) = v(2);

    Required_DPM(i) = u(1);
    Required_SNP(i) = u(2);

    Feasible(i) = all(u>=-1e-10) ...
        && all(u<=10+1e-10);

    % Verify against original gain matrix

    uOriginal = [u(2);u(1)];

    assert(norm(K*uOriginal-dy)<1e-8);

end

MAP_Target = TargetCases(:,1);
CO_Target = TargetCases(:,2);

Feasibility = table( ...
    MAP_Target,CO_Target, ...
    Virtual_MAP,Virtual_CO, ...
    Required_SNP,Required_DPM,Feasible);

disp('===== Static Decoupling Feasibility =====');

disp(Feasibility);

%% 6. Dynamic interaction review

Tau = [0.78975 2.4277 0.68928 5.1635];

Theta = [1.0478 1.8 1.0855 2.17];

% Exact dynamic decoupler ratios
% D12(s) = -G11(s)/G12(s)
% D21(s) = -G22(s)/G21(s)
%
% Negative effective delay means time advance.

Delay_D12 = Theta(1)-Theta(2);

Delay_D21 = Theta(4)-Theta(3);

disp('===== Dynamic Decoupling Review =====');

fprintf('D12 effective delay: %.6f min\n', ...
    Delay_D12);

fprintf('D21 effective delay: %.6f min\n', ...
    Delay_D21);

fprintf('D12 causal delay: %d\n', ...
    Delay_D12>=0);

fprintf('D21 causal delay: %d\n', ...
    Delay_D21>=0);

%% 7. Save analysis results

save(fullfile(resultDir, ...
    'Decoupling_Analysis.mat'), ...
    'K','Kp','D','Kdec', ...
    'ResidualCoupling','Feasibility', ...
    'Tau','Theta','Delay_D12','Delay_D21');

writetable(Feasibility,fullfile(resultDir, ...
    'Decoupling_Feasibility.xlsx'));

%% 8. Gain matrix comparison

figure('Color','w', ...
    'Position',[100 100 1000 450]);

Matrices = {Kp,Kdec};

Titles = {'Before Static Decoupling', ...
          'After Static Decoupling'};

maxGain = max(abs([Kp(:);Kdec(:)]));

for j = 1:2

    subplot(1,2,j);

    A = Matrices{j};

    imagesc(A);

    clim([-maxGain maxGain]);

    colorbar;

    axis square;

    xticks([1 2]);
    yticks([1 2]);

    if j==1

        xticklabels({'DPM','SNP'});

    else

        xticklabels({'v_MAP','v_CO'});

    end

    yticklabels({'MAP','CO'});

    title(Titles{j});

    for r = 1:2

        for c = 1:2

            text(c,r,sprintf('%.4f',A(r,c)), ...
                'HorizontalAlignment','center', ...
                'FontSize',14, ...
                'FontWeight','bold', ...
                'BackgroundColor','w', ...
                'Color','k');

        end

    end

end

sgtitle('Steady-State Interaction Analysis');

savefig(fullfile(figureDir, ...
    'Decoupling_Analysis.fig'));

exportgraphics(gcf,fullfile(figureDir, ...
    'Decoupling_Analysis.png'), ...
    'Resolution',300);

disp(' ');
disp('Decoupling analysis completed.');
disp('Original models and raw data unchanged.');
