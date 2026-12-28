# Changelog

## multiRegFlow 0.3.0

- Guided multiple-regression workflow rebuilt around an auditable refit
  contract: `mr_fit(weights=, subset=, offset=)` are recorded and
  carried into bootstrap, validation, selection and Bayesian refits;
  formula environments are preserved; post-selection inference is
  labelled, with honest data-splitting
  ([`mr_split_select()`](https://wep69.github.io/multiRegFlow/reference/mr_plot.md))
  and nested validation
  ([`mr_validate_nested()`](https://wep69.github.io/multiRegFlow/reference/mr_plot.md)).
- Tables:
  [`tidy()`](https://wep69.github.io/multiRegFlow/reference/mr_table.md)/[`glance()`](https://wep69.github.io/multiRegFlow/reference/mr_table.md)
  for every result class and a single tinytable renderer
  ([`mr_table()`](https://wep69.github.io/multiRegFlow/reference/mr_table.md),
  [`mr_table_coefs()`](https://wep69.github.io/multiRegFlow/reference/mr_table.md),
  [`mr_table_models()`](https://wep69.github.io/multiRegFlow/reference/mr_table.md),
  [`mr_table_diagnostics()`](https://wep69.github.io/multiRegFlow/reference/mr_table.md));
  ggplot2, tinytable and tibble are hard Imports. P-values are exact and
  never printed as 0.
- Graphics:
  [`theme_mr()`](https://wep69.github.io/multiRegFlow/reference/mr_plot.md)/[`theme_mr_pub()`](https://wep69.github.io/multiRegFlow/reference/mr_plot.md),
  Okabe-Ito palette and
  [`autoplot()`](https://wep69.github.io/multiRegFlow/reference/mr_plot.md)/[`plot()`](https://rdrr.io/r/graphics/plot.default.html)
  for every result class, with labelled uncertainty or a declared
  absence, NA/downsampling counted, and alt text.
- Bootstrap: pairs/residual/wild, cluster and wild-cluster types, BCa
  and studentized intervals, MCSE, failures in the attempted
  denominator, and known-truth coverage calibration with undercoverage
  flags.
- Bayesian layer: base-R Gibbs
  [`mr_bayes()`](https://wep69.github.io/multiRegFlow/reference/mr_bayes.md)
  with a mandatory declared prior (no silent default, no Bayes factor),
  HDI and equal-tailed intervals side by side, pd, ROPE only when
  declared, prior-predictive, posterior-predictive checks, prior
  sensitivity, SBC, PSIS-LOO and ELPD comparison/stacking; guarded
  [`mr_bayes_brms()`](https://wep69.github.io/multiRegFlow/reference/mr_bayes.md)
  (brms in Suggests).
- Conformal prediction intervals (split, jackknife+, CV+, CQR) with
  labelled marginal guarantees, TOST equivalence with mandatory SESOI,
  Cinelli-Hazlett confounding sensitivity, and out-of-fold stacking.
- Documentation: grouped Rd pages covering 50/50 exports with executable
  examples (0 `\dontrun`/`\donttest`), 13 vignettes with 0 `eval=FALSE`,
  README with 8 self-contained examples (EXAMPLE_OK 8/8), formatted
  English cheatsheet (50/50) and 20 infographic panels (Scheme B · Soil
  & Crop, 50/50 exports) with a 20-page atlas.
- Exports 18 -\> 50. R \>= 4.3.0.

## multiRegFlow 0.2.0.9010 (development)

- Fase 5 (documentation): grouped Rd pages cover 50/50 exports with real
  [`formals()`](https://rdrr.io/r/base/formals.html) usage, executable
  examples and 0 `\dontrun`/`\donttest`; 13 vignettes render with 0
  `eval=FALSE` (optional Suggests backends under declared
  `requireNamespace` guards); proposed README (outside the package) with
  remotes+pak installation and 8 self-contained examples, EXAMPLE_OK
  8/8; formatted English cheatsheet (50/50) in `inst/cheatsheet/`; fact
  table and four infographic colour schemes prepared, no panels yet.
- Fixed `print.mr_bayes()` failing on the character `term` column.

## multiRegFlow 0.2.0.9008 (development)

- Fase 4 (Bayesian/conformal):
  [`mr_bayes()`](https://wep69.github.io/multiRegFlow/reference/mr_bayes.md)
  base-R Gibbs sampler with a mandatory declared prior (unknown prior
  keys error; no silent default, no Bayes factor), HDI and equal-tailed
  89/95 side by side, pd, ROPE only when declared, ESS/MCSE/split-Rhat
  with fail-closed convergence flags; weights as precision weights,
  offset carried.
  [`mr_bayes_prior_predictive()`](https://wep69.github.io/multiRegFlow/reference/mr_bayes.md),
  [`mr_bayes_ppc()`](https://wep69.github.io/multiRegFlow/reference/mr_bayes.md),
  [`mr_bayes_sensitivity()`](https://wep69.github.io/multiRegFlow/reference/mr_bayes.md)
  (exact refits),
  [`mr_bayes_sbc()`](https://wep69.github.io/multiRegFlow/reference/mr_bayes.md),
  [`mr_bayes_loo()`](https://wep69.github.io/multiRegFlow/reference/mr_bayes.md)
  (PSIS with Pareto-k bands, no automatic method switch),
  [`mr_bayes_compare()`](https://wep69.github.io/multiRegFlow/reference/mr_bayes.md)
  (ELPD differences + stacking), and guarded
  [`mr_bayes_brms()`](https://wep69.github.io/multiRegFlow/reference/mr_bayes.md)
  (brms in Suggests, declared prior mandatory). Bayesian section in
  `mr_report(bayes =)`.
- [`mr_conformal()`](https://wep69.github.io/multiRegFlow/reference/mr_conformal.md):
  split (optionally grouped), jackknife+ (exact OLS leave-one-out), CV+
  and CQR intervals with labelled marginal guarantees;
  [`mr_conformal_coverage()`](https://wep69.github.io/multiRegFlow/reference/mr_conformal.md)
  known-truth harness with MCSE.
- [`mr_tost()`](https://wep69.github.io/multiRegFlow/reference/mr_conformal.md)
  equivalence with mandatory declared SESOI;
  [`mr_sensitivity_confounding()`](https://wep69.github.io/multiRegFlow/reference/mr_conformal.md)
  Cinelli-Hazlett robustness values, declared-strength adjusted
  estimates and observed-covariate benchmarking;
  [`mr_stacking()`](https://wep69.github.io/multiRegFlow/reference/mr_conformal.md)
  out-of-fold simplex weights with the optimism of stacked OOF error
  declared.
- tidy/glance/autoplot/plot for every new class. Exports 37 -\> 50.

## multiRegFlow 0.2.0.9006 (development)

- Fase 3 (graphics/bootstrap):
  [`theme_mr()`](https://wep69.github.io/multiRegFlow/reference/mr_plot.md)/[`theme_mr_pub()`](https://wep69.github.io/multiRegFlow/reference/mr_plot.md),
  Okabe-Ito
  [`mr_palette()`](https://wep69.github.io/multiRegFlow/reference/mr_plot.md)
  and scales;
  [`autoplot()`](https://wep69.github.io/multiRegFlow/reference/mr_plot.md)
  (re-exported from ggplot2) and
  [`plot()`](https://rdrr.io/r/graphics/plot.default.html) methods for
  every result class – diagnostics 2x2, coefficient plots with optional
  declared SESOI equivalence band, added-variable plots, influence
  (original row ids), GVIF/condition/ correlation heatmap, out-of-fold
  calibration/metrics (bars are +/-1 sd across repeats, not a CI),
  importance, bootstrap distributions/ intervals, comparison, selection,
  regularization, quantile, kernel, recommendations. Figures return
  ggplot objects without printing, carry labelled uncertainty or a
  declared absence, and count NA/downsampling in captions.
- Bootstrap: cluster and wild-cluster types; BCa (jackknife
  acceleration, leave-one-cluster-out for cluster types, declared
  percentile fallback) and studentized intervals; MCSE for mean and
  endpoints; failures in the attempted denominator;
  [`mr_bootstrap_diagnostics()`](https://wep69.github.io/multiRegFlow/reference/mr_plot.md)
  (jackknife-after-bootstrap) and
  [`mr_bootstrap_coverage()`](https://wep69.github.io/multiRegFlow/reference/mr_plot.md)
  known-truth calibration with MCSE and undercoverage flags.
- Validation: grouped CV (whole groups held out) and strata-balanced
  folds in
  [`mr_validate()`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md);
  [`mr_validate_nested()`](https://wep69.github.io/multiRegFlow/reference/mr_plot.md)
  re-runs selection inside each training fold with selection
  frequencies;
  [`mr_split_select()`](https://wep69.github.io/multiRegFlow/reference/mr_plot.md)
  honest post-selection inference by data splitting;
  [`mr_importance_boot()`](https://wep69.github.io/multiRegFlow/reference/mr_plot.md)
  bootstrap intervals for importance.

## multiRegFlow 0.2.0.9004 (development)

- Fase 2 (tables): `ggplot2 (>= 4.0.5)`, `tinytable` and `tibble` are
  now hard Imports. Own
  [`tidy()`](https://wep69.github.io/multiRegFlow/reference/mr_table.md)/[`glance()`](https://wep69.github.io/multiRegFlow/reference/mr_table.md)
  generics (broom convention) with methods for `mr_fit` and every result
  class; result objects gained classes (`mr_inference`,
  `mr_diagnostics`, `mr_collinearity`, `mr_influence`, `mr_bootstrap`,
  `mr_validation`, `mr_comparison`, `mr_importance`,
  `mr_recommendations`).
  [`as_tibble()`](https://wep69.github.io/multiRegFlow/reference/mr_table.md)
  delegates to
  [`tidy()`](https://wep69.github.io/multiRegFlow/reference/mr_table.md).
- Single tinytable renderer
  [`mr_table()`](https://wep69.github.io/multiRegFlow/reference/mr_table.md)
  plus
  [`mr_table_coefs()`](https://wep69.github.io/multiRegFlow/reference/mr_table.md),
  [`mr_table_models()`](https://wep69.github.io/multiRegFlow/reference/mr_table.md)
  and
  [`mr_table_diagnostics()`](https://wep69.github.io/multiRegFlow/reference/mr_table.md),
  built from
  [`mr_inference()`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md)/[`mr_compare()`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md)/[`mr_diagnose()`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md)
  so tables never diverge from inference; `format = "tibble"` returns
  the underlying data. Inference and out-of-fold prediction stay in
  separate tables; non-comparable AIC/BIC are flagged.
- [`mr_format_p()`](https://wep69.github.io/multiRegFlow/reference/mr_table.md):
  exact p-values, no stars, never printed as 0;
  [`mr_report()`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md)
  uses it. Bootstrap tidy carries MCSE and the attempted replicate
  denominator; influence tables carry original row ids.

## multiRegFlow 0.2.0

- Expanded the guided multiple-regression workflow for agricultural,
  soil and plant sciences.
- Added design-rank and fitted-value-power specification screens to
  [`mr_diagnose()`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md).
- Added transparent leverage, Cook, DFFITS and DFBETA screening flags to
  [`mr_influence()`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md).
- Expanded
  [`mr_collinearity()`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md)
  with VIF flags, condition-index flags and strongest pairwise
  correlations.
- Added percentile, basic and normal bootstrap intervals and
  successful-replicate accounting.
- Extended
  [`mr_validate()`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md)
  to OLS, robust regression, GAM, kernel regression and single-quantile
  regression, with calibration intercept and slope.
- Expanded penalized selection outputs and explicit
  `lambda.1se`/`lambda.min` selection.
- Added semi-partial R-squared to
  [`mr_importance()`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md).
- Expanded rule-based recommendations for rank deficiency, low
  information per predictor, heteroscedasticity and nonlinear
  specification signals.
- Expanded Markdown audit reports with coefficient inference,
  collinearity, influential observations and optional out-of-fold
  validation.
- Added extensive agricultural examples and revised long-form
  pedagogical vignettes.

## multiRegFlow 0.1.0

- Initial guided workflow for multiple linear regression, diagnostics,
  collinearity, selection, regularization, bootstrap, relative
  importance and flexible alternatives.
