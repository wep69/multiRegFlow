# multiRegFlow 0.3.0

- Guided multiple-regression workflow rebuilt around an auditable refit
  contract: `mr_fit(weights=, subset=, offset=)` are recorded and carried
  into bootstrap, validation, selection and Bayesian refits; formula
  environments are preserved; post-selection inference is labelled, with
  honest data-splitting (`mr_split_select()`) and nested validation
  (`mr_validate_nested()`).
- Tables: `tidy()`/`glance()` for every result class and a single
  tinytable renderer (`mr_table()`, `mr_table_coefs()`,
  `mr_table_models()`, `mr_table_diagnostics()`); ggplot2, tinytable and
  tibble are hard Imports. P-values are exact and never printed as 0.
- Graphics: `theme_mr()`/`theme_mr_pub()`, Okabe-Ito palette and
  `autoplot()`/`plot()` for every result class, with labelled uncertainty
  or a declared absence, NA/downsampling counted, and alt text.
- Bootstrap: pairs/residual/wild, cluster and wild-cluster types, BCa and
  studentized intervals, MCSE, failures in the attempted denominator, and
  known-truth coverage calibration with undercoverage flags.
- Bayesian layer: base-R Gibbs `mr_bayes()` with a mandatory declared
  prior (no silent default, no Bayes factor), HDI and equal-tailed
  intervals side by side, pd, ROPE only when declared, prior-predictive,
  posterior-predictive checks, prior sensitivity, SBC, PSIS-LOO and ELPD
  comparison/stacking; guarded `mr_bayes_brms()` (brms in Suggests).
- Conformal prediction intervals (split, jackknife+, CV+, CQR) with
  labelled marginal guarantees, TOST equivalence with mandatory SESOI,
  Cinelli-Hazlett confounding sensitivity, and out-of-fold stacking.
- Documentation: grouped Rd pages covering 50/50 exports with executable
  examples (0 `\dontrun`/`\donttest`), 13 vignettes with 0
  `eval=FALSE`, README with 8 self-contained examples (EXAMPLE_OK 8/8),
  formatted English cheatsheet (50/50) and 20 infographic panels
  (Scheme B · Soil & Crop, 50/50 exports) with a 20-page atlas.
- Exports 18 -> 50. R >= 4.3.0.

# multiRegFlow 0.2.0.9010 (development)

- Fase 5 (documentation): grouped Rd pages cover 50/50 exports with
  real `formals()` usage, executable examples and 0
  `\dontrun`/`\donttest`; 13 vignettes render with 0 `eval=FALSE`
  (optional Suggests backends under declared `requireNamespace`
  guards); proposed README (outside the package) with remotes+pak
  installation and 8 self-contained examples, EXAMPLE_OK 8/8;
  formatted English cheatsheet (50/50) in `inst/cheatsheet/`; fact
  table and four infographic colour schemes prepared, no panels yet.
- Fixed `print.mr_bayes()` failing on the character `term` column.

# multiRegFlow 0.2.0.9008 (development)

- Fase 4 (Bayesian/conformal): `mr_bayes()` base-R Gibbs sampler with a
  mandatory declared prior (unknown prior keys error; no silent
  default, no Bayes factor), HDI and equal-tailed 89/95 side by side,
  pd, ROPE only when declared, ESS/MCSE/split-Rhat with fail-closed
  convergence flags; weights as precision weights, offset carried.
  `mr_bayes_prior_predictive()`, `mr_bayes_ppc()`,
  `mr_bayes_sensitivity()` (exact refits), `mr_bayes_sbc()`,
  `mr_bayes_loo()` (PSIS with Pareto-k bands, no automatic method
  switch), `mr_bayes_compare()` (ELPD differences + stacking), and
  guarded `mr_bayes_brms()` (brms in Suggests, declared prior
  mandatory). Bayesian section in `mr_report(bayes =)`.
- `mr_conformal()`: split (optionally grouped), jackknife+ (exact OLS
  leave-one-out), CV+ and CQR intervals with labelled marginal
  guarantees; `mr_conformal_coverage()` known-truth harness with MCSE.
