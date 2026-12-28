# Tidy/glance results and tinytable tables

`tidy()` returns one row per estimable unit (coefficient, term,
diagnostic test, metric) and `glance()` exactly one summary row, for
`mr_fit` and every result class (`mr_inference`, `mr_diagnostics`,
`mr_collinearity`, `mr_influence`, `mr_bootstrap`, `mr_validation`,
`mr_comparison`, `mr_selection`, `mr_regularization`, `mr_quantile`,
`mr_kernel`, `mr_importance`, `mr_recommendations`). Results with
several tables take a validated `component` argument. Uncertainty is
labelled when present and its absence is declared in the `note`
attribute when not computed; NA cells are counted in `n_na`.
`as_tibble()` delegates to `tidy()`.

`mr_table()` is the single tinytable renderer for the package;
`mr_table_coefs()`, `mr_table_models()` and `mr_table_diagnostics()`
build on
[`mr_inference`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md),
[`mr_compare`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md)
and
[`mr_diagnose`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md)
respectively, so a table can never disagree with the underlying
inference. With `format = "tibble"` the underlying data are returned
unchanged. Inferential fit and out-of-fold predictive performance stay
in separate tables, and non-comparable AIC/BIC are flagged in the table
notes.

`mr_format_p()` formats exact p-values without significance stars and
never prints zero (values below \\(10^{-\mathrm{digits}}\\) appear as
e.g. `"<0.001"`).

## Usage

``` r
tidy(x, ...)
glance(x, ...)
as_tibble(x, ..., .rows = NULL,
  .name_repair = c("check_unique", "unique", "universal", "minimal",
    "unique_quiet", "universal_quiet"),
  rownames = pkgconfig::get_config("tibble::rownames", NULL))
mr_format_p(p, digits = 3L)
mr_table(x, format = c("tinytable", "tibble", "markdown", "html", "latex",
  "typst"), digits = 4L, caption = NULL, notes = NULL, ...)
mr_table_coefs(x, vcov = "classical", cluster = NULL, conf = 0.95,
  format = c("tinytable", "tibble", "markdown", "html", "latex", "typst"),
  digits = 4L, caption = NULL)
mr_table_models(..., component = c("inference", "prediction"),
  validation = TRUE, v = 10, repeats = 3, seed = 123,
  format = c("tinytable", "tibble", "markdown", "html", "latex", "typst"),
  digits = 4L, caption = NULL)
mr_table_diagnostics(x, component = c("tests", "fit", "residuals",
  "influence"), format = c("tinytable", "tibble", "markdown", "html",
  "latex", "typst"), digits = 4L, caption = NULL)
```

## Arguments

- x:

  A multiRegFlow result object (or data frame for `mr_table`).

- ...:

  Method arguments, e.g. `vcov`/`cluster`/`conf` for `tidy.mr_fit`,
  `component` where applicable; `mr_fit` objects for `mr_table_models`.

- p:

  Numeric vector of p-values in \[0, 1\].

- digits:

  Significant digits (rendering) or decimal places (`mr_format_p`).

- format:

  `"tinytable"`, `"tibble"`, `"markdown"`, `"html"`, `"latex"` or
  `"typst"`.

- caption:

  Optional table caption.

- notes:

  Optional table notes; notes carried by the tidy result are appended.

- vcov, cluster, conf:

  Passed to
  [`mr_inference`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md).

- component:

  Which table of a multi-table result.

- validation, v, repeats, seed:

  Passed to
  [`mr_compare`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md).

- .rows:

  Number of rows (tibble generic argument; the `mr_*` methods delegate
  to `tidy()` through `...`).

