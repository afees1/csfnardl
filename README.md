# `csfnardl`: Cross-Sectionally Augmented Fourier Nonlinear Panel ARDL in Stata

`csfnardl` is a Stata command (written by **Afees Salisu**, Centre for Econometrics and Applied Research [CEAR], Ibadan, Nigeria) for estimating the **Cross-Sectionally Augmented Fourier Nonlinear Panel Autoregressive Distributed Lag (CS-Fourier-NARDL)** model using either the **Mean Group (MG)** or **Pooled Mean Group (PMG)** estimator.

It simultaneously accounts for:
1. **Long-run and short-run asymmetry** via positive and negative partial sum decompositions:
   $$x_{it}^{+} = \sum_{j=1}^{t} \max(\Delta x_{ij}, 0), \qquad x_{it}^{-} = \sum_{j=1}^{t} \min(\Delta x_{ij}, 0)$$
   (Shin et al., 2014; Salisu & Isah, 2017).
2. **Smooth structural breaks** of unknown form and timing via fractional or cumulative Fourier trigonometric approximations $\sin(2\pi k t / T)$ and $\cos(2\pi k t / T)$ (Becker et al., 2006; Enders & Lee, 2012a, 2012b; Salisu & Ndako, 2018).
3. **Cross-sectional dependence** via Common Correlated Effects (CCE) augmentation using leave-one-out cross-sectional averages for $y_{t-1,-i}$ and $\Delta y_{t-\ell,-i}$, full-sample cross-sectional averages for $x_{t-1}^{+}$, $x_{t-1}^{-}$, $\Delta x_{t-\ell}^{+}$, and $\Delta x_{t-\ell}^{-}$, and optional observable global factors (Chudik & Pesaran, 2015).

---

## Requirements & Installation

* **Stata Version:** Stata 15.0 or higher.
* **Panel Setup:** Data must be declared as a panel using `xtset` prior to execution.

You can install `csfnardl` directly in Stata from GitHub using a single command:

```stata
net install csfnardl, from("https://raw.githubusercontent.com/afees1/csfnardl/main/") replace
```

*(Ensure `csfnardl.ado`, `csfnardl.sthlp`, `stata.toc`, and `csfnardl.pkg` are hosted in the repository root.)*

---

## Syntax

```stata
csfnardl depvar indepvars [if] [in] , asym(varlist) [options]
```

* `depvar`: Dependent variable.
* `indepvars`: Independent variables (must include all variables specified in `asym()`, plus any symmetric regressors).
* `asym(varlist)`: *(Required)* Variables to decompose into positive and negative partial sums.

---

## Options

### Model Specification
| Option | Default | Description |
| :--- | :--- | :--- |
| `asym(varlist)` | *Required* | Variables to decompose into positive (`x+`) and negative (`x-`) partial sums. |
| `estimator(string)` | `mg` | Panel estimator: `mg` (Mean Group) or `pmg` (Pooled Mean Group). |
| `lags(#)` | `1` | Short-run ARDL lag order `p`. |
| `csalags(#)` | `2` | Lag order `q` for cross-sectional averages of first-differenced variables. |
| `global(varname)` | *None* | Optional observed global/common factor (included contemporaneously and up to `csalags()` lags alongside CSAs; cannot overlap with `varlist`). |

### Fourier Approximation & Grid Search
| Option | Default | Description |
| :--- | :--- | :--- |
| `fourier(#)` | `1.5` | Fixed fractional or integer Fourier frequency `k` in `[0, 5]` (set `0` to omit Fourier terms). |
| `kmin(#)` | `0.5` | Lower bound of the Fourier frequency grid for `autofourier` and `supW` test. |
| `kmax(#)` | `5.0` | Upper bound of the Fourier frequency grid for `autofourier` and `supW` test. |
| `kstep(#)` | `0.1` | Grid step size for fractional Fourier frequencies. |
| `cumulative` | *Off* | Include cumulative integer harmonics `1, 2, ..., k` instead of a single fractional frequency. |
| `autolag` | *Off* | Automatically select optimal ARDL lag order `p` in `[1, maxlag]`. |
| `autofourier` | *Off* | Automatically select optimal Fourier frequency `k` in `[kmin, kmax]`. |
| `maxlag(#)` | `3` | Maximum ARDL lag order (up to `8`) when `autolag` is specified. |
| `ic(string)` | `ssr` | Grid search selection criterion: `ssr` (sum of squared residuals), `aic`, or `bic`. |

