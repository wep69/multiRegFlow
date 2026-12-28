# multiRegFlow

`multiRegFlow` provides a guided, auditable workflow for multiple linear
regression in agricultural, soil and plant sciences. Ordinary least
squares is kept as a transparent reference model and connected to
diagnostics, multicollinearity analysis, robust covariance inference,
variable selection, regularization, bootstrap, relative importance,
flexible alternatives, Bayesian regression with a declared prior,
conformal prediction intervals and out-of-sample predictive validation.

Two goals that are often mixed are kept separate throughout:

- **explanation / inference** — conditional associations and their
  uncertainty under a scientifically defined model;
- **prediction** — accuracy for observations not used during fitting,
  computed from out-of-fold predictions, never from training fit.

Automated selection is exploratory by default. VIF thresholds never
trigger automatic variable deletion. Every example below is
self-contained (it loads the package, builds its own data and fit,
prints an interpretive table and saves a 600 dpi figure), and all
numbers shown were produced by running the code exactly as written (seed
42 wherever randomness is involved).

## Installation

Install from GitHub with all dependencies (`dependencies = TRUE` also
brings the `Suggests` backends used by some examples, e.g. `sandwich`
for HC3):

\
`# Option 1: remotes`\
[`install.packages`](https://rdrr.io/r/utils/install.packages.html)`(``"remotes"``)`\
`remotes``::``install_github``(``"wep69/multiRegFlow"``, dependencies ``=`` ``TRUE``)`\
\
`# Option 2: pak`\
[`install.packages`](https://rdrr.io/r/utils/install.packages.html)`(``"pak"``, repos ``=`` ``"https://r-lib.github.io/p/pak/dev/"``)`\
`pak``::`[`pak`](https://pak.r-lib.org/reference/pak.html)`(``"wep69/multiRegFlow"``, dependencies ``=`` ``TRUE``)`

Verify the installation:

\
[`library`](https://rdrr.io/r/base/library.html)`(`[`multiRegFlow`](https://wep69.github.io/multiRegFlow/)`)`\
[`packageVersion`](https://rdrr.io/r/utils/packageDescription.html)`(``"multiRegFlow"``)`\
[`mr_capabilities`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md)`(``)`

## Example 1 — Fit and robust (HC3) inference

\
[`library`](https://rdrr.io/r/base/library.html)`(`[`multiRegFlow`](https://wep69.github.io/multiRegFlow/)`)`\
`soil`` ``<-`` `[`mr_example_data`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md)`(``"soil_fertility"``)`\
`fit`` ``<-`` `[`mr_fit`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md)`(`\
`  ``yield_t_ha`` ``~`` ``soil_pH`` ``+`` ``organic_matter_pct`` ``+`` ``clay_pct`` ``+`\
`    ``available_P_mg_dm3`` ``+`` ``exchangeable_K_mg_dm3`` ``+`\
`    ``soil_moisture_pct`` ``+`` ``season_rain_mm``,`\
`  data ``=`` ``soil``, goal ``=`` ``"explanation"`\
`)`\
[`glance`](https://wep69.github.io/multiRegFlow/reference/mr_table.md)`(``fit``)`\
`# HC3 heteroskedasticity-consistent inference (same point estimates,`\
`# robust standard errors):`\
`inf`` ``<-`` `[`mr_inference`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md)`(``fit``, vcov ``=`` ``"HC3"``)`\
[`tidy`](https://wep69.github.io/multiRegFlow/reference/mr_table.md)`(``inf``)`\
`p`` ``<-`` `[`autoplot`](https://wep69.github.io/multiRegFlow/reference/mr_plot.md)`(``inf``)`\
[`dir.create`](https://rdrr.io/r/base/files2.html)`(``"figs"``, showWarnings ``=`` ``FALSE``)`\
`ggplot2``::`[`ggsave`](https://ggplot2.tidyverse.org/reference/ggsave.html)`(``"figs/example1_fit_inference.png"``, ``p``, width ``=`` ``8.5``, height ``=`` ``4.8``, dpi ``=`` ``600``)`

| Term                  | Estimate |  HC3 SE |               95% CI |       p |
|-----------------------|---------:|--------:|---------------------:|--------:|
| (Intercept)           |    1.595 |   0.600 |     \[0.410, 2.781\] |  0.0086 |
| soil_pH               |   -0.039 |   0.082 |    \[-0.201, 0.123\] |   0.632 |
| organic_matter_pct    |    0.161 |   0.057 |     \[0.049, 0.274\] |  0.0052 |
| clay_pct              |  -0.0026 |  0.0048 |  \[-0.0120, 0.0068\] |   0.585 |
| available_P_mg_dm3    |   0.0273 |  0.0043 |   \[0.0188, 0.0357\] | 1.8e-09 |
| exchangeable_K_mg_dm3 |  0.00714 | 0.00131 | \[0.00455, 0.00973\] | 1.8e-07 |
| soil_moisture_pct     |   0.0248 |  0.0101 |   \[0.0049, 0.0447\] |  0.0148 |
| season_rain_mm        |  0.00326 | 0.00046 | \[0.00235, 0.00417\] | 3.8e-11 |

![Example 1: HC3 coefficient intervals](figs/example1_fit_inference.png)

Example 1: HC3 coefficient intervals

**Reading.** n = 180, R² = 0.418, adjusted R² = 0.394, residual SD σ =
0.578 t/ha. Holding the other terms fixed, +100 mm of seasonal rain is
associated with +0.33 t/ha, +10 mg/dm³ available P with +0.27 t/ha and
+50 mg/dm³ exchangeable K with +0.36 t/ha; soil pH and clay are
compatible with no conditional association in this specification. HC3
changes only the standard errors, not the point estimates.

**Limitations.** These are conditional associations in an observational
specification, not causal effects. Coefficients are on each predictor’s
own scale, so magnitudes are not comparable across rows (and the
intercept dominates the figure’s axis for the same reason).

## Example 2 — Residual diagnostics and influence

\
[`library`](https://rdrr.io/r/base/library.html)`(`[`multiRegFlow`](https://wep69.github.io/multiRegFlow/)`)`\
`soil`` ``<-`` `[`mr_example_data`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md)`(``"soil_fertility"``)`\
`fit`` ``<-`` `[`mr_fit`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md)`(`\
`  ``yield_t_ha`` ``~`` ``soil_pH`` ``+`` ``organic_matter_pct`` ``+`` ``clay_pct`` ``+`\
`    ``available_P_mg_dm3`` ``+`` ``exchangeable_K_mg_dm3`` ``+`\
`    ``soil_moisture_pct`` ``+`` ``season_rain_mm``,`\
`  data ``=`` ``soil``, goal ``=`` ``"explanation"`\
`)`\
`diag`` ``<-`` `[`mr_diagnose`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md)`(``fit``)`\
[`tidy`](https://wep69.github.io/multiRegFlow/reference/mr_table.md)`(``diag``)``          ``# Shapiro-Wilk, Breusch-Pagan, RESET`\
[`glance`](https://wep69.github.io/multiRegFlow/reference/mr_table.md)`(``diag``)``        ``# fit summary + influence counts`\
`p`` ``<-`` `[`autoplot`](https://wep69.github.io/multiRegFlow/reference/mr_plot.md)`(``diag``)`\
[`dir.create`](https://rdrr.io/r/base/files2.html)`(``"figs"``, showWarnings ``=`` ``FALSE``)`\
`ggplot2``::`[`ggsave`](https://ggplot2.tidyverse.org/reference/ggsave.html)`(``"figs/example2_diagnostics.png"``, ``p``, width ``=`` ``8.5``, height ``=`` ``4.8``, dpi ``=`` ``600``)`

| Test | Statistic | p | Reading |
|----|---:|---:|----|
| Shapiro–Wilk (residual normality) | W = 0.990 | 0.232 | No evidence against normality |
| Breusch–Pagan (heteroscedasticity) | 2.089 | 0.955 | No evidence of heteroscedasticity |
| RESET (specification) | F = 1.321 | 0.270 | No evidence of missed fitted-value curvature |

![Example 2: residual diagnostics](figs/example2_diagnostics.png)

Example 2: residual diagnostics

**Reading.** None of the three tests flags a problem, and influence is
mild: 7 of 180 observations exceed Cook’s D \> 4/n, with no single
dominant point. Classical and HC3 inference (Example 1) therefore tell
the same story here.

**Limitations.** A non-significant test is absence of evidence, not
proof the assumption holds — power depends on n and on the departure’s
shape. Always pair tests with the residual plots; the tests do not check
independence/clustering, which must come from the study design.

## Example 3 — Multicollinearity (VIF / GVIF / condition indices)

\
[`library`](https://rdrr.io/r/base/library.html)`(`[`multiRegFlow`](https://wep69.github.io/multiRegFlow/)`)`\
`coll`` ``<-`` `[`mr_example_data`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md)`(``"agronomy_collinear"``)`\
`fit_coll`` ``<-`` `[`mr_fit`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md)`(``yield_t_ha`` ``~`` ``.``, data ``=`` ``coll``, goal ``=`` ``"explanation"``)`\
`col`` ``<-`` `[`mr_collinearity`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md)`(``fit_coll``)`\
[`tidy`](https://wep69.github.io/multiRegFlow/reference/mr_table.md)`(``col``)``           ``# VIF / GVIF per term`\
[`glance`](https://wep69.github.io/multiRegFlow/reference/mr_table.md)`(``col``)``         ``# max GVIF_adj, max condition index, flags`\
`p`` ``<-`` `[`autoplot`](https://wep69.github.io/multiRegFlow/reference/mr_plot.md)`(``col``)`\
[`dir.create`](https://rdrr.io/r/base/files2.html)`(``"figs"``, showWarnings ``=`` ``FALSE``)`\
`ggplot2``::`[`ggsave`](https://ggplot2.tidyverse.org/reference/ggsave.html)`(``"figs/example3_collinearity.png"``, ``p``, width ``=`` ``8.5``, height ``=`` ``4.8``, dpi ``=`` ``600``)`

| Term                 |   VIF | GVIF_adj | Tolerance | Flag      |
|----------------------|------:|---------:|----------:|-----------|
| N_rate_kg_ha         | 11.45 |     3.38 |     0.087 | VIF \> 10 |
| N_uptake_kg_ha       |  8.49 |     2.91 |     0.118 | VIF \> 5  |
| canopy_N_g_m2        |  1.71 |     1.31 |     0.586 | —         |
| NDVI                 |  3.60 |     1.90 |     0.278 | —         |
| season_rain_mm       |  1.03 |     1.02 |     0.967 | —         |
| soil_mineral_N_mg_kg |  1.02 |     1.01 |     0.976 | —         |

![Example 3: collinearity](figs/example3_collinearity.png)

Example 3: collinearity

**Reading.** N rate and N uptake are almost the same information (r =
0.939; N rate–NDVI r = 0.847), the maximum condition index is 50.4, and
only 8.7% of N-rate variance is unique. Individual N coefficients will
be unstable even though joint prediction can remain fine.

**Limitations.** Thresholds (5, 10, condition index 30) are flags, not
deletion rules — `multiRegFlow` never removes a variable automatically.
Dropping, combining or regularizing (ridge/lasso via
[`mr_regularize()`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md))
is a scientific decision about which quantity you want to estimate.

## Example 4 — Pairs bootstrap

\
[`library`](https://rdrr.io/r/base/library.html)`(`[`multiRegFlow`](https://wep69.github.io/multiRegFlow/)`)`\
`soil`` ``<-`` `[`mr_example_data`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md)`(``"soil_fertility"``)`\
`fit`` ``<-`` `[`mr_fit`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md)`(`\
`  ``yield_t_ha`` ``~`` ``soil_pH`` ``+`` ``organic_matter_pct`` ``+`` ``clay_pct`` ``+`\
`    ``available_P_mg_dm3`` ``+`` ``exchangeable_K_mg_dm3`` ``+`\
`    ``soil_moisture_pct`` ``+`` ``season_rain_mm``,`\
`  data ``=`` ``soil``, goal ``=`` ``"explanation"`\
`)`\
`boot`` ``<-`` `[`mr_bootstrap`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md)`(``fit``, R ``=`` ``999``, type ``=`` ``"pairs"``, seed ``=`` ``42``)`\
[`tidy`](https://wep69.github.io/multiRegFlow/reference/mr_table.md)`(``boot``)``          ``# percentile intervals, sign stability, MCSE`\
[`glance`](https://wep69.github.io/multiRegFlow/reference/mr_table.md)`(``boot``)`\
`p`` ``<-`` `[`autoplot`](https://wep69.github.io/multiRegFlow/reference/mr_plot.md)`(``boot``)`\
[`dir.create`](https://rdrr.io/r/base/files2.html)`(``"figs"``, showWarnings ``=`` ``FALSE``)`\
`ggplot2``::`[`ggsave`](https://ggplot2.tidyverse.org/reference/ggsave.html)`(``"figs/example4_bootstrap.png"``, ``p``, width ``=`` ``8.5``, height ``=`` ``4.8``, dpi ``=`` ``600``)`

| Term | Estimate | Bootstrap median | 95% percentile CI | Sign stability |
|----|---:|---:|---:|---:|
| (Intercept) | 1.595 | 1.589 | \[0.489, 2.763\] | 0.999 |
| soil_pH | -0.039 | -0.037 | \[-0.195, 0.111\] | 0.697 |
| organic_matter_pct | 0.161 | 0.164 | \[0.053, 0.277\] | 0.999 |
| clay_pct | -0.0026 | -0.0030 | \[-0.0116, 0.0062\] | 0.730 |
| available_P_mg_dm3 | 0.0273 | 0.0271 | \[0.0192, 0.0352\] | 1.000 |
| exchangeable_K_mg_dm3 | 0.00714 | 0.00714 | \[0.00453, 0.00969\] | 1.000 |
| soil_moisture_pct | 0.0248 | 0.0251 | \[0.0040, 0.0439\] | 0.993 |
| season_rain_mm | 0.00326 | 0.00328 | \[0.00237, 0.00418\] | 1.000 |

![Example 4: bootstrap distributions](figs/example4_bootstrap.png)

Example 4: bootstrap distributions

**Reading.** All 999 resamples succeeded. Bootstrap intervals agree
closely with the HC3 intervals of Example 1, and the same two terms (pH,
clay) are the sign-unstable ones (stability 0.70 and 0.73, versus ≥ 0.99
for the rest).

**Limitations.** Pairs bootstrap assumes independent rows; clustered or
spatial designs need the cluster / wild-cluster variants. Percentile
intervals at R = 999 carry Monte Carlo error (reported as MCSE in
`tidy(boot)`); increase R for publication endpoints.

## Example 5 — Out-of-sample validation (repeated CV)

\
[`library`](https://rdrr.io/r/base/library.html)`(`[`multiRegFlow`](https://wep69.github.io/multiRegFlow/)`)`\
`soil`` ``<-`` `[`mr_example_data`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md)`(``"soil_fertility"``)`\
`fit`` ``<-`` `[`mr_fit`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md)`(`\
`  ``yield_t_ha`` ``~`` ``soil_pH`` ``+`` ``organic_matter_pct`` ``+`` ``clay_pct`` ``+`\
`    ``available_P_mg_dm3`` ``+`` ``exchangeable_K_mg_dm3`` ``+`\
`    ``soil_moisture_pct`` ``+`` ``season_rain_mm``,`\
`  data ``=`` ``soil``, goal ``=`` ``"explanation"`\
`)`\
`# Repeated 10-fold CV: metrics come from out-of-fold predictions only.`\
`val`` ``<-`` `[`mr_validate`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md)`(``fit``, v ``=`` ``10``, repeats ``=`` ``5``, seed ``=`` ``42``)`\
[`tidy`](https://wep69.github.io/multiRegFlow/reference/mr_table.md)`(``val``)``           ``# RMSE, MAE, R2, calibration (mean +/- sd over repeats)`\
[`glance`](https://wep69.github.io/multiRegFlow/reference/mr_table.md)`(``val``)`\
`p`` ``<-`` `[`autoplot`](https://wep69.github.io/multiRegFlow/reference/mr_plot.md)`(``val``)`\
[`dir.create`](https://rdrr.io/r/base/files2.html)`(``"figs"``, showWarnings ``=`` ``FALSE``)`\
`ggplot2``::`[`ggsave`](https://ggplot2.tidyverse.org/reference/ggsave.html)`(``"figs/example5_validation.png"``, ``p``, width ``=`` ``8.5``, height ``=`` ``4.8``, dpi ``=`` ``600``)`

| Metric (out-of-fold)  |  Mean | SD over 5 repeats |
|-----------------------|------:|------------------:|
| RMSE (t/ha)           | 0.590 |             0.003 |
| MAE (t/ha)            | 0.482 |             0.004 |
| R²                    | 0.365 |             0.007 |
| Calibration intercept | 0.363 |             0.064 |
| Calibration slope     | 0.935 |             0.011 |

![Example 5: out-of-fold validation](figs/example5_validation.png)

Example 5: out-of-fold validation

**Reading.** Out-of-fold R² = 0.365 versus in-sample R² = 0.418: about
0.05 of R² is optimism. RMSE = 0.590 t/ha is the honest predictive error
scale, and the calibration slope of 0.935 indicates mild overfitting
(predictions slightly too spread out).

**Limitations.** Random folds assume exchangeable rows; grouped, spatial
or temporal data need grouped folds or the prediction error will be
optimistic. CV estimates the error of the *procedure* at 90% training
size, not of this exact fitted model on a new site/season.

## Example 6 — Relative importance (semi-partial R²)

\
[`library`](https://rdrr.io/r/base/library.html)`(`[`multiRegFlow`](https://wep69.github.io/multiRegFlow/)`)`\
`soil`` ``<-`` `[`mr_example_data`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md)`(``"soil_fertility"``)`\
`fit`` ``<-`` `[`mr_fit`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md)`(`\
`  ``yield_t_ha`` ``~`` ``soil_pH`` ``+`` ``organic_matter_pct`` ``+`` ``clay_pct`` ``+`\
`    ``available_P_mg_dm3`` ``+`` ``exchangeable_K_mg_dm3`` ``+`\
`    ``soil_moisture_pct`` ``+`` ``season_rain_mm``,`\
`  data ``=`` ``soil``, goal ``=`` ``"explanation"`\
`)`\
`imp`` ``<-`` `[`mr_importance`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md)`(``fit``, method ``=`` ``"semi_partial_r2"``)`\
[`tidy`](https://wep69.github.io/multiRegFlow/reference/mr_table.md)`(``imp``)``           ``# unique R2 contribution of each term`\
[`glance`](https://wep69.github.io/multiRegFlow/reference/mr_table.md)`(``imp``)`\
`p`` ``<-`` `[`autoplot`](https://wep69.github.io/multiRegFlow/reference/mr_plot.md)`(``imp``)`\
[`dir.create`](https://rdrr.io/r/base/files2.html)`(``"figs"``, showWarnings ``=`` ``FALSE``)`\
`ggplot2``::`[`ggsave`](https://ggplot2.tidyverse.org/reference/ggsave.html)`(``"figs/example6_importance.png"``, ``p``, width ``=`` ``8.5``, height ``=`` ``4.8``, dpi ``=`` ``600``)`

| Term                  | Semi-partial R² (unique) |
|-----------------------|-------------------------:|
| season_rain_mm        |                    0.147 |
| available_P_mg_dm3    |                    0.118 |
| exchangeable_K_mg_dm3 |                    0.106 |
| organic_matter_pct    |                    0.028 |
| soil_moisture_pct     |                    0.020 |
| soil_pH               |                   0.0010 |
| clay_pct              |                   0.0009 |

![Example 6: semi-partial R2 importance](figs/example6_importance.png)

Example 6: semi-partial R2 importance

**Reading.** Rain, P and K each contribute 0.11–0.15 of unique R²; pH
and clay contribute ≈ 0.001 each once the others are in the model —
consistent with their intervals covering zero in Examples 1 and 4.

**Limitations.** Semi-partial R² is unique contribution *given the other
terms in this specification*; it is not a causal share, it changes if
the term set changes, and the values need not sum to the model R² (here
they sum to 0.420 vs R² = 0.418). Shared variance among correlated
predictors is credited to none of them.

## Example 7 — Bayesian regression with a declared prior

\
[`library`](https://rdrr.io/r/base/library.html)`(`[`multiRegFlow`](https://wep69.github.io/multiRegFlow/)`)`\
`soil`` ``<-`` `[`mr_example_data`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md)`(``"soil_fertility"``)`\
`fit`` ``<-`` `[`mr_fit`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md)`(`\
`  ``yield_t_ha`` ``~`` ``soil_pH`` ``+`` ``organic_matter_pct`` ``+`` ``clay_pct`` ``+`\
`    ``available_P_mg_dm3`` ``+`` ``exchangeable_K_mg_dm3`` ``+`\
`    ``soil_moisture_pct`` ``+`` ``season_rain_mm``,`\
`  data ``=`` ``soil``, goal ``=`` ``"explanation"`\
`)`\
`# The prior is mandatory and declared -- there is no silent default.`\
`# Scales below are on each coefficient's own units (yield t/ha per unit).`\
`prior`` ``<-`` `[`list`](https://rdrr.io/r/base/list.html)`(`\
`  beta_sd ``=`` `[`c`](https://rdrr.io/r/base/c.html)`(``"(Intercept)"`` ``=`` ``5``, soil_pH ``=`` ``1``, organic_matter_pct ``=`` ``1``,`\
`              clay_pct ``=`` ``0.1``, available_P_mg_dm3 ``=`` ``0.1``,`\
`              exchangeable_K_mg_dm3 ``=`` ``0.05``, soil_moisture_pct ``=`` ``0.2``,`\
`              season_rain_mm ``=`` ``0.01``)``,`\
`  sigma_shape ``=`` ``3``, sigma_rate ``=`` ``1`\
`)`\
`bayes`` ``<-`` `[`mr_bayes`](https://wep69.github.io/multiRegFlow/reference/mr_bayes.md)`(``fit``, prior ``=`` ``prior``, chains ``=`` ``4``, iter ``=`` ``2000``,`\
`                  warmup ``=`` ``1000``, seed ``=`` ``42``)`\
[`tidy`](https://wep69.github.io/multiRegFlow/reference/mr_table.md)`(``bayes``)``         ``# median, HDI 89/95, pd, ESS, split-Rhat`\
[`glance`](https://wep69.github.io/multiRegFlow/reference/mr_table.md)`(``bayes``)``       ``# sigma median, max Rhat, min ESS, converged`\
`p`` ``<-`` `[`autoplot`](https://wep69.github.io/multiRegFlow/reference/mr_plot.md)`(``bayes``)`\
[`dir.create`](https://rdrr.io/r/base/files2.html)`(``"figs"``, showWarnings ``=`` ``FALSE``)`\
`ggplot2``::`[`ggsave`](https://ggplot2.tidyverse.org/reference/ggsave.html)`(``"figs/example7_bayesian.png"``, ``p``, width ``=`` ``8.5``, height ``=`` ``4.8``, dpi ``=`` ``600``)`

| Term                  | Posterior median |      SD |              95% HDI |    pd |
|-----------------------|-----------------:|--------:|---------------------:|------:|
| (Intercept)           |            1.583 |   0.585 |     \[0.390, 2.675\] | 0.997 |
| soil_pH               |           -0.037 |   0.074 |    \[-0.182, 0.104\] | 0.695 |
| organic_matter_pct    |            0.161 |   0.057 |     \[0.050, 0.274\] | 0.998 |
| clay_pct              |          -0.0027 |  0.0050 |  \[-0.0124, 0.0072\] | 0.703 |
| available_P_mg_dm3    |           0.0273 |  0.0046 |   \[0.0183, 0.0364\] | 1.000 |
| exchangeable_K_mg_dm3 |          0.00717 | 0.00128 | \[0.00456, 0.00957\] | 1.000 |
| soil_moisture_pct     |           0.0248 |  0.0103 |   \[0.0039, 0.0445\] | 0.991 |
| season_rain_mm        |          0.00327 | 0.00050 | \[0.00228, 0.00424\] | 1.000 |

![Example 7: posterior intervals](figs/example7_bayesian.png)

Example 7: posterior intervals

**Reading.** With weakly informative declared priors, posterior medians
match OLS closely; σ median = 0.579, max split-R̂ = 1.001, min ESS =
7200, converged = TRUE. `pd` is the posterior probability of the
median’s sign — for pH it is only 0.695, mirroring the frequentist
ambiguity.

**Limitations.** The prior is mandatory and must be declared on each
coefficient’s own scale — there is no silent default, and no Bayes
factor is computed. `pd` is never converted to a p-value. Check the
prior with
[`mr_bayes_prior_predictive()`](https://wep69.github.io/multiRegFlow/reference/mr_bayes.md)
before fitting and
[`mr_bayes_sensitivity()`](https://wep69.github.io/multiRegFlow/reference/mr_bayes.md)
afterwards; associations remain conditional on the specification and
prior, not causal by themselves.

## Example 8 — Conformal prediction intervals (CV+)

\
[`library`](https://rdrr.io/r/base/library.html)`(`[`multiRegFlow`](https://wep69.github.io/multiRegFlow/)`)`\
`soil`` ``<-`` `[`mr_example_data`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md)`(``"soil_fertility"``)`\
`fit`` ``<-`` `[`mr_fit`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md)`(`\
`  ``yield_t_ha`` ``~`` ``soil_pH`` ``+`` ``organic_matter_pct`` ``+`` ``clay_pct`` ``+`\
`    ``available_P_mg_dm3`` ``+`` ``exchangeable_K_mg_dm3`` ``+`\
`    ``soil_moisture_pct`` ``+`` ``season_rain_mm``,`\
`  data ``=`` ``soil``, goal ``=`` ``"explanation"`\
`)`\
`# CV+ conformal intervals: marginal 90% guarantee under exchangeability`\
`# (not conditional, not a confidence interval for the mean).`\
`conf`` ``<-`` `[`mr_conformal`](https://wep69.github.io/multiRegFlow/reference/mr_conformal.md)`(``fit``, level ``=`` ``0.90``, method ``=`` ``"cv_plus"``, v ``=`` ``5``, seed ``=`` ``42``)`\
[`head`](https://rdrr.io/r/utils/head.html)`(`[`tidy`](https://wep69.github.io/multiRegFlow/reference/mr_table.md)`(``conf``)``)``    ``# prediction, lower, upper, width per row`\
[`glance`](https://wep69.github.io/multiRegFlow/reference/mr_table.md)`(``conf``)``        ``# method, level, median width`\
`p`` ``<-`` `[`autoplot`](https://wep69.github.io/multiRegFlow/reference/mr_plot.md)`(``conf``)`\
[`dir.create`](https://rdrr.io/r/base/files2.html)`(``"figs"``, showWarnings ``=`` ``FALSE``)`\
`ggplot2``::`[`ggsave`](https://ggplot2.tidyverse.org/reference/ggsave.html)`(``"figs/example8_conformal.png"``, ``p``, width ``=`` ``8.5``, height ``=`` ``4.8``, dpi ``=`` ``600``)`

| Row | Prediction | Lower | Upper | Width |
|----:|-----------:|------:|------:|------:|
|   1 |      5.274 | 4.151 | 6.407 | 2.257 |
|   2 |      5.938 | 4.786 | 7.116 | 2.331 |
|   3 |      5.284 | 4.086 | 6.466 | 2.380 |
|   4 |      5.232 | 4.057 | 6.395 | 2.338 |
|   5 |      5.234 | 4.060 | 6.343 | 2.283 |
|   6 |      5.797 | 4.670 | 6.980 | 2.309 |

![Example 8: CV+ conformal intervals](figs/example8_conformal.png)

Example 8: CV+ conformal intervals

**Reading.** Median interval width is 2.31 t/ha (range 2.22–2.39) at
marginal 90% level — much wider than a confidence interval for the mean,
because it must contain a *new observation*, including its residual
noise (σ ≈ 0.58 t/ha).

**Limitations.** The guarantee is marginal over calibration/test draws
under exchangeability — not conditional on a given field, season or
covariate region — and CV+/jackknife+ are typically conservative
(coverage above nominal). Intervals above are shown on the used data
(in-sample, labelled as such); supply `newdata` for genuinely new
observations, and use grouped splits when rows are clustered.

## Scope and limitations

- Numeric responses and (generalized) linear-model structure;
  specialized estimation is delegated to established packages
  (`sandwich`, `glmnet`, `mgcv`, `brms`, …) through guarded `Suggests`
  backends, which `dependencies = TRUE` installs.
- Inference, importance and Bayesian summaries are conditional on the
  declared specification (and prior); none of them converts an
  observational association into a causal effect.
- Prediction claims require out-of-fold evaluation with folds that
  respect the sampling structure (groups, space, time).

## License

MIT + file LICENSE.
