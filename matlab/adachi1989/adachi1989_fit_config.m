function cfg = adachi1989_fit_config(params)
% ADACHI1989_FIT_CONFIG Отдельная конфигурация будущей нелинейной оптимизации.
%
% SYNTAX: cfg = adachi1989_fit_config() или cfg = adachi1989_fit_config(params)
%
% Исходные опубликованные параметры Adachi (1989) остаются неизменными в
% cfg.published_params. Подбор выполняется только на копии в fit_residuals.
% На этом этапе НЕ вызывается оптимизатор; нелинейный подбор параметров
% (фитирование) не выполняется.
%
% Классификация:
%   fixed   — фиксированный параметр, значение зафиксировано по опубликованным данным;
%   tune    — подбираемый параметр для последующей нелинейной оптимизации;
%   derived — производный параметр, задаваемый через физические характеристики переходов.
% Кандидаты A,B1,B11,Γ,C,γ,D,ε1∞ рассматриваются, но НЕ включаются автоматически:
% cfg.tune_names пуст; status='fixed'; candidate=true означает только кандидата.
%
% Границы не выдуманы. lower=0 ставится только для физически неотрицательных
% коэффициентов; upper=Inf означает отсутствие подтверждённой физической
% верхней границы. Энергии переходов E0,E0+Δ0,E1,E1+Δ1,E2,EIDg по умолчанию
% фиксированы до отдельного физического обоснования их варьирования.
% Неизвестные ħω_q,B21 не подставляются числами.

    if nargin < 1 || isempty(params)
        params = adachi1989_parameters();
    end

    cfg = struct();
    cfg.published_params = params;
    cfg.original_params = params;  % неизменяемая копия для проверки
    cfg.tune_names = {};           % текущий эксперимент не оптимизирует
    cfg.candidate_tune_names = {'A','B1','B11','Gamma','C','gamma','D','eps1_inf'};
    cfg.derived_names = {'Ech'};
    cfg.fixed_energy_names = {'E0','E0d0','E1','E1d1','E2','EIDg'};
    cfg.fixed_names = {};
    cfg.weights.n = 1;
    cfg.weights.k = 1;
    cfg.weights.eps1 = 0;
    cfg.weights.eps2 = 0;
    cfg.weights.k_zero = 1;       % не MAPE; k=0 анализируется отдельно
    cfg.weights.spectral = 1;     % множитель по полосам; не статистическая ошибка
    cfg.mode = 'nk';              % nk | n | k | nk_eps
    cfg.k_zero_policy = 'separate_weighted_absolute_residual_no_MAPE';
    cfg.use_experimental_uncertainty = true;
    cfg.sigma_floor = 0;          % не добавляет вымышленную погрешность
    cfg.k_zero_note = 'k=0 в файле не считается автоматически точным физическим нулём; см. Papatryfonos/RefractiveIndex.INFO и предел чувствительности.';

    cfg.spectral_bands = [ ...
        struct('name','260-400','lambda_min_nm',260,'lambda_max_nm',400,'weight',1), ...
        struct('name','400-500','lambda_min_nm',400,'lambda_max_nm',500,'weight',1), ...
        struct('name','500-800','lambda_min_nm',500,'lambda_max_nm',800,'weight',1), ...
        struct('name','800-950','lambda_min_nm',800,'lambda_max_nm',950,'weight',1), ...
        struct('name','950-1300','lambda_min_nm',950,'lambda_max_nm',1300,'weight',1), ...
        struct('name','1300-1879','lambda_min_nm',1300,'lambda_max_nm',1879,'weight',1)];
    cfg.spectral_band_note = 'Номинальные области из задания; фактическое число точек считается по данным. GaAs_nk охватывает 260.49-1878.68 нм; k=0 в стоке отдельно.';

    cfg.objective_variants = {'n_only','k_only','nk','nk_eps_separate','k_zero_separate','sigma_normalized','spectral_weighted'};
    cfg.objective_note = 'Если погрешности неизвестны, веса не являются статистически обоснованными. Отдельно оцениваются качество n, k и совокупная ошибка. MAPE для k при k=0 не используется.';

    cfg.optimization.solver = 'lsqnonlin';
    cfg.optimization.algorithm = 'trust-region-reflective';
    cfg.optimization.run_optimizer = false;
    cfg.optimization.initial_from_published = true;
    cfg.optimization.scale_problem = 'jacobian';
    cfg.optimization.typical_x = ones(numel(cfg.tune_names),1);
    cfg.optimization.x_scale = ones(numel(cfg.tune_names),1);
    cfg.optimization.finite_difference_type = 'central';
    cfg.optimization.finite_difference_step_size = 1e-6;
    cfg.optimization.max_iterations = 500;
    cfg.optimization.max_function_evaluations = 100000;
    cfg.optimization.function_tolerance = 1e-9;
    cfg.optimization.step_tolerance = 1e-9;
    cfg.optimization.optimality_tolerance = 1e-9;
    cfg.optimization.failed_evaluation_policy = 'return_nonfinite_and_report; do_not_zero';
    cfg.optimization.local_minimum_control = 'multi-start from published; ±5%,±10% perturbations for selected tune names; staged fitting; compare cost, n-quality, k-quality; no arbitrary bounds';
    cfg.optimization.jacobian = 'finite-difference diagnostic at published values; singular values; correlations; no optimization';

    cfg.parameters = local_entry(params,'E0','fixed',0,1.42,'эВ','(7)-(11)','E0','таблица I; энергия E0; по умолчанию фиксировано',false);
    cfg.parameters = append(cfg.parameters, local_entry(params,'E0d0','fixed',0,1.77,'эВ','(7)-(11)','E0+Δ0','таблица I; E0+Δ0=1.77 эВ; по умолчанию фиксировано',false));
    cfg.parameters = append(cfg.parameters, local_entry(params,'E1','fixed',0,2.90,'эВ','(12a)-(15)','E1','таблица I; по умолчанию фиксировано',false));
    cfg.parameters = append(cfg.parameters, local_entry(params,'E1d1','fixed',0,3.13,'эВ','(12b)-(15)','E1+Δ1','таблица I; для GaAs B2=0; по умолчанию фиксировано',false));
    cfg.parameters = append(cfg.parameters, local_entry(params,'E2','fixed',0,4.70,'эВ','(16)-(18)','E2/E0''','таблица I; по умолчанию фиксировано',false));
    cfg.parameters = append(cfg.parameters, local_entry(params,'EIDg','fixed',0,1.73,'эВ','(19)-(21)','E_IDg','таблица I; по умолчанию фиксировано',false));
    cfg.parameters = append(cfg.parameters, local_entry(params,'A','fixed',0,Inf,'эВ^1.5','(7)-(11)','E0,E0+Δ0','сила E0/E0+Δ0; неотрицательна; кандидат, не включён',true));
    cfg.parameters = append(cfg.parameters, local_entry(params,'B1','fixed',0,Inf,'безразмерно','(12a)-(15)','E1','сила E1; неотрицательна; кандидат, не включён',true));
    cfg.parameters = append(cfg.parameters, local_entry(params,'B11','fixed',0,Inf,'эВ^-0.5','(12a)-(15)','E1','сила E1; неотрицательна; кандидат, не включён',true));
    cfg.parameters = append(cfg.parameters, local_entry(params,'B2','fixed',0,0,'безразмерно','(12b)-(15)','E1+Δ1','для GaAs B2=0; вклад опущен',false));
    cfg.parameters = append(cfg.parameters, local_entry(params,'B21','unknown',NaN,NaN,'эВ^-0.5','(12b)-(15)','E1+Δ1','не требуется при B2=0; число не выдумывается',false));
    cfg.parameters = append(cfg.parameters, local_entry(params,'Gamma','fixed',0,Inf,'эВ','(12a)-(15)','E1,E1+Δ1','Γ — энергия демпфирования; кандидат, не включён',true));
    cfg.parameters = append(cfg.parameters, local_entry(params,'C','fixed',0,Inf,'безразмерно','(16)-(18)','E2/E0''','сила осциллятора; кандидат, не включён',true));
    cfg.parameters = append(cfg.parameters, local_entry(params,'gamma','fixed',0,Inf,'безразмерно','(16)-(18)','E2/E0''','γ — безразмерное демпфирование; кандидат, не включён',true));
    cfg.parameters = append(cfg.parameters, local_entry(params,'D','fixed',0,Inf,'безразмерно','(19)-(21)','E_IDg','сила непрямого перехода; кандидат, не включён',true));
    cfg.parameters = append(cfg.parameters, local_entry(params,'eps1_inf','fixed',0,Inf,'безразмерно','ε1∞','высокочастотный фон','добавляется один раз; кандидат, не включён',true));
    cfg.parameters = append(cfg.parameters, local_entry(params,'hw_q','unknown',NaN,NaN,'эВ','(19)-(21)','E_IDg','ħω_q энергия фонона; в статье не дано численно; не выдумывается',false));
    cfg.parameters = append(cfg.parameters, local_entry(params,'Ech','derived',params.E1,params.E1,'эВ','(19)-(21)','E_IDg','E_ch=E1 по статье; E_ch энергетическая отсечка; производный параметр',false));

    cfg.fixed_names = {cfg.parameters(strcmp({cfg.parameters.status},'fixed')).name};
end

function s = local_entry(params, name, status, lower, upper, units, equations, transition, rationale, candidate)
    if isfield(params, name) && ~isempty(params.(name))
        initial = params.(name);
    else
        initial = NaN;
    end
    s = struct( ...
        'name', name, ...
        'initial', initial, ...
        'lower', lower, ...
        'upper', upper, ...
        'status', status, ...
        'units', units, ...
        'equations', equations, ...
        'transition', transition, ...
        'rationale', rationale, ...
        'candidate', candidate, ...
        'source', 'Adachi (1989), DOI 10.1063/1.343580, таблица I / указанные уравнения; неизвестные не заполняются');
end

function out = append(list, entry)
    if isempty(list)
        out = entry;
    else
        out = [list, entry];
    end
end
