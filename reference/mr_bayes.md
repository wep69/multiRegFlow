# Bayesian linear regression with a declared prior

`mr_bayes()` is a base-R Gibbs sampler for the independent-prior normal
model (beta normal, sigma^2 inverse-gamma; weights are precision
weights, offset carried). The prior is mandatory and declared:
`beta_sd`, `sigma_shape` and `sigma_rate` have no silent defaults, and
unknown prior keys error. No Bayes factor is computed. Summaries report
HDI and equal-tailed 89/95 intervals side by side, pd (never converted
to a p-value), ROPE only when declared, ESS, MCSE and split-Rhat with
fail-closed convergence flags.

`mr_bayes_prior_predictive()` checks the prior on the response scale
before fitting; `mr_bayes_ppc()` is the posterior predictive check;
`mr_bayes_sensitivity()` refits exactly under scaled priors;
`mr_bayes_sbc()` is simulation-based calibration; `mr_bayes_loo()` is
PSIS-LOO with Pareto-k bands and no automatic method switch;
`mr_bayes_compare()` gives ELPD differences with standard errors and
stacking weights. `mr_bayes_brms()` is the optional guarded brms backend
(Suggests, never Imports) and also requires a declared prior.

## Usage

``` r
mr_bayes(x, prior = NULL, rope = NULL, chains = 4L, iter = 2000L,
  warmup = 1000L, seed = 123L)
mr_bayes_prior_predictive(x, prior = NULL, nsim = 1000L, seed = 123L)
mr_bayes_ppc(object, seed = 123L)
mr_bayes_sensitivity(x, prior = NULL, scales = c(0.5, 2), chains = 4L,
  iter = 1000L, warmup = 500L, seed = 123L)
mr_bayes_sbc(x, prior = NULL, nsim = 100L, chains = 2L, iter = 500L,
  warmup = 250L, seed = 123L)
mr_bayes_loo(object)
mr_bayes_compare(models)
mr_bayes_brms(x, prior, chains = 4L, iter = 2000L, warmup = 1000L,
  seed = 123L, ...)
```

## Arguments

- x:

  An OLS `mr_fit` object.

- prior:

  Declared prior list: `beta_sd` (scalar, per coefficient, or named),
  `sigma_shape`, `sigma_rate`, and optionally `beta_mean` (default 0,
  recorded). For `mr_bayes_brms()`, a declared brms prior.

- rope:

  Optional declared length-2 region of practical equivalence.

- chains, iter, warmup:

  MCMC size per chain.

- seed:

  Seed; the global RNG state is preserved.

- nsim:

  Number of simulations.

- object:

  An `mr_bayes` object.

- scales:

  Multiplicative prior-scaling factors, applied one at a time.

- models:

  Named list of at least two `mr_bayes` objects on the same
  observations.

- ...:

  Further `brms::brm()` arguments.

## Value

