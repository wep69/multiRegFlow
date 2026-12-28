test_that("refit contract carries weights/subset/offset/transformed response", {
  set.seed(1); d <- data.frame(x = rnorm(60), z = rnorm(60))
  d$y <- 1 + 2 * d$x + d$z + rnorm(60); d$w <- runif(60, .1, 5)
  a <- mr_bootstrap(mr_fit(y ~ x + z, d, weights = d$w), R = 49, seed = 7)
  b <- mr_bootstrap(mr_fit(y ~ x + z, d), R = 49, seed = 7)
  expect_false(isTRUE(all.equal(a$coefficients, b$coefficients)))
  d$y2 <- exp(d$y / 3); f <- mr_fit(log(y2) ~ x + z, d)
  for (tp in c("pairs", "residual", "wild")) {
    bb <- mr_bootstrap(f, R = 49, type = tp, seed = 3)
    expect_equal(bb$successful_replicates, 49)
    expect_lt(abs(median(bb$coefficients[, 2]) - coef(f)[2]), 0.2)
  }
  expect_true(is.finite(mr_validate(f, v = 5, repeats = 1)$summary$mean[1]))
  f2 <- mr_fit(y ~ x + z, d, offset = rnorm(60, 0, .1), subset = d$x > -1)
  expect_equal(mr_bootstrap(f2, R = 29)$successful_replicates, 29)
  expect_true(is.finite(mr_validate(f2, v = 5, repeats = 1)$summary$mean[1]))
})
test_that("formula environment preserved; quantile coef/predict work", {
  set.seed(1); d <- data.frame(x = rnorm(40), z = rnorm(40)); d$y <- d$x + rnorm(40)
  mk <- function() { k <- 3; mr_fit(y ~ I(x * k) + z, d) }
  expect_true(all(is.finite(coef(mk()))))
  skip_if_not_installed("quantreg")
  q <- mr_quantile(mr_fit(y ~ x + z, d), tau = c(.25, .5))
  expect_false(is.null(coef(q))); expect_equal(ncol(predict(q)), 2L)
})
test_that("collinearity GVIF/Belsley and compare guard", {
  set.seed(1); d <- data.frame(x = rnorm(60), z = rnorm(60),
                               g = factor(rep(letters[1:3], 20)))
  d$y <- d$x + rnorm(60)
  for (fm in list(y ~ x * z, y ~ poly(x, 2) + z, y ~ g + x))
    expect_true(all(is.finite(mr_collinearity(mr_fit(fm, d))$VIF$GVIF)))
  d$y2 <- exp(d$y)
  expect_warning(cmp <- mr_compare(mr_fit(y ~ x, d), mr_fit(log(y2) ~ x, d),
                                   validation = FALSE), "NOT comparable")
  expect_false(cmp$aic_comparable)
})
test_that("cluster alignment by used rows; RNG preserved", {
  set.seed(1); d <- data.frame(x = rnorm(60), z = rnorm(60), cl = rep(1:10, 6))
  d$y <- d$x + rnorm(60); rownames(d) <- paste0("r", 1:60); d$y[3] <- NA
  inf <- mr_inference(mr_fit(y ~ x + z, d), vcov = "cluster", cluster = "cl")
  expect_true(all(is.finite(inf$std_error))); expect_equal(inf$clusters[1], 10L)
  set.seed(42); r1 <- runif(1); set.seed(42)
  invisible(mr_bootstrap(mr_fit(y ~ x, d), R = 29))
  expect_identical(runif(1), r1)
})