- `mr_tost()` equivalence with mandatory declared SESOI;
  `mr_sensitivity_confounding()` Cinelli-Hazlett robustness values,
  declared-strength adjusted estimates and observed-covariate
  benchmarking; `mr_stacking()` out-of-fold simplex weights with the
  optimism of stacked OOF error declared.
- tidy/glance/autoplot/plot for every new class. Exports 37 -> 50.

# multiRegFlow 0.2.0.9006 (development)

- Fase 3 (graphics/bootstrap): `theme_mr()`/`theme_mr_pub()`,
  Okabe-Ito `mr_palette()` and scales; `autoplot()` (re-exported from
  ggplot2) and `plot()` methods for every result class -- diagnostics
  2x2, coefficient plots with optional declared SESOI equivalence band,
  added-variable plots, influence (original row ids), GVIF/condition/
  correlation heatmap, out-of-fold calibration/metrics (bars are +/-1 sd
  across repeats, not a CI), importance, bootstrap distributions/
  intervals, comparison, selection, regularization, quantile, kernel,
  recommendations. Figures return ggplot objects without printing,
  carry labelled uncertainty or a declared absence, and count
  NA/downsampling in captions.
- Bootstrap: cluster and wild-cluster types; BCa (jackknife
  acceleration, leave-one-cluster-out for cluster types, declared
  percentile fallback) and studentized intervals; MCSE for mean and
  endpoints; failures in the attempted denominator;
  `mr_bootstrap_diagnostics()` (jackknife-after-bootstrap) and
  `mr_bootstrap_coverage()` known-truth calibration with MCSE and
  undercoverage flags.
- Validation: grouped CV (whole groups held out) and strata-balanced
  folds in `mr_validate()`; `mr_validate_nested()` re-runs selection
  inside each training fold with selection frequencies;
  `mr_split_select()` honest post-selection inference by data
  splitting; `mr_importance_boot()` bootstrap intervals for importance.

# multiRegFlow 0.2.0.9004 (development)

- Fase 2 (tables): `ggplot2 (>= 4.0.5)`, `tinytable` and `tibble` are now
  hard Imports. Own `tidy()`/`glance()` generics (broom convention) with
  methods for `mr_fit` and every result class; result objects gained
  classes (`mr_inference`, `mr_diagnostics`, `mr_collinearity`,
  `mr_influence`, `mr_bootstrap`, `mr_validation`, `mr_comparison`,
  `mr_importance`, `mr_recommendations`). `as_tibble()` delegates to
  `tidy()`.
- Single tinytable renderer `mr_table()` plus `mr_table_coefs()`,
  `mr_table_models()` and `mr_table_diagnostics()`, built from
  `mr_inference()`/`mr_compare()`/`mr_diagnose()` so tables never diverge
  from inference; `format = "tibble"` returns the underlying data.
  Inference and out-of-fold prediction stay in separate tables;
  non-comparable AIC/BIC are flagged.
- `mr_format_p()`: exact p-values, no stars, never printed as 0;
  `mr_report()` uses it. Bootstrap tidy carries MCSE and the attempted
  replicate denominator; influence tables carry original row ids.

# multiRegFlow 0.2.0

- Expanded the guided multiple-regression workflow for agricultural, soil and plant sciences.
- Added design-rank and fitted-value-power specification screens to `mr_diagnose()`.
- Added transparent leverage, Cook, DFFITS and DFBETA screening flags to `mr_influence()`.
- Expanded `mr_collinearity()` with VIF flags, condition-index flags and strongest pairwise correlations.
- Added percentile, basic and normal bootstrap intervals and successful-replicate accounting.
- Extended `mr_validate()` to OLS, robust regression, GAM, kernel regression and single-quantile regression, with calibration intercept and slope.
- Expanded penalized selection outputs and explicit `lambda.1se`/`lambda.min` selection.
- Added semi-partial R-squared to `mr_importance()`.
- Expanded rule-based recommendations for rank deficiency, low information per predictor, heteroscedasticity and nonlinear specification signals.
- Expanded Markdown audit reports with coefficient inference, collinearity, influential observations and optional out-of-fold validation.
- Added extensive agricultural examples and revised long-form pedagogical vignettes.

# multiRegFlow 0.1.0

- Initial guided workflow for multiple linear regression, diagnostics, collinearity, selection, regularization, bootstrap, relative importance and flexible alternatives.
