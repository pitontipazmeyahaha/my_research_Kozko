function [eps1, eps2, eps] = adachi1989_epsilon(lambda_nm, params)
% ADACHI1989_EPSILON Комплексная диэлектрическая функция GaAs по Adachi (1989).
%
% SYNTAX:  [eps1, eps2, eps] = adachi1989_epsilon(lambda_nm, params)
%
% Вход:
%   lambda_nm — массив длин волн в нм (поддерживаются векторные входные данные);
%   params    — структура параметров (adachi1989_parameters()).
%
% Выход:
%   eps1 — действительная часть eps1(omega) (безразмерно);
%   eps2 — мнимая часть eps2(omega) (безразмерно);
%   eps  — сложная eps(omega) = eps1 + 1i*eps2.
%
% Единицы: lambda_nm [нм]; eps1, eps2, eps — безразмерные.
%
% Схема расчёта:
%   eps(omega) = eps1_inf + sum вкладов всех переходов
%   eps2 = сумма eps2(E0) + eps2(E0+Delta0) + eps2(E1) [E1+Delta1 опущен, B2=0]
%         + eps2(E2/E0') + eps2(непрямые переходы)
%   eps1 = сумма соответствующих аналитических действительных частей + eps1_inf
%
% Соответствие уравнениям Adachi (1989):
%   (1)-(4)   — связь eps <-> n, k (см. adachi1989_nk.m)
%   (6)       — eps2 через матричный элемент исовместную плотность состояний
%   (7)-(11)  — прямые переходы E0, E0+Delta0
%   (12a)-(15)— прямые переходы E1, E1+Delta1 (E1+Delta1 опущен: B2 = 0)
%   (14)      — двумерный вариант M0 (не используется для параметризации GaAs)
%   (16)-(18) — высокоэнергетический вклад E2/E0' (затухающий осциллятор)
%   (19)-(21) — вклад непрямых переходов (только eps2; eps1 не задан в публикации)
%
% Конвенция знака: eps = eps1 + i*eps2, eps2 >= 0 для пассивной среды
% (поглощение). Отрицательные eps2 НЕ обнуляются искусственно.
%
% ВНИМАНИЕ (документированное ограничение):
%   Оригинальная статья (PDF) и MATLAB недоступны, поэтому аналитические
%   формы вкладов и точное привязывание коэффициентов требуют сверки
%   с публикацией Adachi (1989). См. README.md.

    if nargin < 2
        error('adachi1989_epsilon: необходимо передать lambda_nm и структуру params.');
    end

    lambda_nm = lambda_nm(:);  % вектор-колонка для поддержки векторных входов

    % Проверка входных данных
    if any(lambda_nm <= 0)
        error('adachi1989_epsilon: длины волн должны быть положительными (нм).');
    end
    if any(~isfinite(lambda_nm))
        error('adachi1989_epsilon: lambda_nm содержит неконечные значения.');
    end

    % Преобразование длины волны в энергию фотона: E[эВ] = 1239.84 / lambda[нм]
    E = 1239.84 ./ lambda_nm;  % эВ

    eps1 = zeros(size(E));
    eps2 = zeros(size(E));

    %% ------------------------------------------------------------------
    %% Прямые переходы E0 и E0+Delta0 (уравнения 7-11 Adachi 1989)
    %% Аналитический вклад: Delta eps = Amp * sqrt(Ec - E + i*Gamma)
    %% eps1 += Re(Delta eps), eps2 += Im(Delta eps) (eps2 >= 0 при Gamma>0)
    [e1, e2] = local_direct_transition(E, params.E0,  params.A,  params.Gamma);
    eps1 = eps1 + e1; eps2 = eps2 + e2;

    [e1, e2] = local_direct_transition(E, params.E0d0, params.B11, params.Gamma);
    eps1 = eps1 + e1; eps2 = eps2 + e2;

    %% ------------------------------------------------------------------
    %% Прямой переход E1 (уравнения 12a-15 Adachi 1989)
    [e1, e2] = local_direct_transition(E, params.E1, params.B1, params.Gamma);
    eps1 = eps1 + e1; eps2 = eps2 + e2;

    %% ------------------------------------------------------------------
    %% Переход E1+Delta1: ОПУЩЕН для GaAs (опубликовано B2 = 0)
    %% Формула реализована, но вклад не учитывается при B2 == 0.
    if params.B2 ~= 0
        [e1, e2] = local_direct_transition(E, params.E1d1, params.B2, params.Gamma);
        eps1 = eps1 + e1; eps2 = eps2 + e2;
    end

    %% ------------------------------------------------------------------
    %% Высокоэнергетический вклад E2 / E0' (уравнения 16-18 Adachi 1989)
    %% Затухающий гармонический осциллятор:
    %%   Delta eps = C * E2^2 / (E2^2 - E^2 - i*gamma*E)
    [e1, e2] = local_damped_oscillator(E, params.E2, params.C, params.gamma);
    eps1 = eps1 + e1; eps2 = eps2 + e2;

    %% ------------------------------------------------------------------
    %% Вклад непрямых переходов (уравнения 19-21 Adachi 1989)
    %% В публикации задан только вклад в eps2; аналитического выражения
    %% для eps1 не приводится. eps1_indirect = 0 (ограничение документировано).
    [e1, e2] = local_indirect_transition(E, params);
    eps1 = eps1 + e1;   % e1 = 0, пока не уточнено по публикации
    eps2 = eps2 + e2;

    %% ------------------------------------------------------------------
    %% Высокочастотный фон eps1_inf
    eps1 = eps1 + params.eps1_inf;

    %% ------------------------------------------------------------------
    %% Комплексная диэлектрическая функция (единая модель)
    eps = eps1 + 1i * eps2;

    %% ------------------------------------------------------------------
    %% Диагностика неконечных значений (без искусственного обнуления eps2)
    if any(~isfinite(eps1)) || any(~isfinite(eps2))
        warning('adachi1989_epsilon: non-finite values in eps1/eps2. Check transition thresholds and units.');
    end
end

%% ======================================================================
%% ЛОКАЛЬНЫЕ ФУНКЦИИ (вклад каждого перехода — отдельный логический блок)
%% ======================================================================

function [e1, e2] = local_direct_transition(E, Ec, Amp, Gamma)
% LOCAL_DIRECT_TRANSITION Вклад прямого критического перехода.
%   Delta eps = Amp * sqrt(Ec - E + i*Gamma)  (главная ветвь complex sqrt)
%   e1 = Re(Delta eps), e2 = Im(Delta eps).
% При Gamma > 0: e2 >= 0 (поглощение выше порога), мало ниже порога.
% Не допускает деления на ноль и NaN/Inf (Gamma > 0 уводит от ветвного разреза).
    z = (Ec - E) + 1i * Gamma;
    s = sqrt(z);               % principal branch, корректно для Im(z) = Gamma > 0
    e1 = Amp * real(s);
    e2 = Amp * imag(s);        % >= 0 при Gamma > 0
    e1(~isfinite(e1)) = 0;
    e2(~isfinite(e2)) = 0;
end

function [e1, e2] = local_damped_oscillator(E, E0osc, C, gamma)
% LOCAL_DAMPED_OSCILLATOR Затухающий гармонический осциллятор E2/E0'.
%   Delta eps = C * E0osc^2 / (E2^2 - E^2 - i*gamma*E)
%   e2 = Im >= 0 при gamma > 0, E > 0 (пассивная среда).
    denom = (E0osc^2 - E.^2) - 1i * gamma .* E;
    deps = C * (E0osc^2) ./ denom;
    e1 = real(deps);
    e2 = imag(deps);           % >= 0 при gamma > 0
    e1(~isfinite(e1)) = 0;
    e2(~isfinite(e2)) = 0;
end

function [e1, e2] = local_indirect_transition(E, params)
% LOCAL_INDIRECT_TRANSITION Вклад непрямых переходов (уравнения 19-21).
%   В публикации задан только eps2; аналитического выражения eps1 нет.
%   hw_q (энергия фонона), Ech (отсечка) и знак +/- не установлены —
%   вклад не считается (e2 = 0), ограничение документировано.
    e1 = zeros(size(E));
    e2 = zeros(size(E));

    need = ~isnan(params.EIDg) && ~isnan(params.D) ...
           && ~isnan(params.hw_q) && ~isnan(params.Ech);
    if ~need
        warning('adachi1989_epsilon: indirect transition not included: hw_q, Ech or EIDg/D not set (verify with publication).');
        return;
    end

    % Точная аналитическая форма требует сверки с оригинальной публикацией —
    % здесь не выдумывается отсутствующее выражение. e2 оставляется 0.
end
