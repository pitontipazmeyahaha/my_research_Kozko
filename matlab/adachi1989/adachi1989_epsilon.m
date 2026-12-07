function [eps1, eps2, eps, contributions] = adachi1989_epsilon(lambda_nm, params, options)
% ADACHI1989_EPSILON Комплексная диэлектрическая функция GaAs по Adachi (1989).
%
% SYNTAX:
%   [eps1, eps2, eps] = adachi1989_epsilon(lambda_nm, params)
%   [eps1, eps2, eps, contributions] = adachi1989_epsilon(lambda_nm, params, options)
%
% Вход:
%   lambda_nm — массив длин волн в нм (векторный ввод);
%   params    — структура параметров (adachi1989_parameters());
%   options   — необязательная структура. options.disable — cell array имён
%               вкладов, которые нужно отключить без изменения params:
%               'E0','E0d0','E1','E1d1','E2','indirect','eps1_inf'.
%               Отсутствующие поля options не меняют модель.
%
% Выход:
%   eps1 — действительная часть ε1(ω), безразмерно;
%   eps2 — мнимая часть ε2(ω), безразмерно;
%   eps  — комплексная ε = ε1 + 1i*ε2;
%   contributions — структура с отдельными вкладами. Каждое поле
%       E0,E0d0,E1,E1d1,E2,indirect,eps1_inf содержит [ε1, ε2].
%       Неизвестный непрямой вклад не заменяется нулём: indirect=[NaN,NaN],
%       indirect_included=false, total_is_complete=false.
%
% Соответствие Adachi (1989), исходная статья DOI 10.1063/1.343580:
%   (1)-(4)    ε ↔ n,k, α (см. adachi1989_nk.m, adachi1989_alpha.m);
%   (6)        общая структура ε2 через JDOS; параметризация ниже;
%   (7)-(11)   прямые переходы E0 и E0+Δ0, 3D M0;
%   (12a)-(15) прямые переходы E1 и E1+Δ1, 3D M1;
%              для GaAs опубликовано B2=0, поэтому E1+Δ1 опущен;
%   (16)-(18)  E2/E0' как затухающий гармонический осциллятор (DHO);
%   (19)-(21)  непрямые переходы: только ε2; аналитического ε1 нет в статье.
%   ε1∞ добавляется один раз.
%
% Конвенция знака: ε = ε1 + i*ε2, ε2 ≥ 0 для пассивной среды.
% Отрицательные отдельные вклады НЕ обнуляются; неконечные значения НЕ
% заменяются нулями. Единицы λ[nм]; E,Γ,Δ0,Δ1,E2,EIDg,ħω_q,E_ch[эВ];
% A[эВ^1.5]; B11,B21[эВ^-0.5]; остальные коэффициенты безразмерны.

    if nargin < 2
        error('adachi1989_epsilon: необходимо передать lambda_nm и структуру params.');
    end
    if nargin < 3 || isempty(options)
        options = struct();
    end
    if ~isstruct(params)
        error('adachi1989_epsilon: params должна быть структурой.');
    end

    lambda_nm = lambda_nm(:);
    if any(~isfinite(lambda_nm))
        error('adachi1989_epsilon: lambda_nm содержит неконечные значения.');
    end
    if any(lambda_nm <= 0)
        error('adachi1989_epsilon: длины волн должны быть положительными (нм).');
    end

    hc_ev_nm = local_field(params, 'hc_ev_nm', 1239.84);
    E = hc_ev_nm ./ lambda_nm;  % эВ, фотонная энергия ħω

    zero = zeros(size(E));

    %% E0 + E0+Δ0, уравнения (7)-(11)
    E0 = params.E0;
    E0d0 = params.E0d0;
    contrib_E0 = [zero, zero];
    contrib_E0d0 = [zero, zero];
    if ~is_disabled(options, 'E0')
        [e1a, e2a] = local_E0_single(E, E0, params.A, 1.0, 1.0, E0);
        contrib_E0 = [e1a, e2a];
    end
    if ~is_disabled(options, 'E0d0')
        weight_eps1_d0 = 0.5 * (E0 / E0d0)^1.5;
        [e1b, e2b] = local_E0_single(E, E0d0, params.A, weight_eps1_d0, 0.5, E0);
        contrib_E0d0 = [e1b, e2b];
    end

    %% E1, уравнения (12a)-(15); E1+Δ1 опущен при B2=0
    contrib_E1 = [zero, zero];
    if ~is_disabled(options, 'E1')
        [e1, e2] = local_E1(E, params.E1, params.B1, params.B11, params.Gamma);
        contrib_E1 = [e1, e2];
    end

    contrib_E1d1 = [zero, zero];
    B2 = local_field(params, 'B2', 0);
    if ~is_disabled(options, 'E1d1') && B2 ~= 0
        B21 = local_field(params, 'B21', NaN);
        [e1, e2] = local_E1_plus_delta(E, params.E1d1, B2, B21, params.Gamma);
        contrib_E1d1 = [e1, e2];
    end

    %% E2/E0', уравнения (16)-(18)
    contrib_E2 = [zero, zero];
    if ~is_disabled(options, 'E2')
        [e1, e2] = local_E2(E, params.E2, params.C, params.gamma);
        contrib_E2 = [e1, e2];
    end

    %% Непрямые переходы, уравнения (19)-(21); только ε2
    contrib_indirect = [zero, zero];
    indirect_included = false;
    if ~is_disabled(options, 'indirect')
        [e1, e2, indirect_included] = local_indirect(E, params);
        contrib_indirect = [e1, e2];
    end

    %% Высокочастотный фон ε1∞, только в ε1, один раз
    contrib_eps1_inf = [zero, zero];
    if ~is_disabled(options, 'eps1_inf')
        contrib_eps1_inf = [zero + params.eps1_inf, zero];
    end

    contributions = struct( ...
        'E0', contrib_E0, ...
        'E0d0', contrib_E0d0, ...
        'E1', contrib_E1, ...
        'E1d1', contrib_E1d1, ...
        'E2', contrib_E2, ...
        'indirect', contrib_indirect, ...
        'eps1_inf', contrib_eps1_inf, ...
        'indirect_included', indirect_included, ...
        'total_is_complete', indirect_included);

    eps1 = contrib_E0(:,1) + contrib_E0d0(:,1) + contrib_E1(:,1) + ...
           contrib_E1d1(:,1) + contrib_E2(:,1) + contrib_eps1_inf(:,1);
    eps2 = contrib_E0(:,2) + contrib_E0d0(:,2) + contrib_E1(:,2) + ...
           contrib_E1d1(:,2) + contrib_E2(:,2) + contrib_eps1_inf(:,2);

    if indirect_included
        eps1 = eps1 + contrib_indirect(:,1);  % оригинал: ε1_indirect не задан; local_indirect возвращает 0
        eps2 = eps2 + contrib_indirect(:,2);
    end

    eps = eps1 + 1i * eps2;

    if any(~isfinite(eps1)) || any(~isfinite(eps2))
        warning('adachi1989_epsilon:nonfinite', ...
            'adachi1989_epsilon: неконечные ε1/ε2; не обнуляются. Проверьте пороги, единицы и неизвестные параметры.');
    end
