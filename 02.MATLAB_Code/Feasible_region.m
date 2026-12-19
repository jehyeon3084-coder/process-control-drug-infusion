
%% Feasible Setpoint Region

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


%% 1. Steady-state gain matrix

Kmat = [-5.9292  3.0799;
    11.959  4.9625];

y0 = [120; 130];

%% 2. Input constraints

U = [0  10  10   0   0;
    0   0  10  10   0];

Y = y0 + Kmat*U;

%% 3. Select target setpoint

MAP_SP = 110;
CO_SP = 160;

Y_SP = [MAP_SP; CO_SP];

U_SP = Kmat\(Y_SP-y0);

%% 4. Display results

disp('===== Selected Setpoint =====')

fprintf('MAP Setpoint: %.2f\n',MAP_SP);
fprintf('CO Setpoint: %.2f\n',CO_SP);

fprintf('Required SNP: %.4f\n',U_SP(1));
fprintf('Required DPM: %.4f\n',U_SP(2));

if all(U_SP >= 0 & U_SP <= 10)
    disp('Setpoint is feasible');
else
    disp('Setpoint is NOT feasible');
end

%% 5. Feasible region plot

figure('Color','w');

fill(Y(1,:),Y(2,:),[0.3 0.7 0.5], ...
    'FaceAlpha',0.2, ...
    'EdgeColor',[0 0.5 0.2], ...
    'LineWidth',2);

hold on;

plot(120,130,'ko', ...
    'MarkerFaceColor','k', ...
    'MarkerSize',7);

plot(MAP_SP,CO_SP,'rp', ...
    'MarkerFaceColor','r', ...
    'MarkerSize',13);

for i = 1:4
    text(Y(1,i)+1,Y(2,i), ...
        sprintf('(%g,%g)',U(1,i),U(2,i)));
end

xlabel('MAP (mmHg)');
ylabel('CO (mL/min/kg)');

title('Feasible Setpoint Region');

legend('Feasible Region', ...
    'Baseline', ...
    'Selected Setpoint', ...
    'Location','best');

grid on;

xlim([50 165]);
ylim([120 315]);

%% 6. Save results

save(fullfile(designDir,'Feasible_region.mat'), ...
    'Kmat','y0','U','Y', ...
    'MAP_SP','CO_SP','U_SP');

savefig(gcf,fullfile(figureDir,'Feasible_region.fig'));

exportgraphics(gcf, ...
    fullfile(figureDir,'Feasible_region.png'), ...
    'Resolution',300);

disp('Feasible region analysis completed');
