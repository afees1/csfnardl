*! version 1.0.0  27dec2026
*! Author: Afees Salisu, Centre for Econometrics and Applied Research (CEAR), Ibadan, Nigeria
*! Email: aa.salisu@cear.org.ng
*! Cross-Sectionally Augmented Fourier Nonlinear Panel ARDL (MG, PMG)

program define csfnardl, eclass sortpreserve
    version 15.0
    syntax varlist(min=2 numeric ts fv) [if] [in] , ///
        ASYM(varlist numeric)                      ///
        [                                          ///
        ESTimator(string)                          ///
        Lags(integer 1)                            ///
        CSAlags(integer 2)                         ///
        GLOBAL(varname numeric)                    ///
        FOURier(real 1.5)                          ///
        KMIN(real 0.5)                             ///
        KMAX(real 5.0)                             ///
        KSTEP(real 0.1)                            ///
        CUMULative                                 ///
        AUTOLag                                    ///
        AUTOFourier                                ///
        MAXLag(integer 3)                          ///
        IC(string)                                 ///
        BOOTstrap(integer 0)                       ///
        BOOTType(string)                           ///
        SEED(integer 12345)                        ///
        DMPlot                                     ///
        HORizon(integer 20)                        ///
        DMGraph(string)                            ///
        EXPORTUnit(string)                         ///
        REPLACE                                    ///
        LEVEL(cilevel)                             ///
        ]

    // 1. Check Panel Structure
    capture xtset
    if _rc != 0 {
        di as err "Data must be xtset prior to running csfnardl."
        exit 198
    }
    local ivar `r(panelvar)'
    local tvar `r(timevar)'

    // 2. Validate Options
    if "`estimator'" == "" local estimator "mg"
    local estimator = lower("`estimator'")
    if !inlist("`estimator'", "mg", "pmg") {
        di as err "estimator() must be one of: mg or pmg"
        exit 198
    }

    if "`ic'" == "" local ic "ssr"
    local ic = lower("`ic'")
    if !inlist("`ic'", "aic", "bic", "ssr") {
        di as err "ic() must be one of: aic, bic, or ssr"
        exit 198
    }

    if "`boottype'" == "" local boottype "gaussian"
    local boottype = lower("`boottype'")
    if !inlist("`boottype'", "gaussian", "rademacher") {
        di as err "boottype() must be one of: gaussian or rademacher"
        exit 198
    }

    if `fourier' < 0 | `fourier' > 10 {
        di as err "fourier() frequency k must be between 0 and 10."
        exit 198
    }

    if `kmin' <= 0 | `kmax' < `kmin' | `kstep' <= 0 {
        di as err "Invalid Fourier grid parameters: ensure 0 < kmin <= kmax and kstep > 0."
        exit 198
    }

    if `maxlag' < 1 | `maxlag' > 8 {
        di as err "maxlag() must be between 1 and 8."
        exit 198
    }

    if `horizon' < 2 | `horizon' > 100 {
        di as err "horizon() must be between 2 and 100."
        exit 198
    }

    if "`dmgraph'" != "" {
        local dmplot "dmplot"
        if "`replace'" == "" {
            capture confirm file "`dmgraph'"
            if _rc == 0 {
                di as err "File `dmgraph' already exists. Specify replace to overwrite."
                exit 602
            }
        }
    }

    if "`exportunit'" != "" {
        local ext_ok = 0
        if regexm(lower("`exportunit'"), "\.xlsx$") local ext_ok = 1
        if regexm(lower("`exportunit'"), "\.docx$") local ext_ok = 1
        if !`ext_ok' {
            di as err "exportunit() filename must end with .xlsx or .docx"
            exit 198
        }
        if "`replace'" == "" {
            capture confirm file "`exportunit'"
            if _rc == 0 {
                di as err "File `exportunit' already exists. Specify replace to overwrite."
                exit 602
            }
        }
    }

    marksample touse
    gettoken depvar indepvars : varlist

    // Verify asym variables are in indepvars
    foreach v of local asym {
        local inlist : list v in indepvars
        if !`inlist' {
            di as err "Variable `v' in asym() must also be listed in the main varlist."
            exit 198
        }
    }

    // Verify global() factor is not already in varlist
    if "`global'" != "" {
        foreach g of local global {
            local in_main : list g in varlist
            if `in_main' {
                di as err "Variable `g' in global() cannot also appear in varlist."
                exit 198
            }
        }
    }

    local symvars : list indepvars - asym

    // 3. Construct Time Index & Asymmetric Partial Sum Decompositions (Aligned with R)
    tempvar t_index T_max
    qui sort `ivar' `tvar'
    qui by `ivar': gen double `t_index' = _n if `touse'
    qui by `ivar': egen double `T_max' = max(`t_index') if `touse'

    local decomp_vars ""
    local decomp_names ""
    foreach v of local asym {
        tempvar dv dv_pos dv_neg v_pos v_neg
        qui by `ivar': gen double `dv' = D.`v' if `touse'
        qui gen double `dv_pos' = cond(missing(`dv'), 0, max(`dv', 0)) if `touse'
        qui gen double `dv_neg' = cond(missing(`dv'), 0, min(`dv', 0)) if `touse'
        qui by `ivar': gen double `v_pos' = sum(`dv_pos') if `touse'
        qui by `ivar': gen double `v_neg' = sum(`dv_neg') if `touse'

        local decomp_vars "`decomp_vars' `v_pos' `v_neg'"
        local decomp_names "`decomp_names' `v'_pos `v'_neg"
    }

    local all_x "`symvars' `decomp_vars'"
    local all_x_names "`symvars' `decomp_names'"

    // Base Level & First-Difference Terms
    tempvar dy ly
    qui sort `ivar' `tvar'
    qui by `ivar': gen double `dy' = D.`depvar' if `touse'
    qui by `ivar': gen double `ly' = L.`depvar' if `touse'

    local lr_x ""
    foreach v of local all_x {
        tempvar l_`v'
        qui by `ivar': gen double `l_`v'' = L.`v' if `touse'
        local lr_x "`lr_x' `l_`v''"
    }

    // 4. Construct Cross-Sectional Averages (LOO for y, Full-Sample for x)
    local csa_y_vars ""
    local csa_x_vars ""

    // Leave-One-Out (LOO) Cross-Sectional Averages for y_{t-1} and \Delta y_{t-l}
    tempvar sum_ly cnt_ly loo_ly
    qui bys `tvar': egen double `sum_ly' = total(`ly') if `touse'
    qui bys `tvar': egen double `cnt_ly' = count(`ly') if `touse'
    qui sort `ivar' `tvar'
    qui gen double `loo_ly' = (`sum_ly' - `ly') / (`cnt_ly' - 1) if `touse' & `cnt_ly' > 1
    local csa_y_vars "`csa_y_vars' `loo_ly'"

    if `csalags' > 0 {
        tempvar sum_dy cnt_dy loo_dy
        qui bys `tvar': egen double `sum_dy' = total(`dy') if `touse'
        qui bys `tvar': egen double `cnt_dy' = count(`dy') if `touse'
        qui sort `ivar' `tvar'
        qui gen double `loo_dy' = (`sum_dy' - `dy') / (`cnt_dy' - 1) if `touse' & `cnt_dy' > 1
        forvalues l = 1/`csalags' {
            tempvar l_loo_dy_`l'
            qui by `ivar': gen double `l_loo_dy_`l'' = L`l'.`loo_dy' if `touse'
            local csa_y_vars "`csa_y_vars' `l_loo_dy_`l''"
        }
    }

    // Full-Sample Cross-Sectional Averages for x_{t-1} and \Delta x_{t-l}
    foreach v of local all_x {
        tempvar lv dv m_lv m_dv
        qui by `ivar': gen double `lv' = L.`v' if `touse'
        qui by `ivar': gen double `dv' = D.`v' if `touse'
        qui bys `tvar': egen double `m_lv' = mean(`lv') if `touse'
        qui bys `tvar': egen double `m_dv' = mean(`dv') if `touse'
        qui sort `ivar' `tvar'
        local csa_x_vars "`csa_x_vars' `m_lv' `m_dv'"
        if `csalags' > 0 {
            forvalues l = 1/`csalags' {
                tempvar lm_dv_`l'
                qui by `ivar': gen double `lm_dv_`l'' = L`l'.`m_dv' if `touse'
                local csa_x_vars "`csa_x_vars' `lm_dv_`l''"
            }
        }
    }

    // Integrate Observable Global Factor alongside CSA vectors if provided
    if "`global'" != "" {
        tempvar g_var
        qui gen double `g_var' = `global' if `touse'
        local csa_x_vars "`csa_x_vars' `g_var'"
        if `csalags' > 0 {
            forvalues l = 1/`csalags' {
                tempvar lg_var_`l'
                qui by `ivar': gen double `lg_var_`l'' = L`l'.`g_var' if `touse'
                local csa_x_vars "`csa_x_vars' `lg_var_`l''"
            }
        }
    }

    local csa_vars "`csa_y_vars' `csa_x_vars'"

    // 5. Automatic Lag and/or Fractional Fourier Frequency Grid Search
    if "`autolag'" != "" | "`autofourier'" != "" {
        local p_min = cond("`autolag'" != "", 1, `lags')
        local p_max = cond("`autolag'" != "", `maxlag', `lags')

        local k_list ""
        if "`autofourier'" != "" {
            if "`cumulative'" != "" {
                local kmax_int = floor(`kmax')
                forvalues kf = 1/`kmax_int' {
                    local k_list "`k_list' `kf'"
                }
            }
            else {
                local n_steps = round((`kmax' - `kmin') / `kstep')
                forvalues s = 0/`n_steps' {
                    local kval = round(`kmin' + `s' * `kstep', 0.0001)
                    local k_list "`k_list' `kval'"
                }
            }
        }
        else {
            local k_list "`fourier'"
        }

        tempvar touse_grid
        qui gen byte `touse_grid' = `touse'
        local max_sr_check "`dy' `ly' `lr_x' `csa_vars'"
        forvalues l = 1/`p_max' {
            if `l' < `p_max' {
                tempvar chk_dy_`l'
                qui by `ivar': gen double `chk_dy_`l'' = L`l'.`dy' if `touse'
                local max_sr_check "`max_sr_check' `chk_dy_`l''"
            }
        }
        foreach v of local all_x {
            forvalues l = 0/`p_max' {
                tempvar chk_dx_`v'_`l'
                if `l' == 0 {
                    qui by `ivar': gen double `chk_dx_`v'_`l'' = D.`v' if `touse'
                }
                else {
                    qui by `ivar': gen double `chk_dx_`v'_`l'' = L`l'.D.`v' if `touse'
                }
                local max_sr_check "`max_sr_check' `chk_dx_`v'_`l''"
            }
        }
        markout `touse_grid' `max_sr_check'
        qui levelsof `ivar' if `touse_grid', local(grid_panels)

        di as text _n "Running Grid Search for Optimal Lag / Fourier Frequency (" upper("`ic'") ")..."
        local best_crit = .
        local best_p = `lags'
        local best_k = `fourier'

        forvalues p_cand = `p_min'/`p_max' {
            local cand_sry ""
            if `p_cand' > 1 {
                local pm1 = `p_cand' - 1
                forvalues l = 1/`pm1' {
                    tempvar cdy_`l'
                    qui by `ivar': gen double `cdy_`l'' = L`l'.`dy' if `touse_grid'
                    local cand_sry "`cand_sry' `cdy_`l''"
                }
            }
            local cand_srx ""
            foreach v of local all_x {
                forvalues l = 0/`p_cand' {
                    tempvar cdx_`v'_`l'
                    if `l' == 0 {
                        qui by `ivar': gen double `cdx_`v'_`l'' = D.`v' if `touse_grid'
                    }
                    else {
                        qui by `ivar': gen double `cdx_`v'_`l'' = L`l'.D.`v' if `touse_grid'
                    }
                    local cand_srx "`cand_srx' `cdx_`v'_`l''"
                }
            }

            foreach k_cand of local k_list {
                local cand_f ""
                if `k_cand' > 0 {
                    if "`cumulative'" != "" {
                        forvalues kf = 1/`k_cand' {
                            tempvar csin`kf' ccos`kf'
                            qui gen double `csin`kf'' = sin(2 * _pi * `kf' * `t_index' / `T_max') if `touse_grid'
                            qui gen double `ccos`kf'' = cos(2 * _pi * `kf' * `t_index' / `T_max') if `touse_grid'
                            local cand_f "`cand_f' `csin`kf'' `ccos`kf''"
                        }
                    }
                    else {
                        tempvar csin1 ccos1
                        qui gen double `csin1' = sin(2 * _pi * `k_cand' * `t_index' / `T_max') if `touse_grid'
                        qui gen double `ccos1' = cos(2 * _pi * `k_cand' * `t_index' / `T_max') if `touse_grid'
                        local cand_f "`csin1' `ccos1'"
                    }
                }

                local sum_crit = 0
                local valid_units = 0
                foreach id of local grid_panels {
                    capture qui regress `dy' `ly' `lr_x' `cand_sry' `cand_srx' `cand_f' `csa_vars' if `ivar' == `id' & `touse_grid'
                    if _rc == 0 & e(N) > (e(df_m) + 2) {
                        if "`ic'" == "ssr" {
                            local unit_crit = e(rss)
                        }
                        else {
                            qui estat ic
                            tempname ic_mat
                            matrix `ic_mat' = r(S)
                            local unit_crit = cond("`ic'" == "aic", `ic_mat'[1, 5], `ic_mat'[1, 6])
                        }
                        local sum_crit = `sum_crit' + `unit_crit'
                        local ++valid_units
                    }
                }
                if `valid_units' > 0 {
                    local metric = cond("`ic'" == "ssr", `sum_crit', `sum_crit' / `valid_units')
                    if `metric' < `best_crit' {
                        local best_crit = `metric'
                        local best_p = `p_cand'
                        local best_k = `k_cand'
                    }
                }
                if "`cand_f'" != "" drop `cand_f'
            }
            if "`cand_sry'" != "" drop `cand_sry'
            if "`cand_srx'" != "" drop `cand_srx'
        }
        local lags = `best_p'
        local fourier = `best_k'
        di as text "Selected Optimal Specification: " as res "lags(`lags'), fourier(`fourier') " as text "[" upper("`ic'") " = " as res %9.4f `best_crit' as text "]"
    }

    // 6. Build Final Fourier & ARDL Short-Run Regressors
    local fourier_vars ""
    if `fourier' > 0 {
        if "`cumulative'" != "" {
            forvalues k = 1/`fourier' {
                tempvar sin`k' cos`k'
                qui gen double `sin`k'' = sin(2 * _pi * `k' * `t_index' / `T_max') if `touse'
                qui gen double `cos`k'' = cos(2 * _pi * `k' * `t_index' / `T_max') if `touse'
                local fourier_vars "`fourier_vars' `sin`k'' `cos`k''"
            }
        }
        else {
            tempvar sin1 cos1
            qui gen double `sin1' = sin(2 * _pi * `fourier' * `t_index' / `T_max') if `touse'
            qui gen double `cos1' = cos(2 * _pi * `fourier' * `t_index' / `T_max') if `touse'
            local fourier_vars "`sin1' `cos1'"
        }
    }

    local sr_y ""
    local sr_y_names ""
    if `lags' > 1 {
        local p_minus = `lags' - 1
        forvalues l = 1/`p_minus' {
            tempvar dy_`l'
            qui by `ivar': gen double `dy_`l'' = L`l'.`dy' if `touse'
            local sr_y "`sr_y' `dy_`l''"
            local sr_y_names "`sr_y_names' LD`l'_`depvar'"
        }
    }

    local sr_x ""
    local sr_x_names ""
    local x_idx = 1
    foreach v of local all_x {
        local vname : word `x_idx' of `all_x_names'
        forvalues l = 0/`lags' {
            tempvar d_`v'_`l'
            if `l' == 0 {
                qui by `ivar': gen double `d_`v'_`l'' = D.`v' if `touse'
                local sr_x_names "`sr_x_names' D_`vname'"
            }
            else {
                qui by `ivar': gen double `d_`v'_`l'' = L`l'.D.`v' if `touse'
                local sr_x_names "`sr_x_names' LD`l'_`vname'"
            }
            local sr_x "`sr_x' `d_`v'_`l''"
        }
        local ++x_idx
    }

    // Update estimation sample after lags
    markout `touse' `dy' `ly' `lr_x' `sr_y' `sr_x' `csa_vars' `fourier_vars'
    qui levelsof `ivar' if `touse', local(panels)
    local N_g : word count `panels'
    if `N_g' < 2 {
        di as err "Insufficient cross-sectional units after accounting for lags."
        exit 2001
    }

    // 7. Core Estimation Engine (Long-Run + Short-Run Parameters)
    tempname b_est V_est b_mg_mat se_mg_mat V_unit
    local k_lr : word count `all_x'
    local k_sry : word count `sr_y'
    local k_srx : word count `sr_x'
    local total_params = `k_lr' + 1 + `k_sry' + `k_srx'

    local k_fourier : word count `fourier_vars'
    local k_csa : word count `csa_vars'
    local unit_k = `total_params' + `k_fourier' + `k_csa' + 1

    local min_T = .
    foreach id of local panels {
        qui count if `ivar' == `id' & `touse'
        if r(N) < `min_T' local min_T = r(N)
    }

    if `min_T' <= `unit_k' {
        di as err "Insufficient time periods (min T = `min_T') per unit to estimate `unit_k' unit-level parameters."
        di as err "Reduce lags(), csalags(), or regressors."
        exit 2001
    }

    di as text _n "Estimating Cross-Sectionally Augmented Fourier NARDL (" upper("`estimator'") ")..."

    matrix `b_mg_mat' = J(`N_g', `total_params', .)
    matrix `se_mg_mat' = J(`N_g', `total_params', .)

    local i = 1
    foreach id of local panels {
        qui regress `dy' `ly' `lr_x' `sr_y' `sr_x' `fourier_vars' `csa_vars' if `ivar' == `id' & `touse'
        scalar ect_i = _b[`ly']
        local se_ect_i = _se[`ly']
        if abs(ect_i) < 1e-6 | `se_ect_i' == 0 {
            di as err "Error: Speed of adjustment (ECT) is zero or collinear for panel unit `id'."
            exit 498
        }
        matrix `V_unit' = e(V)

        // Long-run coefficients: theta = -beta / phi (with Delta-method SE)
        local j = 1
        foreach v of local lr_x {
            local b_v = _b[`v']
            local v_idx = `j' + 1
            local var_phi = `V_unit'[1, 1]
            local var_bv  = `V_unit'[`v_idx', `v_idx']
            local cov_pb  = `V_unit'[1, `v_idx']
            local d_phi   = `b_v' / (ect_i^2)
            local d_bv    = -1 / ect_i
            local var_th  = (`d_phi'^2)*`var_phi' + (`d_bv'^2)*`var_bv' + 2*`d_phi'*`d_bv'*`cov_pb'

            matrix `b_mg_mat'[`i', `j'] = -`b_v' / ect_i
            matrix `se_mg_mat'[`i', `j'] = sqrt(max(`var_th', 0))
            local ++j
        }
        // Short-run coefficients: ECT, sr_y, sr_x
        matrix `b_mg_mat'[`i', `j'] = ect_i
        matrix `se_mg_mat'[`i', `j'] = `se_ect_i'
        local ++j
        foreach v of local sr_y {
            matrix `b_mg_mat'[`i', `j'] = _b[`v']
            matrix `se_mg_mat'[`i', `j'] = _se[`v']
            local ++j
        }
        foreach v of local sr_x {
            matrix `b_mg_mat'[`i', `j'] = _b[`v']
            matrix `se_mg_mat'[`i', `j'] = _se[`v']
            local ++j
        }
        local ++i
    }

    if "`estimator'" == "mg" {
        mata: st_matrix("`b_est'", mean(st_matrix("`b_mg_mat'")))
        mata: B = st_matrix("`b_mg_mat'"); N = rows(B); M = mean(B); D = B :- M; V = (D' * D) / (N * (N - 1)); st_matrix("`V_est'", V)
    }
    else if "`estimator'" == "pmg" {
        tempname theta_init theta_new V_lr_pmg b_pmg_sr
        matrix `theta_init' = J(1, `k_lr', 0)
        mata: B = st_matrix("`b_mg_mat'"); st_matrix("`theta_init'", mean(B[., 1..`k_lr']))

        tempvar ect_term phi_i y_star y_tilde ry rx
        qui gen double `ect_term' = .
        qui gen double `phi_i' = .
        qui gen double `y_star' = .
        qui gen double `y_tilde' = .

        local w_lr_x ""
        local x_tilde_list ""
        local w_idx = 1
        foreach v of local lr_x {
            tempvar w_v_`w_idx' xt_v_`w_idx'
            qui gen double `w_v_`w_idx'' = .
            qui gen double `xt_v_`w_idx'' = .
            local w_lr_x "`w_lr_x' `w_v_`w_idx''"
            local x_tilde_list "`x_tilde_list' `xt_v_`w_idx''"
            local ++w_idx
        }

        local diff = 1
        local iter = 0
        while `diff' > 1e-6 & `iter' < 100 {
            local ++iter
            qui replace `ect_term' = `ly' if `touse'
            local j = 1
            foreach v of local lr_x {
                qui replace `ect_term' = `ect_term' - `theta_init'[1, `j'] * `v' if `touse'
                local ++j
            }

            qui replace `phi_i' = .
            foreach id of local panels {
                qui regress `dy' `ect_term' `sr_y' `sr_x' `fourier_vars' `csa_vars' if `ivar' == `id' & `touse'
                qui replace `phi_i' = _b[`ect_term'] if `ivar' == `id' & `touse'
            }

            qui replace `y_star' = `dy' - `phi_i' * `ly' if `touse'
            local k_idx = 1
            foreach v of local lr_x {
                local w_target : word `k_idx' of `w_lr_x'
                qui replace `w_target' = -`phi_i' * `v' if `touse'
                local ++k_idx
            }

            qui replace `y_tilde' = .
            foreach xt_v of local x_tilde_list {
                qui replace `xt_v' = .
            }

            foreach id of local panels {
                qui regress `y_star' `sr_y' `sr_x' `fourier_vars' `csa_vars' if `ivar' == `id' & `touse'
                capture drop `ry'
                qui predict double `ry' if `ivar' == `id' & `touse', residuals
                qui replace `y_tilde' = `ry' if `ivar' == `id' & `touse'

                local k_idx = 1
                foreach v of local w_lr_x {
                    local target_xt : word `k_idx' of `x_tilde_list'
                    qui regress `v' `sr_y' `sr_x' `fourier_vars' `csa_vars' if `ivar' == `id' & `touse'
                    capture drop `rx'
                    qui predict double `rx' if `ivar' == `id' & `touse', residuals
                    qui replace `target_xt' = `rx' if `ivar' == `id' & `touse'
                    local ++k_idx
                }
            }

            qui regress `y_tilde' `x_tilde_list' if `touse', noconstant
            matrix `theta_new' = e(b)
            mata: st_local("diff", strofreal(max(abs(st_matrix("`theta_new'") - st_matrix("`theta_init'")))))
            matrix `theta_init' = `theta_new'
        }

        matrix `V_lr_pmg' = e(V)

        // Final unit-specific short-run coefficients conditional on pooled theta
        local k_sr_keep = `k_sry' + `k_srx'
        local k_sr_all = 1 + `k_sr_keep'
        matrix `b_pmg_sr' = J(`N_g', `k_sr_all', .)
        qui replace `ect_term' = `ly' if `touse'
        local j = 1
        foreach v of local lr_x {
            qui replace `ect_term' = `ect_term' - `theta_init'[1, `j'] * `v' if `touse'
            local ++j
        }
        local i = 1
        foreach id of local panels {
            qui regress `dy' `ect_term' `sr_y' `sr_x' `fourier_vars' `csa_vars' if `ivar' == `id' & `touse'
            matrix `b_pmg_sr'[`i', 1] = _b[`ect_term']
            matrix `b_mg_mat'[`i', `k_lr' + 1] = _b[`ect_term']
            matrix `se_mg_mat'[`i', `k_lr' + 1] = _se[`ect_term']
            local s_idx = 2
            foreach v of local sr_y {
                matrix `b_pmg_sr'[`i', `s_idx'] = _b[`v']
                matrix `b_mg_mat'[`i', `k_lr' + `s_idx'] = _b[`v']
                matrix `se_mg_mat'[`i', `k_lr' + `s_idx'] = _se[`v']
                local ++s_idx
            }
            foreach v of local sr_x {
                matrix `b_pmg_sr'[`i', `s_idx'] = _b[`v']
                matrix `b_mg_mat'[`i', `k_lr' + `s_idx'] = _b[`v']
                matrix `se_mg_mat'[`i', `k_lr' + `s_idx'] = _se[`v']
                local ++s_idx
            }
            forvalues l_idx = 1/`k_lr' {
                matrix `b_mg_mat'[`i', `l_idx'] = `theta_init'[1, `l_idx']
                matrix `se_mg_mat'[`i', `l_idx'] = sqrt(`V_lr_pmg'[`l_idx', `l_idx'])
            }
            local ++i
        }

        mata: B_sr = st_matrix("`b_pmg_sr'"); N = rows(B_sr); M_sr = mean(B_sr); D_sr = B_sr :- M_sr; V_sr = (D_sr' * D_sr) / (N * (N - 1)); ///
              th = st_matrix("`theta_init'"); V_lr = st_matrix("`V_lr_pmg'"); ///
              st_matrix("`b_est'", (th, M_sr)); ///
              V_full = J(cols(th) + cols(M_sr), cols(th) + cols(M_sr), 0); ///
              V_full[1..cols(th), 1..cols(th)] = V_lr; ///
              V_full[(cols(th)+1)..rows(V_full), (cols(th)+1)..cols(V_full)] = V_sr; ///
              st_matrix("`V_est'", V_full)
    }

    // 8. Build Multi-Equation Labels
    local eq_names ""
    local col_names ""
    local plain_names ""
    foreach v of local all_x_names {
        local eq_names "`eq_names' Long_Run"
        local col_names "`col_names' `v'"
        local plain_names "`plain_names' LR_`v'"
    }
    local eq_names "`eq_names' Short_Run"
    local col_names "`col_names' ECT"
    local plain_names "`plain_names' SR_ECT"

    foreach v of local sr_y_names {
        local eq_names "`eq_names' Short_Run"
        local col_names "`col_names' `v'"
        local plain_names "`plain_names' SR_`v'"
    }
    foreach v of local sr_x_names {
        local eq_names "`eq_names' Short_Run"
        local col_names "`col_names' `v'"
        local plain_names "`plain_names' SR_`v'"
    }

    matrix coleq `b_est' = `eq_names'
    matrix colnames `b_est' = `col_names'
    matrix coleq `V_est' = `eq_names'
    matrix colnames `V_est' = `col_names'
    matrix roweq `V_est' = `eq_names'
    matrix rownames `V_est' = `col_names'

    local unit_labels ""
    local vlab : value label `ivar'
    foreach id of local panels {
        if "`vlab'" != "" {
            local lbl : label `vlab' `id'
            local lbl = subinstr("`lbl'", " ", "_", .)
            local lbl = subinstr("`lbl'", ".", "", .)
            local unit_labels "`unit_labels' `lbl'"
        }
        else {
            local unit_labels "`unit_labels' Unit_`id'"
        }
    }
    matrix rownames `b_mg_mat' = `unit_labels'
    matrix colnames `b_mg_mat' = `plain_names'
    matrix rownames `se_mg_mat' = `unit_labels'
    matrix colnames `se_mg_mat' = `plain_names'

    // 9. Panel Diagnostic Statistics from R Script: supW (Fourier) & T_asym at k* (Asymmetry)
    local k_sym : word count `symvars'
    local n_asym : word count `asym'
    tempname r_diag_mat
    matrix `r_diag_mat' = J(`n_asym', 4, .)
    matrix rownames `r_diag_mat' = `asym'
    matrix colnames `r_diag_mat' = "supW_Fourier" "k_star" "T_asym" "P_boot_Tasym"

    local z_base "`ly' `lr_x' `sr_y' `sr_x' `csa_vars'"

    local a_idx = 1
    foreach v of local asym {
        local pos_idx = 1 + `k_sym' + 2 * (`a_idx' - 1) + 1
        local neg_idx = 1 + `k_sym' + 2 * (`a_idx' - 1) + 2

        mata: _csfnardl_r_stats( ///
            "`ivar'", "`tvar'", "`touse'", "`dy'", "`z_base'", ///
            "`t_index'", "`T_max'", `kmin', `kmax', `kstep', ///
            `pos_idx', `neg_idx', "`r_diag_mat'", `a_idx' ///
        )
        local ++a_idx
    }

    // 10. Panel Recursive Wild Bootstrap (Unrestricted SEs + Null-Imposed Restricted DGP for supW & T_asym)
    if `bootstrap' > 0 {
        set seed `seed'
        tempname boot_mat boot_diag
        matrix `boot_mat' = J(`bootstrap', `total_params', .)
        matrix `boot_diag' = J(`bootstrap', 1 + `n_asym', .)
        local k_sr_keep = `k_sry' + `k_srx'
        local boot_mode = cond("`boottype'" == "gaussian", 1, 2)
        local k_star_val = `r_diag_mat'[1, 2]

        // Fixed exogenous regressor block: [lr_x, sr_x, csa_x_vars]
        local z_exog "`lr_x' `sr_x' `csa_x_vars'"

        // Build Fourier terms at k* for restricted symmetry DGP
        tempvar sin_kstar cos_kstar
        qui gen double `sin_kstar' = sin(2 * _pi * `k_star_val' * `t_index' / `T_max') if `touse'
        qui gen double `cos_kstar' = cos(2 * _pi * `k_star_val' * `t_index' / `T_max') if `touse'
        local f_kstar_vars "`sin_kstar' `cos_kstar'"

        // 10A. Recursive Null-Imposed Restricted Wild Bootstrap for supW (H0: gamma1 = gamma2 = 0) and T_asym (H0: beta+ = beta-)
        mata: _csfnardl_recursive_null_boot( ///
            "`ivar'", "`tvar'", "`touse'", ///
            "`dy'", "`ly'", "`z_exog'", "`f_kstar_vars'", ///
            "`t_index'", "`T_max'", `kmin', `kmax', `kstep', ///
            `lags', `csalags', `k_sym', `n_asym', `boot_mode', ///
            "`boot_diag'", `bootstrap' ///
        )

        // 10B. Unrestricted Wild Bootstrap for Parameter SEs & Dynamic Multiplier Confidence Bands
        tempvar yhat_base resid_base yh res
        qui gen double `yhat_base'  = .
        qui gen double `resid_base' = .

        if "`estimator'" == "mg" {
            foreach id of local panels {
                qui regress `dy' `ly' `lr_x' `sr_y' `sr_x' `fourier_vars' `csa_vars' if `ivar' == `id' & `touse'
                capture drop `yh' `res'
                qui predict double `yh' if `ivar' == `id' & `touse', xb
                qui predict double `res' if `ivar' == `id' & `touse', residuals
                qui replace `yhat_base'  = `yh' if `ivar' == `id' & `touse'
                qui replace `resid_base' = `res' if `ivar' == `id' & `touse'
            }
            local x_mg_full "`ly' `lr_x' `sr_y' `sr_x' `fourier_vars' `csa_vars'"
            mata: _csfnardl_mg_boot( ///
                "`ivar'", "`tvar'", "`touse'", "`dy'", "`ly'", ///
                "`yhat_base'", "`resid_base'", "`x_mg_full'", ///
                `boot_mode', "`boot_mat'", ///
                `bootstrap', `k_lr', `k_sr_keep' ///
            )
        }
        else if "`estimator'" == "pmg" {
            tempvar ect_base
            qui gen double `ect_base' = `ly' if `touse'
            local j = 1
            foreach v of local lr_x {
                qui replace `ect_base' = `ect_base' - `b_est'[1, `j'] * `v' if `touse'
                local ++j
            }
            foreach id of local panels {
                qui regress `dy' `ect_base' `sr_y' `sr_x' `fourier_vars' `csa_vars' if `ivar' == `id' & `touse'
                capture drop `yh' `res'
                qui predict double `yh' if `ivar' == `id' & `touse', xb
                qui predict double `res' if `ivar' == `id' & `touse', residuals
                qui replace `yhat_base'  = `yh' if `ivar' == `id' & `touse'
                qui replace `resid_base' = `res' if `ivar' == `id' & `touse'
            }
            local z_vars "`sr_y' `sr_x' `fourier_vars' `csa_vars'"
            mata: _csfnardl_pmg_boot( ///
                "`ivar'", "`tvar'", "`touse'", ///
                "`yhat_base'", "`resid_base'", "`ly'", ///
                "`lr_x'", "`z_vars'", `boot_mode', ///
                "`b_est'", "`boot_mat'", ///
                `bootstrap', `k_lr', `k_sr_keep' ///
            )
        }

        tempname V_boot p_boot
        mata: BM = st_matrix("`boot_mat'"); b0 = st_matrix("`b_est'"); B_reps = rows(BM); M_boot = mean(BM); D_boot = BM :- M_boot; V_b = (D_boot' * D_boot) / (B_reps - 1); st_matrix("`V_boot'", V_b); ///
              p_vals = J(1, cols(BM), .); ///
              for (j=1; j<=cols(BM); j++) { centered = abs(BM[., j] :- M_boot[j]); p_vals[j] = (1 + sum(centered :>= abs(b0[j]))) / (1 + B_reps); }; ///
              st_matrix("`p_boot'", p_vals); ///
              BD = st_matrix("`boot_diag'"); RD = st_matrix("`r_diag_mat'"); ///
              supw_obs = RD[1, 1]; ///
              p_supw = (1 + sum(BD[., 1] :>= supw_obs)) / (1 + B_reps); ///
              st_local("p_supw_boot", strofreal(p_supw)); ///
              for (a=1; a<=rows(RD); a++) { ///
                  RD[a, 4] = (1 + sum(BD[., 1 + a] :>= RD[a, 3])) / (1 + B_reps); ///
              }; ///
              st_matrix("`r_diag_mat'", RD)

        matrix coleq `V_boot' = `eq_names'
        matrix colnames `V_boot' = `col_names'
        matrix roweq `V_boot' = `eq_names'
        matrix rownames `V_boot' = `col_names'
        matrix coleq `p_boot' = `eq_names'
        matrix colnames `p_boot' = `col_names'
        matrix `V_est' = `V_boot'
    }

    // 11. Compute Asymmetric Dynamic Multipliers (Shin et al., 2014)
    local H1 = `horizon' + 1
    local alpha_tail = (100 - `level') / 200
    local lo_pct = `alpha_tail' * 100
    local hi_pct = (1 - `alpha_tail') * 100

    local a_idx = 1
    foreach v of local asym {
        local pos_lr_col = `k_sym' + 2 * (`a_idx' - 1) + 1
        local neg_lr_col = `k_sym' + 2 * (`a_idx' - 1) + 2
        local ect_col    = `k_lr' + 1
        local sry_start  = `k_lr' + 2
        local srx_pos_start = `k_lr' + 1 + `k_sry' + (`pos_lr_col' - 1) * (`lags' + 1) + 1
        local srx_neg_start = `k_lr' + 1 + `k_sry' + (`neg_lr_col' - 1) * (`lags' + 1) + 1

        tempname dm_`v'
        matrix `dm_`v'' = J(`H1', 6, .)
        matrix colnames `dm_`v'' = "Horizon" "DM_Pos" "DM_Neg" "DM_Diff" "CI_Low" "CI_High"

        mata: ///
            H = `horizon'; p = `lags'; est = "`estimator'"; ///
            pos_lr_c = `pos_lr_col'; neg_lr_c = `neg_lr_col'; ect_c = `ect_col'; ///
            sry_s = `sry_start'; srx_p_s = `srx_pos_start'; srx_n_s = `srx_neg_start'; ///
            if (est == "mg") { B_in = st_matrix("`b_mg_mat'"); } else { B_in = st_matrix("`b_est'"); } ///
            DM_pos_units = J(rows(B_in), H+1, 0); ///
            DM_neg_units = J(rows(B_in), H+1, 0); ///
            for (u=1; u<=rows(B_in); u++) { ///
                b = B_in[u, .]; ///
                phi = b[ect_c]; ///
                beta_p = -phi * b[pos_lr_c]; ///
                beta_n = -phi * b[neg_lr_c]; ///
                lam = (p > 1 ? b[sry_s..(sry_s + p - 2)] : J(1, 0, 0)); ///
                pi_p = b[srx_p_s..(srx_p_s + p)]; ///
                pi_n = b[srx_n_s..(srx_n_s + p)]; ///
                a_lag = J(1, p, 0); ///
                a_lag[1] = 1 + phi + (p > 1 ? lam[1] : 0); ///
                if (p > 2) { for (j=2; j<=p-1; j++) a_lag[j] = lam[j] - lam[j-1]; } ///
                if (p > 1) a_lag[p] = -lam[p-1]; ///
                th_p = J(1, p+1, 0); th_n = J(1, p+1, 0); ///
                th_p[1] = pi_p[1]; th_n[1] = pi_n[1]; ///
                if (p >= 1) { th_p[2] = beta_p + pi_p[2] - pi_p[1]; th_n[2] = beta_n + pi_n[2] - pi_n[1]; } ///
                if (p >= 2) { for (j=2; j<=p; j++) { th_p[j+1] = pi_p[j+1] - pi_p[j]; th_n[j+1] = pi_n[j+1] - pi_n[j]; } } ///
                psi_p = J(1, H+1, 0); psi_n = J(1, H+1, 0); ///
                for (h=0; h<=H; h++) { ///
                    sp = (h <= p ? th_p[h+1] : 0); ///
                    sn = (h <= p ? th_n[h+1] : 0); ///
                    max_j = (h < p ? h : p); ///
                    for (j=1; j<=max_j; j++) { sp = sp + a_lag[j] * psi_p[h - j + 1]; sn = sn + a_lag[j] * psi_n[h - j + 1]; } ///
                    psi_p[h+1] = sp; psi_n[h+1] = sn; ///
                } ///
                DM_pos_units[u, .] = runningsum(psi_p); ///
                DM_neg_units[u, .] = runningsum(psi_n); ///
            } ///
            dm_p = mean(DM_pos_units)'; dm_n = mean(DM_neg_units)'; dm_d = dm_p - dm_n; ///
            OUT = (0::H), dm_p, dm_n, dm_d, J(H+1, 2, .); ///
            if (`bootstrap' > 0) { ///
                BM = st_matrix("`boot_mat'"); B_reps = rows(BM); DM_diff_boot = J(B_reps, H+1, 0); ///
                for (r=1; r<=B_reps; r++) { ///
                    b = BM[r, .]; phi = b[ect_c]; beta_p = -phi * b[pos_lr_c]; beta_n = -phi * b[neg_lr_c]; ///
                    lam = (p > 1 ? b[sry_s..(sry_s + p - 2)] : J(1, 0, 0)); ///
                    pi_p = b[srx_p_s..(srx_p_s + p)]; pi_n = b[srx_n_s..(srx_n_s + p)]; ///
                    a_lag = J(1, p, 0); a_lag[1] = 1 + phi + (p > 1 ? lam[1] : 0); ///
                    if (p > 2) { for (j=2; j<=p-1; j++) a_lag[j] = lam[j] - lam[j-1]; } ///
                    if (p > 1) a_lag[p] = -lam[p-1]; ///
                    th_p = J(1, p+1, 0); th_n = J(1, p+1, 0); th_p[1] = pi_p[1]; th_n[1] = pi_n[1]; ///
                    if (p >= 1) { th_p[2] = beta_p + pi_p[2] - pi_p[1]; th_n[2] = beta_n + pi_n[2] - pi_n[1]; } ///
                    if (p >= 2) { for (j=2; j<=p; j++) { th_p[j+1] = pi_p[j+1] - pi_p[j]; th_n[j+1] = pi_n[j+1] - pi_n[j]; } } ///
                    psi_p = J(1, H+1, 0); psi_n = J(1, H+1, 0); ///
                    for (h=0; h<=H; h++) { ///
                        sp = (h <= p ? th_p[h+1] : 0); sn = (h <= p ? th_n[h+1] : 0); max_j = (h < p ? h : p); ///
                        for (j=1; j<=max_j; j++) { sp = sp + a_lag[j] * psi_p[h - j + 1]; sn = sn + a_lag[j] * psi_n[h - j + 1]; } ///
                        psi_p[h+1] = sp; psi_n[h+1] = sn; ///
                    } ///
                    DM_diff_boot[r, .] = runningsum(psi_p) - runningsum(psi_n); ///
                } ///
                lo_idx = max((1, floor((`lo_pct'/100) * B_reps))); ///
                hi_idx = min((B_reps, ceil((`hi_pct'/100) * B_reps))); ///
                for (h=1; h<=H+1; h++) { col_s = sort(DM_diff_boot[., h], 1); OUT[h, 5] = col_s[lo_idx]; OUT[h, 6] = col_s[hi_idx]; } ///
            } ///
            st_matrix("`dm_`v''", OUT)
        local ++a_idx
    }

    // 12. Post Results to e()
    qui count if `touse'
    local N_obs = r(N)
    ereturn post `b_est' `V_est', obs(`N_obs') esample(`touse') depname(`depvar')
    ereturn scalar N_g = `N_g'
    ereturn scalar N_clust = `N_g'
    ereturn scalar df_r = `N_g' - 1
    ereturn scalar lags = `lags'
    ereturn scalar csalags = `csalags'
    ereturn scalar fourier = `fourier'
    ereturn scalar supW = `r_diag_mat'[1, 1]
    ereturn scalar k_star = `r_diag_mat'[1, 2]
    if `bootstrap' > 0 {
        ereturn scalar p_supW = `p_supw_boot'
    }
    ereturn scalar bootstrap = `bootstrap'
    ereturn scalar horizon = `horizon'
    ereturn local estimator "`estimator'"
    ereturn local asym "`asym'"
    ereturn local boottype "`boottype'"
    if "`global'" != "" ereturn local global "`global'"
    ereturn local author "Afees Salisu"
    ereturn local cmd "csfnardl"
    ereturn matrix unit_b = `b_mg_mat'
    ereturn matrix unit_se = `se_mg_mat'
    ereturn matrix r_diag = `r_diag_mat'
    if `bootstrap' > 0 {
        ereturn matrix p_boot = `p_boot'
        ereturn matrix boot_reps = `boot_mat'
    }
    foreach v of local asym {
        ereturn matrix dm_`v' = `dm_`v''
    }

    // 13. Display Output Table
    di as text _n "{hline 78}"
    di as res "Cross-Sectionally Augmented Fourier Nonlinear Panel ARDL (`=upper("`estimator'")')"
    di as text "{hline 78}"
    di as text "Dep. Variable: " as res "`depvar'" _col(45) as text "Number of obs    = " as res %10.0fc `N_obs'
    di as text "Asym. Vars   : " as res "`asym'" _col(45) as text "Number of groups = " as res %10.0fc `N_g'
    di as text "Fourier Freq : " as res "k = `fourier'" _col(45) as text "ARDL / CSA Lags  = " as res "`lags' / `csalags'"
    if "`global'" != "" {
        di as text "Global Factor: " as res "`global'"
    }
    if `bootstrap' > 0 {
        di as text "Inference    : " as res "Recursive Wild Bootstrap (`bootstrap' reps, `boottype')"
    }
    else {
        di as text "Inference    : " as res "Asymptotic"
    }
    di as text "{hline 78}"

    ereturn display, level(`level')

    if `bootstrap' > 0 {
        di as text "Empirical Wild Bootstrap Two-Sided P-Values:"
        matrix list e(p_boot), noheader format(%9.4f)
    }

    // 14. Fourier Structural Break Test (supW) & Long-Run/Short-Run Asymmetry Tests
    di as text _n "{hline 78}"
    di as text "Panel Fourier Structural Break Test (H0: gamma_1i = gamma_2i = 0)"
    di as text "{hline 78}"
    local supw_val = e(supW)
    local kstar_val = e(k_star)
    if `bootstrap' > 0 {
        di as text "  supW = " as res %8.4f `supw_val' _col(24) as text "Optimal k* = " as res %5.2f `kstar_val' ///
            _col(46) as text "Bootstrap P-val = " as res %6.4f `p_supw_boot'
    }
    else {
        di as text "  supW = " as res %8.4f `supw_val' _col(24) as text "Optimal k* = " as res %5.2f `kstar_val'
    }

    di as text _n "{hline 78}"
    di as text "Long-Run Asymmetry Tests (H0: theta_pos = theta_neg | R T_asym at k* = mean(t_i^2))"
    di as text "{hline 78}"
    tempname lr_asym_mat r_diag_copy
    matrix `r_diag_copy' = e(r_diag)
    matrix `lr_asym_mat' = J(`n_asym', 5, .)
    matrix rownames `lr_asym_mat' = `asym'
    matrix colnames `lr_asym_mat' = "Diff_Mean" "Chi2" "P_value" "T_asym" "P_boot_Tasym"

    local a_idx = 1
    foreach v of local asym {
        qui lincom [Long_Run]`v'_pos - [Long_Run]`v'_neg
        local lr_diff = r(estimate)
        qui test [Long_Run]`v'_pos = [Long_Run]`v'_neg
        local lr_chi2 = cond(missing(r(chi2)), r(F), r(chi2))
        local lr_pval = chi2tail(1, `lr_chi2')
        local tasym_v = `r_diag_copy'[`a_idx', 3]
        local p_tasym = `r_diag_copy'[`a_idx', 4]

        matrix `lr_asym_mat'[`a_idx', 1] = `lr_diff'
        matrix `lr_asym_mat'[`a_idx', 2] = `lr_chi2'
        matrix `lr_asym_mat'[`a_idx', 3] = `lr_pval'
        matrix `lr_asym_mat'[`a_idx', 4] = `tasym_v'
        matrix `lr_asym_mat'[`a_idx', 5] = `p_tasym'

        if `bootstrap' > 0 {
            di as text "  `v': " _col(12) "Diff=" as res %7.4f `lr_diff' ///
                _col(26) as text "chi2=" as res %7.3f `lr_chi2' " (" as res %5.3f `lr_pval' as text ")" ///
                _col(48) as text "T_asym=" as res %7.3f `tasym_v' " (boot p=" as res %5.3f `p_tasym' as text ")"
        }
        else {
            di as text "  `v': " _col(12) "Diff=" as res %7.4f `lr_diff' ///
                _col(26) as text "chi2(1)=" as res %7.3f `lr_chi2' " (p=" as res %5.3f `lr_pval' as text ")" ///
                _col(52) as text "T_asym=" as res %7.3f `tasym_v'
        }
        local ++a_idx
    }
    ereturn matrix lr_asym = `lr_asym_mat'

    di as text _n "{hline 78}"
    di as text "Short-Run Cumulative Asymmetry Wald Tests (H0: sum(pi_pos) = sum(pi_neg))"
    di as text "{hline 78}"
    tempname sr_asym_mat
    matrix `sr_asym_mat' = J(`n_asym', 3, .)
    matrix rownames `sr_asym_mat' = `asym'
    matrix colnames `sr_asym_mat' = "Diff_Mean" "Chi2" "P_value"

    local a_idx = 1
    foreach v of local asym {
        local pos_expr ""
        local neg_expr ""
        forvalues l = 0/`lags' {
            if `l' == 0 {
                local pterm "[Short_Run]D_`v'_pos"
                local nterm "[Short_Run]D_`v'_neg"
            }
            else {
                local pterm "[Short_Run]LD`l'_`v'_pos"
                local nterm "[Short_Run]LD`l'_`v'_neg"
            }
            if `l' == 0 {
                local pos_expr "`pterm'"
                local neg_expr "`nterm'"
            }
            else {
                local pos_expr "`pos_expr' + `pterm'"
                local neg_expr "`neg_expr' + `nterm'"
            }
        }
        qui lincom (`pos_expr') - (`neg_expr')
        local sr_diff = r(estimate)
        qui test (`pos_expr') = (`neg_expr')
        local sr_chi2 = cond(missing(r(chi2)), r(F), r(chi2))
        local sr_pval = chi2tail(1, `sr_chi2')

        matrix `sr_asym_mat'[`a_idx', 1] = `sr_diff'
        matrix `sr_asym_mat'[`a_idx', 2] = `sr_chi2'
        matrix `sr_asym_mat'[`a_idx', 3] = `sr_pval'

        di as text "  `v': " _col(14) "Diff = " as res %8.4f `sr_diff' ///
            _col(32) as text "chi2(1) = " as res %8.4f `sr_chi2' ///
            _col(54) as text "Prob > chi2 = " as res %6.4f `sr_pval'
        local ++a_idx
    }
    di as text "{hline 78}"
    ereturn matrix sr_asym = `sr_asym_mat'

    // 15. Plot Asymmetric Dynamic Multipliers
    if "`dmplot'" != "" {
        preserve
        local g_names ""

        foreach v of local asym {
            clear
            qui set obs `H1'
            tempname M_plot
            matrix `M_plot' = e(dm_`v')
            tempvar _hor _dmp _dmn _dmd _cil _cih
            qui gen double `_hor' = .
            qui gen double `_dmp' = .
            qui gen double `_dmn' = .
            qui gen double `_dmd' = .
            qui gen double `_cil' = .
            qui gen double `_cih' = .
            forvalues r = 1/`H1' {
                qui replace `_hor' = `M_plot'[`r', 1] in `r'
                qui replace `_dmp' = `M_plot'[`r', 2] in `r'
                qui replace `_dmn' = `M_plot'[`r', 3] in `r'
                qui replace `_dmd' = `M_plot'[`r', 4] in `r'
                qui replace `_cil' = `M_plot'[`r', 5] in `r'
                qui replace `_cih' = `M_plot'[`r', 6] in `r'
            }

            local g_name "_dm_`v'"
            if `bootstrap' > 0 {
                twoway ///
                    (rarea `_cil' `_cih' `_hor', color(gs12%55) lwidth(none)) ///
                    (line `_dmp' `_hor', lcolor(navy) lwidth(medthick) lpattern(solid)) ///
                    (line `_dmn' `_hor', lcolor(maroon) lwidth(medthick) lpattern(dash)) ///
                    (line `_dmd' `_hor', lcolor(forest_green) lwidth(medium) lpattern(shortdash)), ///
                    yline(0, lcolor(gs8) lpattern(dot)) ///
                    title("Dynamic Multipliers: `v' -> `depvar'", size(medsmall)) ///
                    subtitle("CS-Fourier-NARDL (`=upper("`estimator'")', k=`fourier', `level'% Bootstrap CI)", size(small)) ///
                    xtitle("Horizon (h)") ytitle("Cumulative Response") ///
                    legend(order(2 "Positive Shock (+)" 3 "Negative Shock (-)" 4 "Asymmetry (+ vs -)" 1 "`level'% Bootstrap CI") rows(2) size(vsmall)) ///
                    graphregion(color(white)) plotregion(color(white)) name(`g_name', replace)
            }
            else {
                twoway ///
                    (line `_dmp' `_hor', lcolor(navy) lwidth(medthick) lpattern(solid)) ///
                    (line `_dmn' `_hor', lcolor(maroon) lwidth(medthick) lpattern(dash)) ///
                    (line `_dmd' `_hor', lcolor(forest_green) lwidth(medium) lpattern(shortdash)), ///
                    yline(0, lcolor(gs8) lpattern(dot)) ///
                    title("Dynamic Multipliers: `v' -> `depvar'", size(medsmall)) ///
                    subtitle("CS-Fourier-NARDL (`=upper("`estimator'")', k=`fourier')", size(small)) ///
                    xtitle("Horizon (h)") ytitle("Cumulative Response") ///
                    legend(order(1 "Positive Shock (+)" 2 "Negative Shock (-)" 3 "Asymmetry (+ vs -)") rows(1) size(vsmall)) ///
                    graphregion(color(white)) plotregion(color(white)) name(`g_name', replace)
            }
            local g_names "`g_names' `g_name'"
        }

        if `n_asym' > 1 {
            graph combine `g_names', title("Asymmetric Dynamic Multipliers (`depvar')", size(medium)) ///
                graphregion(color(white)) name(_dm_combined, replace)
            if "`dmgraph'" != "" {
                qui graph export "`dmgraph'", `replace'
                di as text "Combined Dynamic Multiplier graph saved to: " as res "`dmgraph'"
            }
        }
        else {
            if "`dmgraph'" != "" {
                qui graph export "`dmgraph'", `replace'
                di as text "Dynamic Multiplier graph saved to: " as res "`dmgraph'"
            }
        }
        restore
    }

    // 16. Export Unit-Specific Short-Run and Long-Run Tables to Excel or Word
    if "`exportunit'" != "" {
        tempname U_b U_se U_lr_b U_lr_se U_sr_b U_sr_se
        matrix `U_b'  = e(unit_b)
        matrix `U_se' = e(unit_se)
        local sr_start = `k_lr' + 1
        local tot_c = colsof(`U_b')

        matrix `U_lr_b'  = `U_b'[1..., 1..`k_lr']
        matrix `U_lr_se' = `U_se'[1..., 1..`k_lr']
        matrix `U_sr_b'  = `U_b'[1..., `sr_start'..`tot_c']
        matrix `U_sr_se' = `U_se'[1..., `sr_start'..`tot_c']

        if regexm(lower("`exportunit'"), "\.xlsx$") {
            qui putexcel set "`exportunit'", sheet("Long_Run_Coef") `replace'
            qui putexcel A1 = "Unit-Specific Long-Run Coefficients (`depvar')"
            qui putexcel A3 = matrix(`U_lr_b'), names nformat(0.0000)

            qui putexcel set "`exportunit'", sheet("Long_Run_SE") modify
            qui putexcel A1 = "Unit-Specific Long-Run Standard Errors (`depvar')"
            qui putexcel A3 = matrix(`U_lr_se'), names nformat(0.0000)

            qui putexcel set "`exportunit'", sheet("Short_Run_Coef") modify
            qui putexcel A1 = "Unit-Specific Short-Run Coefficients (`depvar')"
            qui putexcel A3 = matrix(`U_sr_b'), names nformat(0.0000)

            qui putexcel set "`exportunit'", sheet("Short_Run_SE") modify
            qui putexcel A1 = "Unit-Specific Short-Run Standard Errors (`depvar')"
            qui putexcel A3 = matrix(`U_sr_se'), names nformat(0.0000)

            di as text "Unit-specific Long-Run and Short-Run tables exported to Excel: " as res "`exportunit'"
        }
        else if regexm(lower("`exportunit'"), "\.docx$") {
            capture putdocx clear
            qui putdocx begin, pagesize(letter) landscape
            qui putdocx paragraph, style(Title)
            qui putdocx text ("CS-Fourier-NARDL Unit-Specific Estimation Results (`depvar')")

            qui putdocx paragraph, style(Heading1)
            qui putdocx text ("Table 1: Unit-Specific Long-Run Coefficients")
            qui putdocx table tbl1 = matrix(`U_lr_b'), rownames colnames nformat(%9.4f) border(all, single, lightgray, 1)

            qui putdocx paragraph, style(Heading1)
            qui putdocx text ("Table 2: Unit-Specific Long-Run Standard Errors")
            qui putdocx table tbl2 = matrix(`U_lr_se'), rownames colnames nformat(%9.4f) border(all, single, lightgray, 1)

            qui putdocx paragraph, style(Heading1)
            qui putdocx text ("Table 3: Unit-Specific Short-Run Coefficients (including ECT)")
            qui putdocx table tbl3 = matrix(`U_sr_b'), rownames colnames nformat(%9.4f) border(all, single, lightgray, 1)

            qui putdocx paragraph, style(Heading1)
            qui putdocx text ("Table 4: Unit-Specific Short-Run Standard Errors")
            qui putdocx table tbl4 = matrix(`U_sr_se'), rownames colnames nformat(%9.4f) border(all, single, lightgray, 1)

            qui putdocx save "`exportunit'", `replace'
            di as text "Unit-specific Long-Run and Short-Run tables exported to Word: " as res "`exportunit'"
        }
    }

end

mata:

// 1. Evaluate Panel supW Fourier Statistic and T_asym Evaluated at k*
void _csfnardl_r_stats(
    string scalar ivar_s, string scalar tvar_s, string scalar touse_s,
    string scalar dy_s, string scalar zbase_s,
    string scalar tidx_s, string scalar tmax_s,
    real scalar kmin, real scalar kmax, real scalar kstep,
    real scalar pos_idx, real scalar neg_idx,
    string scalar rdiag_s, real scalar row_out
)
{
    real colvector ivar, dy, tidx, tmax, uniq_id, idx_i, yi, r_y, t_asym_i
    real matrix Z_base, Zi, Z_aug, F_all, F_kstar_i, r_F, F1, F2, W_mat, R_inv, RD
    real rowvector k_grid, a, b_c, d, u1, u2, qf, W_bar, cf, r_diff
    real scalar N_g, K_len, Ti, p_Z, df_res, i, s, best_k, k_star, supW, s2, se_d, T_asym

    ivar    = st_data(., ivar_s, touse_s)
    dy      = st_data(., dy_s, touse_s)
    Z_base  = st_data(., tokens(zbase_s), touse_s)
    tidx    = st_data(., tidx_s, touse_s)
    tmax    = st_data(., tmax_s, touse_s)
    uniq_id = uniqrows(ivar)
    N_g     = rows(uniq_id)

    K_len  = round((kmax - kmin) / kstep) + 1
    k_grid = J(1, K_len, 0)
    for (s = 1; s <= K_len; s++) {
        k_grid[s] = kmin + (s - 1) * kstep
    }

    W_mat = J(N_g, K_len, 0)
    for (i = 1; i <= N_g; i++) {
        idx_i  = selectindex(ivar :== uniq_id[i])
        Ti     = rows(idx_i)
        Zi     = (J(Ti, 1, 1), Z_base[idx_i, .])
        yi     = dy[idx_i]
        p_Z    = cols(Zi)
        df_res = max((1, Ti - (p_Z + 2)))

        F_all = J(Ti, 2 * K_len, 0)
        for (s = 1; s <= K_len; s++) {
            F_all[., 2*s - 1] = sin(2 * pi() * k_grid[s] * tidx[idx_i] :/ tmax[idx_i])
            F_all[., 2*s]     = cos(2 * pi() * k_grid[s] * tidx[idx_i] :/ tmax[idx_i])
        }

        r_y = yi - Zi * (invsym(quadcross(Zi, Zi)) * quadcross(Zi, yi))
        r_F = F_all - Zi * (invsym(quadcross(Zi, Zi)) * quadcross(Zi, F_all))

        F1  = r_F[., range(1, 2*K_len - 1, 2)']
        F2  = r_F[., range(2, 2*K_len, 2)']
        a   = colsum(F1 :* F1)
        b_c = colsum(F1 :* F2)
        d   = colsum(F2 :* F2)
        u1  = (F1' * r_y)'
        u2  = (F2' * r_y)'
        qf  = (d :* (u1:^2) :- 2 :* b_c :* u1 :* u2 :+ a :* (u2:^2)) :/ (a :* d :- (b_c:^2))

        W_mat[i, .] = qf :/ ((sum(r_y:^2) :- qf) :/ df_res)
    }

    W_bar  = mean(W_mat)
    best_k = 1
    for (s = 2; s <= K_len; s++) {
        if (W_bar[s] > W_bar[best_k]) best_k = s
    }
    k_star = k_grid[best_k]
    supW   = W_bar[best_k]

    // Long-run asymmetry statistic T_asym = mean(t_i^2) evaluated at k*
    t_asym_i = J(N_g, 1, 0)
    for (i = 1; i <= N_g; i++) {
        idx_i     = selectindex(ivar :== uniq_id[i])
        Ti        = rows(idx_i)
        F_kstar_i = (sin(2 * pi() * k_star * tidx[idx_i] :/ tmax[idx_i]), cos(2 * pi() * k_star * tidx[idx_i] :/ tmax[idx_i]))
        Z_aug     = (J(Ti, 1, 1), Z_base[idx_i, .], F_kstar_i)
        yi        = dy[idx_i]
        df_res    = max((1, Ti - cols(Z_aug)))
        R_inv     = invsym(quadcross(Z_aug, Z_aug))
        cf        = R_inv * quadcross(Z_aug, yi)
        r_y       = yi - Z_aug * cf
        s2        = sum(r_y:^2) / df_res

        r_diff = J(1, cols(Z_aug), 0)
        r_diff[1 + pos_idx] = 1
        r_diff[1 + neg_idx] = -1
        se_d = sqrt(max((1e-12, s2 * (r_diff * R_inv * r_diff'))))

        t_asym_i[i] = (cf[1 + pos_idx] - cf[1 + neg_idx]) / se_d
    }
    T_asym = mean(t_asym_i:^2)

    RD = st_matrix(rdiag_s)
    RD[row_out, 1] = supW
    RD[row_out, 2] = k_star
    RD[row_out, 3] = T_asym
    st_matrix(rdiag_s, RD)
}


// 2. Recursive Null-Imposed Restricted Wild Bootstrap (Aligned with Test_Program_5000.R)
void _csfnardl_recursive_null_boot(
    string scalar ivar_s, string scalar tvar_s, string scalar touse_s,
    string scalar dy_s, string scalar ly_s, string scalar zexog_s, string scalar fkstar_s,
    string scalar tidx_s, string scalar tmax_s,
    real scalar kmin, real scalar kmax, real scalar kstep,
    real scalar p_lag, real scalar q_csa, real scalar k_sym, real scalar n_asym, real scalar boot_mode,
    string scalar bootdiag_s, real scalar B
)
{
    real colvector ivar, dy, ly, tidx, tmax, uniq_id, idx_i, yi, ly_i, r_y
    real matrix Z_exog, F_kstar, Y_mat, DY_mat, LY_mat, LY_sim_all, Y_sim, DY_sim, W_mat, BD, t_asym_b
    real matrix X_res1, X_res2, X_ex_i, Z_base_b, Z_aug_b, r_F, F1, F2, R_inv
    real rowvector k_grid, aa, bb, dd, u1, u2, qf, cf1, cf2, cf_b, r_diff
    real colvector phi1_til, phi2_til, w_t, y_curr, dy_curr, y_bar_lag, dy_bar_curr, dy_bar_lag_mat, det_vec, eps_t, sry_vec, csa_y_vec
    real matrix Res1_mat, Res2_mat, Det1_mat, Det2_mat, Sry1_mat, Sry2_mat, CsaY1_mat, CsaY2_mat, F_list
    real scalar N_g, Ti, K_len, k_lr, k_sry, k_csa_y, n_exog, i, t, b, s, l, a, pos_idx, neg_idx, ptr
    real scalar phi_hat, scale_f, df1, df2, df_w, df_t, s2, se_d, y_sum_all, dy_sum_all

    ivar    = st_data(., ivar_s, touse_s)
    dy      = st_data(., dy_s, touse_s)
    ly      = st_data(., ly_s, touse_s)
    Z_exog  = st_data(., tokens(zexog_s), touse_s)
    F_kstar = st_data(., tokens(fkstar_s), touse_s)
    tidx    = st_data(., tidx_s, touse_s)
    tmax    = st_data(., tmax_s, touse_s)
    uniq_id = uniqrows(ivar)
    N_g     = rows(uniq_id)

    idx_i   = selectindex(ivar :== uniq_id[1])
    Ti      = rows(idx_i)
    k_lr    = k_sym + 2 * n_asym
    k_sry   = max((0, p_lag - 1))
    k_csa_y = 1 + q_csa
    n_exog  = cols(Z_exog)

    K_len  = round((kmax - kmin) / kstep) + 1
    k_grid = J(1, K_len, 0)
    for (s = 1; s <= K_len; s++) {
        k_grid[s] = kmin + (s - 1) * kstep
    }

    // Reshape balanced estimation panel into T x N matrices for recursive simulation
    Y_mat  = J(Ti, N_g, 0)
    DY_mat = J(Ti, N_g, 0)
    LY_mat = J(Ti, N_g, 0)
    for (i = 1; i <= N_g; i++) {
        idx_i = selectindex(ivar :== uniq_id[i])
        DY_mat[., i] = dy[idx_i]
        LY_mat[., i] = ly[idx_i]
        Y_mat[., i]  = ly[idx_i] + dy[idx_i]
    }

    // Store unit-specific Fourier basis matrices
    idx_i = selectindex(ivar :== uniq_id[1])
    F_list = J(Ti, 2 * K_len, 0)
    F_list[., range(1, 2*K_len - 1, 2)'] = sin(2 * pi() * (tidx[idx_i] :/ tmax[idx_i]) * k_grid)
    F_list[., range(2, 2*K_len, 2)']     = cos(2 * pi() * (tidx[idx_i] :/ tmax[idx_i]) * k_grid)

    // Pre-estimate Null-Imposed Restricted DGPs for each unit i
    phi1_til  = J(N_g, 1, 0)
    Res1_mat  = J(Ti, N_g, 0)
    Det1_mat  = J(Ti, N_g, 0)
    Sry1_mat  = J(N_g, k_sry, 0)
    CsaY1_mat = J(N_g, k_csa_y, 0)

    phi2_til  = J(N_g, 1, 0)
    Res2_mat  = J(Ti, N_g, 0)
    Det2_mat  = J(Ti, N_g, 0)
    Sry2_mat  = J(N_g, k_sry, 0)
    CsaY2_mat = J(N_g, k_csa_y, 0)

    for (i = 1; i <= N_g; i++) {
        idx_i  = selectindex(ivar :== uniq_id[i])
        yi     = DY_mat[., i]
        ly_i   = LY_mat[., i]
        X_ex_i = Z_exog[idx_i, .]

        // Construct exact sample short-run dy lags & LOO CSA_y columns for unit i
        sry_vec = J(Ti, k_sry, 0)
        for (l = 1; l <= k_sry; l++) {
            sry_vec[(l+1)..Ti, l] = yi[1..(Ti - l)]
        }

        csa_y_vec = J(Ti, k_csa_y, 0)
        csa_y_vec[., 1] = (rowsum(LY_mat) - LY_mat[., i]) :/ (N_g - 1)
        if (q_csa > 0) {
            dy_bar_curr = (rowsum(DY_mat) - DY_mat[., i]) :/ (N_g - 1)
            for (l = 1; l <= q_csa; l++) {
                csa_y_vec[(l+1)..Ti, 1 + l] = dy_bar_curr[1..(Ti - l)]
            }
        }

        // DGP 1: Restricted Fourier Null (H0: gamma1 = gamma2 = 0, no Fourier terms)
        X_res1 = (J(Ti, 1, 1), ly_i, sry_vec, csa_y_vec, X_ex_i)
        cf1    = (invsym(quadcross(X_res1, X_res1)) * quadcross(X_res1, yi))'
        r_y    = yi - X_res1 * cf1'
        df1    = max((1, Ti - cols(X_res1)))
        Res1_mat[., i] = (r_y :- mean(r_y)) :* sqrt(Ti / df1)

        phi_hat     = cf1[2]
        phi1_til[i] = min((max((phi_hat + (1 + 3 * phi_hat) / Ti, -0.80)), -0.15))
        scale_f     = (abs(phi_hat) > 1e-6 ? phi1_til[i] / phi_hat : 1.0)

        if (k_sry > 0) Sry1_mat[i, .] = cf1[3..(2 + k_sry)]
        CsaY1_mat[i, 1] = cf1[2 + k_sry + 1] * scale_f
        if (q_csa > 0) CsaY1_mat[i, 2..k_csa_y] = cf1[(2 + k_sry + 2)..(2 + k_sry + k_csa_y)]

        // Deterministic exogenous contribution: alpha + sum(beta_tilde * x_{t-1}) + short-run dx + csa_x
        Det1_mat[., i] = J(Ti, 1, cf1[1]) + (X_ex_i[., 1..k_lr] * (cf1[(2 + k_sry + k_csa_y + 1)..(2 + k_sry + k_csa_y + k_lr)]' :* scale_f))
        if (n_exog > k_lr) {
            Det1_mat[., i] = Det1_mat[., i] + X_ex_i[., (k_lr + 1)..n_exog] * cf1[(2 + k_sry + k_csa_y + k_lr + 1)..cols(cf1)]'
        }

        // DGP 2: Restricted Symmetry Null (H0: beta_pos = beta_neg at k*)
        // Pool x_{t-1}^+ + x_{t-1}^- for each asymmetric variable
        X_res2 = (J(Ti, 1, 1), ly_i, sry_vec, csa_y_vec)
        if (k_sym > 0) {
            X_res2 = (X_res2, X_ex_i[., 1..k_sym])
        }
        for (a = 1; a <= n_asym; a++) {
            pos_idx = k_sym + 2*(a - 1) + 1
            neg_idx = k_sym + 2*(a - 1) + 2
            X_res2  = (X_res2, X_ex_i[., pos_idx] + X_ex_i[., neg_idx])
        }
        if (n_exog > k_lr) {
            X_res2 = (X_res2, X_ex_i[., (k_lr + 1)..n_exog])
        }
        X_res2 = (X_res2, F_kstar[idx_i, .])

        cf2    = (invsym(quadcross(X_res2, X_res2)) * quadcross(X_res2, yi))'
        r_y    = yi - X_res2 * cf2'
        df2    = max((1, Ti - cols(X_res2)))
        Res2_mat[., i] = (r_y :- mean(r_y)) :* sqrt(Ti / df2)

        phi_hat     = cf2[2]
        phi2_til[i] = min((max((phi_hat + (1 + 3 * phi_hat) / Ti, -0.80)), -0.15))
        scale_f     = (abs(phi_hat) > 1e-6 ? phi2_til[i] / phi_hat : 1.0)

        if (k_sry > 0) Sry2_mat[i, .] = cf2[3..(2 + k_sry)]
        CsaY2_mat[i, 1] = cf2[2 + k_sry + 1] * scale_f
        if (q_csa > 0) CsaY2_mat[i, 2..k_csa_y] = cf2[(2 + k_sry + 2)..(2 + k_sry + k_csa_y)]

        // Deterministic exogenous contribution under symmetry + Fourier k*
        Det2_mat[., i] = J(Ti, 1, cf2[1])
        ptr = 2 + k_sry + k_csa_y
        if (k_sym > 0) {
            Det2_mat[., i] = Det2_mat[., i] + X_ex_i[., 1..k_sym] * (cf2[(ptr + 1)..(ptr + k_sym)]' :* scale_f)
            ptr = ptr + k_sym
        }
        for (a = 1; a <= n_asym; a++) {
            pos_idx = k_sym + 2*(a - 1) + 1
            neg_idx = k_sym + 2*(a - 1) + 2
            Det2_mat[., i] = Det2_mat[., i] + (X_ex_i[., pos_idx] + X_ex_i[., neg_idx]) * (cf2[ptr + a] * scale_f)
        }
        ptr = ptr + n_asym
        if (n_exog > k_lr) {
            Det2_mat[., i] = Det2_mat[., i] + X_ex_i[., (k_lr + 1)..n_exog] * cf2[(ptr + 1)..(ptr + n_exog - k_lr)]'
            ptr = ptr + (n_exog - k_lr)
        }
        Det2_mat[., i] = Det2_mat[., i] + F_kstar[idx_i, .] * cf2[(ptr + 1)..(ptr + 2)]'
    }

    BD       = J(B, 1 + n_asym, .)
    W_mat    = J(N_g, K_len, 0)
    t_asym_b = J(N_g, n_asym, 0)

    // Bootstrap Loop (Common time-specific wild multipliers across N units)
    for (b = 1; b <= B; b++) {
        if (boot_mode == 1) {
            w_t = rnormal(Ti, 1, 0, 1)
        }
        else {
            w_t = (runiform(Ti, 1) :< 0.5) :* 2 :- 1
        }

        // --- PART A: Recursive Simulation under Fourier Null -> Bootstrap supW ---
        Y_sim  = J(Ti, N_g, 0)
        DY_sim = J(Ti, N_g, 0)
        y_curr = LY_mat[1, .]'

        for (t = 1; t <= Ti; t++) {
            y_sum_all = sum(y_curr)
            y_bar_lag = (y_sum_all :- y_curr) :/ (N_g - 1)

            det_vec = Det1_mat[t, .]' + CsaY1_mat[., 1] :* y_bar_lag
            for (l = 1; l <= k_sry; l++) {
                if (t > l) det_vec = det_vec + Sry1_mat[., l] :* DY_sim[t - l, .]'
            }
            for (l = 1; l <= q_csa; l++) {
                if (t > l) {
                    dy_sum_all = sum(DY_sim[t - l, .])
                    dy_bar_lag_mat = (dy_sum_all :- DY_sim[t - l, .]') :/ (N_g - 1)
                    det_vec = det_vec + CsaY1_mat[., 1 + l] :* dy_bar_lag_mat
                }
            }

            eps_t        = Res1_mat[t, .]' :* w_t[t]
            dy_curr      = phi1_til :* y_curr + det_vec + eps_t
            DY_sim[t, .] = dy_curr'
            y_curr       = y_curr + dy_curr
            Y_sim[t, .]  = y_curr'
        }

        // Evaluate supW on recursively simulated sample
        LY_sim_all = (LY_mat[1, .] \ Y_sim[1..(Ti - 1), .])
        for (i = 1; i <= N_g; i++) {
            idx_i = selectindex(ivar :== uniq_id[i])
            yi    = DY_sim[., i]
            ly_i  = (LY_mat[1, i] \ Y_sim[1..(Ti - 1), i])

            sry_vec = J(Ti, k_sry, 0)
            for (l = 1; l <= k_sry; l++) {
                sry_vec[(l+1)..Ti, l] = yi[1..(Ti - l)]
            }

            csa_y_vec = J(Ti, k_csa_y, 0)
            csa_y_vec[., 1] = (rowsum(LY_sim_all) - LY_sim_all[., i]) :/ (N_g - 1)
            if (q_csa > 0) {
                dy_bar_curr = (rowsum(DY_sim) - DY_sim[., i]) :/ (N_g - 1)
                for (l = 1; l <= q_csa; l++) {
                    csa_y_vec[(l+1)..Ti, 1 + l] = dy_bar_curr[1..(Ti - l)]
                }
            }

            Z_base_b = (J(Ti, 1, 1), ly_i, Z_exog[idx_i, 1..k_lr], sry_vec, Z_exog[idx_i, (k_lr + 1)..n_exog], csa_y_vec)
            df_w     = max((1, Ti - (cols(Z_base_b) + 2)))
            r_y      = yi - Z_base_b * (invsym(quadcross(Z_base_b, Z_base_b)) * quadcross(Z_base_b, yi))
            r_F      = F_list - Z_base_b * (invsym(quadcross(Z_base_b, Z_base_b)) * quadcross(Z_base_b, F_list))

            F1  = r_F[., range(1, 2*K_len - 1, 2)']
            F2  = r_F[., range(2, 2*K_len, 2)']
            aa  = colsum(F1 :* F1)
            bb  = colsum(F1 :* F2)
            dd  = colsum(F2 :* F2)
            u1  = (F1' * r_y)'
            u2  = (F2' * r_y)'
            qf  = (dd :* (u1:^2) :- 2 :* bb :* u1 :* u2 :+ aa :* (u2:^2)) :/ (aa :* dd :- (bb:^2))

            W_mat[i, .] = qf :/ ((sum(r_y:^2) :- qf) :/ df_w)
        }
        BD[b, 1] = max(mean(W_mat))

        // --- PART B: Recursive Simulation under Symmetry Null -> Bootstrap T_asym at k* ---
        Y_sim  = J(Ti, N_g, 0)
        DY_sim = J(Ti, N_g, 0)
        y_curr = LY_mat[1, .]'

        for (t = 1; t <= Ti; t++) {
            y_sum_all = sum(y_curr)
            y_bar_lag = (y_sum_all :- y_curr) :/ (N_g - 1)

            det_vec = Det2_mat[t, .]' + CsaY2_mat[., 1] :* y_bar_lag
            for (l = 1; l <= k_sry; l++) {
                if (t > l) det_vec = det_vec + Sry2_mat[., l] :* DY_sim[t - l, .]'
            }
            for (l = 1; l <= q_csa; l++) {
                if (t > l) {
                    dy_sum_all = sum(DY_sim[t - l, .])
                    dy_bar_lag_mat = (dy_sum_all :- DY_sim[t - l, .]') :/ (N_g - 1)
                    det_vec = det_vec + CsaY2_mat[., 1 + l] :* dy_bar_lag_mat
                }
            }

            eps_t        = Res2_mat[t, .]' :* w_t[t]
            dy_curr      = phi2_til :* y_curr + det_vec + eps_t
            DY_sim[t, .] = dy_curr'
            y_curr       = y_curr + dy_curr
            Y_sim[t, .]  = y_curr'
        }

        // Evaluate T_asym at k* on recursively simulated sample
        LY_sim_all = (LY_mat[1, .] \ Y_sim[1..(Ti - 1), .])
        for (i = 1; i <= N_g; i++) {
            idx_i = selectindex(ivar :== uniq_id[i])
            yi    = DY_sim[., i]
            ly_i  = (LY_mat[1, i] \ Y_sim[1..(Ti - 1), i])

            sry_vec = J(Ti, k_sry, 0)
            for (l = 1; l <= k_sry; l++) {
                sry_vec[(l+1)..Ti, l] = yi[1..(Ti - l)]
            }

            csa_y_vec = J(Ti, k_csa_y, 0)
            csa_y_vec[., 1] = (rowsum(LY_sim_all) - LY_sim_all[., i]) :/ (N_g - 1)
            if (q_csa > 0) {
                dy_bar_curr = (rowsum(DY_sim) - DY_sim[., i]) :/ (N_g - 1)
                for (l = 1; l <= q_csa; l++) {
                    csa_y_vec[(l+1)..Ti, 1 + l] = dy_bar_curr[1..(Ti - l)]
                }
            }

            Z_aug_b = (J(Ti, 1, 1), ly_i, Z_exog[idx_i, 1..k_lr], sry_vec, Z_exog[idx_i, (k_lr + 1)..n_exog], csa_y_vec, F_kstar[idx_i, .])
            df_t    = max((1, Ti - cols(Z_aug_b)))
            R_inv   = invsym(quadcross(Z_aug_b, Z_aug_b))
            cf_b    = (R_inv * quadcross(Z_aug_b, yi))'
            r_y     = yi - Z_aug_b * cf_b'
            s2      = sum(r_y:^2) / df_t

            for (a = 1; a <= n_asym; a++) {
                pos_idx = 2 + k_sym + 2*(a - 1) + 1
                neg_idx = 2 + k_sym + 2*(a - 1) + 2
                r_diff  = J(1, cols(Z_aug_b), 0)
                r_diff[pos_idx] = 1
                r_diff[neg_idx] = -1
                se_d = sqrt(max((1e-12, s2 * (r_diff * R_inv * r_diff'))))
                t_asym_b[i, a] = (cf_b[pos_idx] - cf_b[neg_idx]) / se_d
            }
        }
        BD[b, 2..(1 + n_asym)] = mean(t_asym_b:^2)
    }

    st_matrix(bootdiag_s, BD)
}


// 3. Unrestricted MG Wild Bootstrap (for Coefficient SEs & Dynamic Multipliers)
void _csfnardl_mg_boot(
    string scalar ivar_s, string scalar tvar_s, string scalar touse_s,
    string scalar dy_s, string scalar ly_s,
    string scalar yhat_s, string scalar res_s, string scalar xfull_s,
    real scalar boot_mode, string scalar bootmat_s,
    real scalar B, real scalar k_lr, real scalar k_sr_keep
)
{
    real colvector ivar, tvar, dy, ly, yhat, res, uniq_id, uniq_t, idx_i, t_idx_i
    real matrix X_all, BM, B_tmp
    transmorphic scalar A_X_proj, A_yhat, A_res, A_tmap
    real scalar N_g, T_all, Ti, i, b, j, tot_p, ect_b, p_X
    real matrix Xi, X_proj_i
    real colvector dy_star_i, w_all, wi, yhat_i, res_i, coef_i
    real rowvector row_i

    ivar    = st_data(., ivar_s, touse_s)
    tvar    = st_data(., tvar_s, touse_s)
    dy      = st_data(., dy_s, touse_s)
    ly      = st_data(., ly_s, touse_s)
    yhat    = st_data(., yhat_s, touse_s)
    res     = st_data(., res_s, touse_s)
    X_all   = st_data(., tokens(xfull_s), touse_s)
    uniq_id = uniqrows(ivar)
    uniq_t  = uniqrows(tvar)
    N_g     = rows(uniq_id)
    T_all   = rows(uniq_t)
    tot_p   = k_lr + 1 + k_sr_keep

    A_X_proj = asarray_create("real", 1)
    A_yhat   = asarray_create("real", 1)
    A_res    = asarray_create("real", 1)
    A_tmap   = asarray_create("real", 1)

    for (i = 1; i <= N_g; i++) {
        idx_i    = selectindex(ivar :== uniq_id[i])
        Ti       = rows(idx_i)
        Xi       = (X_all[idx_i, .], J(Ti, 1, 1))
        p_X      = cols(Xi)
        X_proj_i = invsym(quadcross(Xi, Xi)) * Xi'

        asarray(A_X_proj, i, X_proj_i)
        asarray(A_yhat,   i, yhat[idx_i])

        res_i = res[idx_i] :- mean(res[idx_i])
        res_i = res_i :* sqrt(Ti / max((1, Ti - p_X)))
        asarray(A_res, i, res_i)

        t_idx_i = J(Ti, 1, 0)
        for (j = 1; j <= Ti; j++) {
            t_idx_i[j] = selectindex(uniq_t :== tvar[idx_i[j]])[1]
        }
        asarray(A_tmap, i, t_idx_i)
    }

    BM    = J(B, tot_p, .)
    B_tmp = J(N_g, tot_p, .)
    row_i = J(1, tot_p, .)

    for (b = 1; b <= B; b++) {
        if (boot_mode == 1) {
            w_all = rnormal(T_all, 1, 0, 1)
        }
        else {
            w_all = (runiform(T_all, 1) :< 0.5) :* 2 :- 1
        }

        for (i = 1; i <= N_g; i++) {
            t_idx_i   = asarray(A_tmap, i)
            wi        = w_all[t_idx_i]
            yhat_i    = asarray(A_yhat, i)
            res_i     = asarray(A_res, i)
            X_proj_i  = asarray(A_X_proj, i)
            dy_star_i = yhat_i + wi :* res_i
            coef_i    = X_proj_i * dy_star_i

            ect_b = coef_i[1]
            if (abs(ect_b) < 1e-8) ect_b = (ect_b >= 0 ? 1e-8 : -1e-8)

            row_i[1..k_lr]  = (-coef_i[2..(k_lr + 1)] :/ ect_b)'
            row_i[k_lr + 1] = ect_b
            if (k_sr_keep > 0) {
                row_i[(k_lr + 2)..tot_p] = coef_i[(k_lr + 2)..(k_lr + 1 + k_sr_keep)]'
            }
            B_tmp[i, .] = row_i
        }
        BM[b, .] = mean(B_tmp)
    }

    st_matrix(bootmat_s, BM)
}


// 4. Unrestricted PMG Wild Bootstrap (for Coefficient SEs & Dynamic Multipliers)
void _csfnardl_pmg_boot(
    string scalar ivar_s, string scalar tvar_s, string scalar touse_s,
    string scalar yhat_s, string scalar res_s, string scalar ly_s,
    string scalar lrx_s, string scalar z_s, real scalar boot_mode,
    string scalar best_s, string scalar bootmat_s,
    real scalar B, real scalar k_lr, real scalar k_sr_keep
)
{
    real colvector ivar, tvar, yhat, res, ly, uniq_id, uniq_t, idx_i, t_idx_i
    real matrix X_lr, Z_all, b0, BM, B_sr_boot
    real rowvector th_init, th_new, phi_vec
    transmorphic scalar A_ly, A_X, A_Z, A_Z_proj, A_res, A_yhat, A_ly_raw, A_X_raw, A_tmap
    real scalar N_g, T_all, Ti, i, b, iter, diff, j
    real matrix Zi, Xi, Z_proj_i, Z_full_i, ect_i, y_star_all, X_tilde_all, coef_sr
    real colvector ly_i, dy_star_i, dy_mz_i, w_all, wi, yhat_i, res_i

    ivar    = st_data(., ivar_s, touse_s)
    tvar    = st_data(., tvar_s, touse_s)
    yhat    = st_data(., yhat_s, touse_s)
    res     = st_data(., res_s, touse_s)
    ly      = st_data(., ly_s, touse_s)
    X_lr    = st_data(., tokens(lrx_s), touse_s)
    Z_all   = st_data(., tokens(z_s), touse_s)
    uniq_id = uniqrows(ivar)
    uniq_t  = uniqrows(tvar)
    N_g     = rows(uniq_id)
    T_all   = rows(uniq_t)

    A_ly     = asarray_create("real", 1)
    A_X      = asarray_create("real", 1)
    A_Z      = asarray_create("real", 1)
    A_Z_proj = asarray_create("real", 1)
    A_res    = asarray_create("real", 1)
    A_yhat   = asarray_create("real", 1)
    A_ly_raw = asarray_create("real", 1)
    A_X_raw  = asarray_create("real", 1)
    A_tmap   = asarray_create("real", 1)

    for (i = 1; i <= N_g; i++) {
        idx_i    = selectindex(ivar :== uniq_id[i])
        Ti       = rows(idx_i)
        Zi       = (Z_all[idx_i, .], J(Ti, 1, 1))
        Z_proj_i = invsym(quadcross(Zi, Zi)) * Zi'

        asarray(A_ly_raw, i, ly[idx_i])
        asarray(A_X_raw,  i, X_lr[idx_i, .])
        asarray(A_yhat,   i, yhat[idx_i])

        res_i = res[idx_i] :- mean(res[idx_i])
        res_i = res_i :* sqrt(Ti / max((1, Ti - (cols(Zi) + 1))))
        asarray(A_res,    i, res_i)
        asarray(A_Z,      i, Zi)
        asarray(A_Z_proj, i, Z_proj_i)
        asarray(A_ly,     i, ly[idx_i] - Zi * (Z_proj_i * ly[idx_i]))
        asarray(A_X,      i, X_lr[idx_i, .] - Zi * (Z_proj_i * X_lr[idx_i, .]))

        t_idx_i = J(Ti, 1, 0)
        for (j = 1; j <= Ti; j++) {
            t_idx_i[j] = selectindex(uniq_t :== tvar[idx_i[j]])[1]
        }
        asarray(A_tmap, i, t_idx_i)
    }

    b0        = st_matrix(best_s)
    BM        = J(B, cols(b0), .)
    B_sr_boot = J(N_g, 1 + k_sr_keep, .)
    phi_vec   = J(1, N_g, 0)

    for (b = 1; b <= B; b++) {
        if (boot_mode == 1) {
            w_all = rnormal(T_all, 1, 0, 1)
        }
        else {
            w_all = (runiform(T_all, 1) :< 0.5) :* 2 :- 1
        }

        th_init = b0[1, 1..k_lr]
        diff    = 1
        iter    = 0
        while (diff > 1e-6 & iter < 100) {
            iter++
            y_star_all  = J(0, 1, 0)
            X_tilde_all = J(0, k_lr, 0)
            for (i = 1; i <= N_g; i++) {
                t_idx_i   = asarray(A_tmap, i)
                wi        = w_all[t_idx_i]
                yhat_i    = asarray(A_yhat, i)
                res_i     = asarray(A_res, i)
                Zi        = asarray(A_Z, i)
                Z_proj_i  = asarray(A_Z_proj, i)
                ly_i      = asarray(A_ly, i)
                Xi        = asarray(A_X, i)
                dy_star_i = yhat_i + wi :* res_i
                dy_mz_i   = dy_star_i - Zi * (Z_proj_i * dy_star_i)
                ect_i     = ly_i - Xi * th_init'

                phi_vec[i]  = quadcross(ect_i, dy_mz_i) / quadcross(ect_i, ect_i)
                y_star_all  = y_star_all \ (dy_mz_i - phi_vec[i] * ly_i)
                X_tilde_all = X_tilde_all \ (-phi_vec[i] * Xi)
            }
            th_new  = (invsym(quadcross(X_tilde_all, X_tilde_all)) * quadcross(X_tilde_all, y_star_all))'
            diff    = max(abs(th_new - th_init))
            th_init = th_new
        }

        for (i = 1; i <= N_g; i++) {
            t_idx_i   = asarray(A_tmap, i)
            wi        = w_all[t_idx_i]
            yhat_i    = asarray(A_yhat, i)
            res_i     = asarray(A_res, i)
            dy_star_i = yhat_i + wi :* res_i
            ect_i     = asarray(A_ly_raw, i) - asarray(A_X_raw, i) * th_init'
            Z_full_i  = (ect_i, asarray(A_Z, i))
            coef_sr   = invsym(quadcross(Z_full_i, Z_full_i)) * quadcross(Z_full_i, dy_star_i)
            B_sr_boot[i, .] = coef_sr[1..(1 + k_sr_keep)]'
        }

        BM[b, .] = (th_init, mean(B_sr_boot))
    }

    st_matrix(bootmat_s, BM)
}

end
