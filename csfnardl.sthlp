{smcl}
{* *! version 1.1.0  14dec2026}{...}
{viewerjumpto "Syntax" "csfnardl##syntax"}{...}
{viewerjumpto "Description" "csfnardl##description"}{...}
{viewerjumpto "Options" "csfnardl##options"}{...}
{viewerjumpto "Examples" "csfnardl##examples"}{...}
{viewerjumpto "Stored results" "csfnardl##results"}{...}
{viewerjumpto "References" "csfnardl##references"}{...}
{viewerjumpto "Author" "csfnardl##author"}{...}
{title:Title}

{p2colset 5 18 20 2}{...}
{p2col :{hi:csfnardl} {hline 2}}Cross-Sectionally Augmented Fourier Nonlinear Panel ARDL{p_end}
{p2colreset}{...}


{marker syntax}{...}
{title:Syntax}

{p 8 17 2}
{cmd:csfnardl} {depvar} {indepvars} {ifin} {cmd:,} {opt asym(varlist)} [{it:options}]

{synoptset 26 tabbed}{...}
{synopthdr}
{synoptline}
{syntab:Model}
{p2coldent :* {opt asym(varlist)}}regressors decomposed into positive and negative partial sums; must be a subset of {it:indepvars}{p_end}
{synopt :{opt est:imator(string)}}panel estimator: {cmd:mg} (Mean Group, default) or {cmd:pmg} (Pooled Mean Group){p_end}
{synopt :{opt l:ags(#)}}ARDL short-run lag order {it:p}; default is {cmd:lags(1)}{p_end}
{synopt :{opt csa:lags(#)}}lag order for cross-sectional averages (and global factor); default is {cmd:csalags(2)}{p_end}
{synopt :{opt global(varname)}}observable common global factor included alongside cross-sectional averages{p_end}
{synopt :{opt four:ier(#)}}cumulative Fourier frequency {it:k} (0 to 5); default is {cmd:fourier(1)}{p_end}

{syntab:Automatic Selection}
{synopt :{opt autol:ag}}select optimal ARDL lag order {it:p} via grid search{p_end}
{synopt :{opt autof:ourier}}select optimal Fourier frequency {it:k} via grid search{p_end}
{synopt :{opt maxl:ag(#)}}maximum ARDL lag order for grid search (1 to 8); default is {cmd:maxlag(3)}{p_end}
{synopt :{opt maxf:ourier(#)}}maximum Fourier frequency for grid search (1 to 5); default is {cmd:maxfourier(3)}{p_end}
{synopt :{opt ic(string)}}information criterion for grid search: {cmd:bic} (default) or {cmd:aic}{p_end}

{syntab:Inference & Dynamic Multipliers}
{synopt :{opt boot:strap(#)}}number of Rademacher panel wild bootstrap replications; default is {cmd:0} (asymptotic){p_end}
{synopt :{opt seed(#)}}random-number seed for panel wild bootstrap; default is {cmd:seed(12345)}{p_end}
{synopt :{opt dmp:lot}}plot asymmetric cumulative dynamic multipliers{p_end}
{synopt :{opt hor:izon(#)}}horizon {it:H} for dynamic multipliers (2 to 100); default is {cmd:horizon(20)}{p_end}
{synopt :{opt dmg:raph(filename)}}save dynamic multiplier graph to {it:filename} (implies {cmd:dmplot}){p_end}

{syntab:Export & Reporting}
{synopt :{opt exportu:nit(filename)}}export unit-specific long-run and short-run estimates to Excel ({cmd:.xlsx}) or Word ({cmd:.docx}){p_end}
{synopt :{opt replace}}overwrite existing files specified in {cmd:dmgraph()} or {cmd:exportunit()}{p_end}
{synopt :{opt level(#)}}set confidence level; default is {cmd:level(95)}{p_end}
{synoptline}
{p2colreset}{...}
{p 4 6 2}* {opt asym(varlist)} is required.{p_end}
{p 4 6 2}You must {helpb xtset} your data before using {cmd:csfnardl}.{p_end}
{p 4 6 2}{it:depvar} and {it:indepvars} may contain time-series operators.{p_end}


{marker description}{...}
{title:Description}

{pstd}
{cmd:csfnardl} estimates a Cross-Sectionally Augmented Fourier Nonlinear Panel Autoregressive Distributed Lag (CS-Fourier-NARDL) model for heterogeneous dynamic panels. It jointly addresses four major features of macro-panel and financial time-series data:

{phang2}1. {bf:Short- and long-run nonlinearity/asymmetry} via positive and negative partial sum decompositions of selected regressors ({help csfnardl##references:Shin, Yu, and Greenwood-Nimmo 2014}).{p_end}

{phang2}2. {bf:Unobserved common factors and cross-sectional dependence} by augmenting the unit-level error-correction regressions with cross-sectional averages of the dependent variable, symmetric regressors, and partial-sum components, along with their lags ({help csfnardl##references:Chudik and Pesaran 2015}). An optional observable common factor ({opt global()}) can also be included.{p_end}

{phang2}3. {bf:Smooth structural breaks and nonlinear deterministic trends} approximated using low-frequency trigonometric Fourier terms {it:sin(2*pi*k*t/T)} and {it:cos(2*pi*k*t/T)} for {it:k = 1, ..., fourier} ({help csfnardl##references:Enders and Lee 2012}).{p_end}

{phang2}4. {bf:Slope heterogeneity} via either the Mean Group ({cmd:mg}) estimator ({help csfnardl##references:Pesaran and Smith 1995}), which averages unit-specific long-run and short-run parameters across panels, or the Pooled Mean Group ({cmd:pmg}) estimator ({help csfnardl##references:Pesaran, Shin, and Smith 1999}), which constrains long-run elasticities to be homogeneous across units while allowing short-run dynamics, error-correction speeds, Fourier coefficients, and factor loadings to vary across units.{p_end}

{pstd}
After estimation, {cmd:csfnardl} automatically performs Wald tests for long-run asymmetry ({it:H0: theta_pos = theta_neg}) and short-run cumulative asymmetry ({it:H0: sum(pi_pos) = sum(pi_neg)}), computes asymmetric cumulative dynamic multipliers over horizon {it:H}, and optionally conducts Mata-accelerated Rademacher panel wild bootstrap inference ({help csfnardl##references:Wu 1986}; {help csfnardl##references:Mammen 1993}) that preserves cross-sectional error dependence.


{marker options}{...}
{title:Options}

{dlgtab:Model}

{phang}
{opt asym(varlist)} specifies the independent variables to be decomposed into positive ({it:x_pos}) and negative ({it:x_neg}) partial sum processes. Every variable listed in {cmd:asym()} must also appear in {it:indepvars}. Variables in {it:indepvars} not listed in {cmd:asym()} enter linearly (symmetrically).

{phang}
{opt estimator(string)} specifies the panel estimator:
{p_end}

{phang2}{cmd:mg} (the default) computes the Cross-Sectionally Augmented Fourier NARDL Mean Group estimator by estimating unit-specific error-correction models and averaging parameters across all {it:N} units. Long-run unit standard errors are computed via the delta method, and group-mean covariance is estimated nonparametrically across units.{p_end}

{phang2}{cmd:pmg} computes the Pooled Mean Group estimator via iterative concentrated least squares, restricting long-run elasticities ({it:Long_Run}) to be identical across units while leaving short-run parameters ({it:Short_Run}), error-correction terms ({cmd:ECT}), Fourier terms, and cross-sectional averages unrestricted.{p_end}

{phang}
{opt lags(#)} sets the ARDL lag order {it:p} for short-run first-differenced terms. Specifically, {it:p - 1} lags of {it:D.depvar} and {it:0} through {it:p} lags of first-differenced regressors are included. Default is {cmd:lags(1)}.

{phang}
{opt csalags(#)} sets the number of lags of the cross-sectional averages (and of {opt global()}, if specified) included to filter unobserved common factors. Default is {cmd:csalags(2)}.

{phang}
{opt global(varname)} specifies an observed common global shock or factor (e.g., global oil prices, VIX, or world interest rate) that is common across panels. It is included contemporaneously and up to {opt csalags(#)} lags alongside the cross-sectional averages. {it:varname} must not be included in {it:indepvars}.

{phang}
{opt fourier(#)} sets the cumulative Fourier frequency {it:k} (integer from {cmd:0} to {cmd:5}). Setting {cmd:fourier(0)} omits Fourier terms; {cmd:fourier(1)} includes {it:sin(2*pi*t/T)} and {it:cos(2*pi*t/T)}; {cmd:fourier(k)} includes frequencies {it:1, ..., k}. Default is {cmd:fourier(1)}.

{dlgtab:Automatic Selection}

{phang}
{opt autolag} activates a grid search from {cmd:1} to {opt maxlag(#)} to select the ARDL lag order {it:p} that minimizes the average unit-level information criterion specified in {opt ic()}.

{phang}
{opt autofourier} activates a grid search from {cmd:1} to {opt maxfourier(#)} to select the Fourier frequency {it:k} that minimizes the average unit-level information criterion specified in {opt ic()}. Can be combined with {opt autolag} for a joint 2D grid search over {it:(p, k)}.

{phang}
{opt maxlag(#)} sets the upper bound for {opt autolag} (allowed range: {cmd:1} to {cmd:8}). Default is {cmd:maxlag(3)}.

{phang}
{opt maxfourier(#)} sets the upper bound for {opt autofourier} (allowed range: {cmd:1} to {cmd:5}). Default is {cmd:maxfourier(3)}.

{phang}
{opt ic(string)} specifies the information criterion used when {opt autolag} or {opt autofourier} is invoked: {cmd:bic} (Bayesian information criterion, default) or {cmd:aic} (Akaike information criterion).

{dlgtab:Inference & Dynamic Multipliers}

{phang}
{opt bootstrap(#)} specifies the number of Rademacher panel wild bootstrap replications used to compute empirical covariance matrices, two-sided bootstrap p-values, and percentile confidence bands for the asymmetric dynamic multipliers. A single Rademacher weight {it:w_t in {-1, +1}} is drawn per time period {it:t} and applied across all cross-sectional units simultaneously to preserve cross-sectional residual correlation. Default is {cmd:bootstrap(0)} (asymptotic inference).

{phang}
{opt seed(#)} sets the random-number generator seed for reproducible bootstrap results. Default is {cmd:seed(12345)}.

{phang}
{opt dmplot} generates graphs of the cumulative dynamic multipliers over horizons {it:h = 0, 1, ..., horizon} for positive shocks, negative shocks, and their difference (asymmetry). If {opt bootstrap(#)} > 0, empirical percentile confidence intervals for the asymmetry curve are shaded. When multiple variables are specified in {opt asym()}, individual plots are combined into a single panel graph.

{phang}
{opt horizon(#)} sets the maximum forecast horizon {it:H} (from {cmd:2} to {cmd:100}) for computing dynamic multipliers. Default is {cmd:horizon(20)}.

{phang}
{opt dmgraph(filename)} exports the dynamic multiplier plot to {it:filename} (e.g., {cmd:.png}, {cmd:.pdf}, {cmd:.eps}). Specifying {cmd:dmgraph()} automatically enables {opt dmplot}.
{dlgtab:Export & Reporting}

{phang}
{opt exportunit(filename)} exports four tables of unit-specific estimates (long-run coefficients, long-run standard errors, short-run coefficients including ECT, and short-run standard errors) to an Excel workbook ({cmd:.xlsx}) across four sheets or to a Word document ({cmd:.docx}) in landscape orientation. Value labels attached to the panel identifier are automatically used as row names.

{phang}
{opt replace} permits {opt dmgraph()} and {opt exportunit()} to overwrite existing files.

{phang}
{opt level(#)} specifies the confidence level, as a percentage, for confidence intervals and dynamic multiplier error bands. The default is {cmd:level(95)} or as set by {helpb set level}.


{marker examples}{...}
{title:Examples}
{pstd}Setup panel structure{p_end}
{phang2}{cmd:. xtset id time}{p_end}
{pstd}1. Mean Group CS-Fourier-NARDL with one asymmetric regressor ({cmd:x1}) and one symmetric regressor ({cmd:x2}){p_end}
{phang2}{cmd:. csfnardl y x1 x2, asym(x1) estimator(mg) lags(1) csalags(2) fourier(1)}{p_end}
{pstd}2. Pooled Mean Group estimation with an observable global shock ({cmd:global_oil}){p_end}
{phang2}{cmd:. csfnardl y x1 x2, asym(x1) estimator(pmg) lags(1) csalags(1) fourier(1) global(global_oil)}{p_end}
{pstd}3. Joint automatic selection of ARDL lag order and Fourier frequency using BIC{p_end}
{phang2}{cmd:. csfnardl y x1 x2, asym(x1) estimator(mg) autolag autofourier maxlag(3) maxfourier(3) ic(bic)}{p_end}
{pstd}4. Wild bootstrap inference (500 replications), dynamic multiplier plot, and Excel export of unit-level estimates{p_end}
{phang2}{cmd:. csfnardl y x1 x2, asym(x1) estimator(mg) lags(1) csalags(1) fourier(1) bootstrap(500) seed(42) horizon(15) dmplot dmgraph("dm_plot.png") exportunit("unit_results.xlsx") replace}{p_end}
{pstd}5. Multiple asymmetric regressors under PMG with Word export{p_end}
{phang2}{cmd:. csfnardl y x1 x2, asym(x1 x2) estimator(pmg) bootstrap(500) dmgraph("dm_combined.png") exportunit("unit_results.docx") replace}{p_end}


{marker results}{...}
{title:Stored results}

{pstd}
{cmd:csfnardl} stores the following in {cmd:e()}:{p_end}

{synoptset 22 tabbed}{...}
{synopthdr:Scalars}
{synoptline}
{synopt:{cmd:e(N)}}number of observations{p_end}
{synopt:{cmd:e(N_g)}}number of panel groups (units){p_end}
{synopt:{cmd:e(N_clust)}}number of panel groups (units){p_end}
{synopt:{cmd:e(df_r)}}residual degrees of freedom ({it:N_g - 1}){p_end}
{synopt:{cmd:e(lags)}}selected or specified ARDL lag order {it:p}{p_end}
{synopt:{cmd:e(csalags)}}lag order of cross-sectional averages{p_end}
{synopt:{cmd:e(fourier)}}selected or specified Fourier frequency {it:k}{p_end}
{synopt:{cmd:e(bootstrap)}}number of bootstrap replications ({cmd:0} if asymptotic){p_end}
{synopt:{cmd:e(horizon)}}horizon {it:H} for dynamic multipliers{p_end}
{synoptline}
{p2colreset}{...}


{synoptset 22 tabbed}{...}
{synopthdr:Macros}
{synoptline}
{synopt:{cmd:e(cmd)}}{cmd:csfnardl}{p_end}
{synopt:{cmd:e(depvar)}}name of dependent variable{p_end}
{synopt:{cmd:e(estimator)}}{cmd:mg} or {cmd:pmg}{p_end}
{synopt:{cmd:e(asym)}}list of asymmetric variables{p_end}
{synopt:{cmd:e(global)}}name of global factor variable (if specified){p_end}
{synopt:{cmd:e(author)}}{cmd:Afees Salisu}{p_end}
{synopt:{cmd:e(properties)}}{cmd:b V}{p_end}
{synoptline}
{p2colreset}{...}


{synoptset 22 tabbed}{...}
{synopthdr:Matrices}
{synoptline}
{synopt:{cmd:e(b)}}coefficient vector (multi-equation: {cmd:Long_Run} and {cmd:Short_Run}){p_end}
{synopt:{cmd:e(V)}}variance-covariance matrix of estimators{p_end}
{synopt:{cmd:e(unit_b)}}matrix of unit-specific long-run and short-run coefficients ({it:N_g x K}){p_end}
{synopt:{cmd:e(unit_se)}}matrix of unit-specific long-run and short-run standard errors ({it:N_g x K}){p_end}
{synopt:{cmd:e(lr_asym)}}long-run asymmetry Wald test results ({cmd:Diff_Mean}, {cmd:Chi2}, {cmd:P_value}){p_end}
{synopt:{cmd:e(sr_asym)}}short-run cumulative asymmetry Wald test results ({cmd:Diff_Mean}, {cmd:Chi2}, {cmd:P_value}){p_end}
{synopt:{cmd:e(dm_}{it:varname}{cmd:)}}dynamic multiplier matrix ({it:(H+1) x 6}: {cmd:Horizon}, {cmd:DM_Pos}, {cmd:DM_Neg}, {cmd:DM_Diff}, {cmd:CI_Low}, {cmd:CI_High}) for each variable in {cmd:asym()}{p_end}
{synopt:{cmd:e(p_boot)}}empirical two-sided wild bootstrap p-values (if {cmd:bootstrap()} > 0){p_end}
{synopt:{cmd:e(boot_reps)}}matrix of bootstrap parameter replications ({it:B x K}, if {cmd:bootstrap()} > 0){p_end}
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
Chudik, A., and M. H. Pesaran. 2015. Common correlated effects estimation of heterogeneous dynamic panel data models with weakly exogenous regressors. {it:Journal of Econometrics} 188: 393-420.{p_end}

{marker enders2012}{...}
{phang}
Enders, W., and J. Lee. 2012. The flexible Fourier form and Dickey-Fuller type unit root tests. {it:Economics Letters} 117: 196-199.{p_end}

{marker mammen1993}{...}
{phang}
Mammen, E. 1993. Bootstrap and wild bootstrap for high dimensional linear models. {it:Annals of Statistics} 21: 255-285.{p_end}

{marker pesaran1999}{...}
{phang}
Pesaran, M. H., Y. Shin, and R. P. Smith. 1999. Pooled mean group estimation of dynamic heterogeneous panels. {it:Journal of the American Statistical Association} 94: 621-634.{p_end}

{marker pesaran1995}{...}
{phang}
Pesaran, M. H., and R. Smith. 1995. Estimating long-run relationships from dynamic heterogeneous panels. {it:Journal of Econometrics} 68: 79-113.{p_end}

{marker shin2014}{...}
{phang}
Shin, Y., B. Yu, and M. Greenwood-Nimmo. 2014. Modelling asymmetric cointegration and dynamic multipliers in a nonlinear ARDL framework. In {it:Festschrift in Honor of Peter Schmidt: Econometric Methods and Applications}, ed. R. C. Sickles and W. C. Horrace, 281-314. New York: Springer.{p_end}

{marker wu1986}{...}
{phang}
Wu, C. F. J. 1986. Jackknife, bootstrap and other resampling methods in regression analysis. {it:Annals of Statistics} 14: 1261-1295.{p_end}


{marker author}{...}
{title:Author}

{pstd}
Afees Salisu{break}
Centre for Econometrics and Applied Research (CEAR){break}
Ibadan, Nigeria{break}
Email: {browse "mailto:aa.salisu@cear.org.ng":aa.salisu@cear.org.ng}{p_end}

{hline}