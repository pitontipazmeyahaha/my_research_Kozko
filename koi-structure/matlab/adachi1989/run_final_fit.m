%% RUN_FINAL_FIT.m
% Нелинейный подбор параметров (фитирование) модели Adachi (1989) для GaAs.
%
% Порядок работы:
%   1. загрузка GaAs_nk.txt (lambda, n, k);
%   2. базовая модель с параметрами таблица I (без фитирования);
%   3. две схемы 5-блочной кросс-валидации:
%        - перемежающаяся (interp): проверка интерполяции внутри диапазона;
%        - непрерывные блоки (block): проверка переноса на удержанную
%          спектральную область;
%   4. абляция моделей M0..M5 (кандидаты в подбираемые параметры);
%   5. мультистарт lsqnonlin на полных данных для каждой модели;
%   6. выбор итоговой модели: минимум CV-ошибки интерполяции, правило одной
%      стандартной ошибки (1-SE) и минимальное число параметров;
%   7. идентифицируемость (Якобиан, SVD, корреляции, CI) для всех моделей;
%   8. bootstrap для итоговой модели;
%   9. метрики n,k,eps1,eps2 до/после по областям;
%  10. физические проверки;
%  11. графики;
%  12. сохранение результатов в results/final_fit_YYYY-MM-DD/.
%
% Модель: S. Adachi, J. Appl. Phys. 66, 6030 (1989), DOI 10.1063/1.343580.
% Энергии переходов фиксированы по таблице I. Непрямой вклад отключён
% (hw_q не подтверждён), поэтому D не подбирается.
%
% Запуск из matlab/adachi1989/:  run_final_fit

clear; clc; close all;
t_start = tic;

this_dir = fileparts(mfilename('fullpath'));
if isempty(this_dir), this_dir = pwd; end
cd(this_dir); addpath(this_dir);
warning('off','adachi1989_epsilon:indirect_unknown');
warning('off','adachi1989_fit_residuals:nonfinite');
warning('off','adachi1989_nk:nonfinite');

date_tag = char(datetime('now','Format','yyyy-MM-dd'));
out_dir = fullfile(this_dir,'results',['final_fit_' date_tag]);
if ~exist(out_dir,'dir'), mkdir(out_dir); end
fprintf('Output: %s\n', out_dir);

%% ---------------------------------------------------------------------
%% 1. Данные
%% ---------------------------------------------------------------------
raw = readmatrix(fullfile(this_dir,'GaAs_nk.txt'),'Delimiter','\t');
[lam, order] = sort(raw(:,1));
data.lambda_nm = lam;
data.n = raw(order,2);
data.k = raw(order,3);
N = numel(lam);
fprintf('Data: N=%d, lambda=%.2f..%.2f nm, k=0 at %d points\n', ...
    N, lam(1), lam(end), sum(data.k==0));

bands = [260 400; 400 500; 500 800; 800 950; 950 1300; 1300 1879];
band_names = {'260-400','400-500','500-800','800-950','950-1300','1300-1879'};

%% ---------------------------------------------------------------------
%% 2. Базовая модель (таблица I, без фитирования)
%% ---------------------------------------------------------------------
params0 = adachi1989_parameters();
[e1b,e2b] = adachi1989_epsilon(lam,params0);
[nb,kb] = adachi1989_nk(e1b,e2b);
base = metrics_all(lam,data.n,data.k,nb,kb,e1b,e2b);
fprintf(['Baseline: n MAE=%.6f RMSE=%.6f MAX=%.6f | ' ...
         'k MAE=%.6f RMSE=%.6f MAX=%.6f | ' ...
         'eps1 MAE=%.4f | eps2 MAE=%.4f\n'], ...
    base.n.MAE,base.n.RMSE,base.n.MAX,base.k.MAE,base.k.RMSE,base.k.MAX, ...
    base.eps1.MAE,base.eps2.MAE);

