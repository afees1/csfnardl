# csfnardl

**Cross-Sectionally Augmented Fourier Nonlinear Panel ARDL (MG, PMG) with Global Factor, Panel Wild Bootstrap & Dynamic Multipliers**

`csfnardl` is a Stata package that estimates a Cross-Sectionally Augmented Fourier Nonlinear Panel Autoregressive Distributed Lag (CS-Fourier-NARDL) model for heterogeneous dynamic panels.

---

## Features

`csfnardl` jointly addresses four major features of macro-panel and financial time-series data:

1. **Short- and Long-Run Asymmetry:** Decomposes selected regressors into positive and negative partial sums in a panel NARDL framework (Shin, Yu, and Greenwood-Nimmo, 2014; Salisu and Isah, 2017).
2. **Cross-Sectional Dependence & Common Factors:** Augments unit-level error-correction regressions with cross-sectional averages (and their lags) alongside an optional observable common global factor (Pesaran, 2006; Chudik and Pesaran, 2015).
3. **Smooth Structural Breaks:** Approximates smooth structural breaks and nonlinear deterministic trends using low-frequency trigonometric Fourier terms $\sin(2\pi kt/T)$ and $\cos(2\pi kt/T)$ (Enders and Lee, 2012).
4. **Slope Heterogeneity:** Supports both **Mean Group (`mg`)** (Pesaran and Smith, 1995) and **Pooled Mean Group (`pmg`)** (Pesaran, Shin, and Smith, 1999) estimators.

### Post-Estimation & Inference
* **Asymmetry Tests:** Automatic Wald tests for long-run asymmetry ($H_0: \theta^+ = \theta^-$) and short-run cumulative asymmetry ($H_0: \sum \pi^+ = \sum \pi^-$).
* **Dynamic Multipliers:** Computes and plots asymmetric cumulative dynamic multipliers over horizon $H$.
* **Panel Wild Bootstrap:** Mata-accelerated Rademacher panel wild bootstrap inference that preserves cross-sectional error dependence (Wu, 1986; Mammen, 1993).
* **Exportable Results:** Exports unit-specific estimates directly to Excel (`.xlsx`) or Word (`.docx`).

---

## Installation

You can install `csfnardl` directly from GitHub using Stata's `net install` command:

```stata
net install csfnardl, from("https://raw.githubusercontent.com/<username>/<repository>/main/") replace
```
*(Note: Replace `<username>` and `<repository>` with your GitHub username and repository name.)*

---

## Syntax

```stata
csfnardl depvar indepvars [if] [in], asym(varlist) [options]
```

> **Note:** You must `xtset` your panel data before running `csfnardl`. `depvar` and `indepvars` may contain time-series operators.

### Options

#### Model Specification

| Option | Description |
| :--- | :--- |
| **`asym(varlist)`** | *(Required)* Regressors decomposed into positive and negative partial sums; must be a subset of `indepvars`. |
| **`estimator(string)`** | Panel estimator: `mg` (Mean Group, default) or `pmg` (Pooled Mean Group). |
| **`lags(#)`** | ARDL short-run lag order $p$; default is `lags(1)`. |
| **`csalags(#)`** | Lag order for cross-sectional averages (and global factor); default is `csalags(2)`. |
| **`global(varname)`** | Observable common global factor included alongside cross-sectional averages (must not be in `indepvars`). |
| **`fourier(#)`** | Cumulative Fourier frequency $k$ (`0` to `5`); default is `fourier(1)` (`0` omits Fourier terms). |

#### Automatic Lag & Frequency Selection

| Option | Description |
| :--- | :--- |
| **`autolag`** | Select optimal ARDL lag order $p$ via grid search. |
| **`autofourier`** | Select optimal Fourier frequency $k$ via grid search (can combine with `autolag` for a 2D search). |
| **`maxlag(#)`** | Maximum ARDL lag order for grid search (`1` to `8`); default is `maxlag(3)`. |
| **`maxfourier(#)`** | Maximum Fourier frequency for grid search (`1` to `5`); default is `maxfourier(3)`. |
| **`ic(string)`** | Information criterion for grid search: `bic` (default) or `aic`. |

#### Inference & Dynamic Multipliers

| Option | Description |
| :--- | :--- |
| **`bootstrap(#)`** | Number of Rademacher panel wild bootstrap replications; default is `0` (asymptotic). |
| **`seed(#)`** | Random-number seed for panel wild bootstrap; default is `seed(12345)`. |
| **`dmplot`** | Plot asymmetric cumulative dynamic multipliers. |
| **`horizon(#)`** | Horizon $H$ for dynamic multipliers (`2` to `100`); default is `horizon(20)`. |
| **`dmgraph(filename)`** | Save dynamic multiplier graph to `filename` (e.g., `.png`, `.pdf`, `.eps`); implies `dmplot`. |

