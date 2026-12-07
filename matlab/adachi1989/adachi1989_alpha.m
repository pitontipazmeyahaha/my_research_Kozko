function alpha = adachi1989_alpha(k, lambda_nm)
% ADACHI1989_ALPHA Коэффициент поглощения α [см^-1].
%
% SYNTAX: alpha = adachi1989_alpha(k, lambda_nm)
%
% Вход:
%   k — коэффициент экстинкции, безразмерно;
%   lambda_nm — длина волны в нм.
%
% Выход:
%   alpha — коэффициент поглощения [см^-1].
%
% Формула Adachi (1989), уравнение (4); стандартная связь α=4πk/λ:
%   α[см^-1] = 4*pi*k / lambda[см] = 4*pi*k * 1e7 / lambda_nm
% поскольку 1 нм = 1e-7 см. Используется та же k, что и для n из ε.
% Векторные входы одинакового размера поддерживаются.
% Неконечные значения НЕ заменяются нулями; предупреждение выводится.

    k_in = k;
    lambda_in = lambda_nm;
    k = k(:);
    lambda_nm = lambda_nm(:);

    if ~isequal(size(k_in), size(lambda_in))
        error('adachi1989_alpha: k и lambda_nm должны иметь одинаковый размер.');
    end
    if any(~isfinite(lambda_nm)) || any(lambda_nm <= 0)
        error('adachi1989_alpha: lambda_nm должно быть положительным и конечным (нм).');
    end

    alpha = 4 * pi * k .* 1e7 ./ lambda_nm;  % см^-1

    if ~isvector(k_in) || ~isvector(lambda_in)
        alpha = reshape(alpha, size(k_in));
    end

    if any(~isfinite(alpha))
        warning('adachi1989_alpha:nonfinite', ...
            'adachi1989_alpha: неконечное α; не заменяется нулём.');
    end
end
