
clear;
clc;

%% 1. Project directories

codeDir = fileparts(mfilename('fullpath'));
projectDir = fileparts(codeDir);

figureDir = fullfile(projectDir,'04.Figures');

resultDir = fullfile(projectDir, ...
    '05.Analysis_Results','제어기 설계 및 안정성');

%% 2. Load selected detuning factor

S = load(fullfile(resultDir, ...
    'Detuning_Performance.mat'));

Alpha = S.Alpha(:);

bestAlpha = S.bestAlpha;

assert(isfinite(bestAlpha), ...
    'No selected controller.');

%% 3. Identified FOPDT parameters
% Order: G11, G12, G21, G22

K = [-5.9292 3.0799 11.959 4.9625];

Tau = [0.78975 2.4277 0.68928 5.1635];

Theta = [1.0478 1.8 1.0855 2.17];

%% 4. Original PI parameters

Kc_MAP = 0.37359;
Ki_MAP = 0.12712;

Kc_CO = 0.046089;
Ki_CO = 0.033094;

Orders = [1 2 3];

n = numel(Alpha);

MaxReal = nan(n,3);

Stable = false(n,3);

AllPoles = cell(n,3);

%% 5. Stability analysis

for i = 1:n

    alpha = Alpha(i);

    % PI controller numerators

    CM = alpha*[Kc_MAP Ki_MAP];
    CC = alpha*[Kc_CO Ki_CO];

    for q = 1:numel(Orders)

        order = Orders(q);

        N = cell(1,4);
        D = cell(1,4);

        %% FOPDT polynomial representation

        for j = 1:4

            [Nd,Dd] = localPade(Theta(j),order);

            N{j} = K(j)*Nd;

            D{j} = conv([Tau(j) 1],Dd);

        end

        %% Characteristic polynomial
        % 1 + G12*CM/s + G21*CC/s
        % + (G12*G21-G11*G22)*CM*CC/s^2

        Dall = conv(conv(D{1},D{2}), ...
                    conv(D{3},D{4}));

        term0 = conv([1 0 0],Dall);

        term1 = conv(conv([1 0],CM),N{2});

        term1 = conv(term1, ...
            conv(conv(D{1},D{3}),D{4}));

        term2 = conv(conv([1 0],CC),N{3});

        term2 = conv(term2, ...
            conv(conv(D{1},D{2}),D{4}));

        term3 = conv(conv(CM,CC), ...
            conv(N{2},N{3}));

        term3 = conv(term3,conv(D{1},D{4}));

        term4 = conv(conv(CM,CC), ...
            conv(N{1},N{4}));

        term4 = -conv(term4,conv(D{2},D{3}));

        P = polyAdd(term0,term1);
        P = polyAdd(P,term2);
        P = polyAdd(P,term3);
        P = polyAdd(P,term4);

        P = P/P(1);

        poles = roots(P);

        AllPoles{i,q} = poles;

        MaxReal(i,q) = max(real(poles));

        Stable(i,q) = all(real(poles)<0);

    end

end

%% 6. Summary table

Stability = table( ...
    Alpha, ...
    MaxReal(:,1), ...
    MaxReal(:,2), ...
    MaxReal(:,3), ...
    Stable(:,1), ...
    Stable(:,2), ...
    Stable(:,3), ...
    'VariableNames',{ ...
    'Alpha', ...
    'MaxReal_Pade1', ...
    'MaxReal_Pade2', ...
    'MaxReal_Pade3', ...
    'Stable_Pade1', ...
    'Stable_Pade2', ...
    'Stable_Pade3'});

disp('===== Detuning Stability =====');

disp(Stability);

%% 7. Original vs selected controller

baseIdx = find(abs(Alpha-1)<1e-10,1);

bestIdx = find(abs(Alpha-bestAlpha)<1e-10,1);

assert(~isempty(baseIdx));
assert(~isempty(bestIdx));

fprintf('\n===== Original PI =====\n');

fprintf('Alpha: %.2f\n',Alpha(baseIdx));

fprintf('Maximum real pole: %.6f\n', ...
    MaxReal(baseIdx,3));

disp('Dominant poles:');

p = AllPoles{baseIdx,3};

[~,idx] = sort(real(p),'descend');

disp(p(idx(1:min(4,numel(p)))));

fprintf('\n===== Selected PI =====\n');

fprintf('Alpha: %.2f\n',bestAlpha);

fprintf('Maximum real pole: %.6f\n', ...
    MaxReal(bestIdx,3));

disp('Dominant poles:');

p = AllPoles{bestIdx,3};

[~,idx] = sort(real(p),'descend');

disp(p(idx(1:min(4,numel(p)))));

%% 8. Save results

save(fullfile(resultDir, ...
    'Detuning_Stability.mat'), ...
    'Stability','Alpha','Orders', ...
    'MaxReal','Stable','AllPoles', ...
    'bestAlpha','bestIdx','baseIdx', ...
    'K','Tau','Theta');

writetable(Stability,fullfile(resultDir, ...
    'Detuning_Stability.xlsx'));

%% 9. Stability trends

figure('Color','w', ...
    'Position',[100 100 1000 750]);

subplot(2,1,1);

plot(Alpha,MaxReal(:,1),'o-', ...
    'LineWidth',1.4);

hold on;

plot(Alpha,MaxReal(:,2),'s-', ...
    'LineWidth',1.4);

plot(Alpha,MaxReal(:,3),'d-', ...
    'LineWidth',1.4);

yline(0,'k--','Stability boundary');

xlabel('Detuning factor');

ylabel('Maximum real pole (1/min)');

title('Closed-loop Stability vs Detuning');

legend('Pade 1','Pade 2','Pade 3', ...
    'Location','best');

grid on;

%% 10. Pole comparison

subplot(2,1,2);

p1 = AllPoles{baseIdx,3};

p2 = AllPoles{bestIdx,3};

plot(real(p1),imag(p1),'bx', ...
    'MarkerSize',9,'LineWidth',1.8);

hold on;

plot(real(p2),imag(p2),'ro', ...
    'MarkerSize',7,'LineWidth',1.5);

xline(0,'k--');
yline(0,'k:');

xlabel('Real axis (1/min)');
ylabel('Imaginary axis (1/min)');

title('Closed-loop Poles: Pade Order 3');

legend('Original PI', ...
    sprintf('Detuned PI (alpha=%.1f)',bestAlpha), ...
    'Location','best');

grid on;

savefig(fullfile(figureDir, ...
    'Detuning_Stability.fig'));

exportgraphics(gcf,fullfile(figureDir, ...
    'Detuning_Stability.png'), ...
    'Resolution',300);

disp(' ');
disp('Detuning stability analysis completed.');

%% Local functions

function [N,D] = localPade(theta,n)

    c = zeros(1,n+1);

    for k = 0:n

        c(k+1) = ...
            factorial(2*n-k)*factorial(n) ...
            /(factorial(2*n)*factorial(k) ...
            *factorial(n-k))*theta^k;

    end

    D = fliplr(c);

    N = fliplr(c.*(-1).^(0:n));

end

function C = polyAdd(A,B)

    m = max(numel(A),numel(B));

    A = [zeros(1,m-numel(A)) A];

    B = [zeros(1,m-numel(B)) B];

    C = A+B;

end
