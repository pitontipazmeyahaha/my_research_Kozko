function alpha = adachi1989_alpha(k, lambda_nm)
% ADACHI1989_ALPHA Коэффициент поглощения alpha [см^-1].
%
% SYNTAX:  alpha = adachi1989_alpha(k, lambda_nm)
%
% Вход:
%   k — коэффициент экстинкции (безразмерно);
%   lambda_nm — длина волна в нм.
%
% Выход:
%   alpha — коэффициент поглощения [см^-1].
%
% Формула:
%   alpha = 4 * pi * k * 1e7 / lambda_nm
% где 1e7 — перевод нм в см (1 нм = 1e-7 см), т.е.
%   alpha [см^-1] = 4*pi*k / lambda[см] = 4*pi*k / (lambda_nm * 1e-7).
%
% Единицы: k — безразмерно, lambda_nm [нм], alpha [см^-1].
%
% Векторная поддержка: lambda_nm и k могут быть массивами одинакового размера.

    k = k(:);
    lambda_nm = lambda_nm(:);

    if ~isequal(size(k), size(lambda_nm))
        error('adachi1989_alpha: k и lambda_nm должны иметь одинаковый размер.');
    end
    if any(lambda_nm <= 0)
        error('adachi1989_alpha: lambda_nm должно быть положительным (нм).');
    end

    alpha = 4 * pi * k .* 1e7 ./ lambda_nm;  % см^-1
    alpha(~isfinite(alpha)) = 0;
end
