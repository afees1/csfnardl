{smcl}
{* *! version 1.1.0  14dec2026}{...}
{vieweralsosee "[XT] xtpmg" "help xtpmg"}{...}
{vieweralsosee "[XT] xtset" "help xtset"}{...}
{vieweralsosee "[R] bootstrap" "help bootstrap"}{...}
{vieweralsosee "[G-2] graph twoway" "help twoway"}{...}
{vieweralsosee "[RPT] putexcel" "help putexcel"}{...}
{vieweralsosee "[RPT] putdocx" "help putdocx"}{...}
{viewerjumpto "Syntax" "csfnardl##syntax"}{...}
{viewerjumpto "Description" "csfnardl##description"}{...}
{viewerjumpto "Options" "csfnardl##options"}{...}
{viewerjumpto "Remarks" "csfnardl##remarks"}{...}
{viewerjumpto "Examples" "csfnardl##examples"}{...}
{viewerjumpto "Stored results" "csfnardl##results"}{...}
{viewerjumpto "References" "csfnardl##references"}{...}
{viewerjumpto "Author" "csfnardl##author"}{...}
{title:Title}

{p2colset 5 18 20 2}{...}
{p2col :{hi:csfnardl} {hline 2}}Cross-Sectionally Augmented Fourier Nonlinear Panel ARDL
(MG, PMG) with Global Factor, Panel Wild Bootstrap and Dynamic Multipliers{p_end}
{p2colreset}{...}


{marker syntax}{...}
{title:Syntax}

{p 8 16 2}
{cmd:csfnardl} {depvar} {indepvars} {ifin}{cmd:,}
{cmd:asym(}{varlist}{cmd:)}
[{it:options}]{p_end}

