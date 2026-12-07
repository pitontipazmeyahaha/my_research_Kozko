function [residuals, info] = adachi1989_fit_residuals(x, fit_config, experimental_data)
% ADACHI1989_FIT_RESIDUALS Вектор невязок для будущей нелинейной оптимизации.
%
% SYNTAX:
%   [residuals, info] = adachi1989_fit_residuals(x, fit_config, experimental_data)
%   residuals = adachi1989_fit_residuals([], fit_config, experimental_data)
%
% НЕ запускает оптимизатор. Разрешено вычислять целевую функцию и диагностический
% Якобиан при опубликованных значениях; сама нелинейная оптимизация здесь не вызывается.
%
% x:
%   [] — использовать опубликованные значения;
%   вектор длины numel(fit_config.tune_names) — значения подбираемых параметров.
%   Исходная структура fit_config.published_params не изменяется.
%
% experimental_data (struct или table):
%   lambda_nm, n, k; необязательно sigma_n, sigma_k, band, source, included.
%   n и k берутся из одной и той же исходной строки.
%   k=NaN допускается для набора только с n; такие строки исключаются из k-невязок.
%   Целевая функция должна использовать только физически подтверждённые
%   экспериментальные данные; это ответственность вызывающего кода.
%
% Измеренная комплексная ε из эксперимента (если включена в режим nk_eps):
%   ε1_exp = n_exp² - k_exp²
%   ε2_exp = 2*n_exp*k_exp
%
% Нормировка:
%   если sigma_n/sigma_k известны и use_experimental_uncertainty=true — делим на sigma;
%   иначе weights.n/weights.k и не выдаём веса за статистически обоснованные.
%   spectral weight из fit_config.spectral_bands применяется по полосам.
%   k=0 обрабатывается отдельно (k_zero flag, weights.k_zero), MAPE для k не используется.
%   Неконечные значения НЕ заменяются нулями.

    if nargin < 1 || isempty(x)
        x = [];
    end
    if nargin < 2 || isempty(fit_config)
        fit_config = adachi1989_fit_config();
    end
    if nargin < 3
        error('adachi1989_fit_residuals: требуются experimental_data.');
    end

    params = fit_config.published_params;
    tune_names = fit_config.tune_names;
    if ~isempty(x)
        if numel(x) ~= numel(tune_names)
            error('adachi1989_fit_residuals: numel(x) должен совпадать с numel(fit_config.tune_names).');
        end
        for i = 1:numel(tune_names)
            params.(tune_names{i}) = x(i);
        end
    end
    % E_ch — производный параметр E1, если E1 варьируется.
    if isfield(params, 'E1') && (~isfield(params,'Ech') || isempty(params.Ech) || (isfield(fit_config,'derived_names') && any(strcmp(fit_config.derived_names,'Ech'))))
        params.Ech = params.E1;
    end

    data = local_data_table(experimental_data);
    if ~isfield(data, 'included') || isempty(data.included)
        data.included = true(size(data.lambda_nm));
    end
    keep = data.included(:) & isfinite(data.lambda_nm(:)) & data.lambda_nm(:) > 0;
    lambda_nm = data.lambda_nm(keep);
    n_exp = data.n(keep);
    k_exp = data.k(keep);
    sigma_n = local_optional_vector(data, 'sigma_n', NaN(size(lambda_nm)), keep);
    sigma_k = local_optional_vector(data, 'sigma_k', NaN(size(lambda_nm)), keep);

    if isempty(lambda_nm)
        error('adachi1989_fit_residuals: нет валидных экспериментальных строк.');
    end

    n_available = isfinite(n_exp);
    k_available = isfinite(k_exp);
    k_zero = k_available & (k_exp == 0);

    [eps1_pred, eps2_pred, eps_pred, contributions] = adachi1989_epsilon(lambda_nm, params);
    [n_pred, k_pred] = adachi1989_nk(eps1_pred, eps2_pred);

    eps1_exp = nan(size(lambda_nm));
    eps2_exp = nan(size(lambda_nm));
    both = n_available & k_available;
    eps1_exp(both) = n_exp(both).^2 - k_exp(both).^2;
    eps2_exp(both) = 2 * n_exp(both) .* k_exp(both);

    n_res_raw = nan(size(lambda_nm));
    k_res_raw = nan(size(lambda_nm));
    n_res_raw(n_available) = n_pred(n_available) - n_exp(n_available);
    k_res_raw(k_available) = k_pred(k_available) - k_exp(k_available);

    eps1_res_raw = nan(size(lambda_nm));
    eps2_res_raw = nan(size(lambda_nm));
    eps1_res_raw(both) = eps1_pred(both) - eps1_exp(both);
    eps2_res_raw(both) = eps2_pred(both) - eps2_exp(both);

    spectral_weight = local_spectral_weight(lambda_nm, fit_config);
    k_zero_multiplier = ones(size(lambda_nm));
    weights_struct = local_field(fit_config, 'weights', struct());
    k_zero_weight = local_field(weights_struct, 'k_zero', 1);
    k_zero_multiplier(k_zero) = k_zero_weight;

    w_n = local_field(weights_struct, 'n', 1);
    w_k = local_field(weights_struct, 'k', 1);
    w_eps1 = local_field(weights_struct, 'eps1', 0);
    w_eps2 = local_field(weights_struct, 'eps2', 0);

    n_sigma = ones(size(lambda_nm));
    k_sigma = ones(size(lambda_nm));
    if local_field(fit_config, 'use_experimental_uncertainty', true)
        sigma_floor = local_field(fit_config, 'sigma_floor', 0);
        valid_sn = isfinite(sigma_n) & sigma_n > 0;
        valid_sk = isfinite(sigma_k) & sigma_k > 0;
        n_sigma(valid_sn) = sigma_n(valid_sn);
        k_sigma(valid_sk) = sigma_k(valid_sk);
        n_sigma = max(n_sigma, sigma_floor);
        k_sigma = max(k_sigma, sigma_floor);
    end

    n_res_weighted = sqrt(w_n) .* spectral_weight .* n_res_raw ./ n_sigma;
    k_res_weighted = sqrt(w_k) .* spectral_weight .* k_res_raw ./ k_sigma .* k_zero_multiplier;
    eps1_res_weighted = sqrt(w_eps1) .* spectral_weight .* eps1_res_raw;
    eps2_res_weighted = sqrt(w_eps2) .* spectral_weight .* eps2_res_raw;

    mode = lower(local_field(fit_config, 'mode', 'nk'));
    residuals = [];
    if any(strcmp(mode, {'n','nk','nk_eps','n_k_eps','n_only','nk_eps_separate'}))
        residuals = [residuals; n_res_weighted(n_available & isfinite(n_res_weighted))];
    end
    if any(strcmp(mode, {'k','nk','nk_eps','n_k_eps','k_only','nk_eps_separate'}))
        residuals = [residuals; k_res_weighted(k_available & isfinite(k_res_weighted))];
    end
    if any(strcmp(mode, {'nk_eps','n_k_eps','nk_eps_separate','eps'}))
        residuals = [residuals; eps1_res_weighted(both & isfinite(eps1_res_weighted)); ...
                                 eps2_res_weighted(both & isfinite(eps2_res_weighted))];
    end
    residuals = residuals(:);

    % Быстрый путь для оптимизатора: lsqnonlin запрашивает только невязку.
    % Диагностическая структура info строится лишь при nargout >= 2.
    if nargout < 2
        return;
    end

    info = struct();
    info.params_used = params;
    info.published_params_unchanged = true;
    info.optimizer_called = false;
    info.lambda_nm = lambda_nm;
    info.n_exp = n_exp;
    info.k_exp = k_exp;
    info.n_pred = n_pred;
    info.k_pred = k_pred;
    info.eps1_pred = eps1_pred;
    info.eps2_pred = eps2_pred;
    info.eps_pred = eps_pred;
    info.contributions = contributions;
    info.eps1_exp = eps1_exp;
    info.eps2_exp = eps2_exp;
    info.n_available = n_available;
    info.k_available = k_available;
    info.k_zero = k_zero;
    info.k_zero_count = sum(k_zero);
    info.k_zero_note = local_field(fit_config, 'k_zero_note', 'k=0 не считается автоматически точным физическим нулём; MAPE не используется.');
    info.n_res_raw = n_res_raw;
    info.k_res_raw = k_res_raw;
    info.eps1_res_raw = eps1_res_raw;
    info.eps2_res_raw = eps2_res_raw;
    info.n_res_weighted = n_res_weighted;
    info.k_res_weighted = k_res_weighted;
    info.spectral_weight = spectral_weight;
    info.sigma_n = sigma_n;
    info.sigma_k = sigma_k;
    info.residuals = residuals;
    info.num_residuals = numel(residuals);
    info.metrics.n = local_metrics(n_res_raw(n_available), n_exp(n_available));
    info.metrics.k = local_metrics(k_res_raw(k_available), k_exp(k_available));
    info.metrics.k_zero = local_metrics(k_res_raw(k_zero), k_exp(k_zero));
    info.metrics.eps1 = local_metrics(eps1_res_raw(both), eps1_exp(both));
    info.metrics.eps2 = local_metrics(eps2_res_raw(both), eps2_exp(both));
    info.metrics.combined_mae = mean(abs(residuals), 'omitnan');
    info.metrics.combined_rmse = sqrt(mean(residuals.^2, 'omitnan'));
    info.metrics.combined_max_abs = max(abs(residuals));
    info.metrics.combined_cost = sum(residuals.^2);
    info.metrics.weights_note = 'Если погрешности неизвестны, выбранные веса не являются статистически обоснованными.';
    info.metrics.no_mape_for_k_zero = true;

    if any(~isfinite(residuals))
        warning('adachi1989_fit_residuals:nonfinite', ...
            'adachi1989_fit_residuals: есть неконечные невязки; не заменяются нулями.');
    end
