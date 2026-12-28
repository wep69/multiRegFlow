# Fase 4: Bayesian core, conformal, TOST, sensitivity, stacking.
set.seed(42)
n <- 120
d <- data.frame(x1 = rnorm(n), x2 = rnorm(n))
d$y <- 1 + 2 * d$x1 - 0.5 * d$x2 + rnorm(n)
fit <- mr_fit(y ~ x1 + x2, data = d)
prior <- list(beta_sd = 5, sigma_shape = 2, sigma_rate = 1)

test_that("prior is mandatory, declared, typo-proof", {
  expect_error(mr_bayes(fit), "mandatory|declared")
  expect_error(mr_bayes(fit, list(beta_sd = 5)), "mandatory")
  expect_error(mr_bayes(fit, list(beta_sd = 5, sigma_shape = 2,
                                  sigma_rate = 1, beta_sdd = 3)),
               "Unknown prior")
  expect_error(mr_bayes(fit, list(beta_sd = -1, sigma_shape = 2,
                                  sigma_rate = 1)), "> 0")
})

test_that("posterior recovers truth, HDI/ET side by side, diagnostics", {
  b <- mr_bayes(fit, prior, rope = c(-0.1, 0.1), iter = 1000,
                warmup = 500, seed = 7)
  td <- tidy(b)
  expect_true(all(c("hdi95_low", "et95_low", "pd", "rope_pct",
                    "ess_bulk", "mcse_mean", "rhat") %in% names(td)))
  x1 <- td[td$term == "x1", ]
  expect_true(x1$hdi95_low < 2 && x1$hdi95_high > 2)
  expect_gt(x1$pd, 0.99)
  expect_true(all(td$rhat < 1.1))
  expect_true(b$converged)
  expect_equal(nrow(glance(b)), 1L)
  expect_s3_class(autoplot(b), "ggplot")
  expect_s3_class(autoplot(b, type = "trace"), "ggplot")
  expect_s3_class(autoplot(b, type = "posterior"), "ggplot")
  # skeptical prior pulls toward zero vs diffuse prior
  b_skept <- mr_bayes(fit, list(beta_sd = 0.1, sigma_shape = 2,
                                sigma_rate = 1),
                      iter = 1000, warmup = 500, seed = 7)
  expect_lt(abs(coef(b_skept)["x1"]), abs(coef(b)["x1"]))
})

test_that("prior predictive flags absurd prior, PPC runs", {
  pp_bad <- mr_bayes_prior_predictive(
    fit, list(beta_sd = 1000, sigma_shape = 2, sigma_rate = 1), seed = 3)
  expect_gt(pp_bad$prop_sd_gt_5x_observed, 0.5)
  pp_ok <- mr_bayes_prior_predictive(fit, prior, seed = 3)
  expect_lt(pp_ok$prop_sd_gt_5x_observed, 0.5)
  b <- mr_bayes(fit, prior, iter = 500, warmup = 250, seed = 7)
  ppc <- mr_bayes_ppc(b, seed = 3)
  expect_true(all(ppc$table$bayes_p >= 0 & ppc$table$bayes_p <= 1))
  expect_s3_class(autoplot(ppc), "ggplot")
})

test_that("sensitivity refits and SBC coverage near nominal", {
  sens <- mr_bayes_sensitivity(fit, prior, iter = 500, warmup = 250,
                               seed = 7)
  expect_equal(length(unique(sens$table$variant)), 4L)
  sbc <- mr_bayes_sbc(fit, prior, nsim = 40, iter = 300, warmup = 150,
                      seed = 11)
  expect_true(all(sbc$table$coverage95 >= 0.8 &
                  sbc$table$coverage95 <= 1))
})

test_that("PSIS-LOO and compare prefer the true model", {
  fit_null <- mr_fit(y ~ x2, data = d)
  b1 <- mr_bayes(fit, prior, iter = 1000, warmup = 500, seed = 7)
  b0 <- mr_bayes(fit_null, prior, iter = 1000, warmup = 500, seed = 7)
  loo1 <- mr_bayes_loo(b1)
  expect_true(is.finite(loo1$elpd_loo))
  expect_lt(max(loo1$pointwise$pareto_k), 1)
  cmp <- mr_bayes_compare(list(full = b1, null = b0))
  expect_equal(cmp$table$model[which.max(cmp$table$elpd_loo)], "full")
  expect_equal(sum(cmp$table$stacking_weight), 1, tolerance = 1e-6)
  expect_gt(cmp$table$stacking_weight[cmp$table$model == "full"], 0.5)
  expect_s3_class(autoplot(loo1), "ggplot")
})

