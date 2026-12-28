test_that("tidy/glance cover fit and result classes; glance is one row", {
  d <- mr_example_data("soil_fertility")
  fit <- mr_fit(yield_t_ha ~ organic_matter_pct + available_P_mg_dm3 +
                  season_rain_mm, d)
  td <- tidy(fit); gl <- glance(fit)
  expect_s3_class(td, "tbl_df"); expect_equal(nrow(gl), 1L)
  expect_equal(td$estimate, unname(coef(fit)))
  expect_equal(tidy(fit, vcov = "classical")$std_error,
               mr_inference(fit)$std_error)
  for (obj in list(mr_diagnose(fit), mr_collinearity(fit), mr_influence(fit),
                   mr_bootstrap(fit, R = 29, seed = 1),
                   mr_validate(fit, v = 5, repeats = 1),
                   mr_importance(fit, "standardized"), mr_recommend(fit),
                   mr_select(fit, "aic")))
    expect_equal(nrow(glance(obj)), 1L)
  expect_error(tidy(list(1)), "No tidy")
  expect_error(tidy(mr_collinearity(fit), component = "bogus"))
})

test_that("mr_format_p never prints zero and has no stars", {
  expect_identical(mr_format_p(c(0, 1e-9, 0.0009, 0.0012, 0.04, 0.5, NA)),
                   c("<0.001", "<0.001", "<0.001", "0.001", "0.040", "0.500", "NA"))
  expect_error(mr_format_p(1.2))
})

test_that("tinytable tables share the inference source; tibble returns data", {
  d <- mr_example_data("soil_fertility")
  fit <- mr_fit(yield_t_ha ~ organic_matter_pct + available_P_mg_dm3, d)
  tab <- mr_table_coefs(fit, format = "tibble")
  expect_equal(tab$estimate, mr_inference(fit)$estimate)
  expect_true(all(tab$p_label != "0"))
  tt_obj <- mr_table_coefs(fit)
  expect_true(inherits(tt_obj, "tinytable"))
  md <- mr_table_coefs(fit, format = "markdown")
  expect_true(is.character(md) && grepl("estimate", md))
  dg <- mr_table_diagnostics(fit, format = "tibble")
  expect_true(all(c("test", "statistic", "p_value", "p_label") %in% names(dg)))
  expect_true(inherits(mr_table_diagnostics(fit), "tinytable"))
})

test_that("model table keeps inference/prediction separate and flags AIC", {
  d <- mr_example_data("soil_fertility")
  a <- mr_fit(yield_t_ha ~ available_P_mg_dm3, d, goal = "prediction")
  b <- mr_fit(yield_t_ha ~ organic_matter_pct + available_P_mg_dm3, d,
              goal = "prediction")
  inf <- mr_table_models(a = a, b = b, v = 5, repeats = 1, format = "tibble")
  pred <- mr_table_models(a = a, b = b, component = "prediction",
                          v = 5, repeats = 1, format = "tibble")
  expect_true(all(inf$aic_comparable))
  expect_true(all(c("model", "metric", "mean") %in% names(pred)))
  expect_true(inherits(mr_table(a), "tinytable"))
  expect_equal(as_tibble(a)$term, tidy(a)$term)
})

test_that("bootstrap tidy carries MCSE and attempted denominator", {
  d <- mr_example_data("soil_fertility")
  fit <- mr_fit(yield_t_ha ~ organic_matter_pct + season_rain_mm, d)
  td <- tidy(mr_bootstrap(fit, R = 49, seed = 2))
  expect_true(all(c("mcse_mean", "successful_replicates", "conf_low") %in%
                    names(td)))
  expect_true(all(td$successful_replicates <= 49))
  expect_match(attr(td, "note"), "attempted")
})

test_that("report p-values are never printed as 0", {
  set.seed(1); d <- data.frame(x = rnorm(80)); d$y <- 5 * d$x + rnorm(80, 0, .1)
  txt <- mr_report(mr_fit(y ~ x, d))
  expect_false(grepl("\\| 0 \\|", txt))
  expect_match(txt, "<0.001", fixed = TRUE)
})