#### Export & Reporting

| Option | Description |
| :--- | :--- |
| **`exportunit(filename)`** | Export unit-specific long-run and short-run estimates to Excel (`.xlsx`) or Word (`.docx`). |
| **`replace`** | Overwrite existing files specified in `dmgraph()` or `exportunit()`. |
| **`level(#)`** | Set confidence level; default is `level(95)`. |

---

## Examples

```stata
* Setup panel structure
xtset id time

* 1. Mean Group CS-Fourier-NARDL with one asymmetric (x1) and one symmetric (x2) regressor
csfnardl y x1 x2, asym(x1) estimator(mg) lags(1) csalags(2) fourier(1)

* 2. Pooled Mean Group estimation with an observable global shock (global_oil)
csfnardl y x1 x2, asym(x1) estimator(pmg) lags(1) csalags(1) fourier(1) global(global_oil)

* 3. Joint automatic selection of ARDL lag order and Fourier frequency using BIC
csfnardl y x1 x2, asym(x1) estimator(mg) autolag autofourier maxlag(3) maxfourier(3) ic(bic)

* 4. Wild bootstrap inference (500 reps), dynamic multiplier plot, and Excel export
csfnardl y x1 x2, asym(x1) estimator(mg) lags(1) csalags(1) fourier(1) ///
    bootstrap(500) seed(42) horizon(15) dmplot dmgraph("dm_plot.png") ///
    exportunit("unit_results.xlsx") replace

* 5. Multiple asymmetric regressors under PMG with Word export
csfnardl y x1 x2, asym(x1 x2) estimator(pmg) bootstrap(500) ///
    dmgraph("dm_combined.png") exportunit("unit_results.docx") replace
```

---

## Stored Results

`csfnardl` stores the following results in `e()`:

* **Scalars:** `e(N)`, `e(N_g)`, `e(N_clust)`, `e(df_r)`, `e(lags)`, `e(csalags)`, `e(fourier)`, `e(bootstrap)`, `e(horizon)`
* **Macros:** `e(cmd)`, `e(depvar)`, `e(estimator)`, `e(asym)`, `e(global)`, `e(author)`, `e(properties)`
* **Matrices:** 
  * `e(b)`: Coefficient vector (`Long_Run` and `Short_Run`)
  * `e(V)`: Variance-covariance matrix of estimators
  * `e(unit_b)` & `e(unit_se)`: Unit-specific coefficients and standard errors ($N_g \times K$)
  * `e(lr_asym)` & `e(sr_asym)`: Long-run and short-run asymmetry Wald test results
  * `e(dm_varname)`: Dynamic multiplier matrix for each variable in `asym()`
  * `e(p_boot)` & `e(boot_reps)`: Bootstrap p-values and replications (when `bootstrap() > 0`)
* **Functions:** `e(sample)`

---

## References

* Chudik, A., and M. H. Pesaran. 2015. Common correlated effects estimation of heterogeneous dynamic panel data models with weakly exogenous regressors. *Journal of Econometrics* 188: 393–420.
* Enders, W., and J. Lee. 2012. The flexible Fourier form and Dickey-Fuller type unit root tests. *Economics Letters* 117: 196–199.
* Mammen, E. 1993. Bootstrap and wild bootstrap for high dimensional linear models. *Annals of Statistics* 21: 255–285.
* Pesaran, M. H. 2006. Estimation and inference in large heterogeneous panels with a multifactor error structure. *Econometrica* 74: 967–1012.
* Pesaran, M. H., Y. Shin, and R. P. Smith. 1999. Pooled mean group estimation of dynamic heterogeneous panels. *Journal of the American Statistical Association* 94: 621–634.
* Pesaran, M. H., and R. Smith. 1995. Estimating long-run relationships from dynamic heterogeneous panels. *Journal of Econometrics* 68: 79–113.
* Salisu, A. A., and K. O. Isah. 2017. Revisiting the oil price and stock market nexus: A nonlinear Panel ARDL approach. *Economic Modelling* 66: 258–271.
* Shin, Y., B. Yu, and M. Greenwood-Nimmo. 2014. Modelling asymmetric cointegration and dynamic multipliers in a nonlinear ARDL framework. In *Festschrift in Honor of Peter Schmidt: Econometric Methods and Applications*, ed. R. C. Sickles and W. C. Horrace, 281–314. New York: Springer.
* Wu, C. F. J. 1986. Jackknife, bootstrap and other resampling methods in regression analysis. *Annals of Statistics* 14: 1261–1295.

---

## Author

**Afees Salisu**  
Centre for Econometrics and Applied Research (CEAR)  
Ibadan, Nigeria  
Email: [aa.salisu@cear.org.ng](mailto:aa.salisu@cear.org.ng)
