# `csfnardl`: Cross-Sectionally Augmented Fourier Nonlinear Panel ARDL in Stata

`csfnardl` is a Stata module for estimating **Cross-Sectionally Augmented Fourier Nonlinear Panel Autoregressive Distributed Lag (CS-Fourier-NARDL)** models using Mean Group (**MG**) or Pooled Mean Group (**PMG**) estimators.

## Overview

The command integrates five econometric components into a unified panel estimation framework:

1. **Nonlinear Panel ARDL Decomposition** (Shin et al., 2014; Salisu & Isah, 2017): Decomposes specified independent variables into cumulative positive (`_pos`) and negative (`_neg`) partial sum processes to capture long-run and short-run asymmetries.
2. **Smooth Structural Breaks** (Enders & Lee, 2012): Incorporates unit-specific low-frequency trigonometric Fourier terms ($\sin(2\pi k t / T_i)$ and $\cos(2\pi k t / T_i)$) to approximate unknown smooth structural breaks without requiring pre-specified break dates.
3. **Cross-Sectional Dependence & Observable Global Factor** (Pesaran, 2006; Chudik & Pesaran, 2015): Augments dynamic panel regressions with contemporaneous and lagged cross-sectional averages (CSA) alongside an optional observable global common factor (`global()`).
4. **Rademacher Panel Wild Bootstrap Inference**: Uses common time-period Rademacher weights ($w_t \in \{-1, +1\}$) across cross-sectional units to preserve cross-sectional error dependence and compute empirical covariance matrices and two-sided $p$-values.
5. **Asymmetric Dynamic Multipliers** (Shin et al., 2014): Recursively computes cumulative dynamic multipliers $m_h(+)$ and $m_h(-)$ over horizon $h = 0, 1, \dots, H$, with optional empirical bootstrap confidence bands and exportable plots.

---

## Requirements

- **Stata 15.0** or higher
- Panel data declared via `xtset` prior to estimation (`N_g >= 2`)

---

## Installation

You can install `csfnardl` directly in Stata from GitHub using `net install`:

```stata
net install csfnardl, from("https://raw.githubusercontent.com/afees1/csfnardl/main/") replace
```

Alternatively, download `csfnardl.ado` and `csfnardl.sthlp` from this repository and place them in your Stata `PERSONAL` or `PLUS` ado-directory (check paths in Stata using `sysdir`).

---

## Syntax

```stata
csfnardl depvar indepvars [if] [in], asym(varlist) [options]
```

### Options

| Option | Description |
| :--- | :--- |
| **`asym(varlist)`** | *(Required)* Independent variables to decompose into positive and negative partial sums |
| `estimator(string)` | Panel estimator: `mg` (Mean Group, default) or `pmg` (Pooled Mean Group) |
| `lags(#)` | ARDL lag order ($p = q$); default is `lags(1)` |
| `csalags(#)` | Number of lags for cross-sectional averages and global factor; default is `csalags(2)` |
| `global(varname)` | Observable global common factor included alongside cross-sectional averages |
| `fourier(#)` | Number of Fourier frequencies $k$ (`0` to `5`); default is `fourier(1)` (`0` omits Fourier terms) |
| `autolag` | Automatically select optimal ARDL lag order via AIC or BIC |
| `autofourier` | Automatically select optimal Fourier frequency $k$ via AIC or BIC |
| `maxlag(#)` | Maximum ARDL lag order for grid search (`1` to `8`); default is `maxlag(3)` |
| `maxfourier(#)` | Maximum Fourier frequency $k$ for grid search (`1` to `5`); default is `maxfourier(3)` |
| `ic(string)` | Information criterion for grid search: `bic` (default) or `aic` |
| `dmplot` | Plot asymmetric cumulative dynamic multipliers for each variable in `asym()` |
| `horizon(#)` | Forecast horizon $H$ for cumulative dynamic multipliers (`2` to `100`); default is `horizon(20)` |
| `dmgraph(filename)` | Export dynamic multiplier graph to `.png`, `.pdf`, `.gph`, or `.eps` |
| `bootstrap(#)` | Number of Rademacher Panel Wild Bootstrap replications; default is `bootstrap(0)` |
| `seed(#)` | Random seed for Panel Wild Bootstrap; default is `seed(12345)` |
| `exportunit(filename)` | Export unit-specific long-run and short-run tables to `.xlsx` or `.docx` |
| `replace` | Overwrite existing `exportunit()` or `dmgraph()` file |
| `level(#)` | Set confidence level; default is `level(95)` |

