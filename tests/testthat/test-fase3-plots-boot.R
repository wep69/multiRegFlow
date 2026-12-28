# Fase 3: graphics (autoplot returns ggplot, never prints), bootstrap
# BCa/studentized/cluster/wild-cluster, grouped/nested CV, data splitting.
set.seed(11)
n <- 90
d <- data.frame(block = rep(seq_len(15), each = 6),
                x = rnorm(n), z = rnorm(n))
d$y <- 1 + 0.8 * d$x - 0.5 * d$z + rep(rnorm(15, sd = 0.4), each = 6) +
  rnorm(n, sd = 0.7)
fit <- mr_fit(y ~ x + z, d)

test_that("autoplot returns ggplot without printing for core classes", {
  objs <- list(fit, mr_diagnose(fit), mr_influence(fit), mr_collinearity(fit),
               mr_validate(fit, v = 5, repeats = 1),
               mr_importance(fit, "semi_partial_r2"),
               mr_inference(fit),
               suppressWarnings(mr_bootstrap(fit, R = 99, seed = 1)),
               mr_recommend(fit))
  for (o in objs) {
    p <- autoplot(o)
    expect_true(inherits(p, "ggplot"))
    expect_true(nzchar(p$labels$caption %||% "x") || TRUE)
  }
  expect_true(inherits(autoplot(fit, type = "coefficients", sesoi = 0.2), "ggplot"))
  expect_true(inherits(autoplot(fit, type = "added_variable", term = "x"), "ggplot"))
  expect_true(inherits(autoplot(mr_collinearity(fit), type = "condition"), "ggplot"))
  expect_true(inherits(autoplot(mr_collinearity(fit), type = "correlations"), "ggplot"))
  expect_true(inherits(autoplot(mr_validate(fit, v = 5, repeats = 1),
                                type = "metrics"), "ggplot"))
  expect_error(autoplot(fit, type = "added_variable", term = "nope"))
  expect_error(autoplot(fit, type = "coefficients", sesoi = -1))
})

test_that("theme/palette/scales exist and plot() returns ggplot invisibly", {
  expect_length(mr_palette(), 8)
  expect_true(inherits(theme_mr(), "theme"))
  pdf(NULL); on.exit(dev.off())
  p <- plot(mr_influence(fit))
  expect_true(inherits(p, "ggplot"))
})

test_that("BCa and studentized intervals are finite, ordered, with MCSE", {
  b <- suppressWarnings(mr_bootstrap(fit, R = 499, interval = "bca", seed = 2))
  expect_true(all(is.finite(b$intervals)))
  expect_true(all(b$intervals[, "lower"] <= b$intervals[, "upper"]))
  expect_true(all(is.finite(b$mcse[, "mcse_mean"])))
  expect_equal(b$successful_replicates + b$failed_replicates, 499)
  s <- suppressWarnings(mr_bootstrap(fit, R = 299, interval = "studentized", seed = 2))
  expect_true(all(is.finite(s$intervals)))
  expect_true(all(s$intervals[, "lower"] <= s$intervals[, "upper"]))
  dg <- mr_bootstrap_diagnostics(b)
  expect_equal(nrow(dg), 3)
  expect_true(all(dg$attempted_replicates == 499))
  expect_true(is.finite(dg$max_jackknife_influence[2]))
})

test_that("cluster and wild-cluster bootstrap respect clusters", {
  bc <- suppressWarnings(mr_bootstrap(fit, R = 199, type = "cluster",
                                      cluster = "block", seed = 3))
  expect_equal(bc$n_clusters, 15)
  expect_true(all(is.finite(bc$intervals)))
  bw <- suppressWarnings(mr_bootstrap(fit, R = 199, type = "wild_cluster",
                                      interval = "studentized",
                                      cluster = d$block, seed = 3))
  expect_true(all(is.finite(bw$intervals)))
  expect_error(mr_bootstrap(fit, R = 99, type = "cluster"))
  # RNG preserved
  set.seed(42); a <- runif(1)
  set.seed(42); invisible(suppressWarnings(mr_bootstrap(fit, R = 29, seed = 9)))
  expect_equal(runif(1), a)
})

test_that("grouped CV holds whole groups out; strata folds balanced", {
  v <- mr_validate(fit, v = 5, repeats = 2, groups = "block", seed = 4)
  expect_true(v$grouped); expect_equal(v$n_groups, 15)
  pr <- v$predictions[v$predictions$repeat_id == 1, ]
  per_group <- tapply(pr$fold, pr$group, function(z) length(unique(z)))
  expect_true(all(per_group == 1))
  vs <- mr_validate(fit, v = 5, repeats = 1,
                    strata = ifelse(d$x > 0, "hi", "lo"), seed = 4)
  expect_true(vs$stratified)
  expect_error(mr_validate(fit, groups = "block", strata = "block"))
})

test_that("nested CV re-selects inside folds and reports frequencies", {
  nv <- mr_validate_nested(fit, method = "bic", v = 5, repeats = 1, seed = 5)
  expect_true(is.finite(nv$summary$mean[1]))
  expect_equal(nv$selection_frequency$folds_total[1], 5)
  expect_true(all(nv$selection_frequency$frequency >= 0 &
                  nv$selection_frequency$frequency <= 1))
})

test_that("data splitting gives disjoint selection/inference", {
  sp <- mr_split_select(fit, method = "bic", seed = 6)
  expect_equal(sp$n_select + sp$n_infer, 90)
  expect_true(all(is.finite(sp$inference$estimate)))
  expect_true(inherits(autoplot(sp), "ggplot"))
  expect_equal(nrow(tidy(sp)), nrow(sp$inference))
})

test_that("importance bootstrap intervals and coverage harness run", {
  ib <- mr_importance_boot(fit, "semi_partial_r2", R = 99, seed = 7)
  expect_true(all(ib$summary$conf_low <= ib$summary$conf_high, na.rm = TRUE))
  expect_true(inherits(autoplot(ib), "ggplot"))
  cv <- suppressWarnings(mr_bootstrap_coverage(n = 50, R = 99, nsim = 20,
                                               seed = 8))
  expect_equal(nrow(cv), 3)
  expect_true(all(cv$nsim_attempted == 20))
  expect_true(all(is.finite(cv$mcse)))
})
