%% TEST_ADACHI1989 Воспроизводимые тесты модели Adachi (1989) для GaAs.
%
% Запуск из matlab/adachi1989/: test_adachi1989
% MATLAB R2024a через MATLAB MCP Server. Тесты проверяют МАТЕМАТИЧЕСКИЕ
% результаты, единицы, поведение около порогов, обратную связь ε↔n,k,
% отсутствие искусственного обнуления NaN/Inf, целевую функцию при
% опубликованных параметрах и отсутствие запуска оптимизатора.
% Оригинал: S. Adachi (1989), DOI 10.1063/1.343580, уравнения (1)-(21), таблица I.

params = adachi1989_parameters();
tol = 1e-8;
nFail = 0;

fprintf('===== Тесты модели Adachi (1989) для GaAs =====\n');

%% Параметры таблица I
ok = params.E0==1.42 && params.E0d0==1.77 && params.E1==2.90 && ...
     params.E1d1==3.13 && params.E2==4.70 && params.EIDg==1.73 && ...
     params.A==3.45 && params.B1==6.37 && params.B11==13.08 && ...
     params.B2==0 && params.Gamma==0.10 && params.C==2.39 && ...
     params.gamma==0.146 && params.D==24.2 && params.eps1_inf==1.6 && ...
     params.Ech==params.E1;
nFail = nFail + pass('P1: опубликованные параметры таблица I, B2=0, E_ch=E1', ok);
nFail = nFail + pass('P2: Γ энергия эВ для E1; γ безразмерно для E2', params.Gamma==0.10 && params.gamma==0.146);
nFail = nFail + pass('P3: A эВ^1.5; B11/B21 эВ^-0.5; неизвестное ħω_q не выдумано', isnan(params.hw_q) && isnan(params.B21));

%% Диапазон и конечность
lambda = linspace(200,2000,5001)';
Egrid = params.hc_ev_nm ./ lambda;
[eps1, eps2, eps, contrib] = adachi1989_epsilon(lambda, params);
ok_range = all(lambda >= 200 - 1e-9) && all(lambda <= 2000 + 1e-9);
ok_upper = max(Egrid) <= params.E_max_valid + 0.25; % 200 нм = 6.199 эВ, экстраполяция выше 6.0 эВ задокументирована
nFail = nFail + pass('P4: λ=200-2000 нм покрыт; E_max=6.199 эВ > 6.0 эВ (экстраполяция 200-206.6 нм задокументирована)', ok_range && ok_upper);
ok = all(isfinite(eps1)) && all(isfinite(eps2)) && all(isfinite(eps));
nFail = nFail + pass('P5: нет NaN/Inf в ε1,ε2,ε на λ=200-2000 нм', ok);
ok = max(abs(eps - (eps1 + 1i*eps2))) < 1e-12;
nFail = nFail + pass('P6: ε = ε1 + i ε2', ok);
ok = all(eps2 >= -1e-10);
nFail = nFail + pass('P7: пассивность ε2≥0 для полной ε (не искусственное обнуление)', ok);

%% E0, уравнения (7)-(11)
Etest = 1.5; lambda_test = params.hc_ev_nm / Etest;
[e1,e2,e,c] = adachi1989_epsilon(lambda_test, params);
chi = Etest / params.E0;
f_chi = chi.^-2 * (2 - sqrt(1+chi) - sqrt(max(1-chi,0)));
eps1_E0_expected = params.A * params.E0.^(-1.5) * f_chi;
eps2_E0_expected = params.A / Etest.^2 * sqrt(Etest - params.E0);
ok = abs(c.E0(1) - eps1_E0_expected) < tol && abs(c.E0(2) - eps2_E0_expected) < tol;
nFail = nFail + pass('E0: ε1/ε2 по Eq.(7)-(11), f(χ), A/E² sqrt(E-E0) H(E-E0)', ok);
ok = ~ismember('Gamma', fieldnames(c)); % Γ не применяется к E0 в исходной статье
% Проверяем численно: Γ не входит в E0.
params2 = params; params2.Gamma = 0.0;
[~,~,~,c2] = adachi1989_epsilon(lambda_test, params2);
ok = max(abs(c.E0 - c2.E0)) < tol;
nFail = nFail + pass('E0: Γ не используется для E0/E0+Δ0', ok);

%% E0+Δ0, относительный вес
Etest = 2.0; lambda_test = params.hc_ev_nm / Etest;
[~,~,~,c] = adachi1989_epsilon(lambda_test, params);
chi_so = Etest / params.E0d0;
f_so = chi_so.^-2 * (2 - sqrt(1+chi_so) - sqrt(max(1-chi_so,0)));
w1 = 0.5 * (params.E0 / params.E0d0)^1.5;
eps1_d0_expected = params.A * params.E0.^(-1.5) * w1 * f_so;
eps2_d0_expected = 0.5 * params.A / Etest.^2 * sqrt(Etest - params.E0d0);
ok = abs(c.E0d0(1) - eps1_d0_expected) < tol && abs(c.E0d0(2) - eps2_d0_expected) < tol;
nFail = nFail + pass('E0+Δ0: отдельный вклад; вес 1/2 и 1/2 (E0/E0+Δ0)^1.5; не B11', ok);