- .name_repair:

  Treatment of problematic column names, as in
  [`tibble::as_tibble()`](https://tibble.tidyverse.org/reference/as_tibble.html).

- rownames:

  How to treat existing row names, as in
  [`tibble::as_tibble()`](https://tibble.tidyverse.org/reference/as_tibble.html).

## Value

A tibble, a tinytable object, or rendered text, per `format`; a
character vector for `mr_format_p`.

## Details

`tidy()`, `glance()` and `as_tibble()` are the single extraction route
for every result class, and the `mr_table*()` renderers consume exactly
those results, so a printed table can never disagree with the underlying
inference. `as_tibble()` is re-exported from tibble; its `mr_*` methods
delegate to `tidy()`. Multi-table results select their table with the
validated `component` argument; an unknown component errors instead of
silently returning another table. Notes carried by a tidy result
(covariance used, declared absence of uncertainty, NA count) are
appended to the rendered table notes.

## See also

[`mr_fit`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md)
and the core workflow in
[`multiRegFlow`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md);
[`mr_plot`](https://wep69.github.io/multiRegFlow/reference/mr_plot.md)
for the matching figures;
[`mr_bayes`](https://wep69.github.io/multiRegFlow/reference/mr_bayes.md)
and
[`mr_conformal`](https://wep69.github.io/multiRegFlow/reference/mr_conformal.md)
for the result classes tabulated here.

## Examples

``` r
d <- mr_example_data("soil_fertility")
fit <- mr_fit(yield_t_ha ~ organic_matter_pct + available_P_mg_dm3, d)
tidy(fit)
#> # A tibble: 3 x 10
#>   term            estimate std_error statistic    df  p_value conf_low conf_high
#>   <chr>              <dbl>     <dbl>     <dbl> <int>    <dbl>    <dbl>     <dbl>
#> 1 (Intercept)       4.78     0.197       24.3    177 3.72e-58   4.39      5.17  
#> 2 organic_matter~   0.171    0.0674       2.54   177 1.20e- 2   0.0381    0.304 
#> 3 available_P_mg~   0.0258   0.00552      4.68   177 5.56e- 6   0.0150    0.0367
#> # i 2 more variables: covariance <chr>, clusters <int>
glance(fit)
#> # A tibble: 1 x 13
#>   engine goal     response     n n_terms weighted offset    R2 adjusted_R2 sigma
#>   <chr>  <chr>    <chr>    <int>   <int> <lgl>    <lgl>  <dbl>       <dbl> <dbl>
#> 1 ols    explana~ yield_t~   180       2 FALSE    FALSE  0.137       0.127 0.694
#> # i 3 more variables: AIC <dbl>, BIC <dbl>, residual_df <dbl>
as_tibble(fit)
#> # A tibble: 3 x 10
#>   term            estimate std_error statistic    df  p_value conf_low conf_high
#>   <chr>              <dbl>     <dbl>     <dbl> <int>    <dbl>    <dbl>     <dbl>
#> 1 (Intercept)       4.78     0.197       24.3    177 3.72e-58   4.39      5.17  
#> 2 organic_matter~   0.171    0.0674       2.54   177 1.20e- 2   0.0381    0.304 
#> 3 available_P_mg~   0.0258   0.00552      4.68   177 5.56e- 6   0.0150    0.0367
#> # i 2 more variables: covariance <chr>, clusters <int>
mr_table(fit, format = "tibble")
#> # A tibble: 3 x 10
#>   term            estimate std_error statistic    df  p_value conf_low conf_high
#>   <chr>              <dbl>     <dbl>     <dbl> <int>    <dbl>    <dbl>     <dbl>
#> 1 (Intercept)       4.78     0.197       24.3    177 3.72e-58   4.39      5.17  
#> 2 organic_matter~   0.171    0.0674       2.54   177 1.20e- 2   0.0381    0.304 
#> 3 available_P_mg~   0.0258   0.00552      4.68   177 5.56e- 6   0.0150    0.0367
#> # i 2 more variables: covariance <chr>, clusters <int>
mr_table_coefs(fit, format = "tibble")
#> # A tibble: 3 x 11
#>   term            estimate std_error statistic    df  p_value conf_low conf_high
#>   <chr>              <dbl>     <dbl>     <dbl> <int>    <dbl>    <dbl>     <dbl>
#> 1 (Intercept)       4.78     0.197       24.3    177 3.72e-58   4.39      5.17  
#> 2 organic_matter~   0.171    0.0674       2.54   177 1.20e- 2   0.0381    0.304 
#> 3 available_P_mg~   0.0258   0.00552      4.68   177 5.56e- 6   0.0150    0.0367
#> # i 3 more variables: covariance <chr>, clusters <int>, p_label <chr>
reduced <- mr_fit(yield_t_ha ~ organic_matter_pct, d)
mr_table_models(full = fit, reduced = reduced, validation = FALSE,
                format = "tibble")
#> # A tibble: 2 x 9
#>   model   engine     n response    AIC   BIC R2_or_gam_R2 adjusted_R2_or_devia~1
#>   <chr>   <chr>  <int> <chr>     <dbl> <dbl>        <dbl>                  <dbl>
#> 1 full    ols      180 yield_t_~  384.  397.       0.137                  0.127 
#> 2 reduced ols      180 yield_t_~  403.  413.       0.0298                 0.0244
#> # i abbreviated name: 1: adjusted_R2_or_deviance_explained
#> # i 1 more variable: aic_comparable <lgl>
mr_table_diagnostics(fit, format = "tibble")
#> # A tibble: 3 x 5
#>   test                                      statistic p_value reading    p_label
#>   <chr>                                         <dbl>   <dbl> <chr>      <chr>  
#> 1 Shapiro-Wilk (residual normality)             0.992   0.475 Exact sma~ 0.475  
#> 2 Breusch-Pagan (heteroscedasticity)            0.984   0.611 If small,~ 0.611  
#> 3 RESET fitted-value powers (specification)     1.24    0.292 If small,~ 0.292  
mr_format_p(c(1e-9, 0.04))
#> [1] "<0.001" "0.040" 
```