%% ---------------------------------------------------------------------
%% 3. Разбиение для кросс-валидации
%% ---------------------------------------------------------------------
nblocks = 5;
% (a) непрерывные блоки: проверка переноса на удержанную область
block_id_block = min(nblocks, ceil((1:N)'/(N/nblocks)));
% (b) перемежающиеся блоки: каждый фолд покрывает весь спектр
block_id_inter = mod((0:N-1)', nblocks) + 1;

block_info = struct('id',{},'n',{},'lam_min',{},'lam_max',{});
for b = 1:nblocks
    m = block_id_block==b;
    block_info(end+1) = struct('id',b,'n',sum(m), ...
        'lam_min',min(lam(m)),'lam_max',max(lam(m)));
    fprintf('Block %d: N=%d, %.2f..%.2f nm\n', b, sum(m), min(lam(m)), max(lam(m)));
end

%% ---------------------------------------------------------------------
%% 4. Абляция моделей
%% ---------------------------------------------------------------------
stages = struct('name',{},'tune',{});
stages(end+1) = struct('name','M0_published','tune',{{}});
stages(end+1) = struct('name','M1_strengths','tune',{{'A','B1','B11'}});
stages(end+1) = struct('name','M2_broadening','tune',{{'A','B1','B11','Gamma','gamma'}});
stages(end+1) = struct('name','M3_eps1inf','tune',{{'A','B1','B11','eps1_inf'}});
stages(end+1) = struct('name','M4_eps1inf_broad','tune',{{'A','B1','B11','eps1_inf','Gamma','gamma'}});
stages(end+1) = struct('name','M5_full','tune',{{'A','B1','B11','eps1_inf','Gamma','gamma','C'}});

nst_full = 5;   % мультистарт на полных данных
nst_cv   = 2;   % стартов на фолд для перемежающейся CV
rng(20261205,'twister');

stage_results = struct();
for s = 1:numel(stages)
    st = stages(s);
    fprintf('\n=== %s (tune: %s) ===\n', st.name, strjoin(st.tune,','));
    R = struct('name',st.name,'tune',{st.tune},'x',[],'resnorm',NaN, ...
        'exitflag',NaN,'output',[],'jacobian',[],'cfg',[], ...
        'metrics',[],'cv',[],'cv_block',[],'params',params0,'ident',[]);
    if isempty(st.tune)
        R.params = params0;
        R.cv = cross_validate(st.tune, data, block_id_inter, nblocks, 1, 200+s);
        R.cv_block = cross_validate(st.tune, data, block_id_block, nblocks, 1, 300+s);
        R.exitflag = 0;
    else
        cfg = make_cfg(st.tune);
        R.cfg = cfg;
        fit = fit_multistart(st.tune, data, nst_full, 100+s);
        R.x = fit.x; R.resnorm = fit.resnorm; R.exitflag = fit.exitflag;
        R.output = fit.output; R.jacobian = fit.jacobian; R.params = fit.params;
        R.cv = cross_validate(st.tune, data, block_id_inter, nblocks, nst_cv, 200+s);
        R.cv_block = cross_validate(st.tune, data, block_id_block, nblocks, 1, 300+s);
        R.ident = identifiability(fit);
    end
    [e1,e2] = adachi1989_epsilon(lam,R.params);
    [n,k] = adachi1989_nk(e1,e2);
    R.metrics = metrics_all(lam,data.n,data.k,n,k,e1,e2);
    if isempty(st.tune)
        R.resnorm = sum(R.metrics.n.res.^2) + sum(R.metrics.k.res.^2);
    end
    o = R.output;
    if isempty(o), it=NaN; fo=NaN; fc=NaN;
    else, it=o.iterations; fo=o.firstorderopt; fc=o.funcCount; end
    fprintf(['  fit: resnorm=%.6g exitflag=%d iters=%d firstopt=%.2g | ' ...
             'nMAE=%.6f kMAE=%.6f | eps1MAE=%.4f eps2MAE=%.4f\n'], ...
        R.resnorm,R.exitflag,it,fo,R.metrics.n.MAE,R.metrics.k.MAE, ...
        R.metrics.eps1.MAE,R.metrics.eps2.MAE);
    fprintf('  CV interp: nRMSE=%.4f kRMSE=%.4f | block: nRMSE=%.4f kRMSE=%.4f\n', ...
        R.cv.test_nRMSE_mean,R.cv.test_kRMSE_mean, ...
        R.cv_block.test_nRMSE_mean,R.cv_block.test_kRMSE_mean);
    stage_results.(st.name) = R;
end

%% ---------------------------------------------------------------------
%% 5. Выбор итоговой модели
%% ---------------------------------------------------------------------
% Критерий: суммарная CV-ошибка
%   combined = 0.5*(interp + block)
% отражает одновременно точность интерполяции внутри измеренного диапазона
% и устойчивость при переносе на удержанную спектральную область.
% Правило минимальной достаточности: модели, отличающиеся от лучшей менее
% чем на 1% (шум/эквивалентность), считаются эквивалентными, и среди них
% выбирается модель с меньшим числом подбираемых параметров.
ns = numel(stages);
fold_score = nan(ns,nblocks);
interp_score = nan(ns,1);
block_score = nan(ns,1);
for s = 1:ns
    R = stage_results.(stages(s).name);
    fold_score(s,:) = R.cv.test_nRMSE(:)' + R.cv.test_kRMSE(:)';
    interp_score(s) = mean(fold_score(s,:));
    block_score(s) = R.cv_block.test_nRMSE_mean + R.cv_block.test_kRMSE_mean;
end
combined_score = 0.5*(interp_score + block_score);
[best_combined, ibest] = min(combined_score);
tied = combined_score <= best_combined*1.01 + 1e-12;
npar = arrayfun(@(s) numel(stages(s).tune), 1:ns)';
cand = find(tied);
[~, ord] = sortrows([npar(cand) combined_score(cand)], [1 2]);
chosen_idx = cand(ord(1));
best_name = stages(chosen_idx).name;
B = stage_results.(best_name);

% парные различия относительно лучшей по combined (диагностика)
se_diff = nan(ns,1); mean_diff = nan(ns,1);
for s = 1:ns
    d = 0.5*((fold_score(s,:)-fold_score(ibest,:)) + ...
             (stage_results.(stages(s).name).cv_block.test_nRMSE(:)' + ...
              stage_results.(stages(s).name).cv_block.test_kRMSE(:)' - ...
              stage_results.(stages(ibest).name).cv_block.test_nRMSE(:)' - ...
              stage_results.(stages(ibest).name).cv_block.test_kRMSE(:)'));
    mean_diff(s) = mean(d);
    se_diff(s) = std(d)/sqrt(numel(d));
end
fprintf('\nModel selection (combined CV, 1%% parsimony rule):\n');
for s = 1:ns
    fprintf('  %-18s npar=%d interp=%.6f block=%.6f combined=%.6f %s\n', ...
        stages(s).name,numel(stages(s).tune),interp_score(s),block_score(s), ...
        combined_score(s),ternary(s==chosen_idx,'<== chosen',ternary(tied(s),'tied','-')));
end
fprintf('  BEST(combined)=%s ; CHOSEN=%s\n', stages(ibest).name, best_name);

%% ---------------------------------------------------------------------
%% 6. Bootstrap итоговой модели
%% ---------------------------------------------------------------------
boot = [];
if ~isempty(B.x)
    Bn = 80; rng(777,'twister');
    xboot = nan(Bn,numel(B.x));
    fprintf('\nBootstrap: %d replicates...\n', Bn);
    for b = 1:Bn
        idx = randi(N,1,N);
        db.lambda_nm = data.lambda_nm(idx);
        db.n = data.n(idx);
        db.k = data.k(idx);
        fitb = fit_multistart(B.tune, db, 1, 5000+b, B.x);
        if ~isempty(fitb.x), xboot(b,:) = fitb.x; end
        if mod(b,20)==0, fprintf('  %d/%d\n',b,Bn); end
    end
    boot = struct();
    boot.n_ok = sum(all(isfinite(xboot),2));
    boot.low = local_prctile(xboot,2.5);
    boot.median = local_prctile(xboot,50);
    boot.high = local_prctile(xboot,97.5);
    boot.samples = xboot;
end

%% ---------------------------------------------------------------------
%% 7. Метрики до/после
%% ---------------------------------------------------------------------
[e1f,e2f] = adachi1989_epsilon(lam,B.params);
[nf,kf] = adachi1989_nk(e1f,e2f);
fitmet = metrics_all(lam,data.n,data.k,nf,kf,e1f,e2f);
band_tbl = band_metrics_table(lam,data.n,data.k,nb,kb,nf,kf,bands,band_names);

%% ---------------------------------------------------------------------
%% 8. Физические проверки
%% ---------------------------------------------------------------------
phys = physical_checks(B.params, params0, lam);

%% ---------------------------------------------------------------------
%% 9. Графики
%% ---------------------------------------------------------------------
make_plots(out_dir, lam, data, params0, B.params, nb, kb, nf, kf, ...
    band_tbl, bands, band_names, B, boot, stages, interp_score, block_score, combined_score);

%% ---------------------------------------------------------------------
%% 10. Сохранение
%% ---------------------------------------------------------------------
% --- параметры итоговой модели ---
fid = fopen(fullfile(out_dir,'best_params.csv'),'w','n','UTF-8');
fprintf(fid,'parameter,published,fitted,lower,upper,std_error,rel_se,ci_low,ci_high\n');
all_names = fieldnames(B.params);
for i=1:numel(all_names)
    nm = all_names{i};
    if isstruct(B.params.(nm)) || ischar(B.params.(nm)), continue; end
    val = B.params.(nm);
    if isnumeric(val) && isscalar(val)
        pub = params0.(nm);
        [lb,ub] = param_bounds(nm);
        k = find(strcmp(B.tune,nm),1);
        if ~isempty(k) && ~isempty(B.ident) && ~isempty(B.ident.se)
            fprintf(fid,'%s,%.12g,%.12g,%.12g,%.12g,%.6g,%.6f,%.6g,%.6g\n', ...
                nm,pub,val,lb,ub,B.ident.se(k),B.ident.rel_se(k), ...
                B.ident.ci_low(k),B.ident.ci_high(k));
        else
            fprintf(fid,'%s,%.12g,%.12g,%.12g,%.12g,,,,,\n',nm,pub,val,lb,ub);
        end
    end
end
fclose(fid);

% --- параметры всех стадий ---
all_par = unique([stages.tune]);
fid = fopen(fullfile(out_dir,'all_stage_params.csv'),'w','n','UTF-8');
fprintf(fid,'parameter,published');
for s=1:ns, fprintf(fid,',%s',stages(s).name); end
fprintf(fid,'\n');
for i=1:numel(all_par)
    nm = all_par{i};
    fprintf(fid,'%s,%.12g',nm,params0.(nm));
    for s=1:ns, fprintf(fid,',%.12g',stage_results.(stages(s).name).params.(nm)); end
    fprintf(fid,'\n');
end
fclose(fid);

% --- сравнение стадий ---
fid = fopen(fullfile(out_dir,'stage_comparison.csv'),'w','n','UTF-8');
fprintf(fid,['stage,n_params,resnorm,exitflag,iterations,firstorderopt,funcCount,' ...
    'nMAE,nRMSE,kMAE,kRMSE,eps1MAE,eps2MAE,' ...
    'cv_interp_nRMSE,cv_interp_kRMSE,cv_interp_std_n,cv_interp_std_k,' ...
    'cv_block_nRMSE,cv_block_kRMSE,cv_block_std_n,cv_block_std_k,' ...
    'selected\n']);
for s=1:ns
    R=stage_results.(stages(s).name); o=R.output;
    if isempty(o), it=NaN; fo=NaN; fc=NaN;
    else, it=o.iterations; fo=o.firstorderopt; fc=o.funcCount; end
    fprintf(fid,['%s,%d,%.10g,%d,%d,%.4g,%d,' ...
        '%.6f,%.6f,%.6f,%.6f,%.6f,%.6f,' ...
        '%.6f,%.6f,%.6f,%.6f,%.6f,%.6f,%.6f,%.6f,%d\n'], ...
        R.name,numel(stages(s).tune),R.resnorm,R.exitflag,it,fo,fc, ...
        R.metrics.n.MAE,R.metrics.n.RMSE,R.metrics.k.MAE,R.metrics.k.RMSE, ...
        R.metrics.eps1.MAE,R.metrics.eps2.MAE, ...
        R.cv.test_nRMSE_mean,R.cv.test_kRMSE_mean, ...
        R.cv.test_nRMSE_std,R.cv.test_kRMSE_std, ...
        R.cv_block.test_nRMSE_mean,R.cv_block.test_kRMSE_mean, ...
        R.cv_block.test_nRMSE_std,R.cv_block.test_kRMSE_std, ...
        double(s==chosen_idx));
end
fclose(fid);

% --- выбор модели ---
fid = fopen(fullfile(out_dir,'model_selection.csv'),'w','n','UTF-8');
fprintf(fid,'stage,n_params,interp_cv,block_cv,combined_cv,mean_diff_vs_best,se_diff,tied_1pct,selected\n');
for s=1:ns
    fprintf(fid,'%s,%d,%.6f,%.6f,%.6f,%+.6f,%.6f,%d,%d\n', ...
        stages(s).name,numel(stages(s).tune),interp_score(s),block_score(s), ...
        combined_score(s),mean_diff(s),se_diff(s),tied(s),double(s==chosen_idx));
end
fclose(fid);

% --- метрики по областям (n,k,eps) ---
fid = fopen(fullfile(out_dir,'metrics_by_band.csv'),'w','n','UTF-8');
fprintf(fid,['band,lambda_min,lambda_max,N,' ...
    'nMAE_base,nRMSE_base,nMAX_base,kMAE_base,kRMSE_base,kMAX_base,' ...
    'eps1MAE_base,eps1RMSE_base,eps2MAE_base,eps2RMSE_base,' ...
    'nMAE_fit,nRMSE_fit,nMAX_fit,kMAE_fit,kRMSE_fit,kMAX_fit,' ...
    'eps1MAE_fit,eps1RMSE_fit,eps2MAE_fit,eps2RMSE_fit\n']);
for i=1:numel(band_tbl)
    t=band_tbl(i);
    fprintf(fid,['%s,%.1f,%.1f,%d,' ...
        '%.6f,%.6f,%.6f,%.6f,%.6f,%.6f,%.6f,%.6f,%.6f,%.6f,' ...
        '%.6f,%.6f,%.6f,%.6f,%.6f,%.6f,%.6f,%.6f,%.6f,%.6f\n'], ...
        t.name,t.lo,t.hi,t.N,t.nMAE0,t.nRMSE0,t.nMAX0,t.kMAE0,t.kRMSE0,t.kMAX0, ...
        t.e1MAE0,t.e1RMSE0,t.e2MAE0,t.e2RMSE0, ...
        t.nMAE,t.nRMSE,t.nMAX,t.kMAE,t.kRMSE,t.kMAX, ...
        t.e1MAE,t.e1RMSE,t.e2MAE,t.e2RMSE);
end
fclose(fid);

% --- идентифицируемость всех стадий ---
fid = fopen(fullfile(out_dir,'identifiability_all.csv'),'w','n','UTF-8');
fprintf(fid,'stage,parameter,value,std_error,rel_se,ci_low,ci_high,cond_number,rank\n');
for s=1:ns
    R=stage_results.(stages(s).name);
    if isempty(R.ident) || isempty(R.ident.se), continue; end
    for i=1:numel(R.tune)
        fprintf(fid,'%s,%s,%.10g,%.6g,%.6f,%.6g,%.6g,%.6g,%d\n', ...
            R.name,R.tune{i},R.x(i),R.ident.se(i),R.ident.rel_se(i), ...
            R.ident.ci_low(i),R.ident.ci_high(i),R.ident.cond_number,R.ident.rank);
    end
end
fclose(fid);

% --- SVD и корреляции итоговой модели ---
if ~isempty(B.ident) && ~isempty(B.ident.sv)
    fid = fopen(fullfile(out_dir,'singular_values.csv'),'w','n','UTF-8');
    fprintf(fid,'index,singular_value,ratio_to_max\n');
    for i=1:numel(B.ident.sv)
        fprintf(fid,'%d,%.10g,%.6g\n',i,B.ident.sv(i),B.ident.sv(i)/B.ident.sv(1));
    end
    fclose(fid);
    fid = fopen(fullfile(out_dir,'parameter_correlation.csv'),'w','n','UTF-8');
    fprintf(fid,'parameter');
    for i=1:numel(B.x), fprintf(fid,',%s',B.tune{i}); end
    fprintf(fid,'\n');
    for i=1:numel(B.x)
        fprintf(fid,'%s',B.tune{i});
        for j=1:numel(B.x), fprintf(fid,',%.6f',B.ident.corr(i,j)); end
        fprintf(fid,'\n');
    end
    fclose(fid);
end

% --- bootstrap ---
if ~isempty(boot)
    fid = fopen(fullfile(out_dir,'bootstrap.csv'),'w','n','UTF-8');
    fprintf(fid,'parameter,fit,median,p2_5,p97_5\n');
    for i=1:numel(B.x)
        fprintf(fid,'%s,%.10g,%.10g,%.10g,%.10g\n', ...
            B.tune{i},B.x(i),boot.median(i),boot.low(i),boot.high(i));
    end
    fclose(fid);
end

% --- физические проверки ---
fid = fopen(fullfile(out_dir,'physical_checks.csv'),'w','n','UTF-8');
fprintf(fid,'check,value,status,comment\n');
for i=1:numel(phys)
    fprintf(fid,'%s,%.6g,%s,%s\n',phys(i).name,phys(i).value,phys(i).status,phys(i).comment);
end
fclose(fid);

% --- сводка ---
fid = fopen(fullfile(out_dir,'fit_summary.txt'),'w','n','UTF-8');
fprintf(fid,'FINAL FIT SUMMARY (Adachi 1989, GaAs)\n');
fprintf(fid,'Date: %s\n', date_tag);
fprintf(fid,'Chosen model: %s\n', best_name);
fprintf(fid,'Tune params: %s\n', strjoin(B.tune,','));
o=B.output;
if isempty(o), it=NaN; fo=NaN; fc=NaN;
else, it=o.iterations; fo=o.firstorderopt; fc=o.funcCount; end
fprintf(fid,'Exitflag: %d ; iterations=%d ; firstorderopt=%.3g ; funcCount=%d\n', ...
    B.exitflag,it,fo,fc);
fprintf(fid,'Resnorm: %.10g\n', B.resnorm);
fprintf(fid,'\nBaseline (published):\n');
fprintf(fid,'n   MAE=%.6f RMSE=%.6f MAX=%.6f MeanRel%%=%.4f\n', ...
    base.n.MAE,base.n.RMSE,base.n.MAX,base.n.mean_rel);
fprintf(fid,'k   MAE=%.6f RMSE=%.6f MAX=%.6f\n',base.k.MAE,base.k.RMSE,base.k.MAX);
fprintf(fid,'eps1 MAE=%.6f RMSE=%.6f ; eps2 MAE=%.6f RMSE=%.6f\n', ...
    base.eps1.MAE,base.eps1.RMSE,base.eps2.MAE,base.eps2.RMSE);
fprintf(fid,'\nFinal (fitted):\n');
fprintf(fid,'n   MAE=%.6f RMSE=%.6f MAX=%.6f MeanRel%%=%.4f\n', ...
    fitmet.n.MAE,fitmet.n.RMSE,fitmet.n.MAX,fitmet.n.mean_rel);
fprintf(fid,'k   MAE=%.6f RMSE=%.6f MAX=%.6f\n',fitmet.k.MAE,fitmet.k.RMSE,fitmet.k.MAX);
fprintf(fid,'eps1 MAE=%.6f RMSE=%.6f ; eps2 MAE=%.6f RMSE=%.6f\n', ...
    fitmet.eps1.MAE,fitmet.eps1.RMSE,fitmet.eps2.MAE,fitmet.eps2.RMSE);
fprintf(fid,'\nRelative improvement: nMAE %.2f%%, nRMSE %.2f%%, kMAE %.2f%%, kRMSE %.2f%%, eps1MAE %.2f%%, eps2MAE %.2f%%\n', ...
    100*(base.n.MAE-fitmet.n.MAE)/base.n.MAE, 100*(base.n.RMSE-fitmet.n.RMSE)/base.n.RMSE, ...
    100*(base.k.MAE-fitmet.k.MAE)/base.k.MAE, 100*(base.k.RMSE-fitmet.k.RMSE)/base.k.RMSE, ...
    100*(base.eps1.MAE-fitmet.eps1.MAE)/base.eps1.MAE, ...
    100*(base.eps2.MAE-fitmet.eps2.MAE)/base.eps2.MAE);
if ~isempty(B.ident)
    fprintf(fid,'\nIdentifiability (chosen model):\n');
    fprintf(fid,'cond_number=%.6g rank=%d/%d dof=%d\n', ...
        B.ident.cond_number,B.ident.rank,numel(B.x),B.ident.dof);
    for i=1:numel(B.x)
        fprintf(fid,'%s = %.8g  se=%.4g rel_se=%.2f%% CI95=[%.6g, %.6g]\n', ...
            B.tune{i},B.x(i),B.ident.se(i),100*B.ident.rel_se(i), ...
            B.ident.ci_low(i),B.ident.ci_high(i));
    end
end
if ~isempty(boot)
    fprintf(fid,'\nBootstrap (80 replicates, %d ok):\n', boot.n_ok);
    for i=1:numel(B.x)
        fprintf(fid,'%s: median=%.8g [%.6g, %.6g]\n', ...
            B.tune{i},boot.median(i),boot.low(i),boot.high(i));
    end
end
fprintf(fid,'\nModel selection:\n');
for s=1:ns
    fprintf(fid,'  %-18s npar=%d interp=%.6f block=%.6f combined=%.6f %s\n', ...
        stages(s).name,numel(stages(s).tune),interp_score(s),block_score(s), ...
        combined_score(s),ternary(s==chosen_idx,'<== chosen',''));
end
fprintf(fid,'\nPhysical checks:\n');
for i=1:numel(phys)
    fprintf(fid,'%s: %.6g [%s] %s\n',phys(i).name,phys(i).value,phys(i).status,phys(i).comment);
end
fprintf(fid,'\nBy-band metrics:\n');
for i=1:numel(band_tbl)
    t=band_tbl(i);
    fprintf(fid,['%s N=%d | nMAE %.4f->%.4f | kMAE %.4f->%.4f kMAX %.4f->%.4f | ' ...
        'eps1MAE %.3f->%.3f eps2MAE %.3f->%.3f\n'], ...
        t.name,t.N,t.nMAE0,t.nMAE,t.kMAE0,t.kMAE,t.kMAX0,t.kMAX, ...
        t.e1MAE0,t.e1MAE,t.e2MAE0,t.e2MAE);
end
fclose(fid);

save(fullfile(out_dir,'fit_results.mat'),'stage_results','B','base','fitmet', ...
    'band_tbl','boot','phys','stages','block_info','params0','interp_score', ...
    'block_score','combined_score','chosen_idx','tied','mean_diff','se_diff');

elapsed = toc(t_start);
fprintf('\nDONE in %.1f s. Results: %s\n', elapsed, out_dir);
fprintf('Chosen: %s (%s)\n', best_name, strjoin(B.tune,','));
fprintf('n: MAE %.6f -> %.6f (%.1f%%)\n',base.n.MAE,fitmet.n.MAE,100*(base.n.MAE-fitmet.n.MAE)/base.n.MAE);
fprintf('k: MAE %.6f -> %.6f (%.1f%%)\n',base.k.MAE,fitmet.k.MAE,100*(base.k.MAE-fitmet.k.MAE)/base.k.MAE);

%% =====================================================================
%% Локальные функции
%% =====================================================================
function out = ternary(cond,a,b)
    if cond, out=a; else, out=b; end
end

function cfg = make_cfg(tune)
    cfg = adachi1989_fit_config();
    cfg.tune_names = tune;
    cfg.mode = 'nk';                 % n и k совместно, равные веса
    cfg.weights.n = 1;
    cfg.weights.k = 1;
    cfg.weights.eps1 = 0;
    cfg.weights.eps2 = 0;
    cfg.weights.k_zero = 1;          % k=0: обычная абсолютная невязка, MAPE не используется
    cfg.weights.spectral = 1;
    cfg.optimization.run_optimizer = true;
end

function [lb,ub] = param_bounds(name)
    switch name
        case {'Gamma','gamma'}
            lb = 1e-3; ub = Inf;
        otherwise
            lb = 0; ub = Inf;
    end
end

function fit = fit_multistart(tune, data, nstarts, seed, x_ref)
    if nargin < 5, x_ref = []; end
    cfg = make_cfg(tune);
    p = cfg.published_params;
    if isempty(tune)
        fit = struct('x',[],'resnorm',NaN,'exitflag',0,'output',[], ...
            'jacobian',[],'cfg',cfg,'params',p);
        return;
    end
    x_pub = zeros(1,numel(tune));
    lb = zeros(1,numel(tune)); ub = zeros(1,numel(tune));
    for i=1:numel(tune)
        x_pub(i) = p.(tune{i});
        [lb(i),ub(i)] = param_bounds(tune{i});
    end
    opts = optimoptions('lsqnonlin','Algorithm','trust-region-reflective', ...
        'Display','off','MaxIterations',500,'MaxFunctionEvaluations',100000, ...
        'FunctionTolerance',1e-10,'StepTolerance',1e-10,'OptimalityTolerance',1e-10);
    rng(seed,'twister');
    best = inf; xbest = []; outbest = []; efbest = NaN; Jbest = [];
    for s=1:nstarts
        if s==1
            if isempty(x_ref), x0 = x_pub; else x0 = x_ref; end
        elseif s==2 && ~isempty(x_ref)
            x0 = x_ref .* exp(0.10*randn(size(x_ref)));
        else
            x0 = x_pub .* exp(0.18*randn(size(x_pub)));
        end
        x0 = max(x0, lb*1.01 + 1e-9);
        x0 = min(x0, ub*0.99);
        try
            [x,resn,~,ef,out,~,J] = lsqnonlin( ...
                @(xx) adachi1989_fit_residuals(xx,cfg,data), x0, lb, ub, opts);
            if isfinite(resn) && resn < best
                best = resn; xbest = x; outbest = out; efbest = ef; Jbest = J;
            end
        catch ME
            fprintf('    start %d failed: %s\n', s, ME.message);
        end
    end
    fit = struct('x',xbest,'resnorm',best,'exitflag',efbest,'output',outbest, ...
        'jacobian',Jbest,'cfg',cfg,'params',p);
    if ~isempty(xbest)
        for i=1:numel(tune), fit.params.(tune{i}) = xbest(i); end
    end
end

function cv = cross_validate(tune, data, block_id, nblocks, nstarts, seed)
    tr_nRMSE=nan(nblocks,1); tr_kRMSE=nan(nblocks,1);
    te_nRMSE=nan(nblocks,1); te_kRMSE=nan(nblocks,1);
    tr_nMAE=nan(nblocks,1);  tr_kMAE=nan(nblocks,1);
    te_nMAE=nan(nblocks,1);  te_kMAE=nan(nblocks,1);
    te_nMAX=nan(nblocks,1);  te_kMAX=nan(nblocks,1);
    for b=1:nblocks
        tr = block_id~=b; te = block_id==b;
        dtr.lambda_nm=data.lambda_nm(tr); dtr.n=data.n(tr); dtr.k=data.k(tr);
        dte.lambda_nm=data.lambda_nm(te); dte.n=data.n(te); dte.k=data.k(te);
        fit = fit_multistart(tune, dtr, nstarts, seed+b);
        [e1,e2]=adachi1989_epsilon(dtr.lambda_nm,fit.params);
        [n,k]=adachi1989_nk(e1,e2);
        mtr = metrics_nk(dtr.lambda_nm,dtr.n,dtr.k,n,k);
        [e1,e2]=adachi1989_epsilon(dte.lambda_nm,fit.params);
        [n,k]=adachi1989_nk(e1,e2);
        mte = metrics_nk(dte.lambda_nm,dte.n,dte.k,n,k);
        tr_nRMSE(b)=mtr.n.RMSE; tr_kRMSE(b)=mtr.k.RMSE;
        te_nRMSE(b)=mte.n.RMSE; te_kRMSE(b)=mte.k.RMSE;
        tr_nMAE(b)=mtr.n.MAE;  tr_kMAE(b)=mtr.k.MAE;
        te_nMAE(b)=mte.n.MAE;  te_kMAE(b)=mte.k.MAE;
        te_nMAX(b)=mte.n.MAX;  te_kMAX(b)=mte.k.MAX;
    end
    cv = struct('train_nRMSE',tr_nRMSE,'train_kRMSE',tr_kRMSE, ...
        'test_nRMSE',te_nRMSE,'test_kRMSE',te_kRMSE, ...
        'train_nMAE',tr_nMAE,'train_kMAE',tr_kMAE, ...
        'test_nMAE',te_nMAE,'test_kMAE',te_kMAE, ...
        'test_nMAX',te_nMAX,'test_kMAX',te_kMAX, ...
        'train_nRMSE_mean',mean(tr_nRMSE),'train_kRMSE_mean',mean(tr_kRMSE), ...
        'test_nRMSE_mean',mean(te_nRMSE),'test_kRMSE_mean',mean(te_kRMSE), ...
        'test_nMAE_mean',mean(te_nMAE),'test_kMAE_mean',mean(te_kMAE), ...
        'test_nRMSE_std',std(te_nRMSE),'test_kRMSE_std',std(te_kRMSE));
end

function ident = identifiability(B)
    J = B.jacobian;
    if issparse(J), J = full(J); end
    x = B.x(:);
    if ~isempty(J)
        m = size(J,1);
        p = numel(x);
        dof = max(m-p,1);
        [~,S,~] = svd(J,'econ');
        sv = diag(S);
        if isempty(sv), sv = 0; end
        condn = sv(1)/max(sv(end),realmin);
        rankJ = sum(sv > sv(1)*1e-12*max(size(J)));
        JtJ = J'*J;
        if rcond(JtJ) < 1e-14
            Cov = pinv(JtJ)*B.resnorm/dof;
        else
            Cov = inv(JtJ)*B.resnorm/dof;
        end
        se = sqrt(max(diag(Cov),0)); se = se(:);
        corr = zeros(p,p);
        for i=1:p
            for j=1:p
                if se(i)>0 && se(j)>0
                    corr(i,j)=Cov(i,j)/(se(i)*se(j));
                else
                    corr(i,j)=NaN;
                end
            end
        end
        rel_se = se./max(abs(x),realmin);
        ci_low = x - 1.96*se;
        ci_high = x + 1.96*se;
        ident = struct('sv',sv,'cond_number',condn,'rank',rankJ, ...
            'se',se,'rel_se',rel_se,'corr',corr, ...
            'cov',Cov,'ci_low',ci_low,'ci_high',ci_high,'dof',dof);
    else
        ident = [];
    end
end

function out = local_prctile(X,p)
    X = X(all(isfinite(X),2),:);
    if isempty(X), out = nan(1,size(X,2)); return; end
    n = size(X,1);
    Xs = sort(X,1);
    out = zeros(1,size(X,2));
    for j=1:size(X,2)
        pos = (p/100)*(n-1) + 1;
        lo = floor(pos); hi = ceil(pos);
        if lo<1, lo=1; end
        if hi>n, hi=n; end
        if lo==hi
            out(j)=Xs(lo,j);
        else
            out(j)=Xs(lo,j)+(pos-lo)*(Xs(hi,j)-Xs(lo,j));
        end
    end
end

function m = metrics_all(lam, ne, ke, n, k, e1, e2)
    m = metrics_nk(lam, ne, ke, n, k);
    e1e = ne.^2 - ke.^2;
    e2e = 2*ne.*ke;
    m.eps1 = local_metric(e1 - e1e, e1e);
    m.eps2 = local_metric(e2 - e2e, e2e);
end

function m = metrics_nk(lam, ne, ke, n, k)
    rn = n-ne; rk = k-ke; re1 = n.^2-k.^2 - (ne.^2-ke.^2);
    m = struct();
    m.n = local_metric(rn,ne);
    m.k = local_metric(rk,ke);
    m.eps1 = local_metric(re1,ne.^2-ke.^2);
    m.lam = lam;
    m.res_n = rn; m.res_k = rk;
end

function s = local_metric(res, ref)
    res = res(:); ref=ref(:);
    ok = isfinite(res);
    r = res(ok); rf = ref(ok);
    s = struct(); s.N = numel(r); s.res = res;
    if isempty(r)
        s.MAE=NaN; s.RMSE=NaN; s.MAX=NaN; s.mean_rel=NaN; return;
    end
    s.MAE=mean(abs(r)); s.RMSE=sqrt(mean(r.^2)); s.MAX=max(abs(r));
    nz = abs(rf)>1e-12;
    if any(nz)
        s.mean_rel = mean(abs(r(nz))./abs(rf(nz)))*100;
    else
        s.mean_rel = NaN;
    end
end

function tbl = band_metrics_table(lam, ne, ke, nb, kb, nf, kf, bands, names)
    e1e = ne.^2-ke.^2; e2e = 2*ne.*ke;
    e1b = nb.^2-kb.^2; e2b = 2*nb.*kb;
    e1f = nf.^2-kf.^2; e2f = 2*nf.*kf;
    tbl = struct('name',{},'lo',{},'hi',{},'N',{}, ...
        'nMAE0',{},'nRMSE0',{},'nMAX0',{},'kMAE0',{},'kRMSE0',{},'kMAX0',{}, ...
        'e1MAE0',{},'e1RMSE0',{},'e2MAE0',{},'e2RMSE0',{}, ...
        'nMAE',{},'nRMSE',{},'nMAX',{},'kMAE',{},'kRMSE',{},'kMAX',{}, ...
        'e1MAE',{},'e1RMSE',{},'e2MAE',{},'e2RMSE',{});
    for i=1:size(bands,1)
        m = lam>=bands(i,1) & lam<=bands(i,2);
        t = struct('name',names{i},'lo',bands(i,1),'hi',bands(i,2),'N',sum(m));
        t.nMAE0=mean(abs(nb(m)-ne(m))); t.nRMSE0=sqrt(mean((nb(m)-ne(m)).^2)); t.nMAX0=max(abs(nb(m)-ne(m)));
        t.kMAE0=mean(abs(kb(m)-ke(m))); t.kRMSE0=sqrt(mean((kb(m)-ke(m)).^2)); t.kMAX0=max(abs(kb(m)-ke(m)));
        t.e1MAE0=mean(abs(e1b(m)-e1e(m)));
        t.e1RMSE0=sqrt(mean((e1b(m)-e1e(m)).^2));
        t.e2MAE0=mean(abs(e2b(m)-e2e(m)));
        t.e2RMSE0=sqrt(mean((e2b(m)-e2e(m)).^2));
        t.nMAE=mean(abs(nf(m)-ne(m)));  t.nRMSE=sqrt(mean((nf(m)-ne(m)).^2));  t.nMAX=max(abs(nf(m)-ne(m)));
        t.kMAE=mean(abs(kf(m)-ke(m)));  t.kRMSE=sqrt(mean((kf(m)-ke(m)).^2));  t.kMAX=max(abs(kf(m)-ke(m)));
        t.e1MAE=mean(abs(e1f(m)-e1e(m)));
        t.e1RMSE=sqrt(mean((e1f(m)-e1e(m)).^2));
        t.e2MAE=mean(abs(e2f(m)-e2e(m)));
        t.e2RMSE=sqrt(mean((e2f(m)-e2e(m)).^2));
        tbl(end+1)=t;
    end
end

function phys = physical_checks(params, params_pub, lam_data)
    phys = struct('name',{},'value',{},'status',{},'comment',{});
    lam = linspace(200,2000,4001)';
    [e1,e2] = adachi1989_epsilon(lam,params);
    [n,k] = adachi1989_nk(e1,e2);
    a = adachi1989_alpha(k,lam);
    [e1p,e2p] = adachi1989_epsilon(lam,params_pub);
    [np,kp] = adachi1989_nk(e1p,e2p);
    E = params.hc_ev_nm./lam;
    ident_err = max(abs((e1+1i*e2)-(n+1i*k).^2));

    phys(end+1)=mkchk('all eps1,eps2 finite', all(isfinite(e1)&isfinite(e2)), all(isfinite(e1)&isfinite(e2)), '');
    phys(end+1)=mkchk('all n,k finite', all(isfinite(n)&isfinite(k)), all(isfinite(n)&isfinite(k)), '');
    phys(end+1)=mkchk('min eps2 (passivity)', min(e2), min(e2)>=-1e-9, 'eps2>=0');
    phys(end+1)=mkchk('min n', min(n), min(n)>=0, 'n>=0');
    phys(end+1)=mkchk('min k', min(k), min(k)>=0, 'k>=0');
    phys(end+1)=mkchk('min alpha, cm^-1', min(a), min(a)>=0, 'alpha>=0');
    phys(end+1)=mkchk('max |eps-(n+ik)^2|', ident_err, ident_err<1e-9, 'identity of complex eps');
    E2 = params.E2;
    neg_above = any(e1(E>E2+1e-9) < -1e-9);
    neg_below = any(e1(E<=E2+1e-9) < -1e-6);
    phys(end+1)=mkchk('eps1<0 only above E2', double(neg_above && ~neg_below), neg_above && ~neg_below, ...
        'negative eps1 above E2 is expected (Kramers-Kronig); below E2 not allowed');
    uv = lam<260.5;
    duv = max(abs(n(uv)-np(uv)));
    phys(end+1)=mkchk('UV 200-260 nm matches published model', duv, duv<0.10, ...
        'max |n_fit-n_pub|; checks no fitting artifact');
    order_ok = params.E0<params.E0d0 && params.E0d0<params.E1 && params.E1<params.E1d1 && params.E1d1<params.E2;
    phys(end+1)=mkchk('transition order E0<E0+D0<E1<E1+D1<E2', double(order_ok), order_ok, '');
    [e1d,e2d]=adachi1989_epsilon(lam_data,params); [nd,kd]=adachi1989_nk(e1d,e2d);
    mxk = max(kd(lam_data>1000));
    phys(end+1)=mkchk('max k at lambda>1000 nm', mxk, mxk<0.05, 'transparency');
    mxn = max(abs(nd(lam_data>1300)-3.4));
    phys(end+1)=mkchk('max |n-3.4| at lambda>1300 nm', mxn, mxn<0.2, 'long-wave index');
end

function s = mkchk(name,value,ok,comment)
    if ok, st='PASS'; else, st='FAIL'; end
    s = struct('name',name,'value',value,'status',st,'comment',comment);
end

function make_plots(out_dir, lam, data, params0, params, nb, kb, nf, kf, ...
    band_tbl, bands, band_names, B, boot, stages, interp_score, block_score, combined_score)

    E = 1239.84./lam;
    lam_fine = linspace(200,2000,3000)';
    [e1b,e2b]=adachi1989_epsilon(lam_fine,params0); [nbf,kbf]=adachi1989_nk(e1b,e2b); ab=adachi1989_alpha(kbf,lam_fine);
    [e1f,e2f]=adachi1989_epsilon(lam_fine,params);  [nff,kff]=adachi1989_nk(e1f,e2f); af=adachi1989_alpha(kff,lam_fine);
    e1e = data.n.^2-data.k.^2; e2e = 2*data.n.*data.k;

    f=figure('Visible','off','Position',[100 100 1000 450]); hold on; grid on; box on;
    plot(lam,data.n,'ko','MarkerSize',4,'DisplayName','experiment');
    plot(lam_fine,nbf,'b--','LineWidth',1.2,'DisplayName','table I (published)');
    plot(lam_fine,nff,'r-','LineWidth',1.6,'DisplayName','fitted');
    xlabel('\lambda, nm'); ylabel('n'); title('GaAs: n(\lambda)'); legend('Location','best'); xlim([200 2000]);
    saveas(f,fullfile(out_dir,'fit_n.png')); close(f);

    f=figure('Visible','off','Position',[100 100 1000 450]); hold on; grid on; box on;
    plot(lam,data.k,'ko','MarkerSize',4,'DisplayName','experiment');
    plot(lam_fine,kbf,'b--','LineWidth',1.2,'DisplayName','table I (published)');
    plot(lam_fine,kff,'r-','LineWidth',1.6,'DisplayName','fitted');
    xlabel('\lambda, nm'); ylabel('k'); title('GaAs: k(\lambda)'); legend('Location','best'); xlim([200 2000]);
    saveas(f,fullfile(out_dir,'fit_k.png')); close(f);

    Ef = 1239.84./lam_fine;
    f=figure('Visible','off','Position',[100 100 1000 450]); hold on; grid on; box on;
    plot(E,e1e,'ko','MarkerSize',4,'DisplayName','experiment: n^2-k^2');
    plot(Ef,e1b,'b--','LineWidth',1.2,'DisplayName','published');
    plot(Ef,e1f,'r-','LineWidth',1.6,'DisplayName','fitted');
    yline(0,'k:','HandleVisibility','off');
    xlabel('E, eV'); ylabel('\epsilon_1'); title('GaAs: \epsilon_1(E)'); legend('Location','best'); xlim([0.62 6.2]);
    saveas(f,fullfile(out_dir,'fit_eps1.png')); close(f);

    f=figure('Visible','off','Position',[100 100 1000 450]); hold on; grid on; box on;
    plot(E,e2e,'ko','MarkerSize',4,'DisplayName','experiment: 2nk');
    plot(Ef,e2b,'b--','LineWidth',1.2,'DisplayName','published');
    plot(Ef,e2f,'r-','LineWidth',1.6,'DisplayName','fitted');
    xlabel('E, eV'); ylabel('\epsilon_2'); title('GaAs: \epsilon_2(E)'); legend('Location','best'); xlim([0.62 6.2]);
    saveas(f,fullfile(out_dir,'fit_eps2.png')); close(f);

    f=figure('Visible','off','Position',[100 100 1000 450]); hold on; grid on; box on;
    plot(lam_fine,ab,'b--','LineWidth',1.2,'DisplayName','published');
    plot(lam_fine,af,'r-','LineWidth',1.6,'DisplayName','fitted');
    xlabel('\lambda, nm'); ylabel('\alpha, cm^{-1}'); title('GaAs: \alpha(\lambda)');
    legend('Location','best'); xlim([200 2000]); set(gca,'YScale','log');
    saveas(f,fullfile(out_dir,'fit_alpha.png')); close(f);

    rn = nf-data.n; rk = kf-data.k;
    f=figure('Visible','off','Position',[100 100 1000 600]);
    subplot(2,1,1); plot(lam,rn,'o-','MarkerSize',3); grid on; ylabel('\Delta n'); xlabel('\lambda, nm'); title('Residuals n');
    subplot(2,1,2); plot(lam,rk,'o-','MarkerSize',3); grid on; ylabel('\Delta k'); xlabel('\lambda, nm'); title('Residuals k');
    saveas(f,fullfile(out_dir,'fit_residuals.png')); close(f);

    f=figure('Visible','off','Position',[100 100 1100 450]);
    x=1:numel(band_tbl); w=0.35;
    subplot(1,2,1); bar(x-w/2,[band_tbl.nMAE0]',w); hold on; bar(x+w/2,[band_tbl.nMAE]',w); grid on;
    set(gca,'XTick',x,'XTickLabel',band_names,'XTickLabelRotation',30); ylabel('n MAE'); legend({'published','fitted'},'Location','best'); title('n MAE by band');
    subplot(1,2,2); bar(x-w/2,[band_tbl.kMAE0]',w); hold on; bar(x+w/2,[band_tbl.kMAE]',w); grid on;
    set(gca,'XTick',x,'XTickLabel',band_names,'XTickLabelRotation',30); ylabel('k MAE'); legend({'published','fitted'},'Location','best'); title('k MAE by band');
    saveas(f,fullfile(out_dir,'fit_error_map.png')); close(f);

    [~,~,~,contrib]=adachi1989_epsilon(lam_fine,params);
    f=figure('Visible','off','Position',[100 100 1000 450]); hold on; grid on; box on;
    plot(Ef,contrib.E0(:,2),'LineWidth',1.2,'DisplayName','E0');
    plot(Ef,contrib.E0d0(:,2),'LineWidth',1.2,'DisplayName','E0+\Delta0');
    plot(Ef,contrib.E1(:,2),'LineWidth',1.2,'DisplayName','E1');
    plot(Ef,contrib.E2(:,2),'LineWidth',1.2,'DisplayName','E2/E0''');
    xlabel('E, eV'); ylabel('\epsilon_2 contribution'); title('\epsilon_2 contributions'); legend('Location','best'); xlim([0.62 6.2]);
    saveas(f,fullfile(out_dir,'fit_contributions.png')); close(f);

    if ~isempty(B.x)
        lam_s = [300 400 450 550 800 1200 1800];
        Sn = nan(numel(B.tune),numel(lam_s));
        Sk = nan(numel(B.tune),numel(lam_s));
        for i=1:numel(B.tune)
            x0=B.params.(B.tune{i});
            dp=max(abs(x0)*1e-3,1e-6);
            pp=params; pp.(B.tune{i})=x0+dp;
            pm=params; pm.(B.tune{i})=max(x0-dp,0);
            [e1p,e2p]=adachi1989_epsilon(lam_s,pp); [nnp,kkp]=adachi1989_nk(e1p,e2p);
            [e1m,e2m]=adachi1989_epsilon(lam_s,pm); [nnm,kkm]=adachi1989_nk(e1m,e2m);
            Sn(i,:)=((nnp-nnm)/(2*dp)).*(x0./max(abs((nnp+nnm)/2),0.05));
            Sk(i,:)=((kkp-kkm)/(2*dp)).*(x0./max(abs((kkp+kkm)/2),0.05));
        end
        f=figure('Visible','off','Position',[100 100 1000 700]);
        subplot(2,1,1); imagesc(Sn); colorbar; title('Relative sensitivity of n');
        set(gca,'YTick',1:numel(B.tune),'YTickLabel',B.tune,'XTick',1:numel(lam_s), ...
            'XTickLabel',arrayfun(@(x)sprintf('%d',x),lam_s,'UniformOutput',false));
        xlabel('\lambda, nm');
        subplot(2,1,2); imagesc(Sk); colorbar; title('Relative sensitivity of k');
        set(gca,'YTick',1:numel(B.tune),'YTickLabel',B.tune,'XTick',1:numel(lam_s), ...
            'XTickLabel',arrayfun(@(x)sprintf('%d',x),lam_s,'UniformOutput',false));
        xlabel('\lambda, nm');
        saveas(f,fullfile(out_dir,'fit_sensitivity.png')); close(f);
    end

    if ~isempty(B.cv)
        f=figure('Visible','off','Position',[100 100 900 400]);
        x=1:numel(B.cv.test_nRMSE);
        bar(x,[B.cv.test_nRMSE B.cv.test_kRMSE]); hold on;
        plot(x,B.cv.train_nRMSE,'ko-','LineWidth',1.2); plot(x,B.cv.train_kRMSE,'ks-','LineWidth',1.2);
        grid on; xlabel('fold'); ylabel('RMSE'); title('5-fold CV (interleaved, interpolation)');
        legend({'test n','test k','train n','train k'},'Location','best');
        saveas(f,fullfile(out_dir,'fit_cv_interp.png')); close(f);
    end
    if ~isempty(B.cv_block)
        f=figure('Visible','off','Position',[100 100 900 400]);
        x=1:numel(B.cv_block.test_nRMSE);
        bar(x,[B.cv_block.test_nRMSE B.cv_block.test_kRMSE]); hold on;
        plot(x,B.cv_block.train_nRMSE,'ko-','LineWidth',1.2); plot(x,B.cv_block.train_kRMSE,'ks-','LineWidth',1.2);
        grid on; xlabel('block'); ylabel('RMSE'); title('5-block CV (contiguous, held-out region)');
        legend({'test n','test k','train n','train k'},'Location','best');
        saveas(f,fullfile(out_dir,'fit_cv_block.png')); close(f);
    end

    f=figure('Visible','off','Position',[100 100 1000 450]); hold on; grid on; box on;
    x=1:numel(stages);
    bar(x-0.18,interp_score,0.36,'FaceColor',[0.2 0.4 0.8]);
    bar(x+0.18,block_score,0.36,'FaceColor',[0.85 0.45 0.2]);
    plot(x,combined_score,'ko-','LineWidth',1.6);
    set(gca,'XTick',x,'XTickLabel',{stages.name},'XTickLabelRotation',25);
    ylabel('sum of test RMSE (n+k)'); title('Model selection: interpolation vs held-out region');
    legend({'interleaved CV','contiguous-block CV','combined'},'Location','best');
    saveas(f,fullfile(out_dir,'fit_model_selection.png')); close(f);

    f=figure('Visible','off','Position',[100 100 1000 450]); hold on; grid on; box on;
    names = B.tune; vals = zeros(size(names));
    for i=1:numel(names), vals(i)=B.params.(names{i})/params0.(names{i}); end
    bar(vals); set(gca,'XTick',1:numel(names),'XTickLabel',names);
    ylabel('fitted / published'); title('Parameter ratios'); yline(1,'k--');
    saveas(f,fullfile(out_dir,'fit_parameter_ratios.png')); close(f);
end