%% E1, уравнения (12a)-(15); GaAs B2=0
Etest = 3.0; lambda_test = params.hc_ev_nm / Etest;
[~,~,~,c] = adachi1989_epsilon(lambda_test, params);
chi1 = Etest / params.E1;
eps2_E1_expected = pi * chi1.^-2 * params.B1; % выше E1 sqrt(E1-E)H=0
chi1_damped = (Etest + 1i*params.Gamma) / params.E1;
eps1_E1_expected = real(-params.B1 * chi1_damped.^-2 * log(1 - chi1_damped.^2));
ok = abs(c.E1(2) - eps2_E1_expected) < tol && abs(c.E1(1) - eps1_E1_expected) < tol;
nFail = nFail + pass('E1: 3D M1 Eq.(12a),(13a),(15); B1/B11; Γ в Eq.(15)', ok);
ok = isequal(c.E1d1, zeros(1,2)) && params.B2==0;
nFail = nFail + pass('E1+Δ1: B2=0 для GaAs, вклад опущен; B21 не выдуман', ok);

%% E2/E0', уравнения (16)-(18)
Etest = 4.0; lambda_test = params.hc_ev_nm / Etest;
[~,~,~,c] = adachi1989_epsilon(lambda_test, params);
chi2 = Etest / params.E2;
den = (1-chi2.^2).^2 + (chi2*params.gamma).^2;
eps1_E2_expected = params.C * (1-chi2.^2) / den;
eps2_E2_expected = params.C * chi2 * params.gamma / den;
ok = abs(c.E2(1) - eps1_E2_expected) < tol && abs(c.E2(2) - eps2_E2_expected) < tol;
nFail = nFail + pass('E2/E0'': DHO Eq.(16)-(18); χ2; γ безразмерно; знаки ε=ε1+iε2', ok);

%% Непрямые переходы, уравнения (19)-(21)
ok = ~contrib.indirect_included && all(isnan(contrib.indirect(:)));
nFail = nFail + pass('indirect: не обнулён; ħω_q неизвестно, вклад не вычислен, открытое ограничение', ok);
params3 = params; params3.hw_q = 0.1; % только тест формулы, не опубликованное значение
Etest = 2.0; lambda_test = params3.hc_ev_nm / Etest;
[~,~,~,c3] = adachi1989_epsilon(lambda_test, params3);
Ech = params3.E1; EIDg = params3.EIDg; hw = params3.hw_q; D = params3.D;
active_plus = (Etest >= EIDg + hw) && (Etest <= Ech);
active_minus = (Etest >= EIDg - hw) && (Etest <= Ech);
term_plus = double(active_plus) * (Etest - EIDg - hw)^2;
term_minus = double(active_minus) * (Etest - EIDg + hw)^2;
eps2_ind_expected = D / Etest.^2 * (term_plus + term_minus);
ok = abs(c3.indirect(2) - eps2_ind_expected) < tol && c3.indirect(1)==0 && c3.indirect_included;
nFail = nFail + pass('indirect: Eq.(19)-(21), ±ħω_q, E_ch=E1, H, D; только ε2; ε1 не выдуман', ok);

%% ε1∞ добавляется один раз
ok = abs(mean(c3.eps1_inf(:,1)) - params.eps1_inf) < tol && mean(c3.eps1_inf(:,2))==0;
nFail = nFail + pass('ε1∞ добавляется один раз только в ε1', ok);
opts.disable = {'eps1_inf'};
[eps1_no_inf,~,~] = adachi1989_epsilon(lambda_test, params, opts);
[eps1_with_inf,~,~] = adachi1989_epsilon(lambda_test, params);
ok = abs((eps1_with_inf - eps1_no_inf) - params.eps1_inf) < tol;
nFail = nFail + pass('ε1∞ не дублируется; возможно отключение', ok);

%% Отключение отдельных вкладов без изменения params
params_before = params;
opts.disable = {'E0','E0d0','E1','E1d1','E2','indirect','eps1_inf'};
[eps1_off,eps2_off,eps_off,c_off] = adachi1989_epsilon(lambda_test, params, opts);
ok = all(eps1_off==0) && all(eps2_off==0) && isequaln(params, params_before);
nFail = nFail + pass('диагностика: отдельные вклады отключаются без изменения исходных параметров', ok);

%% Пороги без NaN/Inf и непрерывность
E_near = [params.E0-1e-6, params.E0, params.E0+1e-6, ...
          params.E0d0-1e-6, params.E0d0, params.E0d0+1e-6, ...
          params.E1-1e-6, params.E1, params.E1+1e-6, ...
          params.E1d1-1e-6, params.E1d1, params.E1d1+1e-6, ...
          params.E2-1e-6, params.E2, params.E2+1e-6];
