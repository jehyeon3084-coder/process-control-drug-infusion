
%% RGA Analysis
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


%% 1. Steady-state gain matrix

Kss = [
    -5.9292    3.0799
    11.9590    4.9625
    ];

disp('===== Steady-State Gain Matrix =====')
disp(Kss)

%% 2. Inverse matrix

Kss_inv = inv(Kss);

disp('===== Inverse Gain Matrix =====')
disp(Kss_inv)

%% 3. Relative Gain Array

RGA = Kss .* transpose(Kss_inv);

disp('===== Relative Gain Array =====')
disp(RGA)

%% 4. Verify RGA properties

disp('===== Row Sum =====')
disp(sum(RGA,2))

disp('===== Column Sum =====')
disp(sum(RGA,1))

%% 5. Niederlinski Index

NI_diagonal = det(Kss) / ...
    (Kss(1,1)*Kss(2,2));

K_cross = Kss(:,[2 1]);

NI_cross = det(K_cross) / ...
    (K_cross(1,1)*K_cross(2,2));

fprintf('Diagonal Pairing NI: %.4f\n', ...
    NI_diagonal);

fprintf('Cross Pairing NI: %.4f\n', ...
    NI_cross);

%% 6. RGA heatmap

figure('Name','RGA Analysis','Color','w');

h = heatmap({'SNP','DPM'}, ...
    {'MAP','CO'},RGA);

h.Title = 'Relative Gain Array';
h.XLabel = 'Manipulated Variables';
h.YLabel = 'Controlled Variables';
h.CellLabelFormat = '%.4f';
h.ColorLimits = [0 1];
h.Colormap = parula(256);

%% 7. Save results

save(fullfile(designDir,'RGA_analysis.mat'), ...
    'Kss','Kss_inv','RGA', ...
    'NI_diagonal','NI_cross');

savefig(gcf,fullfile(figureDir,'RGA_analysis.fig'));

exportgraphics(gcf,fullfile(figureDir,'RGA_analysis.png'), ...
    'Resolution',300);
