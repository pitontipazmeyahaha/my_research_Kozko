%% PLOT_ADACHI1989_RESULTS Сравнение расчёта Adachi (1989) с экспериментом.
%
% Скрипт строит сравнительные графики модели Adachi (1989) для GaAs и
% сохраняет их в папку results/adachi1989/.
%
% ЗАПУСК: в MATLAB выполните `plot_adachi1989_results` из папки
% matlab/adachi1989/ (или укажите полный путь к корню репозитория).
%
% Графики:
%   n(lambda)          — сравнение с GaAs_nk.txt (n, k) и GaAs3.txt (только n)
%   k(lambda)          — сравнение с GaAs_nk.txt (только k)
%   eps1(E), eps2(E)   — расчёт по Adachi (1989)
% На графиках обозначены: расчёт по Adachi, экспериментальные точки,
% область экстраполяции 200-206.6 нм, участки недостаточной обеспеченности
% данными (200-260 нм и 1879-2000 нм).
%
% Исходные файлы НЕ изменяются. Фитирование параметров НЕ выполняется.

clear; clc; close all;

%% --- Путь к корню репозитория и данным ---------------------------------
% Ищем корень репозитория (папка, содержащая GaAs_nk.txt / GaAs3.txt).
candidates = {
    '../../..',                      % из matlab/adachi1989/ в корень
    '../..',                         % запасной вариант
    pwd                              % если запускается из корня
};
root = '';
for i = 1:numel(candidates)
    r = fullfile(candidates{i});
    if exist(fullfile(r, 'GaAs_nk.txt'), 'file') ...
            && exist(fullfile(r, 'GaAs3.txt'), 'file')
        root = r; break;
    end
end
if isempty(root)
    error('plot_adachi1989_results: files GaAs_nk.txt and GaAs3.txt not found. Run from matlab/adachi1989/ or specify repository root.');
end

file_nk = fullfile(root, 'GaAs_nk.txt');
file_3  = fullfile(root, 'GaAs3.txt');

%% --- Параметры модели --------------------------------------------------
params = adachi1989_parameters();

%% --- Расчёт по модели Adachi (1989) -----------------------------------
lambda_nm = linspace(200, 2000, 2000)';  % нм, вектор-столбец
[eps1, eps2, eps] = adachi1989_epsilon(lambda_nm, params);
[n, k] = adachi1989_nk(eps1, eps2);
alpha = adachi1989_alpha(k, lambda_nm);
E_eV = 1239.84 ./ lambda_nm;             % эВ

%% --- Загрузка экспериментальных данных (не изменяются) -----------------
% GaAs_nk.txt: tab-разделитель, точка, столбцы: lambda, n, k
data_nk = readmatrix(file_nk, 'Delimiter', '\t');
lambda_nk = data_nk(:, 1);
n_nk = data_nk(:, 2);
k_nk = data_nk(:, 3);

% GaAs3.txt: tab-разделитель, ЗАПЯТАЯ как десятичный, столбцы: lambda, n
% Читаем как текст, заменяем запятую на точку, затем парсим числа.
fid = fopen(file_3, 'r');
raw = fread(fid, '*char')';
fclose(fid);
raw = strrep(raw, ',', '.');
C = textscan(raw, '%f %f', 'Delimiter', '\t');
lambda_3 = C{1};
n_3 = C{2};

%% --- Области на графиках -----------------------------------------------
% Экстраполяция модели за пределами опубликованного диапазона 0-6.0 эВ:
% 6.0 эВ <-> lambda = 1239.84/6.0 = 206.64 нм.
lambda_extr_max = 1239.84 / 6.0;   % ~206.6 нм
% Участки недостаточной обеспеченности данными: 200-260 нм и 1879-2000 нм.

%% --- Папка для результатов ---------------------------------------------
out_dir = fullfile(root, 'results', 'adachi1989');
if ~exist(out_dir, 'dir')
    mkdir(out_dir);
end

%% --- График 1: n(lambda) -----------------------------------------------
figure('Position', [100, 100, 900, 400]);
hold on; grid on; box on;
plot(lambda_nk, n_nk, 'bo', 'MarkerSize', 4, 'DisplayName', 'Эксперимент: GaAs_nk.txt (n)');
plot(lambda_3, n_3, 'mx', 'MarkerSize', 4, 'DisplayName', 'Эксперимент: GaAs3.txt (n)');
plot(lambda_nm, n, 'r-', 'LineWidth', 1.5, 'DisplayName', 'Расчёт Adachi (1989)');
% Заштрихованная область экстраполяции
xp = [200 lambda_extr_max lambda_extr_max 200];
yp = [0 0 4 4];
fill(xp, yp, [0.9 0.9 0.9], 'FaceAlpha', 0.4, 'EdgeColor', 'none', ...
    'DisplayName', 'Экстраполяция 200-206.6 нм');
