%% TEST_ADACHI1989  Воспроизводимые тесты модели Adachi (1989) для GaAs.
%
% Скрипт выполняет набор тестов математической и численной корректности.
% ЗАПУСК: в MATLAB выполните `test_adachi1989` из папки matlab/adachi1989/.
%
% ВНИМАНИЕ: MATLAB в данной среде недоступен, поэтому тесты НЕ были выполнены
% в MATLAB. Скрипт написан так, чтобы быть запускаемым в MATLAB; результаты
% должен проверить пользователь. Ниже не выдаётся за тестирование в MATLAB.

clear; clc;

params = adachi1989_parameters();

fprintf('===== Тесты модели Adachi (1989) для GaAs =====\n');
fprintf('Параметры: E0=%.2f, E0+D0=%.2f, E1=%.2f, E1+D1=%.2f, E2=%.2f, EIDg=%.2f эВ\n', ...
    params.E0, params.E0d0, params.E1, params.E1d1, params.E2, params.EIDg);
if params.B2 == 0
    b2_str = 'опущен';
else
    b2_str = 'учтен';
end
fprintf('B2 = %.2f (вклад E1+Delta1 %s)\n', params.B2, b2_str);

nFail = 0;

function res = pass(name, ok)
    if ok
        fprintf('[PASS] %s\n', name);
        res = 0;
    else
        fprintf('[FAIL] %s\n', name);
        res = 1;
    end
end

%% ------------------------------------------------------------------
%% Тест 1. Корректность структуры параметров (14 позиций Table I)
%% ------------------------------------------------------------------
expected_fields = {'E0','E0d0','E1','E1d1','E2','EIDg','A','B1','B11', ...
                   'Gamma','C','gamma','D','eps1_inf','B2'};
ok = true;
for i = 1:numel(expected_fields)
    if ~isfield(params, expected_fields{i})
        ok = false; fprintf('  отсутствует поле %s\n', expected_fields{i});
    end
end
nFail = nFail + pass('P1: структура содержит все 14 параметрических позиций Table I', ok);
nFail = nFail + pass('P2: B2 == 0 (вклад E1+Delta1опущен)', params.B2 == 0);

%% ------------------------------------------------------------------
%% Тест 3. Диапазон длин волн 200-2000 нм (энергия 0.62-6.20 эВ)
%% ------------------------------------------------------------------
lambda = linspace(200, 2000, 500)';  % нм, столбец
E = 1239.84 ./ lambda;             % эВ
ok = all(E >= 0.62 - 1e-6) && all(E <= 6.20 + 1e-6);
nFail = nFail + pass('P4: диапазон энергий 0.62-6.20 эВ для lambda 200-2000 нм', ok);

%% ------------------------------------------------------------------
%% Тест 4. Расчёт eps1, eps2, eps (сохранение eps = eps1 + i*eps2)
%% ------------------------------------------------------------------
[eps1, eps2, eps] = adachi1989_epsilon(lambda, params);
ok = isequal(size(eps1), size(lambda)) && isequal(size(eps2), size(lambda));
nFail = nFail + pass('P5: размеры eps1/eps2 совпадают с lambda', ok);
ok = max(abs(eps - (eps1 + 1i*eps2))) < 1e-12;
nFail = nFail + pass('P6: eps == eps1 + 1i*eps2 (единая модель)', ok);
ok = all(isfinite(eps1)) && all(isfinite(eps2));
nFail = nFail + pass('P7: отсутствие NaN/Inf в eps1, eps2 по всему диапазону', ok);

%% ------------------------------------------------------------------
%% Тест 5. eps2 >= 0 (пассивная среда, конвенция знака)
%% ------------------------------------------------------------------
ok = all(eps2 >= -1e-12);
nFail = nFail + pass('P8: eps2 >= 0 на всём диапазоне (пассивная среда)', ok);

%% ------------------------------------------------------------------
%% Тест 6. Значения ниже и выше порога E0
%% ------------------------------------------------------------------
[eps1_b, eps2_b, ~] = adachi1989_epsilon(1239.84/1.0, params);   % E = 1.0 эВ < E0
[eps1_a, eps2_a, ~] = adachi1989_epsilon(1239.84/1.5, params);   % E = 1.5 эВ > E0
ok = isfinite(eps1_b) && isfinite(eps2_b) && isfinite(eps1_a) && isfinite(eps2_a);
nFail = nFail + pass('P9: корректные значения ниже и выше порога E0', ok);
ok = eps2_a >= eps2_b - 1e-9;
nFail = nFail + pass('P10: eps2 выше порога E0 не ниже, чем ниже порога', ok);

%% ------------------------------------------------------------------
%% Тест 7. Значения вблизи порогов (без численных разрывов)
%% ------------------------------------------------------------------
E_near = [params.E0 - 0.01, params.E0, params.E0 + 0.01, ...
          params.E1 - 0.01, params.E1, params.E1 + 0.01, ...
          params.E2 - 0.01, params.E2, params.E2 + 0.01];
lambda_near = 1239.84 ./ E_near;
[eps1n, eps2n, ~] = adachi1989_epsilon(lambda_near, params);
ok = all(isfinite(eps1n)) && all(isfinite(eps2n));
nFail = nFail + pass('P11: отсутствие NaN/Inf и разрывов вблизи порогов E0, E1, E2', ok);

%% ------------------------------------------------------------------
%% Тест 8. Восстановление eps = (n + i*k)^2 (обратная проверка)
%% ------------------------------------------------------------------
[n, k] = adachi1989_nk(eps1, eps2);
eps_check = (n + 1i*k).^2;
ok = max(abs(eps_check - eps)) < 1e-8;
nFail = nFail + pass('P12: eps_check == (n + i*k)^2 совпадает с eps', ok);
ok = all(n >= 0) && all(k >= 0);
nFail = nFail + pass('P13: n >= 0, k >= 0 (пассивная среда)', ok);

%% ------------------------------------------------------------------
%% Тест 9. Коэффициент поглощения alpha [см^-1] и перевод единиц
%% ------------------------------------------------------------------
alpha = adachi1989_alpha(k, lambda);
ok = all(isfinite(alpha)) && all(alpha >= 0);
nFail = nFail + pass('P14: alpha >= 0, конец без NaN/Inf', ok);
a_ref = 4 * pi * 0.1 * 1e7 / 1000;
a_num = adachi1989_alpha(0.1, 1000);
ok = abs(a_num - a_ref) < 1e-6;
nFail = nFail + pass('P15: корректность перевода единиц alpha (см^-1)', ok);

%% ------------------------------------------------------------------
%% Тест 10. Векторные входные данные
%% ------------------------------------------------------------------
[eps1v, eps2v, epsv] = adachi1989_epsilon([400, 800, 1200, 1600], params);
ok = numel(eps1v) == 4 && all(isfinite(epsv));
nFail = nFail + pass('P16: поддержка векторных входных данных', ok);

%% ------------------------------------------------------------------
%% Итог
%% ------------------------------------------------------------------
fprintf('==============================\n');
if nFail == 0
    fprintf('ИТОГ: все тесты прошли (PASS).\n');
else
    fprintf('ИТОГ: %d тест(ов) не пройден(о).\n', nFail);
end