end

%% ======================================================================
%% Локальные функции
%% ======================================================================

function tf = is_disabled(options, name)
    tf = false;
    if isfield(options, 'disable') && ~isempty(options.disable)
        if iscell(options.disable)
            tf = any(strcmp(options.disable, name));
        elseif isstring(options.disable)
            tf = any(options.disable == name);
        elseif ischar(options.disable)
            tf = strcmp(options.disable, name);
        end
    end
end

function value = local_field(s, name, default_value)
    if isfield(s, name) && ~isempty(s.(name))
        value = s.(name);
    else
        value = default_value;
    end
end

function [e1, e2] = local_E0_single(E, Ec, A, weight_eps1, weight_eps2, E0)
% Один 3D M0 переход E0 или E0+Δ0. Уравнения (7)-(11) Adachi (1989).
% ε2: ε2 += weight_eps2 * A/E² * sqrt(E-Ec) H(E-Ec).
% ε1: ε1 += weight_eps1 * A/E0^1.5 * f(E/Ec).
%   f(χ)=χ^-2 [2 - sqrt(1+χ) - sqrt((1-χ)H(1-χ))].
% Для E0 weight_eps2=1, weight_eps1=1.
% Для E0+Δ0 weight_eps2=1/2, weight_eps1=1/2*(E0/(E0+Δ0))^1.5.
    Ec = Ec(:);
    if numel(Ec) ~= 1
        error('adachi1989_epsilon:local_E0_single: Ec должен быть скаляром.');
    end
    Ec = Ec(1);

    chi = E ./ Ec;
    e1 = weight_eps1 * A * E0.^(-1.5) .* local_f_chi(chi);

    threshold = E - Ec;
    active = (threshold > 0);
    term = zeros(size(E));
    term(active) = sqrt(threshold(active));
    e2 = zeros(size(E));
    active2 = active & (E ~= 0);
    e2(active2) = weight_eps2 .* A ./ (E(active2).^2) .* term(active2);
end

function f = local_f_chi(chi)
% f(χ), уравнения (9a)-(9b). Предел χ→0 равен 1/2. Неконечные не обнуляются.
    f = zeros(size(chi));
    small = abs(chi) < 1e-12;
    f(small) = 0.5;
    c = chi(~small);
    H = double(c < 1);
    f(~small) = c.^(-2) .* (2 - sqrt(1 + c) - sqrt(max(1 - c, 0) .* H));
end