end

function data = local_data_table(experimental_data)
    data = struct();
    if istable(experimental_data)
        vars = experimental_data.Properties.VariableNames;
        for i = 1:numel(vars)
            data.(vars{i}) = experimental_data.(vars{i});
        end
    elseif isstruct(experimental_data)
        data = experimental_data;
    else
        error('adachi1989_fit_residuals: experimental_data должна быть struct или table.');
    end
    if ~isfield(data,'lambda_nm') && isfield(data,'lambda')
        data.lambda_nm = data.lambda;
    end
    if ~isfield(data,'n') && isfield(data,'n_exp')
        data.n = data.n_exp;
    end
    if ~isfield(data,'k') && isfield(data,'k_exp')
        data.k = data.k_exp;
    end
    if ~isfield(data,'lambda_nm') || ~isfield(data,'n') || ~isfield(data,'k')
        error('adachi1989_fit_residuals: требуются lambda_nm,n,k.');
    end
    data.lambda_nm = data.lambda_nm(:);
    data.n = data.n(:);
    data.k = data.k(:);
end

function v = local_optional_vector(data, name, default_value, keep)
    if isfield(data, name) && ~isempty(data.(name))
        v = data.(name)(:);
        n = sum(keep);
        if isscalar(v)
            v = repmat(v, n, 1);
        elseif numel(v) == n
            v = v(keep);
        else
            % Несовместимый размер: не подменяем данные молча, используем default.
            v = repmat(default_value(1), n, 1);
        end
    else
        v = default_value(:);
    end
