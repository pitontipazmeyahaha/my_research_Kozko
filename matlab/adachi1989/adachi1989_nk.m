function [n, k] = adachi1989_nk(eps1, eps2)
% ADACHI1989_NK Показатель преломления n и коэффициент экстинкции k.
%
% SYNTAX: [n, k] = adachi1989_nk(eps1, eps2)
%
% Вход:
%   eps1, eps2 — действительная и мнимая части ε (массивы одинакового размера).
%
% Выход:
%   n — показатель преломления, безразмерно;
%   k — коэффициент экстинкции, безразмерно.
%
% Формулы Adachi (1989), уравнения (1)-(4):
%   n* = n + i k = sqrt(ε1 + i ε2)
%   n = sqrt((sqrt(ε1² + ε2²) + ε1) / 2)
%   k = sqrt((sqrt(ε1² + ε2²) - ε1) / 2)
%
% n и k получаются ИЗ ОДНОЙ комплексной функции ε = ε1 + i ε2.
% Для пассивной среды ε2 ≥ 0: n ≥ 0, k ≥ 0, |ε| ≥ |ε1|.
% Отрицательные ε2 НЕ обнуляются; неконечные значения НЕ заменяются нулями.
% Числовые артефакты округления у порогов обнуляются только при отрицательном
% значении под корнем на уровне roundoff, без изменения исходных ε1/ε2.

    eps1_in = eps1;
    eps2_in = eps2;
    eps1 = eps1(:);
    eps2 = eps2(:);

    if ~isequal(size(eps1_in), size(eps2_in))
        error('adachi1989_nk: eps1 и eps2 должны иметь одинаковый размер.');
    end

    abs_eps = sqrt(eps1.^2 + eps2.^2);  % |ε|, всегда ≥ 0 для конечных ε

    n_arg = (abs_eps + eps1) / 2;
    k_arg = (abs_eps - eps1) / 2;

    % Отрицательное под корнем допускается только как ошибка округления ~1e-15.
    n_arg = local_clamp_roundoff(n_arg);
    k_arg = local_clamp_roundoff(k_arg);

    n = sqrt(n_arg);
    k = sqrt(k_arg);

    % Сохраняем форму ввода, если она не была вектор-колонкой.
    if ~isvector(eps1_in) || ~isvector(eps2_in)
        n = reshape(n, size(eps1_in));
        k = reshape(k, size(eps2_in));
    end

    if any(~isfinite(n)) || any(~isfinite(k))
        warning('adachi1989_nk:nonfinite', ...
            'adachi1989_nk: неконечные n/k; не заменяются нулями.');
    end
end

function x = local_clamp_roundoff(x)
% Обнуляет только слабое отрицательное значение округления; не скрывает ошибки.
    negative = (x < 0) & (x > -1e-12);
    x(negative) = 0;
end