---

## Examples

```stata
* Setup panel dataset
webuse grunfeld, clear
xtset company year

* Log transformations
gen linvest = ln(invest)
gen lmvalue = ln(mvalue)
gen lkstock = ln(kstock)

* 1. Mean Group CS-Fourier-NARDL with 500 Wild Bootstrap replications and dynamic multiplier plot
csfnardl linvest lmvalue, asym(lmvalue) estimator(mg) lags(1) csalags(1) fourier(1) bootstrap(500) dmplot horizon(15)

* 2. Pooled Mean Group CS-Fourier-NARDL with saved multiplier graph
csfnardl linvest lmvalue, asym(lmvalue) estimator(pmg) lags(1) csalags(1) fourier(1) bootstrap(500) dmgraph("dm_plot.png") replace

* 3. Pooled Mean Group CS-NARDL without Fourier terms
csfnardl linvest lmvalue, asym(lmvalue) estimator(pmg) lags(1) csalags(1) fourier(0) bootstrap(500)

* 4. CS-Fourier-NARDL with an observable global factor and unit-level export
bysort year: egen glob_mvalue = mean(lmvalue)
csfnardl linvest lmvalue lkstock, asym(lmvalue) estimator(mg) autolag autofourier global(glob_mvalue) exportunit("unit_results.xlsx") replace
```

---

## Stored Results

`csfnardl` stores estimation outputs in `e()`:

- **Scalars:** `e(N)`, `e(N_g)`, `e(N_clust)`, `e(df_r)`, `e(lags)`, `e(csalags)`, `e(fourier)`, `e(bootstrap)`, `e(horizon)`
- **Macros:** `e(cmd)`, `e(author)`, `e(depvar)`, `e(estimator)`, `e(asym)`, `e(global)`, `e(properties)`
- **Matrices:** `e(b)`, `e(V)`, `e(lr_asym)`, `e(sr_asym)`, `e(dm_varname)`, `e(unit_b)`, `e(unit_se)`, `e(p_boot)`, `e(boot_reps)`
- **Functions:** `e(sample)`

---

## References

- Chudik, A., & Pesaran, M. H. (2015). Common correlated effects estimation of heterogeneous dynamic panel data models with weakly exogenous regressors. *Journal of Econometrics*, 188, 393–420.
- Enders, W., & Lee, J. (2012). The flexible Fourier form and Dickey-Fuller type unit root tests. *Economics Letters*, 117, 196–199.
- Pesaran, M. H. (2006). Estimation and inference in large heterogeneous panels with a multifactor error structure. *Econometrica*, 74, 967–1012.
- Pesaran, M. H., & Smith, R. (1995). Estimating long-run relationships from dynamic heterogeneous panels. *Journal of Econometrics*, 68, 79–113.
- Pesaran, M. H., Shin, Y., & Smith, R. P. (1999). Pooled mean group estimation of dynamic heterogeneous panels. *Journal of the American Statistical Association*, 94, 621–634.
- Salisu, A. A., & Isah, K. O. (2017). Revisiting the oil price and stock market nexus: A nonlinear Panel ARDL approach. *Economic Modelling*, 66, 258–271.
- Shin, Y., Yu, B., & Greenwood-Nimmo, M. (2014). Modelling asymmetric cointegration and dynamic multipliers in a nonlinear ARDL framework. In *Festschrift in Honor of Peter Schmidt* (pp. 281–314). Springer.

---

## Author

**Afees Salisu**  
Centre for Econometrics and Applied Research (CEAR)  
Ibadan, Nigeria  
Email: [aa.salisu@cear.org.ng](mailto:aa.salisu@cear.org.ng)
