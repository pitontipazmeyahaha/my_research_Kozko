clc;
clear;
close all;

%% Загрузка данных GaAs3
filename = 'GaAs3.txt';
data = readmatrix(filename, 'DecimalSeparator', ',');

% Первый столбец — длина волны
% Второй столбец — n
% Третий столбец — k

if size(data, 2) < 2
    error('В файле GaAs3.txt должно быть минимум два столбца: lambda и n.');
end

% Удаляем строки с некорректными значениями lambda и n
valid_n = isfinite(data(:,1)) & isfinite(data(:,2));

lambda = data(valid_n, 1);
n_exp = data(valid_n, 2);

% Сортировка по длине волны
[lambda, idx] = sort(lambda);
n_exp = n_exp(idx);

%% Начальные параметры уравнения Селлмейера

% Уравнение:
% n = sqrt(a + b*lambda^2/(lambda^2 - c^2))

initial_guess = [4.17187; 6.5836; 429.321421];

% Ограничения параметров
% Предполагается, что c находится ниже минимальной длины волны

lambda_min = min(lambda);

lb = [0; 0; 0];
ub = [Inf; Inf; lambda_min - 1e-8];

% Проверяем, чтобы начальное значение c соответствовало ограничениям
if initial_guess(3) >= ub(3)
    initial_guess(3) = 0.9 * ub(3);
end

%% Настройки оптимизации

options = optimoptions('lsqnonlin', ...
    'Display', 'iter', ...
    'Algorithm', 'trust-region-reflective', ...
    'MaxIterations', 10000, ...
    'MaxFunctionEvaluations', 50000, ...
    'FunctionTolerance', 1e-12, ...
    'StepTolerance', 1e-12, ...
    'OptimalityTolerance', 1e-12);

%% Функция Селлмейера

sellmeier = @(p, lambda) sqrt( ...
    p(1) + (p(2) .* lambda.^2) ./ (lambda.^2 - p(3).^2));

% Функция невязки
equations = @(p) sellmeier(p, lambda) - n_exp;

%% Подбор параметров Селлмейера

solution = lsqnonlin( ...
    equations, ...
    initial_guess, ...
    lb, ...
    ub, ...
    options);

% Полученные параметры
a = solution(1);
b = solution(2);
c = solution(3);

%% Вывод результатов

disp(' ');
disp('Результаты фитирования для GaAs3:');

fprintf('a = %.10f\n', a);
fprintf('b = %.10f\n', b);
fprintf('c = %.10f\n', c);

%% Аппроксимация n

% Плотная сетка длин волн
lambda_fit = linspace(min(lambda), max(lambda), 1000)';

% Значения n по модели Селлмейера
n_fit = sellmeier(solution, lambda_fit);

% Значения модели в экспериментальных точках
n_fit_exp = sellmeier(solution, lambda);

% Расчет R^2
SSE = sum((n_exp - n_fit_exp).^2);
SST = sum((n_exp - mean(n_exp)).^2);

R2 = 1 - SSE / SST;

fprintf('R^2 = %.10f\n', R2);

%% Аппроксимация k

has_k = size(data, 2) >= 3;

if has_k

    % Выбираем корректные значения lambda и k
    valid_k = isfinite(data(:,1)) & isfinite(data(:,3));

    lambda_k = data(valid_k, 1);
    k_exp = data(valid_k, 3);

    % Сортировка
    [lambda_k, idx_k] = sort(lambda_k);
    k_exp = k_exp(idx_k);

    % Кубическая интерполяция PCHIP
    k_fit = interp1(lambda_k, k_exp, lambda_fit, 'pchip');

else
    warning(['В GaAs3.txt отсутствует третий столбец k. ', ...
             'Аппроксимация k не выполнена.']);
end

%% Построение графиков

figure('Position', [100, 100, 1100, 450]);

% График n(lambda)
subplot(1, 2, 1);

plot(lambda, n_exp, 'bo', ...
    'MarkerSize', 5, ...
    'DisplayName', 'Экспериментальные данные');

hold on;

plot(lambda_fit, n_fit, 'r-', ...
    'LineWidth', 1.8, ...
    'DisplayName', 'Модель Селлмейера');

xlabel('\lambda');
ylabel('n');

title(sprintf('GaAs3: аппроксимация n, R^2 = %.6f', R2));

legend('Location', 'best');
grid on;

% График k(lambda)
subplot(1, 2, 2);

if has_k

    plot(lambda_k, k_exp, 'bo', ...
        'MarkerSize', 5, ...
        'DisplayName', 'Экспериментальные данные');

    hold on;

    plot(lambda_fit, k_fit, 'r-', ...
        'LineWidth', 1.8, ...
        'DisplayName', 'PCHIP-аппроксимация');

    xlabel('\lambda');
    ylabel('k');

    title('GaAs3: аппроксимация k');

    legend('Location', 'best');
    grid on;

else
    title('Нет экспериментальных данных k');
end

sgtitle('GaAs3: аппроксимация оптических параметров');

%% Сохранение результатов

output_folder = 'GaAs3_output';

if ~exist(output_folder, 'dir')
    mkdir(output_folder);
end

% Сохранение параметров Селлмейера
fid = fopen(fullfile(output_folder, 'Sellmeier_parameters.txt'), 'w');

fprintf(fid, 'Sellmeier parameters for GaAs3\n');
fprintf(fid, 'a = %.12f\n', a);
fprintf(fid, 'b = %.12f\n', b);
fprintf(fid, 'c = %.12f\n', c);
fprintf(fid, 'R2 = %.12f\n', R2);

fclose(fid);

% Сохранение экспериментальных значений n
dlmwrite(fullfile(output_folder, 'GaAs3_experimental_n.txt'), ...
    [lambda, n_exp], ...
    'delimiter', '\t', ...
    'precision', '%.10f');

% Сохранение аппроксимации n
dlmwrite(fullfile(output_folder, 'GaAs3_fitted_n.txt'), ...
    [lambda_fit, n_fit], ...
    'delimiter', '\t', ...
    'precision', '%.10f');

% Сохранение экспериментальных и аппроксимированных значений k
if has_k

    dlmwrite(fullfile(output_folder, 'GaAs3_experimental_k.txt'), ...
        [lambda_k, k_exp], ...
        'delimiter', '\t', ...
        'precision', '%.10f');

    dlmwrite(fullfile(output_folder, 'GaAs3_fitted_k.txt'), ...
        [lambda_fit, k_fit], ...
        'delimiter', '\t', ...
        'precision', '%.10f');

end

disp(' ');
disp('Все результаты сохранены в папке GaAs3_output.');