{synoptset 26 tabbed}{...}
{synopthdr}
{synoptline}
{syntab:Model specification}
{p2coldent :* {cmd:asym(}{varlist}{cmd:)}}independent variables decomposed into positive
and negative partial sums{p_end}
{synopt :{cmd:est}{cmd:imator(}{it:string}{cmd:)}}panel estimator: {cmd:mg} (default)
or {cmd:pmg}{p_end}
{synopt :{cmd:l}{cmd:ags(}{it:#}{cmd:)}}ARDL lag order ({it:p} = {it:q}); default is
{cmd:lags(1)}{p_end}
{synopt :{cmd:csa}{cmd:lags(}{it:#}{cmd:)}}number of lags for cross-sectional averages
and global factor; default is {cmd:csalags(2)}{p_end}
{synopt :{cmd:global(}{varname}{cmd:)}}observable global common factor included
alongside cross-sectional averages{p_end}
{synopt :{cmd:four}{cmd:ier(}{it:#}{cmd:)}}number of Fourier frequencies {it:k} (0 to 5);
default is {cmd:fourier(1)} (set {cmd:0} to omit){p_end}

{syntab:Automatic selection}
{synopt :{opt autol:ag}}automatically select optimal ARDL lag order via AIC or BIC{p_end}
{synopt :{opt autof:ourier}}automatically select optimal Fourier frequency {it:k} via AIC
or BIC{p_end}
{synopt :{cmd:maxl}{cmd:ag(}{it:#}{cmd:)}}maximum ARDL lag order for grid search (1 to 8);
default is {cmd:maxlag(3)}{p_end}
{synopt :{cmd:maxf}{cmd:ourier(}{it:#}{cmd:)}}maximum Fourier frequency {it:k} for grid
search (1 to 5); default is {cmd:maxfourier(3)}{p_end}
{synopt :{cmd:ic(}{it:string}{cmd:)}}information criterion for grid search: {cmd:bic}
(default) or {cmd:aic}{p_end}

{syntab:Dynamic multipliers}
{synopt :{opt dmp:lot}}plot asymmetric cumulative dynamic multipliers for each variable
in {cmd:asym()}{p_end}
{synopt :{cmd:hor}{cmd:izon(}{it:#}{cmd:)}}forecast horizon {it:H} for cumulative dynamic
multipliers (2 to 100); default is {cmd:horizon(20)}{p_end}
{synopt :{cmd:dmg}{cmd:raph(}{it:filename}{cmd:)}}export dynamic multiplier graph to file
({cmd:.png}, {cmd:.pdf}, {cmd:.gph}, {cmd:.eps}){p_end}

{syntab:Bootstrap & export}
{synopt :{cmd:boot}{cmd:strap(}{it:#}{cmd:)}}number of Rademacher Panel Wild Bootstrap
replications; default is {cmd:bootstrap(0)} (asymptotic){p_end}
{synopt :{cmd:seed(}{it:#}{cmd:)}}random number seed for Panel Wild Bootstrap; default is
{cmd:seed(12345)}{p_end}
{synopt :{cmd:exportu}{cmd:nit(}{it:filename}{cmd:)}}export unit-specific long-run and
short-run tables to {cmd:.xlsx} or {cmd:.docx}{p_end}
{synopt :{opt replace}}overwrite existing {cmd:exportunit()} or {cmd:dmgraph()} file{p_end}
{synopt :{cmd:level(}{it:#}{cmd:)}}set confidence level; default is {cmd:level(95)}{p_end}
{synoptline}
{p2colreset}{...}
{p 4 6 2}* {cmd:asym(}{varlist}{cmd:)} is required and must be a subset of
{indepvars}.{p_end}
{p 4 6 2}Data must be {helpb xtset} prior to running {cmd:csfnardl}, with at least 2 valid
cross-sectional groups ({cmd:N_g >= 2}) remaining after lag generation. Requires Stata
15.0 or higher.{p_end}


{marker description}{...}
{title:Description}

{pstd}
{cmd:csfnardl} estimates the Cross-Sectionally Augmented Fourier Nonlinear Panel
Autoregressive Distributed Lag (CS-Fourier-NARDL) model. The command integrates five
econometric components in a unified framework:{p_end}

{phang2}
{bf:1. Nonlinear Panel ARDL Decomposition} ({help csfnardl##shin2014:Shin et al., 2014};
{help csfnardl##salisu2017:Salisu & Isah, 2017}): Decomposes variables specified in
{cmd:asym()} into cumulative positive ({it:varname}{cmd:_pos}) and negative
({it:varname}{cmd:_neg}) partial sum processes within a heterogeneous panel ARDL
framework to capture asymmetric long-run and short-run elasticities.{p_end}

{phang2}
{bf:2. Smooth Structural Breaks} ({help csfnardl##enders2012:Enders & Lee, 2012}):
Incorporates unit-specific low-frequency trigonometric Fourier terms
sin(2*pi*{it:k}*{it:t}/{it:T_i}) and cos(2*pi*{it:k}*{it:t}/{it:T_i}) to approximate
unknown smooth structural breaks without requiring pre-specified break dates, where
{it:t} is the within-panel time index and {it:T_i} is the panel-specific sample
length.{p_end}

{phang2}
{bf:3. Cross-Sectional Dependence & Observable Global Factor}
({help csfnardl##chudik2015:Chudik & Pesaran, 2015};
{help csfnardl##pesaran2006:Pesaran, 2006}): Augments the dynamic specification with
contemporaneous cross-sectional averages (CSA) of the dependent variable, symmetric
regressors, and decomposed partial sums, optionally combined with an observable global
factor ({cmd:global()}), along with {cmd:csalags(#)} lags, supporting Mean Group
({cmd:mg}) and Pooled Mean Group ({cmd:pmg}) estimation.{p_end}

{phang2}
{bf:4. Panel Wild Bootstrap Inference}: Implements a Rademacher Wild Bootstrap using
common time-period weights {it:w_t} in {c 123}-1, +1{c 125} across all cross-sectional
units to preserve cross-sectional error dependence and compute empirical covariance
matrices and two-sided {it:p}-values.{p_end}

{phang2}
{bf:5. Asymmetric Dynamic Multipliers} ({help csfnardl##shin2014:Shin et al., 2014}):
Recursively computes cumulative dynamic multipliers {it:m_h}(+) and {it:m_h}(-) over
horizon {it:h} = 0, 1, ..., {it:H}, tracing the asymmetric adjustment path from short-run
impact to long-run equilibrium, with optional empirical bootstrap percentile confidence
bands for the asymmetry curve {it:m_h}(+) - {it:m_h}(-).{p_end}


{marker options}{...}
{title:Options}

{dlgtab:Model specification}

{phang}
{cmd:asym(}{varlist}{cmd:)} specifies which independent variables from {indepvars}
should be partitioned into cumulative positive ({it:varname}{cmd:_pos} =
sum(max(D.{it:varname}, 0))) and negative ({it:varname}{cmd:_neg} =
sum(min(D.{it:varname}, 0))) partial sum processes. All variables in {cmd:asym()} must
appear in {indepvars}. Variables in {indepvars} not listed in {cmd:asym()} enter
symmetrically.{p_end}

{phang}
{cmd:estimator(}{it:string}{cmd:)} specifies the panel estimator:{p_end}

{phang2}
{cmd:mg} computes the {help csfnardl##pesaran1995:Pesaran and Smith (1995)} Mean Group
estimator by estimating unit-specific ARDL regressions via OLS, computing unit-level
long-run elasticities {it:theta_i} = -{it:beta_i} / {it:phi_i} with Delta-method
standard errors, and averaging parameters across panels with non-parametric cross-unit
covariance (default).{p_end}

{phang2}
{cmd:pmg} computes the {help csfnardl##pesaran1999:Pesaran, Shin, and Smith (1999)}
Pooled Mean Group estimator via iterative concentrated least squares (convergence
tolerance 1e-6, maximum 100 iterations), pooling long-run elasticities across all
units while allowing short-run dynamics, error correction speeds, Fourier terms, and
CSA/global factor loadings to vary by unit.{p_end}

{phang}
{cmd:lags(}{it:#}{cmd:)} specifies the lag order {it:p} = {it:q} for the short-run ARDL
dynamics (lags 1 to {it:p}-1 of {cmd:D.}{depvar} and lags 0 to {it:p} of
{cmd:D.}{it:indepvar}). Default is {cmd:lags(1)}.{p_end}

{phang}
{cmd:csalags(}{it:#}{cmd:)} specifies the number of lags of cross-sectional averages
(and of {cmd:global()}, if specified) included to filter common factors. Default is
{cmd:csalags(2)}.{p_end}

{phang}
{cmd:global(}{varname}{cmd:)} specifies an observable common global variable (such as
global oil prices, world GDP growth, or global financial stress) to include
contemporaneously and with {cmd:csalags(#)} lags alongside the cross-sectional
averages in each unit-specific equation.{p_end}

{phang}
{cmd:fourier(}{it:#}{cmd:)} specifies the number of Fourier frequencies {it:k} (allowed
integer values: {cmd:0} to {cmd:5}). Setting {cmd:fourier(0)} omits the Fourier terms.
Default is {cmd:fourier(1)}.{p_end}

{dlgtab:Automatic selection}

{phang}
{opt autolag} performs a grid search over ARDL lag orders from 1 to {cmd:maxlag(#)} on
a common estimation sample defined by the maximum lag order, selecting the
specification minimizing the average unit-level information criterion.{p_end}

{phang}
{opt autofourier} performs a grid search over Fourier frequencies {it:k} from 1 to
{cmd:maxfourier(#)} on the common estimation sample, selecting the frequency minimizing
the average unit-level information criterion. Can be combined with {cmd:autolag} for a
two-dimensional grid search.{p_end}

{phang}
{cmd:maxlag(}{it:#}{cmd:)} sets the upper bound for {cmd:autolag} (allowed integer
values: {cmd:1} to {cmd:8}). Default is {cmd:maxlag(3)}.{p_end}

{phang}
{cmd:maxfourier(}{it:#}{cmd:)} sets the upper bound for {cmd:autofourier} (allowed
integer values: {cmd:1} to {cmd:5}). Default is {cmd:maxfourier(3)}.{p_end}

{phang}
{cmd:ic(}{it:string}{cmd:)} selects the information criterion used when {cmd:autolag} or
{cmd:autofourier} is specified: {cmd:bic} (default) or {cmd:aic}.{p_end}

{dlgtab:Dynamic multipliers}

{phang}
{opt dmplot} generates and displays asymmetric dynamic multiplier graphs showing
cumulative responses to positive shocks {it:m_h}(+), negative shocks {it:m_h}(-), and
their difference {it:m_h}(+) - {it:m_h}(-) over {it:h} = 0, ..., {cmd:horizon(#)}. For
{cmd:mg}, dynamic multipliers are computed per unit and averaged across units; for
{cmd:pmg}, multipliers are evaluated at the pooled parameter estimates.
When {cmd:bootstrap(#)} > 0, empirical percentile confidence bands for the asymmetry
difference are plotted.{p_end}

{phang}
{cmd:horizon(}{it:#}{cmd:)} sets the maximum forecast horizon {it:H} (allowed integer
values: {cmd:2} to {cmd:100}) for dynamic multiplier computation. Default is
{cmd:horizon(20)}.{p_end}

{phang}
{cmd:dmgraph(}{it:filename}{cmd:)} exports the dynamic multiplier graph (or combined
multi-panel graph named {cmd:_dm_combined} when multiple variables are in {cmd:asym()})
to {it:filename} (supports {cmd:.png}, {cmd:.pdf}, {cmd:.gph}, {cmd:.eps}).
Automatically implies {cmd:dmplot}.{p_end}

{dlgtab:Bootstrap & export}
{phang}
{cmd:bootstrap(}{it:#}{cmd:)} specifies the number of Rademacher Panel Wild Bootstrap
replications. For each replication {it:b}, a common Rademacher weight {it:w_t} in
{c 123}-1, +1{c 125} is drawn per time period {it:t} across all cross-sectional units
{it:i} = 1, ..., {it:N} to preserve cross-sectional covariance, generating bootstrap
dependent observations {it:dy*_it} = {it:yhat_it} + {it:w_t} * {it:e_it}. Replaces
{cmd:e(V)} with the bootstrap covariance matrix and computes centered empirical
two-sided {it:p}-values. Default is {cmd:bootstrap(0)} (asymptotic inference).{p_end}

{phang}
{cmd:seed(}{it:#}{cmd:)} sets the random seed for reproducible Panel Wild Bootstrap
results. Default is {cmd:seed(12345)}.{p_end}

{phang}
{cmd:exportunit(}{it:filename}{cmd:)} exports unit-specific long-run and short-run
coefficient and standard error tables (including unit-level Delta-method standard
errors for long-run coefficients) to an Excel workbook ({cmd:.xlsx}, saved across 4
worksheets: {cmd:Long_Run_Coef}, {cmd:Long_Run_SE}, {cmd:Short_Run_Coef},
{cmd:Short_Run_SE}) or a landscape letter-size Microsoft Word document ({cmd:.docx},
formatted as 4 bordered tables). Note: For {cmd:pmg}, long-run entries reflect the
pooled estimates.{p_end}

{phang}
{opt replace} allows {cmd:exportunit()} and {cmd:dmgraph()} to overwrite existing
files.{p_end}

{phang}
{cmd:level(}{it:#}{cmd:)} sets the confidence level for parameter tables and bootstrap
dynamic multiplier confidence bands; default is {cmd:level(95)}.{p_end}


{marker remarks}{...}
{title:Remarks}
{pstd}
{bf:Equation structure and parameter naming}{p_end}
{pstd}
{cmd:csfnardl} posts a two-equation parameter vector {cmd:e(b)} with equation names
{cmd:Long_Run} and {cmd:Short_Run}:{p_end}
{phang2}
{cmd:Long_Run}: Contains long-run elasticities for symmetric variables ({it:varname})
and decomposed asymmetric variables ({it:varname}{cmd:_pos} and
{it:varname}{cmd:_neg}), defined as {it:theta} = -{it:beta} / {it:phi}.{p_end}
{phang2}
{cmd:Short_Run}: Contains the error correction speed of adjustment ({cmd:ECT},
corresponding to {cmd:L.}{depvar}), lagged dependent variable differences
({cmd:LD1_}{depvar}, ..., {cmd:LD}{it:p-1}{cmd:_}{depvar} when {cmd:lags()} > 1),
contemporaneous regressor differences ({cmd:D_}{it:varname},
{cmd:D_}{it:varname}{cmd:_pos}, {cmd:D_}{it:varname}{cmd:_neg}), and lagged regressor
differences ({cmd:LD1_}{it:varname}, ..., {cmd:LD}{it:p}{cmd:_}{it:varname}).{p_end}
{pstd}
{bf:Built-in asymmetry Wald tests}{p_end}
{pstd}
Following estimation, {cmd:csfnardl} automatically conducts and displays two Wald tests
for each variable in {cmd:asym()}:{p_end}
{phang2}
1. Long-run asymmetry testing H0: {cmd:[Long_Run]}{it:varname}{cmd:_pos} =
{cmd:[Long_Run]}{it:varname}{cmd:_neg}.{p_end}
{phang2}
2. Short-run cumulative asymmetry testing H0: sum_(l=0)^(p) {it:pi}_(l,pos) =
sum_(l=0)^(p) {it:pi}_(l,neg).{p_end}


{marker examples}{...}
{title:Examples}
{pstd}Setup panel dataset{p_end}
{phang2}{cmd:. webuse grunfeld, clear}{p_end}
{phang2}{cmd:. xtset company year}{p_end}
{pstd}Log transformation{p_end}
{phang2}{cmd:. gen linvest = ln(invest)}{p_end}
{phang2}{cmd:. gen lmvalue = ln(mvalue)}{p_end}
{phang2}{cmd:. gen lkstock = ln(kstock)}{p_end}
{pstd}Mean Group CS-Fourier-NARDL with 500 Wild Bootstrap replications and dynamic
multiplier plot{p_end}
{phang2}{cmd:. csfnardl linvest lmvalue, asym(lmvalue) estimator(mg) lags(1)}
{cmd:csalags(1) fourier(1) bootstrap(500) dmplot horizon(15)}{p_end}
{pstd}Pooled Mean Group CS-Fourier-NARDL with 500 Wild Bootstrap replications and
saved multiplier graph{p_end}
{phang2}{cmd:. csfnardl linvest lmvalue, asym(lmvalue) estimator(pmg) lags(1)}
{cmd:csalags(1) fourier(1) bootstrap(500) dmgraph("dm_plot.png") replace}{p_end}
{pstd}Pooled Mean Group CS-NARDL without Fourier terms{p_end}
{phang2}{cmd:. csfnardl linvest lmvalue, asym(lmvalue) estimator(pmg) lags(1)}
{cmd:csalags(1) fourier(0) bootstrap(500) dmgraph("dm_plot.png") replace}{p_end}
{pstd}CS-Fourier-NARDL with an observable global factor{p_end}
{phang2}{cmd:. bysort year: egen glob_mvalue = mean(lmvalue)}{p_end}
{phang2}{cmd:. csfnardl linvest lmvalue, asym(lmvalue) estimator(mg) lags(1)}
{cmd:csalags(1) global(glob_mvalue) fourier(1)}{p_end}


{marker results}{...}
{title:Stored results}
{pstd}
{cmd:csfnardl} stores the following in {cmd:e()}:{p_end}
{synoptset 22 tabbed}{...}
{synopthdr:Scalars}
{synoptline}
{synopt:{cmd:e(N)}}number of observations{p_end}
{synopt:{cmd:e(N_g)}}number of cross-sectional groups{p_end}
{synopt:{cmd:e(N_clust)}}number of cross-sectional clusters ({cmd:N_g}){p_end}
{synopt:{cmd:e(df_r)}}residual degrees of freedom ({cmd:N_g} - 1){p_end}
{synopt:{cmd:e(lags)}}selected or specified ARDL lag order{p_end}
{synopt:{cmd:e(csalags)}}number of cross-sectional average lags{p_end}
{synopt:{cmd:e(fourier)}}selected or specified Fourier frequency {it:k}{p_end}
{synopt:{cmd:e(bootstrap)}}number of Wild Bootstrap replications{p_end}
{synopt:{cmd:e(horizon)}}dynamic multiplier forecast horizon {it:H}{p_end}
{synoptline}
{p2colreset}{...}
{synoptset 22 tabbed}{...}
{synopthdr:Macros}
{synoptline}
{synopt:{cmd:e(cmd)}}{cmd:csfnardl}{p_end}
{synopt:{cmd:e(author)}}Afees Salisu{p_end}
{synopt:{cmd:e(depvar)}}name of dependent variable{p_end}
{synopt:{cmd:e(estimator)}}estimator ({cmd:mg} or {cmd:pmg}){p_end}
{synopt:{cmd:e(asym)}}list of asymmetric variables{p_end}
{synopt:{cmd:e(global)}}name of observable global factor (if specified){p_end}
{synopt:{cmd:e(properties)}}{cmd:b V}{p_end}
{synoptline}
{p2colreset}{...}
{synoptset 22 tabbed}{...}
{synopthdr:Matrices}
{synoptline}
{synopt:{cmd:e(b)}}coefficient vector ({cmd:Long_Run} equation with
{it:varname}{cmd:_pos}/{it:varname}{cmd:_neg}; {cmd:Short_Run} equation with
{cmd:ECT}, {cmd:D_}{it:varname}, and {cmd:LD#_}{it:varname}){p_end}
{synopt:{cmd:e(V)}}variance-covariance matrix of the estimators (replaced by
bootstrap covariance if {cmd:bootstrap()} > 0){p_end}
{synopt:{cmd:e(lr_asym)}}n_asym x 3 matrix of long-run asymmetry Wald test results
({cmd:Diff_Mean}, {cmd:Chi2}, {cmd:P_value}){p_end}
{synopt:{cmd:e(sr_asym)}}n_asym x 3 matrix of short-run cumulative asymmetry Wald test
results ({cmd:Diff_Mean}, {cmd:Chi2}, {cmd:P_value}){p_end}
{synopt:{cmd:e(dm_}{it:varname}{cmd:)}}(H+1) x 6 matrix of dynamic multipliers
({cmd:Horizon}, {cmd:DM_Pos}, {cmd:DM_Neg}, {cmd:DM_Diff}, {cmd:CI_Low},
{cmd:CI_High}){p_end}
{synopt:{cmd:e(unit_b)}}N_g x K matrix of unit-specific long-run and short-run
coefficients{p_end}
{synopt:{cmd:e(unit_se)}}N_g x K matrix of unit-specific standard errors{p_end}
{synopt:{cmd:e(p_boot)}}1 x K vector of empirical two-sided Wild Bootstrap
{it:p}-values (if {cmd:bootstrap()} > 0){p_end}
{synopt:{cmd:e(boot_reps)}}B x K matrix of bootstrap parameter replications (if
{cmd:bootstrap()} > 0){p_end}
{synoptline}
{p2colreset}{...}
{synoptset 22 tabbed}{...}
{synopthdr:Functions}
{synoptline}
{synopt:{cmd:e(sample)}}marks estimation sample{p_end}
{synoptline}
{p2colreset}{...}


{marker references}{...}
{title:References}
{marker chudik2015}{...}
{phang}
Chudik, A., and M. H. Pesaran. 2015.
Common correlated effects estimation of heterogeneous dynamic panel data models with
weakly exogenous regressors.
{it:Journal of Econometrics} 188: 393-420.{p_end}
{marker enders2012}{...}
{phang}
Enders, W., and J. Lee. 2012.
The flexible Fourier form and Dickey-Fuller type unit root tests.
{it:Economics Letters} 117: 196-199.{p_end}
{marker pesaran2006}{...}
{phang}
Pesaran, M. H. 2006.
Estimation and inference in large heterogeneous panels with a multifactor error
structure.
{it:Econometrica} 74: 967-1012.{p_end}
{marker pesaran1995}{...}
{phang}
Pesaran, M. H., and R. Smith. 1995.
Estimating long-run relationships from dynamic heterogeneous panels.
{it:Journal of Econometrics} 68: 79-113.{p_end}
{marker pesaran1999}{...}
{phang}
Pesaran, M. H., Y. Shin, and R. P. Smith. 1999.
Pooled mean group estimation of dynamic heterogeneous panels.
{it:Journal of the American Statistical Association} 94: 621-634.{p_end}
{marker salisu2017}{...}
{phang}
Salisu, A. A., and K. O. Isah. 2017.
Revisiting the oil price and stock market nexus: A nonlinear Panel ARDL approach.
{it:Economic Modelling} 66: 258-271.{p_end}
{marker shin2014}{...}
{phang}
Shin, Y., B. Yu, and M. Greenwood-Nimmo. 2014.
Modelling asymmetric cointegration and dynamic multipliers in a nonlinear ARDL
framework.
In {it:Festschrift in Honor of Peter Schmidt: Econometric Methods and Applications},
ed. R. C. Sickles and W. C. Horrace, 281-314. New York: Springer.{p_end}


{marker author}{...}
{title:Author}
{pstd}
Afees Salisu{break}
Centre for Econometrics and Applied Research (CEAR){break}
Ibadan, Nigeria{break}
{browse "mailto:aa.salisu@cear.org.ng":aa.salisu@cear.org.ng}{p_end}
