# `csfnardl`: Cross-Sectionally Augmented Fourier Nonlinear Panel ARDL in Stata

`csfnardl` is a Stata command for estimating the **Cross-Sectionally Augmented Fourier Nonlinear Panel Autoregressive Distributed Lag (CS-Fourier-NARDL)** model using either the **Mean Group (MG)** or **Pooled Mean Group (PMG)** estimator.

It simultaneously accounts for:
1. **Long-run and short-run asymmetry** via positive and negative partial sum decompositions ($x^+_{it} = \sum \max(\Delta x_{it}, 0)$ and $x^-_{it} = \sum \min(\Delta x_{it}, 0)$) (Shin et al., 2014; Salisu & Isah, 2017).
2. **Smooth structural breaks** of unknown form and timing via fractional or cumulative Fourier trigonometric approximations $\sin(2\pi k t / T)$ and $\cos(2\pi k t / T)$ (Becker et al., 2006; Enders & Lee, 2012a, 2012b; Salisu & Ndako, 2018).
3. **Cross-sectional dependence** via Common Correlated Effects (CCE) augmentation using leave-one-out cross-sectional averages for $y_{t-1,-i}$ and $\Delta y_{t-\ell,-i}$, full-sample cross-sectional averages for $x^+_{t-1}, x^-_{t-1}, \Delta x^+_{t-\ell}, \Delta x^-_{t-\ell}$, and optional observable global factors (Chudik & Pesaran, 2015).

---

## Installation

You can install `csfnardl` directly in Stata from this GitHub repository using a single command:

```stata
net install csfnardl, from("https://githubusercontent.com<your-username>/<your-repo>/main/") replace