test_that("brms backend is guarded and prior-mandatory", {
  expect_error(mr_bayes_brms(fit), "mandatory")
  skip_if(requireNamespace("brms", quietly = TRUE), "brms installed")
  expect_error(mr_bayes_brms(fit, prior = "declared"), "brms")
})

test_that("conformal methods give ordered finite intervals", {
  newd <- d[1:10, ]
  for (m in c("split", "jackknife_plus", "cv_plus")) {
    cf <- mr_conformal(fit, newdata = newd, method = m, seed = 5)
    expect_true(all(cf$table$lower <= cf$table$upper))
    expect_true(all(is.finite(cf$table$width)))
    expect_match(cf$note, "Marginal")
  }
  skip_if_not(requireNamespace("quantreg", quietly = TRUE))
  cf <- mr_conformal(fit, newdata = newd, method = "cqr", seed = 5)
  expect_true(all(cf$table$lower <= cf$table$upper))
  expect_s3_class(autoplot(cf), "ggplot")
  # grouped split holds out whole groups
  grp <- rep(1:12, each = 10)
  cf_g <- mr_conformal(fit, newdata = newd, method = "split",
                       groups = grp, seed = 5)
  expect_true(all(is.finite(cf_g$table$width)))
})

test_that("conformal coverage is near nominal (known truth)", {
  cov_split <- mr_conformal_coverage(n = 100, level = 0.90,
                                     method = "split", nsim = 60,
                                     n_test = 200, seed = 13)
  expect_gt(cov_split$table$coverage, 0.84)
  expect_lt(cov_split$table$coverage, 0.96)
  cov_jk <- mr_conformal_coverage(n = 60, level = 0.90,
                                  method = "jackknife_plus", nsim = 40,
                                  n_test = 200, seed = 13)
  expect_gt(cov_jk$table$coverage, 0.82)
  expect_lt(cov_jk$table$coverage, 0.98)
})

test_that("TOST requires declared SESOI and decides correctly", {
  expect_error(mr_tost(fit), "mandatory")
  # x1 effect = 2: not equivalent at SESOI 0.5
  tt <- mr_tost(fit, sesoi = 0.5)
  expect_equal(tt$table$decision[tt$table$term == "x1"], "not_equivalent")
  # huge SESOI: equivalent
  tt2 <- mr_tost(fit, sesoi = 10)
  expect_true(all(tt2$table$decision == "equivalent"))
  expect_s3_class(autoplot(tt), "ggplot")
})

test_that("sensitivity robustness values behave", {
  sens <- mr_sensitivity_confounding(fit, r2_treatment = 0.05,
                                     r2_outcome = 0.05, benchmark = "x2")
  x1 <- sens$table[sens$table$term == "x1", ]
  expect_gt(x1$rv_zero, 0.3)          # strong effect, hard to explain away
  expect_lt(abs(x1$estimate_adj), abs(x1$estimate))
  expect_true(!is.null(sens$benchmark_table))
  expect_error(mr_sensitivity_confounding(fit, r2_treatment = 0.05),
               "both")
  expect_s3_class(autoplot(sens), "ggplot")
})

test_that("stacking weights on simplex, better model wins", {
  fit_null <- mr_fit(y ~ x2, data = d)
  st <- mr_stacking(list(full = fit, null = fit_null), seed = 5)
  expect_equal(sum(st$table$weight), 1, tolerance = 1e-6)
  expect_true(all(st$table$weight >= 0))
  expect_gt(st$table$weight[st$table$model == "full"], 0.5)
  expect_match(st$note, "optimistic")
  expect_s3_class(autoplot(st), "ggplot")
})

test_that("report gains a Bayesian section only when supplied", {
  b <- mr_bayes(fit, prior, iter = 500, warmup = 250, seed = 7)
  txt <- mr_report(fit, bayes = b, validation = FALSE)
  expect_match(txt, "Bayesian analysis \\(declared prior\\)")
  txt2 <- mr_report(fit, validation = FALSE)
  expect_false(grepl("Bayesian analysis", txt2))
})