### Bootstrap & Inference
| Option | Default | Description |
| :--- | :--- | :--- |
| `bootstrap(#)` | `0` | Number of wild bootstrap replications (`0` uses asymptotic inference; `>= 199` recommended for empirical p-values and confidence bands). |
| `boottype(string)` | `gaussian` | Common time-specific wild bootstrap multiplier distribution: `gaussian` or `rademacher`. |
| `seed(#)` | `12345` | Random-number generator seed for bootstrap reproducibility. |
| `level(#)` | `95` | Confidence level (in percent) for confidence intervals. |

### Dynamic Multipliers & Exporting
| Option | Default | Description |
| :--- | :--- | :--- |
| `dmplot` | *Off* | Plot cumulative asymmetric dynamic multipliers (`h = 0, 1, ..., H`). |
| `horizon(#)` | `20` | Maximum horizon `H` in `[1, 100]` for cumulative dynamic multipliers. |
| `dmgraph(filename)` | *None* | Save dynamic multiplier plot to file (e.g., `.png`, `.pdf`); automatically enables `dmplot`. |
| `exportunit(filename)` | *None* | Export unit-specific long-run and short-run coefficient and standard error tables to `.xlsx` or `.docx`. |
| `replace` | *Off* | Overwrite existing files specified in `dmgraph()` or `exportunit()`. |

---

## Diagnostic Tests & Methodology

1. **Panel `supW` Fourier Structural Break Test:** Tests the joint significance of the Fourier terms ($H_0: \gamma_{1i} = \gamma_{2i} = 0$) across the frequency grid `[kmin, kmax]` via partitioned regression.
2. **Panel `T_asym` Long-Run Asymmetry Test:** Evaluates long-run asymmetry ($H_0: \theta_{i}^{+} = \theta_{i}^{-}$) at the optimal break frequency $k^{*}$ using the cross-sectional average of squared unit-level $t$-statistics:
   $$T_{\text{asym}} = \frac{1}{N} \sum_{i=1}^{N} t_{i}^{2}$$
   alongside standard Wald ($\chi^{2}$) tests.
3. **Short-Run Cumulative Asymmetry Wald Test:** Tests $H_0: \sum_{\ell=0}^{p-1} \pi_{i\ell}^{+} = \sum_{\ell=0}^{p-1} \pi_{i\ell}^{-}$ across short-run lags.
4. **Kiviet/Nickell Bias-Adjusted Recursive Wild Bootstrap:** When `bootstrap(#) > 0`, computes null-imposed empirical p-values for `supW` and `T_asym` via recursive dynamic simulation, alongside unrestricted wild bootstrap standard errors for coefficients and percentile confidence bands for asymmetric dynamic multipliers.

---

## Examples

```stata
* 1. Declare panel structure
xtset id time

* 2. Mean Group (MG) CS-Fourier-NARDL with fixed fractional frequency k = 1.5
csfnardl y x, asym(x) estimator(mg) lags(1) csalags(2) fourier(1.5)

* 3. Pooled Mean Group (PMG) with symmetric control z, observable global factor, and automatic lag/frequency selection
csfnardl y x z, asym(x) estimator(pmg) global(oil_world) autofourier kmin(0.5) kmax(5.0) kstep(0.1) autolag maxlag(3) ic(ssr)

* 4. Full recursive wild bootstrap inference, dynamic multiplier plots, and Excel export
csfnardl y x, asym(x) fourier(1.5) csalags(2) bootstrap(199) boottype(gaussian) dmplot horizon(20) dmgraph("dm_plot.png") exportunit("unit_results.xlsx") replace
```

---

## Stored Results (`e()`)

