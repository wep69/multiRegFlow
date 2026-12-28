# Conformal intervals, equivalence, sensitivity and stacking

`mr_conformal()` gives split (optionally grouped), jackknife+ (exact OLS
leave-one-out), CV+ and CQR prediction intervals. The guarantee is
marginal at the declared level under exchangeability; it is not
conditional and not a confidence interval for the mean.
`mr_conformal_coverage()` is a known-truth coverage harness with MCSE.

`mr_tost()` is TOST equivalence testing against a mandatory declared
SESOI. `mr_sensitivity_confounding()` reports Cinelli-Hazlett partial-R2
robustness values, adjusted estimates under a declared hypothetical
confounder, and observed-covariate benchmarking. `mr_stacking()` fits
simplex weights on out-of-fold predictions; the stacked OOF error is
optimistic for future error and that is declared.

## Usage

``` r
mr_conformal(x, newdata = NULL, level = 0.90,
  method = c("split", "jackknife_plus", "cv_plus", "cqr"),
  calibration_prop = 0.5, v = 5L, groups = NULL, seed = 123L,
  offset_new = NULL)
mr_conformal_coverage(n = 100L, p = 3L, level = 0.90,
  method = c("split", "jackknife_plus"), nsim = 200L, n_test = 200L,
  sigma = 1, beta_sd = 1, seed = 123L)
mr_tost(x, sesoi, vcov = "classical", cluster = NULL, alpha = 0.05)
mr_sensitivity_confounding(x, alpha = 0.05, r2_treatment = NULL,
  r2_outcome = NULL, benchmark = NULL)
mr_stacking(models, v = 5L, groups = NULL, seed = 123L)
```

## Arguments

- x:

  An OLS `mr_fit` object.

- newdata:

  Data frame to predict; default used data (in-sample, labelled).

- level:

  Marginal coverage level.

- method:

  Conformal method.

- calibration_prop:

  Calibration fraction (split/CQR).

- v:

  Number of folds.

- groups:

  Optional group vector aligned to used rows.

- seed:

  Seed; global RNG preserved.

- offset_new:

  Offset values for `newdata` when the fit has an offset; never guessed.

- n, p, nsim, n_test, sigma, beta_sd:

  Coverage-simulation design.

- sesoi:

  Declared smallest effect size of interest (mandatory).

- vcov, cluster:

  Passed to
  [`mr_inference`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md).

- alpha:

  One-sided TOST level / sensitivity significance level.

- r2_treatment, r2_outcome:

  Declared hypothetical confounder partial R2s (both or neither).

- benchmark:

  Optional observed covariate name for benchmarking.

- models:

  Named list of at least two `mr_fit` objects.

## Value

Result objects with
[`tidy()`](https://wep69.github.io/multiRegFlow/reference/mr_table.md)/[`glance()`](https://wep69.github.io/multiRegFlow/reference/mr_table.md)/
[`autoplot()`](https://wep69.github.io/multiRegFlow/reference/mr_plot.md)
methods.

## Details

Conformal coverage is marginal at the declared level under
exchangeability of calibration and future observations; it is not
conditional coverage and not a confidence interval for the mean, and the
result note says so. Grouped splitting keeps whole groups on one side of
the calibration split. `mr_tost()` requires a declared SESOI:
equivalence is never assessed against an unstated bound.
`mr_sensitivity_confounding()` is a bound argument (how strong an
unobserved confounder would have to be), not evidence for or against
such a confounder. In `mr_stacking()` the weights are fitted on the same
out-of-fold predictions used to report the stacked error, so that error
is optimistic for future data; nested validation is the honest route for
the stacking procedure itself.

## See also

[`multiRegFlow`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md)
for the core workflow and validation,
[`mr_table`](https://wep69.github.io/multiRegFlow/reference/mr_table.md)
and
[`mr_plot`](https://wep69.github.io/multiRegFlow/reference/mr_plot.md)
for tabulating and plotting these results,
[`mr_bayes`](https://wep69.github.io/multiRegFlow/reference/mr_bayes.md)
for the Bayesian workflow.

## Examples

``` r
set.seed(1)
d <- data.frame(x1 = rnorm(80), x2 = rnorm(80))
d$y <- 1 + 2 * d$x1 + 0.5 * d$x2 + rnorm(80)
fit <- mr_fit(y ~ x1 + x2, data = d)
mr_conformal(fit, newdata = d[1:3, ], method = "jackknife_plus")
#> Conformal intervals (jackknife_plus, marginal level 0.90, median width 4.771)
#> Marginal 90% (jackknife+/CV+ are typically conservative: coverage above nominal is expected) guarantee under exchangeability; not conditional, not a mean confidence interval. 
mr_conformal(fit, newdata = d[1:3, ], method = "split")
#> Conformal intervals (split, marginal level 0.90, median width 3.608)
#> Marginal 90% guarantee under exchangeability; not conditional, not a mean confidence interval. 
mr_conformal_coverage(nsim = 20, n_test = 50)
#> $table
#>   method level coverage       mcse mean_width nsim flag_undercoverage
#> 1  split   0.9    0.904 0.01512057    3.48846   20              FALSE
#> 
#> $note
#> [1] "Marginal coverage over fresh draws; MCSE from between-simulation variation."
#> 
#> attr(,"class")
#> [1] "mr_conformal_coverage"
mr_tost(fit, sesoi = 0.5)
#> TOST equivalence (declared SESOI)
#>         term  estimate std_error sesoi    ci_low   ci_high    p_tost
#>  (Intercept) 1.0381928 0.1190957   0.5 0.8399122 1.2364735 0.9999889
#>           x1 2.2042935 0.1377729   0.5 1.9749175 2.4336696 1.0000000
#>           x2 0.5388001 0.1343032   0.5 0.3152007 0.7623994 0.6132825
#>        decision
#>  not_equivalent
#>  not_equivalent
#>    inconclusive
mr_sensitivity_confounding(fit, benchmark = "x2")
#> Sensitivity to unobserved confounding (Cinelli-Hazlett)
#>         term  estimate std_error statistic partial_r2   rv_zero  rv_alpha
#>  (Intercept) 1.0381928 0.1190957  8.717296  0.4967032 0.6157807 0.5271045
#>           x1 2.2042935 0.1377729 15.999468  0.7687570 0.8050494 0.7683463
#>           x2 0.5388001 0.1343032  4.011818  0.1728851 0.3644714 0.2052748
mr_stacking(list(full = fit,
                 reduced = mr_fit(y ~ x1, data = d)), v = 5)
#> Out-of-fold stacking (simplex weights)
#>    model    weight oof_rmse   oof_mae
#>     full 0.8576444 1.099716 0.8741306
#>  reduced 0.1423556 1.178670 0.9034964
#> Stacked OOF RMSE (optimistic, declared): 1.0974 
```