test_that("ESS of iid draws is ~N, not N/3 (verifier regression)", {
  set.seed(1)
  cm <- matrix(rnorm(4 * 2000), 4, 2000)
  ess <- multiRegFlow:::.mr_ess(cm)
  expect_gt(ess, 6000); expect_lt(ess, 8500)
})

test_that("offset never leaks by length coincidence (verifier regression)", {
  set.seed(2); nn <- 100
  dd <- data.frame(x1 = rnorm(nn), off = rnorm(nn, 0, 3))
  dd$y <- dd$off + 1 + 2 * dd$x1 + rnorm(nn, 0, 0.5)
  f_off <- mr_fit(y ~ x1, data = dd, offset = dd$off)
  # calibration size == proper size: old code added proper offsets to cal
  cf <- mr_conformal(f_off, newdata = dd[1:5, ], method = "split",
                     calibration_prop = 0.5, seed = 5,
                     offset_new = dd$off[1:5])
  expect_lt(median(cf$table$width), 4)  # sigma=0.5, not offset-contaminated
  # predict on newdata without offset_new warns and excludes
  expect_warning(predict(f_off, newdata = dd[1:100, ]), "exclude the offset")
  # predict() on used data still includes offset silently
  expect_equal(length(predict(f_off)), nn)
  st <- mr_stacking(list(a = f_off, b = mr_fit(y ~ 1, data = dd,
                                               offset = dd$off)), seed = 5)
  expect_gt(st$table$weight[1], 0.5)
})

test_that("sensitivity adjusted estimate matches long regression", {
  set.seed(3); nn <- 4000
  z <- rnorm(nn); x1 <- 0.8 * z + rnorm(nn)
  yv <- 1 * x1 + 1.5 * z + rnorm(nn)
  dd <- data.frame(y = yv, x1 = x1, z = z)
  short <- mr_fit(y ~ x1, data = dd)
  long <- lm(y ~ x1 + z, data = dd)
  # partial R2s of z
  r2d <- cor(residuals(lm(x1 ~ 1, data = dd)),
             residuals(lm(z ~ 1, data = dd)))^2
  r2y <- summary(lm(y ~ x1 + z, data = dd))$r.squared
  r2y <- (r2y - summary(lm(y ~ x1, data = dd))$r.squared) /
    (1 - summary(lm(y ~ x1, data = dd))$r.squared)
  sens <- mr_sensitivity_confounding(short, r2_treatment = r2d,
                                     r2_outcome = r2y)
  adj <- sens$table$estimate_adj[sens$table$term == "x1"]
  expect_equal(adj, unname(coef(long)["x1"]), tolerance = 0.02)
})

test_that("stacking weights are scale invariant (verifier regression)", {
  d_big <- d; d_big$y <- d$y * 1e4
  d_small <- d; d_small$y <- d$y * 1e-4
  w_of <- function(dd) mr_stacking(
    list(full = mr_fit(y ~ x1 + x2, data = dd),
         mid = mr_fit(y ~ x1, data = dd),
         null = mr_fit(y ~ x2, data = dd)), seed = 5)$table$weight
  expect_equal(w_of(d_big), w_of(d_small), tolerance = 1e-3)
})

test_that("compare/stacking/report check identity, not just n", {
  d2 <- d; d2$y <- rev(d$y)
  b1 <- mr_bayes(fit, prior, iter = 300, warmup = 150, seed = 7)
  b2 <- mr_bayes(mr_fit(y ~ x1 + x2, data = d2), prior,
                 iter = 300, warmup = 150, seed = 7)
  expect_error(mr_bayes_compare(list(a = b1, b = b2)), "identical y")
  expect_error(mr_stacking(list(a = fit,
                                b = mr_fit(y ~ x1, data = d2))),
               "same used rows")
  expect_error(mr_report(mr_fit(y ~ x1 + x2, data = d2), bayes = b1,
                         validation = FALSE), "does not correspond")
  expect_error(mr_tost(fit, sesoi = 0.5, alpha = 0.6), "alpha")
})

test_that("print.mr_bayes does not round the character term column", {
  set.seed(1); d <- data.frame(y = rnorm(30), x = rnorm(30))
  fit <- mr_fit(y ~ x, data = d)
  b <- mr_bayes(fit, prior = list(beta_sd = 10, sigma_shape = 2, sigma_rate = 1),
                chains = 2, iter = 200, seed = 1)
  expect_output(print(b), "Bayesian linear regression")
})