### Scalars
* `e(N)`: Number of observations
* `e(N_g)` / `e(N_clust)`: Number of cross-sectional groups
* `e(df_r)`: Residual degrees of freedom (`N_g - 1`)
* `e(lags)`: Selected or specified ARDL lag order `p`
* `e(csalags)`: Cross-sectional average lag order `q`
* `e(fourier)`: Selected or specified Fourier frequency `k`
* `e(supW)`: Panel `supW` Fourier structural break statistic
* `e(k_star)`: Optimal Fourier frequency `k*` maximizing $\bar{W}(k)$
* `e(p_supW)`: Recursive null-imposed bootstrap p-value for `supW` (when `bootstrap > 0`)
* `e(bootstrap)`: Number of bootstrap replications
* `e(horizon)`: Dynamic multiplier horizon `H`

### Macros
* `e(cmd)`: `"csfnardl"`
* `e(depvar)`: Name of dependent variable
* `e(estimator)`: `"mg"` or `"pmg"`
* `e(asym)`: List of asymmetric variables
* `e(boottype)`: Wild bootstrap multiplier distribution (`"gaussian"` or `"rademacher"`)
* `e(global)`: Name of global factor variable (if specified)
* `e(author)`: `"Afees Salisu"`

### Matrices
* `e(b)`: Coefficient vector (`Long_Run` and `Short_Run` equations)
* `e(V)`: Variance-covariance matrix of the estimators
* `e(unit_b)`: Unit-specific long-run and short-run coefficients (`N_g x K`)
* `e(unit_se)`: Unit-specific standard errors (`N_g x K`)
* `e(r_diag)`: Panel diagnostic matrix (`supW_Fourier`, `k_star`, `T_asym`, `P_boot_Tasym`)
* `e(lr_asym)`: Long-run asymmetry Wald and `T_asym` test results
* `e(sr_asym)`: Short-run cumulative asymmetry Wald test results
* `e(dm_<varname>)`: Cumulative dynamic multipliers and bootstrap confidence intervals for `<varname>`
* `e(p_boot)`: Empirical two-sided wild bootstrap p-values for `e(b)` (when `bootstrap > 0`)
* `e(boot_reps)`: Matrix of bootstrap parameter replications (when `bootstrap > 0`)

---

## References

* Becker, R., Enders, W., & Lee, J. (2006). A stationarity test in the presence of an unknown number of smooth breaks. *Journal of Time Series Analysis*, 27(3), 381–409.
* Chudik, A., & Pesaran, M. H. (2015). Common correlated effects estimation of heterogeneous dynamic panel data models with weakly exogenous regressors. *Journal of Econometrics*, 188(2), 393–420.
* Enders, W., & Lee, J. (2012a). The flexible Fourier form and Dickey-Fuller type unit root tests. *Economics Letters*, 117(1), 196–199.
* Enders, W., & Lee, J. (2012b). A unit root test using a Fourier series to approximate smooth breaks. *Oxford Bulletin of Economics and Statistics*, 74(4), 574–599.
* Pesaran, M. H., & Smith, R. P. (1995). Estimating long-run relationships from dynamic heterogeneous panels. *Journal of Econometrics*, 68(1), 79–113.
* Pesaran, M. H., Shin, Y., & Smith, R. P. (1999). Pooled mean group estimation of dynamic heterogeneous panels. *Journal of the American Statistical Association*, 94(446), 621–634.
* Salisu, A. A., & Isah, K. O. (2017). Revisiting the oil price and stock market nexus: A nonlinear Panel ARDL approach. *Economic Modelling*, 66, 258–271.
* Salisu, A. A., & Ndako, U. B. (2018). Modelling exchange rate–inflation nexus in OECD countries: A new perspective. *Economic Modelling*, 74, 105–123.
* Shin, Y., Yu, B., & Greenwood-Nimmo, M. (2014). Modelling asymmetric cointegration and dynamic multipliers in a nonlinear ARDL framework. In *Festschrift in Honor of Peter Schmidt* (pp. 281–314). Springer.

---

## Author

**Afees Salisu**  
Centre for Econometrics and Applied Research (CEAR), Ibadan, Nigeria  
Email: `aa.salisu@cear.org.ng`