end

function w = local_spectral_weight(lambda_nm, fit_config)
    w = ones(size(lambda_nm));
    weights_struct = local_field(fit_config, 'weights', struct());
    base = local_field(weights_struct, 'spectral', 1);
    w = w .* base;
    if isfield(fit_config, 'spectral_bands') && ~isempty(fit_config.spectral_bands)
        bands = fit_config.spectral_bands;
        assigned = false(size(lambda_nm));
        % Векторизованное повторение исходной семантики: для точки берётся
        % ПЕРВАЯ подходящая полоса (границы 400/800/... не пересекаются дважды).
        for b = 1:numel(bands)
            in_band = (lambda_nm >= bands(b).lambda_min_nm) & ...
                      (lambda_nm <= bands(b).lambda_max_nm) & ~assigned;
            if isfield(bands(b), 'weight') && ~isempty(bands(b).weight)
                w(in_band) = w(in_band) .* bands(b).weight;
            end
            assigned(in_band) = true;
        end
    end
end

function value = local_field(s, name, default_value)
    if isstruct(s) && isfield(s, name) && ~isempty(s.(name))
        value = s.(name);
    else
        value = default_value;
    end
end

function m = local_metrics(residual, reference)
    residual = residual(:);
    reference = reference(:);
    residual = residual(isfinite(residual));
    if isempty(residual)
        m = struct('N',0,'MAE',NaN,'RMSE',NaN,'MAX_abs',NaN,'relative_abs',NaN,'mean_relative',NaN);
        return;
    end
    m.N = numel(residual);
    m.MAE = mean(abs(residual));
    m.RMSE = sqrt(mean(residual.^2));
    m.MAX_abs = max(abs(residual));
    ref = reference(isfinite(reference));
    % относительные отклонения, когда имеют смысл; для k=0 отдельно и без MAPE
    if numel(ref) == numel(residual)
        nonzero = ref ~= 0;
        rel = nan(size(residual));
        rel(nonzero) = abs(residual(nonzero)) ./ abs(ref(nonzero));
        m.relative_abs = rel;
        m.mean_relative = mean(rel, 'omitnan');
    else
        m.relative_abs = NaN;
        m.mean_relative = NaN;
    end
end
