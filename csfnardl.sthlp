{smcl}
{* *! version 1.3.0  27dec2026}{...}
{vieweralsosee "[XT] xtreg" "help xtreg"}{...}
{vieweralsosee "[TS] ardl" "help ardl"}{...}
{viewerjumpto "Syntax" "csfnardl##syntax"}{...}
{viewerjumpto "Description" "csfnardl##description"}{...}
{viewerjumpto "Options" "csfnardl##options"}{...}
{viewerjumpto "Examples" "csfnardl##examples"}{...}
{viewerjumpto "Stored results" "csfnardl##results"}{...}
{viewerjumpto "Author" "csfnardl##author"}{...}
{viewerjumpto "References" "csfnardl##references"}{...}
{title:Title}

{p2colset 5 18 20 2}{...}
{p2col:{hi:csfnardl} {hline 2}}Cross-Sectionally Augmented Fourier Nonlinear Panel ARDL{p_end}
{p2colreset}{...}


{marker syntax}{...}
{title:Syntax}

{p 8 17 2}
{cmd:csfnardl} {depvar} {indepvars} {ifin} {cmd:,} {opt asym(varlist)} [{it:options}]

{synoptset 26 tabbed}{...}
{synopthdr}
{synoptline}
{syntab:Model}
{p2coldent :* {opt asym(varlist)}}variables to decompose into positive and negative partial sums{p_end}
{synopt :{opt est:imator(string)}}panel estimator: {cmd:mg} (Mean Group, default) or {cmd:pmg} (Pooled Mean Group){p_end}
{synopt :{opt l:ags(#)}}ARDL short-run lag order {it:p}; default is {cmd:lags(1)}{p_end}
{synopt :{opt csa:lags(#)}}lag order {it:q} for cross-sectional averages; default is {cmd:csalags(2)}{p_end}
{synopt :{opt global(varname)}}optional observed common/global factor included alongside CSAs{p_end}

{syntab:Fourier Approximation}
{synopt :{opt four:ier(#)}}fixed fractional or integer Fourier frequency {it:k}; default is {cmd:fourier(1.5)} (set {cmd:0} to omit){p_end}
{synopt :{opt kmin(#)}}minimum frequency in Fourier grid search and {cmd:supW} test; default is {cmd:kmin(0.5)}{p_end}
{synopt :{opt kmax(#)}}maximum frequency in Fourier grid search and {cmd:supW} test; default is {cmd:kmax(5.0)}{p_end}
{synopt :{opt kstep(#)}}grid step size for fractional Fourier frequencies; default is {cmd:kstep(0.1)}{p_end}
{synopt :{opt cumul:ative}}use cumulative integer harmonics {it:1, ..., k} instead of a single fractional frequency{p_end}
{synopt :{opt autol:ag}}select optimal ARDL lag order {it:p} over {cmd:1} to {opt maxlag(#)}{p_end}
{synopt :{opt autof:ourier}}select optimal Fourier frequency {it:k} over [{opt kmin()}, {opt kmax()}]{p_end}
{synopt :{opt maxl:ag(#)}}maximum ARDL lag order when {cmd:autolag} is specified; default is {cmd:maxlag(3)}{p_end}
{synopt :{opt ic(string)}}selection criterion for grid search: {cmd:ssr} (default), {cmd:aic}, or {cmd:bic}{p_end}

{syntab:Bootstrap & Inference}
{synopt :{opt boot:strap(#)}}number of wild bootstrap replications; default is {cmd:bootstrap(0)} (asymptotic){p_end}
{synopt :{opt boott:ype(string)}}wild bootstrap multiplier distribution: {cmd:gaussian} (default) or {cmd:rademacher}{p_end}
{synopt :{opt seed(#)}}random number seed for reproducibility; default is {cmd:seed(12345)}{p_end}
{synopt :{opt level(#)}}set confidence level; default is {cmd:level(95)}{p_end}

{syntab:Dynamic Multipliers & Export}
{synopt :{opt dmp:lot}}plot cumulative asymmetric dynamic multipliers{p_end}
{synopt :{opt hor:izon(#)}}horizon {it:H} for dynamic multipliers; default is {cmd:horizon(20)}{p_end}
{synopt :{opt dmg:raph(filename)}}save dynamic multiplier plot to {it:filename} (e.g., {cmd:.png}, {cmd:.pdf}){p_end}
{synopt :{opt exportu:nit(filename)}}export unit-specific long-run and short-run tables to {cmd:.xlsx} or {cmd:.docx}{p_end}
{synopt :{opt replace}}overwrite existing output files{p_end}
{synoptline}
{p2colreset}{...}
{p 4 6 2}* {opt asym(varlist)} is required. Variables listed in {opt asym()} must also appear in {indepvars}.{p_end}
{p 4 6 2}Data must be {helpb xtset} prior to running {cmd:csfnardl}.{p_end}


{marker description}{...}
{title:Description}

{pstd}
{cmd:csfnardl} estimates the Cross-Sectionally Augmented Fourier Nonlinear Panel Autoregressive Distributed Lag (CS-Fourier-NARDL) model using either the Mean Group ({cmd:mg}) or Pooled Mean Group ({cmd:pmg}) estimator (Pesaran & Smith, 1995; Pesaran et al., 1999).

{pstd}
The estimator extends the nonlinear panel ARDL framework of Salisu and Isah (2017) and Salisu and Ndako (2018) to simultaneously accommodate:
{break}1. {bf:Nonlinear long-run and short-run asymmetry} via positive and negative partial sum decompositions of the variables specified in {opt asym()} (Shin et al., 2014; Salisu & Isah, 2017): {it:x^+_{it} = sum(max(dx_{it}, 0))} and {it:x^-_{it} = sum(min(dx_{it}, 0))}.
{break}2. {bf:Smooth structural breaks} of unknown form and timing via flexible fractional or cumulative Fourier trigonometric terms {it:sin(2*pi*k*t/T)} and {it:cos(2*pi*k*t/T)} (Becker et al., 2006; Enders & Lee, 2012a, 2012b).
{break}3. {bf:Cross-sectional dependence} via Common Correlated Effects (CCE) augmentation (Chudik & Pesaran, 2015) using leave-one-out cross-sectional averages for {it:y_{t-1,-i}} and {it:dy_{t-l,-i}}, full-sample cross-sectional averages for {it:x^+_{t-1}}, {it:x^-_{t-1}}, {it:dx^+_{t-l}}, and {it:dx^-_{t-l}}, and optional observable global factors ({opt global()}).

{pstd}
In addition to standard Wald symmetry tests, {cmd:csfnardl} reports two panel-wide diagnostic statistics:
{break}• {bf:Panel supW Test}: Tests the joint significance of Fourier structural break terms ({it:H0: gamma_{1i} = gamma_{2i} = 0}) across the frequency grid [{opt kmin()}, {opt kmax()}] via partitioned regression.
{break}• {bf:Panel T_asym Test}: Evaluates long-run asymmetry ({it:H0: theta^+_i = theta^-_i}) at the optimal break frequency {it:k^*} using the cross-sectional average of squared unit-level {it:t}-statistics, {it:T_asym = (1/N) * sum(t_i^2)}.

{pstd}
When {opt bootstrap(#)} > 0 is specified, {cmd:csfnardl} computes empirical p-values for {cmd:supW} and {cmd:T_asym} via a Kiviet/Nickell bias-adjusted recursive dynamic wild bootstrap under each respective null hypothesis, while generating unrestricted wild bootstrap standard errors and confidence bands for model parameters and asymmetric dynamic multipliers.


{marker options}{...}
{title:Options}

{dlgtab:Model}

{phang}
{opt asym(varlist)} specifies the independent variable(s) to be decomposed into positive and negative partial sums following Shin et al. (2014) and Salisu and Isah (2017). All variables listed in {opt asym()} must be included in {indepvars}. Any remaining variables in {indepvars} enter symmetrically.

{phang}
{opt estimator(string)} specifies the panel estimator. {cmd:mg} (the default) computes unweighted cross-sectional averages of unit-specific NARDL coefficients and non-parametric Pesaran and Smith (1995) covariance matrices. {cmd:pmg} constrains long-run slope parameters to be homogeneous across units while allowing short-run dynamics, error-correction speeds, Fourier terms, and CCE loadings to vary across units (Pesaran et al., 1999).

{phang}
{opt lags(#)} specifies the ARDL short-run lag order {it:p}. Default is {cmd:lags(1)}.

{phang}
{opt csalags(#)} specifies the lag order {it:q} for cross-sectional averages of first-differenced variables. Default is {cmd:csalags(2)}.

{phang}
{opt global(varname)} specifies an optional observed global or common factor (e.g., global oil price or world interest rate) to be included contemporaneously and up to {opt csalags(#)} lags alongside the cross-sectional averages.

{dlgtab:Fourier Approximation}

{phang}
{opt fourier(#)} sets a fixed single fractional or integer Fourier frequency {it:k} in {it:[0, 10]} to capture smooth structural shifts (Enders & Lee, 2012a, 2012b). Default is {cmd:fourier(1.5)}. Setting {cmd:fourier(0)} omits Fourier terms from the regression.

{phang}
{opt kmin(#)} sets the lower bound of the Fourier frequency grid used by {opt autofourier} and the {cmd:supW} structural break test. Default is {cmd:kmin(0.5)}.

{phang}
{opt kmax(#)} sets the upper bound of the Fourier frequency grid used by {opt autofourier} and the {cmd:supW} structural break test. Default is {cmd:kmax(5.0)}.

{phang}
{opt kstep(#)} sets the increment step size across [{opt kmin()}, {opt kmax()}]. Default is {cmd:kstep(0.1)}.

{phang}
{opt cumulative} specifies that cumulative integer frequencies {it:1, 2, ..., k} be included rather than a single fractional frequency {it:k}.

{phang}
{opt autolag} performs a grid search over short-run ARDL lag orders {it:1, ..., maxlag} to minimize the criterion specified in {opt ic()}.

{phang}
{opt autofourier} performs a grid search over Fourier frequencies in [{opt kmin()}, {opt kmax()}] by step {opt kstep()} to minimize the criterion specified in {opt ic()} (Enders & Lee, 2012a, 2012b).

{phang}
{opt maxlag(#)} sets the maximum ARDL lag order considered when {opt autolag} is specified. Default is {cmd:maxlag(3)}.

{phang}
{opt ic(string)} specifies the selection criterion for {opt autolag} and {opt autofourier}: {cmd:ssr} (sum of squared residuals, default), {cmd:aic} (Akaike information criterion), or {cmd:bic} (Bayesian information criterion).

{dlgtab:Bootstrap & Inference}

{phang}
{opt bootstrap(#)} specifies the number of wild bootstrap replications. Default is {cmd:bootstrap(0)} (asymptotic inference). Setting {cmd:bootstrap(199)} or higher activates recursive null-imposed bootstrap p-values for {cmd:supW} and {cmd:T_asym}, unrestricted wild bootstrap standard errors for all parameters, and percentile confidence bands for dynamic multipliers.

{phang}
{opt boottype(string)} selects the common time-specific wild bootstrap multiplier distribution: {cmd:gaussian} (standard normal, default) or {cmd:rademacher} ({-1, +1} with equal probability).

{phang}
{opt seed(#)} sets the random-number generator seed for bootstrap reproducibility. Default is {cmd:seed(12345)}.

{phang}
{opt level(#)} specifies the confidence level, as a percentage, for confidence intervals. Default is {cmd:level(95)}.

{dlgtab:Dynamic Multipliers & Export}

{phang}
{opt dmplot} plots the cumulative asymmetric dynamic multipliers for positive shocks, negative shocks, and their difference over horizons {it:0, 1, ..., horizon}.

{phang}
{opt horizon(#)} sets the maximum horizon {it:H} for computing cumulative dynamic multipliers. Default is {cmd:horizon(20)}.

{phang}
{opt dmgraph(filename)} saves the dynamic multiplier graph to {it:filename} (automatically enables {opt dmplot}).

{phang}
{opt exportunit(filename)} exports unit-specific long-run and short-run coefficient and standard error tables to an Excel ({cmd:.xlsx}) workbook or Word ({cmd:.docx}) document.

{phang}
{opt replace} permits overwriting existing files specified in {opt dmgraph()} or {opt exportunit()}.


{marker examples}{...}
{title:Examples}

{pstd}Setup panel data:{p_end}
{phang2}{cmd:. xtset id time}{p_end}

{pstd}Mean Group CS-Fourier-NARDL with fixed fractional frequency k = 1.5:{p_end}
{phang2}{cmd:. csfnardl y x, asym(x) estimator(mg) lags(1) csalags(2) fourier(1.5)}{p_end}

{pstd}Pooled Mean Group estimation with automatic frequency and lag selection:{p_end}
{phang2}{cmd:. csfnardl y x z, asym(x) estimator(pmg) autofourier kmin(0.5) kmax(5.0) kstep(0.1) autolag maxlag(3) ic(ssr)}{p_end}

{pstd}Full recursive wild bootstrap inference (supW & T_asym), dynamic multiplier plot, and Excel export:{p_end}
{phang2}{cmd:. csfnardl y x, asym(x) fourier(1.5) csalags(2) bootstrap(199) boottype(gaussian) dmplot horizon(20) dmgraph("dm_plot.png") exportunit("unit_results.xlsx") replace}{p_end}


{marker results}{...}
{title:Stored results}

{pstd}
{cmd:csfnardl} stores the following in {cmd:e()}:

{synoptset 22 tabbed}{...}
{p2col 5 22 26 2: Scalars}{p_end}
{synopt:{cmd:e(N)}}number of observations{p_end}
{synopt:{cmd:e(N_g)}}number of cross-sectional groups{p_end}
{synopt:{cmd:e(N_clust)}}number of clusters ({cmd:N_g}){p_end}
{synopt:{cmd:e(df_r)}}residual degrees of freedom ({cmd:N_g - 1}){p_end}
{synopt:{cmd:e(lags)}}selected or specified ARDL lag order {it:p}{p_end}
{synopt:{cmd:e(csalags)}}cross-sectional average lag order {it:q}{p_end}
{synopt:{cmd:e(fourier)}}selected or specified Fourier frequency {it:k}{p_end}
{synopt:{cmd:e(supW)}}panel {cmd:supW} Fourier structural break test statistic{p_end}
{synopt:{cmd:e(k_star)}}optimal Fourier frequency {it:k*} maximizing {cmd:W_bar(k)}{p_end}
{synopt:{cmd:e(p_supW)}}recursive null-imposed bootstrap p-value for {cmd:supW} (if {cmd:bootstrap} > 0){p_end}
{synopt:{cmd:e(bootstrap)}}number of bootstrap replications{p_end}
{synopt:{cmd:e(horizon)}}dynamic multiplier horizon {it:H}{p_end}

{p2col 5 22 26 2: Macros}{p_end}
{synopt:{cmd:e(cmd)}}{cmd:csfnardl}{p_end}
{synopt:{cmd:e(depvar)}}name of dependent variable{p_end}
{synopt:{cmd:e(estimator)}}{cmd:mg} or {cmd:pmg}{p_end}
{synopt:{cmd:e(asym)}}list of asymmetric variables{p_end}
{synopt:{cmd:e(boottype)}}wild bootstrap multiplier type ({cmd:gaussian} or {cmd:rademacher}){p_end}
{synopt:{cmd:e(global)}}name of global factor variable (if specified){p_end}
{synopt:{cmd:e(author)}}Afees Salisu{p_end}

{p2col 5 22 26 2: Matrices}{p_end}
{synopt:{cmd:e(b)}}coefficient vector (Long_Run and Short_Run equations){p_end}
{synopt:{cmd:e(V)}}variance-covariance matrix of the estimators{p_end}
{synopt:{cmd:e(unit_b)}}unit-specific long-run and short-run coefficients ({it:N_g x K}){p_end}
{synopt:{cmd:e(unit_se)}}unit-specific standard errors ({it:N_g x K}){p_end}
{synopt:{cmd:e(r_diag)}}panel diagnostic matrix containing {cmd:supW_Fourier}, {cmd:k_star}, {cmd:T_asym}, and {cmd:P_boot_Tasym}{p_end}
{synopt:{cmd:e(lr_asym)}}long-run asymmetry Wald and {cmd:T_asym} test results{p_end}
{synopt:{cmd:e(sr_asym)}}short-run cumulative asymmetry Wald test results{p_end}
{synopt:{cmd:e(dm_}{it:varname}{cmd:)}}cumulative dynamic multipliers and bootstrap confidence intervals for {it:varname}{p_end}
{synopt:{cmd:e(p_boot)}}empirical two-sided wild bootstrap p-values for {cmd:e(b)} (if {cmd:bootstrap} > 0){p_end}
{synopt:{cmd:e(boot_reps)}}matrix of bootstrap parameter replications (if {cmd:bootstrap} > 0){p_end}


{marker author}{...}
{title:Author}

{pstd}
Afees Salisu{break}
Centre for Econometrics and Applied Research (CEAR), Ibadan, Nigeria{break}
Email: aa.salisu@cear.org.ng


{marker references}{...}
{title:References}

{pstd}
Becker, R., Enders, W., & Lee, J. (2006). A stationarity test in the presence of an unknown number of smooth breaks. {it:Journal of Time Series Analysis}, 27(3), 381-409.

{pstd}
Chudik, A., & Pesaran, M. H. (2015). Common correlated effects estimation of heterogeneous dynamic panel data models with weakly exogenous regressors. {it:Journal of Econometrics}, 188(2), 393-420.

{pstd}
Enders, W., & Lee, J. (2012a). The flexible Fourier form and Dickey-Fuller type unit root tests. {it:Economics Letters}, 117(1), 196-199.

{pstd}
Enders, W., & Lee, J. (2012b). A unit root test using a Fourier series to approximate smooth breaks. {it:Oxford Bulletin of Economics and Statistics}, 74(4), 574-599.

{pstd}
Pesaran, M. H., & Smith, R. P. (1995). Estimating long-run relationships from dynamic heterogeneous panels. {it:Journal of Econometrics}, 68(1), 79-113.

{pstd}
Pesaran, M. H., Shin, Y., & Smith, R. P. (1999). Pooled mean group estimation of dynamic heterogeneous panels. {it:Journal of the American Statistical Association}, 94(446), 621-634.

{pstd}
Salisu, A. A., & Isah, K. O. (2017). Revisiting the oil price and stock market nexus: A nonlinear Panel ARDL approach. {it:Economic Modelling}, 66, 258-271.

{pstd}
Salisu, A. A., & Ndako, U. B. (2018). Modelling exchange rate–inflation nexus in OECD countries: A new perspective. {it:Economic Modelling}, 74, 105-123.

{pstd}
Shin, Y., Yu, B., & Greenwood-Nimmo, M. (2014). Modelling asymmetric cointegration and dynamic multipliers in a nonlinear ARDL framework. In {it:Festschrift in Honor of Peter Schmidt} (pp. 281-314). Springer.
{p_end}