lambda_near = params.hc_ev_nm ./ E_near;
[eps1n,eps2n,epsn] = adachi1989_epsilon(lambda_near, params);
ok = all(isfinite(eps1n)) && all(isfinite(eps2n)) && all(isfinite(epsn));
nFail = nFail + pass('пороги E0,E0+Δ0,E1,E1+Δ1,E2: нет NaN/Inf', ok);
% E0,E0d0,E2 должны быть непрерывны; E1 (3D M1, Eq.12a) имеет ступеньку ε2=π*B1 при χ1=1 - это свойство модели, не численная ошибка.
ok_cont = true;
for Ec_test = [params.E0, params.E0d0, params.E2]
    E_loc = [Ec_test-1e-6, Ec_test, Ec_test+1e-6];
    lam_loc = params.hc_ev_nm ./ E_loc;
    [e1c,e2c,~] = adachi1989_epsilon(lam_loc, params);
    ok_cont = ok_cont && max(abs(diff(e1c))) < 1e-2 && max(abs(diff(e2c))) < 1e-2;
end
% Для E1 проверяем конечность и ожидаемую модельную ступеньку ε2 (M1)
E_e1 = [params.E1-1e-6, params.E1, params.E1+1e-6];
[e1e, e2e, ~] = adachi1989_epsilon(params.hc_ev_nm ./ E_e1, params);
step_e2 = e2e(3) - e2e(1);
ok_e1 = all(isfinite(e1e)) && all(isfinite(e2e)) && step_e2 > 0;
ok = ok_cont && ok_e1;
nFail = nFail + pass('пороги: непрерывность E0/E0d0/E2; E1 даёт конечную модельную ступеньку M1 (не NaN)', ok);

%% n,k из одной ε; обратное восстановление; α
[n,k] = adachi1989_nk(eps1,eps2);
eps_check = (n + 1i*k).^2;
eps_orig = eps1 + 1i*eps2;
ok = max(abs(eps_check - eps_orig)) < 1e-8;
nFail = nFail + pass('ε = (n + i k)^2 восстанавливается', ok);
ok = all(isfinite(n)) && all(isfinite(k)) && all(n>=0) && all(k>=0);
nFail = nFail + pass('n≥0, k≥0; n и k из одной ε', ok);
alpha = adachi1989_alpha(k, lambda);
ok = all(isfinite(alpha)) && all(alpha>=0);
nFail = nFail + pass('α≥0, нет NaN/Inf', ok);
a_ref = 4*pi*0.1*1e7/1000;
a_num = adachi1989_alpha(0.1,1000);
ok = abs(a_num - a_ref) < 1e-6;
nFail = nFail + pass('α=4πk*1e7/λ_nm [см^-1]; 1 нм=1e-7 см', ok);

%% Неконечные значения диагностируются, не обнуляются
[nNaN,kNaN] = adachi1989_nk(NaN,0);
ok = isnan(nNaN) && isnan(kNaN);
nFail = nFail + pass('adachi1989_nk не заменяет NaN нулём', ok);
aNaN = adachi1989_alpha(NaN,1000);
ok = isnan(aNaN);
nFail = nFail + pass('adachi1989_alpha не заменяет неконечное α нулём', ok);

%% Векторные входы
[eps1v,eps2v,epsv] = adachi1989_epsilon([400,800,1200,1600],params);
ok = numel(eps1v)==4 && all(isfinite(epsv));
nFail = nFail + pass('векторные входы', ok);

%% Целевая функция при опубликованных параметрах; никакой оптимизации
cfg = adachi1989_fit_config();
cfg.mode = 'nk_eps';
data = struct('lambda_nm',1000,'n',3.47343,'k',0,'sigma_n',NaN,'sigma_k',NaN);
[r,info] = adachi1989_fit_residuals([],cfg,data);
ok = info.optimizer_called==false && cfg.optimization.run_optimizer==false && ~isempty(r);
nFail = nFail + pass('adachi1989_fit_residuals: невязка при опубликованных параметрах; оптимизатор не запущен', ok);
ok = info.k_available(1) && info.k_zero(1) && info.k_zero_count==1 && info.metrics.no_mape_for_k_zero;
nFail = nFail + pass('k=0 отдельно; MAPE для k при нулях не используется', ok);
ok = abs(info.eps1_exp(1) - data.n.^2) < tol && abs(info.eps2_exp(1)) < tol;
nFail = nFail + pass('ε1_exp=n_exp²-k_exp²; ε2_exp=2 n_exp k_exp; n,k из одной строки', ok);
ok = isequaln(params, adachi1989_parameters());
nFail = nFail + pass('исходные опубликованные параметры не изменены', ok);

fprintf('==============================\n');
if nFail == 0
    fprintf('ИТОГ: все тесты прошли (PASS).\n');
else
    fprintf('ИТОГ: %d тест(ов) не пройден(о).\n', nFail);
end

function res = pass(name, ok)
    if ok
        fprintf('[PASS] %s\n', name);
        res = 0;
    else
        fprintf('[FAIL] %s\n', name);
        res = 1;
    end
end