Result objects with
[`tidy()`](https://wep69.github.io/multiRegFlow/reference/mr_table.md)/[`glance()`](https://wep69.github.io/multiRegFlow/reference/mr_table.md)/
[`autoplot()`](https://wep69.github.io/multiRegFlow/reference/mr_plot.md)
methods; see the function documentation in the source for fields.

## Details

The prior is part of the analysis and is recorded in every result: there
are no silent default priors, and an undeclared or incomplete prior
errors. Convergence is fail-closed (split-Rhat and ESS flags warn and
mark the fit not converged). `mr_bayes_sbc()` checks the implementation
itself by simulation-based calibration under the declared prior;
`mr_bayes_loo()` flags Pareto-k above 0.7 as unreliable instead of
switching method silently, and `mr_bayes_compare()` reports ELPD
differences with standard errors, never Bayes factors. `mr_bayes_brms()`
is the optional brms backend (Suggests, never Imports) and likewise
requires a declared prior.

## See also

[`multiRegFlow`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md)
for the OLS workflow the Bayesian fit builds on;
[`mr_table`](https://wep69.github.io/multiRegFlow/reference/mr_table.md)
and
[`mr_plot`](https://wep69.github.io/multiRegFlow/reference/mr_plot.md)
for tabulating and plotting these results;
[`mr_conformal`](https://wep69.github.io/multiRegFlow/reference/mr_conformal.md)
for prediction intervals and model stacking.

## Examples

``` r
set.seed(1)
d <- data.frame(y = rnorm(60), x1 = rnorm(60))
d$y <- 1 + 2 * d$x1 + rnorm(60)
fit <- mr_fit(y ~ x1, data = d)
prior <- list(beta_sd = 5, sigma_shape = 2, sigma_rate = 1)
mr_bayes_prior_predictive(fit, prior, nsim = 200)
#> Prior-predictive check
#>  quantity  observed prior_pred_median
#>     sd(y)  2.034975         3.2050665
#>   mean(y)  1.177098        -0.4119427
#>    min(y) -2.833652        -7.7278919
#>    max(y)  6.740677         7.7090063
#> Prior-predictive scale is not grossly incompatible with the observed response 
b <- mr_bayes(fit, prior, chains = 2, iter = 500, warmup = 250)
tidy(b)
#> # A tibble: 2 x 17
#>   term     median  mean    sd hdi89_low hdi89_high hdi95_low hdi95_high et89_low
#>   <chr>     <dbl> <dbl> <dbl>     <dbl>      <dbl>     <dbl>      <dbl>    <dbl>
#> 1 (Interc~  0.957 0.958 0.138     0.754       1.18     0.694       1.23    0.740
#> 2 x1        1.93  1.93  0.143     1.71        2.17     1.64        2.19    1.68 
#> # i 8 more variables: et89_high <dbl>, et95_low <dbl>, et95_high <dbl>,
#> #   pd <dbl>, rope_pct <dbl>, ess_bulk <dbl>, mcse_mean <dbl>, rhat <dbl>
mr_bayes_ppc(b)
#> Posterior predictive check
#>  statistic   observed rep_median rep_hdi95_low rep_hdi95_high bayes_p
#>       mean  1.1770983  1.1719316     0.8195118      1.5214228   0.494
#>         sd  2.0349751  2.0297274     1.7253500      2.3668824   0.490
#>        min -2.8336521 -3.1330879    -4.6667057     -1.8674429   0.349
#>        max  6.7406770  6.0867893     4.9073759      7.7577408   0.232
#>       skew  0.3435728  0.2302013    -0.1884128      0.6610271   0.316
mr_bayes_sensitivity(fit, prior, scales = 2, chains = 2,
                     iter = 300, warmup = 150)
#> $table
#>         variant        term median_base median_variant median_shift_sd
#> 1    beta_sd x2 (Intercept)   0.9589486      0.9594600    0.0038270024
#> 2    beta_sd x2          x1   1.9197370      1.9208763    0.0082073747
#> 3 sigma_rate x2 (Intercept)   0.9589486      0.9588923   -0.0004210578
#> 4 sigma_rate x2          x1   1.9197370      1.9196304   -0.0007679435
#>   width_ratio flag_location flag_width
#> 1   1.0004613         FALSE      FALSE
#> 2   0.9995401         FALSE      FALSE
#> 3   1.0155950         FALSE      FALSE
#> 4   1.0156232         FALSE      FALSE
#> 
#> $base
#> multiRegFlow Bayesian linear regression (Gibbs, declared prior)
#>  chains: 2  iter/chain: 300  n: 60  converged: TRUE 
#>         term median     sd hdi95_low hdi95_high pd ess_bulk   rhat
#>  (Intercept) 0.9589 0.1336    0.7285     1.2443  1 600.0000 0.9989
#>           x1 1.9197 0.1388    1.6431     2.1771  1 494.2399 0.9995
#>  sigma median: 1.0137 
#> 
#> $note
#> [1] "Exact refits under scaled priors (not priorsense). Flags: median shift > 0.5 posterior sd, or HDI width ratio outside [2/3, 1.5]."
#> 
#> attr(,"class")
#> [1] "mr_bayes_sensitivity"
mr_bayes_sbc(fit, prior, nsim = 10, chains = 2, iter = 200,
             warmup = 100)
#> $table
#>          term coverage95 mcse_coverage chi_square_uniform p_uniform
#> 1 (Intercept)        1.0    0.00000000                  8 0.5341462
#> 2          x1        0.9    0.09486833                 10 0.3504852
#> 
#> $ranks
#>       (Intercept)  x1
#>  [1,]         179   5
#>  [2,]         222  98
#>  [3,]         312  64
#>  [4,]         283  46
#>  [5,]          49  82
#>  [6,]         133 316
#>  [7,]         260 293
#>  [8,]         379 197
#>  [9,]         312 141
#> [10,]         367 291
#> 
#> $max_rank
#> [1] 400
#> 
#> $nsim
#> [1] 10
#> 
#> $note
#> [1] "Ranks should be uniform; coverage95 should be near 0.95 within MCSE. Small nsim gives a coarse check, declared."
#> 
#> attr(,"class")
#> [1] "mr_bayes_sbc"
mr_bayes_loo(b)
#> PSIS-LOO elpd = -88.96 (SE 5.66), p_loo = 2.95, looic = 177.92, max k = 0.43
b0 <- mr_bayes(mr_fit(y ~ 1, data = d), prior, chains = 2,
               iter = 500, warmup = 250)
mr_bayes_compare(list(full = b, intercept = b0))
#> Bayesian model comparison (PSIS-LOO + stacking, no Bayes factors)
#>      model   elpd_loo  se_elpd elpd_diff  se_diff    p_loo max_pareto_k
#>       full  -88.95912 5.661701   0.00000 0.000000 2.954404    0.4299563
#>  intercept -129.42485 6.286163 -40.46573 6.784955 2.192797    0.4766557
#>  stacking_weight
#>                1
#>                0
if (requireNamespace("brms", quietly = TRUE))
  mr_bayes_brms(fit, prior = brms::set_prior("normal(0, 5)"),
                chains = 2, iter = 500, warmup = 250)
```
