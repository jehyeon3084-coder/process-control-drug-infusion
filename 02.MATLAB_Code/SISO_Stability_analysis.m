
clear;
clc;
close all;

%% 1. Project directories

codeDir = fileparts(mfilename('fullpath'));
projectDir = fileparts(codeDir);

resultDir = fullfile(projectDir, ...
    '05.Analysis_Results','제어기 설계 및 안정성');

figureDir = fullfile(projectDir,'04.Figures');

%% 2. FOPDT and PI parameters

Path = {'G11';'G12';'G21';'G22'};

K = [-5.9292; 3.0799; 11.959; 4.9625];

Tau = [0.78975; 2.4277; 0.68928; 5.1635];

Theta = [1.0478; 1.8; 1.0855; 2.17];

Kc = [-0.10991; 0.37359; 0.046089; 0.40376];

TauI = [1.4201; 2.9389; 1.3927; 4.2489];

%% 3. Initialize results

Orders = [1 2 3];

MaxReal = nan(4,3);
Stable = false(4,3);
Poles = cell(4,3);

%% 4. Calculate characteristic roots

for i = 1:4

    L = Theta(i);

    for j = 1:3

        n = Orders(j);

        % Pade approximation of time delay

        switch n

            case 1

                Nd = [-L 2];
                Dd = [L 2];

            case 2

                Nd = [L^2 -6*L 12];
                Dd = [L^2 6*L 12];

            case 3

                Nd = [-L^3 12*L^2 -60*L 120];
                Dd = [L^3 12*L^2 60*L 120];

        end

        % Process transfer function

        Ng = K(i)*Nd;

        Dg = conv([Tau(i) 1],Dd);

        % PI controller transfer function

        Nc = Kc(i)*[TauI(i) 1];

        Dc = [TauI(i) 0];

        % Open-loop numerator and denominator

        Nloop = conv(Ng,Nc);
        Dloop = conv(Dg,Dc);

        % Characteristic equation:
        % Dloop + Nloop = 0

        len = max(length(Nloop),length(Dloop));

        Nloop = [zeros(1,len-length(Nloop)),Nloop];

        Dloop = [zeros(1,len-length(Dloop)),Dloop];

        CharPoly = Dloop + Nloop;

        % Closed-loop poles

        p = roots(CharPoly);

        Poles{i,j} = p;

        MaxReal(i,j) = max(real(p));

        Stable(i,j) = all(real(p)<0);

    end

end

%% 5. Stability summary

SISO_Stability = table( ...
    Path, ...
    MaxReal(:,1), ...
    MaxReal(:,2), ...
    MaxReal(:,3), ...
    Stable(:,1), ...
    Stable(:,2), ...
    Stable(:,3), ...
    'VariableNames',{ ...
    'Path', ...
    'MaxReal_Pade1', ...
    'MaxReal_Pade2', ...
    'MaxReal_Pade3', ...
    'Stable_Pade1', ...
    'Stable_Pade2', ...
    'Stable_Pade3'});

disp('===== SISO Stability Analysis =====');

disp(SISO_Stability);

%% 6. Display third-order Pade poles

for i = 1:4

    fprintf('\n===== %s: Pade Order 3 =====\n', ...
        Path{i});

    disp(Poles{i,3});

end

%% 7. Pole distribution plots

figure('Color','w','Position',[100 100 1000 750]);

for i = 1:4

    subplot(2,2,i);

    p = Poles{i,3};

    plot(real(p),imag(p),'bx', ...
        'MarkerSize',10,'LineWidth',2);

    hold on;

    xline(0,'r--','LineWidth',1.5);

    yline(0,'k:');

    grid on;

    xlabel('Real Axis (1/min)');
    ylabel('Imaginary Axis (1/min)');

    title(sprintf('%s: Max Real = %.4f', ...
        Path{i},MaxReal(i,3)));

end

sgtitle('SISO Closed-loop Poles (3rd-order Pade)');

%% 8. Save results

save(fullfile(resultDir,'SISO_Stability.mat'), ...
    'SISO_Stability','Poles','MaxReal','Stable', ...
    'K','Tau','Theta','Kc','TauI','Orders','Path');

writetable(SISO_Stability, ...
    fullfile(resultDir,'SISO_Stability.xlsx'));

savefig(fullfile(figureDir,'SISO_Stability.fig'));

exportgraphics(gcf, ...
    fullfile(figureDir,'SISO_Stability.png'), ...
    'Resolution',300);

disp('SISO stability analysis completed.');