% Участки недостаточной обеспеченности данными
fill([200 260 260 200], [0 0 4 4], [1 0.8 0.8], 'FaceAlpha', 0.3, 'EdgeColor', 'none');
fill([1879 2000 2000 1879], [0 0 4 4], [1 0.8 0.8], 'FaceAlpha', 0.3, 'EdgeColor', 'none');
% Перестроим расчёт поверх заливки
plot(lambda_nm, n, 'r-', 'LineWidth', 1.5, 'DisplayName', 'Расчёт Adachi (1989)');
xlabel('\lambda, нм');
ylabel('n');
title('ГаAs: показатель преломления n(\lambda)');
legend('Location', 'best');
xlim([200 2000]);
saveas(gcf, fullfile(out_dir, 'n_lambda.png'));
saveas(gcf, fullfile(out_dir, 'n_lambda.fig'));

%% --- График 2: k(lambda) -----------------------------------------------
figure('Position', [100, 100, 900, 400]);
hold on; grid on; box on;
ok_k = k_nk > 0;
plot(lambda_nk(ok_k), k_nk(ok_k), 'bo', 'MarkerSize', 4, ...
    'DisplayName', 'Эксперимент: GaAs_nk.txt (k)');
plot(lambda_nm, k, 'r-', 'LineWidth', 1.5, 'DisplayName', 'Расчёт Adachi (1989)');
fill([200 lambda_extr_max lambda_extr_max 200], [0 0 1 1], [0.9 0.9 0.9], ...
    'FaceAlpha', 0.4, 'EdgeColor', 'none', 'DisplayName', 'Экстраполяция 200-206.6 нм');
fill([200 260 260 200], [0 0 1 1], [1 0.8 0.8], 'FaceAlpha', 0.3, 'EdgeColor', 'none');
fill([1879 2000 2000 1879], [0 0 1 1], [1 0.8 0.8], 'FaceAlpha', 0.3, 'EdgeColor', 'none');
plot(lambda_nm, k, 'r-', 'LineWidth', 1.5, 'DisplayName', 'Расчёт Adachi (1989)');
xlabel('\lambda, нм');
ylabel('k');
title('ГаAs: коэффициент экстинкции k(\lambda)');
legend('Location', 'best');
xlim([200 2000]);
saveas(gcf, fullfile(out_dir, 'k_lambda.png'));
saveas(gcf, fullfile(out_dir, 'k_lambda.fig'));

%% --- График 3: eps1(E) -------------------------------------------------
figure('Position', [100, 100, 900, 400]);
hold on; grid on; box on;
plot(E_eV, eps1, 'r-', 'LineWidth', 1.5, 'DisplayName', 'Расчёт Adachi (1989)');
xlabel('E, эВ');
ylabel('\epsilon_1');
title('ГаAs: действительная часть диэлектрической функции \epsilon_1(E)');
xlim([0.62 6.20]);
% Пороги критических точек
for thr = [params.E0 params.E0d0 params.E1 params.E1d1 params.E2 params.EIDg]
    xline(thr, '--', 'Color', [0.6 0.6 0.6], 'LineWidth', 0.8);
end
yl = get(gca, 'YLim');
text(params.E0, yl(2)*0.95, 'E0', 'FontSize', 8);
saveas(gcf, fullfile(out_dir, 'eps1_E.png'));
saveas(gcf, fullfile(out_dir, 'eps1_E.fig'));

%% --- График 4: eps2(E) -------------------------------------------------
figure('Position', [100, 100, 900, 400]);
hold on; grid on; box on;
plot(E_eV, eps2, 'r-', 'LineWidth', 1.5, 'DisplayName', 'Расчёт Adachi (1989)');
xlabel('E, эВ');
ylabel('\epsilon_2');
title('ГаAs: мнимая часть диэлектрической функции \epsilon_2(E)');
xlim([0.62 6.20]);
for thr = [params.E0 params.E0d0 params.E1 params.E1d1 params.E2 params.EIDg]
    xline(thr, '--', 'Color', [0.6 0.6 0.6], 'LineWidth', 0.8);
end
saveas(gcf, fullfile(out_dir, 'eps2_E.png'));
saveas(gcf, fullfile(out_dir, 'eps2_E.fig'));

%% --- График 5: alpha(lambda) -------------------------------------------
figure('Position', [100, 100, 900, 400]);
hold on; grid on; box on;
plot(lambda_nm, alpha, 'r-', 'LineWidth', 1.5, 'DisplayName', 'Расчёт Adachi (1989)');
xlabel('\lambda, нм');
ylabel('\alpha, см^{-1}');
title('ГаAs: коэффициент поглощения \alpha(\lambda)');
xlim([200 2000]);
saveas(gcf, fullfile(out_dir, 'alpha_lambda.png'));
saveas(gcf, fullfile(out_dir, 'alpha_lambda.fig'));

fprintf('Графики сохранены в: %s\n', out_dir);
fprintf('Файлы: n_lambda.png, k_lambda.png, eps1_E.png, eps2_E.png, alpha_lambda.png\n');