function [e1, e2] = local_E1(E, E1, B1, B11, Gamma)
% Переход E1, 3D M1. Уравнения (12a),(13a),(15) Adachi (1989).
% ε2 = π χ1^-2 [B1 - B11 sqrt(E1-ħω) H(1-χ1)], χ1=ħω/E1 (Eq. 12a).
% Вклад B11 активен НИЖЕ порога E1 (множитель H(1-χ1)); выше порога
% остаётся член π χ1^-2 B1. Отрицательные значения аналитической формы
% ниже порога физически невозможны (ε2 — плотность состояний) и
% обнуляются, как в эталонной реализации Adachi (refractiveindex.info).
% ε1 = Re{ -B1 χ1^-2 ln(1-χ1²) }, χ1=(E + iΓ)/E1 (Eq. 15, 2-D M0).
% Γ — энергия демпфирования E1 в эВ; в исходной статье она входит в Eq.(15).
    chi1 = E ./ E1;
    below = E < E1;                      % H(1 - chi1)
    term = zeros(size(E));
    term(below) = sqrt(max(E1 - E(below), 0));
    bracket = B1 - B11 .* term;          % Eq.(12a), внутренняя скобка
    e2 = zeros(size(E));
    safe = chi1 ~= 0;
    e2(safe) = pi .* chi1(safe).^(-2) .* bracket(safe);
    e2(bracket < 0) = 0;                 % физическое ε2≥0, не маскировка NaN

    chi1_damped = (E + 1i * Gamma) ./ E1;
    z = 1 - chi1_damped.^2;
    e1 = real(-B1 .* chi1_damped.^(-2) .* log(z));
end

function [e1, e2] = local_E1_plus_delta(E, E1d1, B2, B21, Gamma)
% Переход E1+Δ1, уравнения (12b),(13b),(15) Adachi (1989).
% Для опубликованной параметризации GaAs B2=0, поэтому обычно не вызывается.
    chi = E ./ E1d1;
    active = chi >= 1;
    term = zeros(size(E));
    term(active) = sqrt(max(E1d1 - E(active), 0));
    e2 = zeros(size(E));
    safe = active & (chi ~= 0);
    e2(safe) = pi .* chi(safe).^(-2) .* (B2 - B21 .* term(safe));

    chi_damped = (E + 1i * Gamma) ./ E1d1;
    z = 1 - chi_damped.^2;
    e1 = real(-B2 .* chi_damped.^(-2) .* log(z));
end

function [e1, e2] = local_E2(E, E2, C, gamma)
% Затухающий гармонический осциллятор E2/E0'. Уравнения (16)-(18).
% χ2=E/E2. γ — безразмерный коэффициент демпфирования (не энергия).
% ε2 = C χ2 γ / [(1-χ2²)² + (χ2 γ)²]
% ε1 = C (1-χ2²) / [(1-χ2²)² + (χ2 γ)²]
    chi2 = E ./ E2;
    denom = (1 - chi2.^2).^2 + (chi2 .* gamma).^2;
    e2 = C .* chi2 .* gamma ./ denom;
    e1 = C .* (1 - chi2.^2) ./ denom;
end

function [e1, e2, included] = local_indirect(E, params)
% Непрямые переходы, уравнения (19)-(21) Adachi (1989).
% ε2 = Σ_{±} (D/E²) (E - EIDg ± ħω_q)² H(1-χg) H(1-χch)
% χg = (EIDg ± ħω_q)/E; χch = E/E_ch.
% Исходная статья не даёт аналитического ε1 для непрямого вклада.
% E_ch=E1 в статье. Если ħω_q неизвестен, вклад не вычисляется и не заменяется нулём.
    e1 = NaN(size(E));
    e2 = NaN(size(E));
    included = false;

    EIDg = local_field(params, 'EIDg', NaN);
    D = local_field(params, 'D', NaN);
    hw_q = local_field(params, 'hw_q', NaN);
    Ech = local_field(params, 'Ech', local_field(params, 'E1', NaN));

    if ~isfinite(EIDg) || ~isfinite(D) || ~isfinite(hw_q) || ~isfinite(Ech)
        warning('adachi1989_epsilon:indirect_unknown', ...
            'Непрямой вклад не вычислен: требуются конечные EIDg,D,ħω_q,E_ch. Не заменяется нулём.');
        return;
    end

    e1 = zeros(size(E)); % аналитическая ε1 для непрямого вклада в статье не дана
    e2 = zeros(size(E));
    Ech_active = E <= Ech;
    E_nonzero = E ~= 0;

    % поглощение/испускание фонона: ±ħω_q. Оба слагаемых уравнения (19).
    phonon_shifts = [+hw_q, -hw_q];
    for k = 1:numel(phonon_shifts)
        shift = phonon_shifts(k);
        threshold = EIDg + shift;
        active = (E >= threshold) & Ech_active & E_nonzero;
        term = zeros(size(E));
        term(active) = (E(active) - threshold).^2;
        e2(active) = e2(active) + D ./ (E(active).^2) .* term(active);
    end
    included = true;
end
