# Fase 4 (P1, P9, P12): conformal prediction intervals with labelled
# marginal guarantees, TOST equivalence with a declared SESOI,
# Cinelli-Hazlett sensitivity to unobserved confounding, and
# out-of-fold stacking. Conformal guarantees are marginal over the
# calibration/test draw under exchangeability -- never conditional.

.mr_conformal_quantile <- function(scores, level) {
  m <- length(scores)
  k <- ceiling((m + 1) * level)
  if (k > m) return(Inf)
  sort(scores)[k]
}

#' Conformal prediction intervals
#'
#' Methods: `split` (proper-training/calibration split, optionally
#' grouped so calibration groups are disjoint), `jackknife_plus`
#' (exact leave-one-out for OLS via hat values), `cv_plus` (K-fold
#' CV+), and `cqr` (conformalised quantile regression via quantreg,
#' Suggests). The guarantee is marginal at `level` under
#' exchangeability of calibration and test points; it is not a
#' conditional guarantee and not a confidence interval for the mean.
#' @param x An OLS `mr_fit` object.
#' @param newdata Data frame to predict; default is the used data
#'   (labelled in-sample).
#' @param level Marginal coverage level.
#' @param method Conformal method.
#' @param calibration_prop Fraction of used rows for calibration (split/CQR).
#' @param v Number of folds (cv_plus).
#' @param groups Optional group vector aligned to used rows; split/CQR
#'   calibration then holds out whole groups, cv_plus folds are grouped.
#' @param seed Seed; global RNG preserved.
#' @return An `mr_conformal` object with intervals and method metadata.
#' @export
mr_conformal <- function(x, newdata = NULL, level = 0.90,
                         method = c("split", "jackknife_plus", "cv_plus",
                                    "cqr"),
                         calibration_prop = 0.5, v = 5L, groups = NULL,
                         seed = 123L, offset_new = NULL) {
  .mr_assert_fit(x)
  method <- match.arg(method)
  if (level <= 0 || level >= 1) stop("`level` must be in (0, 1).",
                                     call. = FALSE)
  in_sample <- is.null(newdata)
  if (in_sample) newdata <- .mr_used_data(x)
  off_new <- if (!is.null(offset_new)) offset_new
             else if (in_sample) x$offset_used else NULL
  off_at <- function(idx) if (!is.null(x$offset_used)) x$offset_used[idx] else NULL
  n <- x$n
  if (!is.null(groups) && length(groups) != n)
    stop("`groups` must align to the used rows (length ", n, ").",
         call. = FALSE)
  y_used <- as.numeric(stats::model.response(.mr_model_frame(x)))
  alpha <- 1 - level
  note <- paste0("Marginal ", sprintf("%.0f%%", 100 * level),
                 if (method %in% c("jackknife_plus", "cv_plus"))
                   " (jackknife+/CV+ are typically conservative: coverage above nominal is expected)"
                 else "",
                 " guarantee under exchangeability; not conditional, ",
                 "not a mean confidence interval.",
                 if (!is.null(groups))
                   " Grouped split/folds: exchangeability is at group level; guarantee is marginal over group draws."
                 else "",
                 if (in_sample) " Intervals shown on used data (in-sample)." else "")
  if (method %in% c("split", "cqr")) {
    if (!is.null(groups)) {
      ug <- unique(groups)
      if (length(ug) < 2L) stop("Need at least 2 groups.", call. = FALSE)
      cal_groups <- .mr_with_seed(seed, sample(
        ug, max(1L, round(calibration_prop * length(ug)))))
      cal <- which(groups %in% cal_groups)
    } else {
      cal <- .mr_with_seed(seed, sample(
        n, max(5L, round(calibration_prop * n))))
    }
    proper <- setdiff(seq_len(n), cal)
    if (length(proper) < 5L || length(cal) < 5L)
      stop("Split too small: proper/calibration need >= 5 rows each.",
           call. = FALSE)
    d_cal <- .mr_used_data(x)[cal, , drop = FALSE]
    if (method == "split") {
      fit_p <- .mr_refit(x, proper)
      scores <- abs(y_used[cal] - predict(fit_p, newdata = d_cal,
                                                  offset_new = off_at(cal)))
      q <- .mr_conformal_quantile(scores, level)
      centre <- predict(fit_p, newdata = newdata, offset_new = off_new)
      lower <- centre - q; upper <- centre + q
      meta <- list(n_proper = length(proper), n_calibration = length(cal),
                   quantile = q)
    } else {
      .mr_require("quantreg", "for conformalised quantile regression (CQR)")
      d_proper <- .mr_used_data(x)[proper, , drop = FALSE]
      w_p <- if (!is.null(x$weights_used)) x$weights_used[proper] else NULL
      fit_q <- function(tau) {
        args <- list(formula = x$formula, data = d_proper, tau = tau)
        if (!is.null(w_p)) args$weights <- w_p
        do.call(quantreg::rq, args)
      }
      lo_fit <- fit_q(alpha / 2); hi_fit <- fit_q(1 - alpha / 2)
      off_cal <- if (!is.null(x$offset_used)) x$offset_used[cal] else 0
      qlo_cal <- as.numeric(stats::predict(lo_fit, newdata = d_cal)) + off_cal
      qhi_cal <- as.numeric(stats::predict(hi_fit, newdata = d_cal)) + off_cal
      scores <- pmax(qlo_cal - y_used[cal], y_used[cal] - qhi_cal)
      q <- .mr_conformal_quantile(scores, level)
      off_n <- if (!is.null(off_new)) off_new else 0
      if (!is.null(x$offset_used) && is.null(off_new))
        warning("Offset present but `offset_new` not supplied; CQR ",
                "intervals exclude the offset.", call. = FALSE)
      lower <- as.numeric(stats::predict(lo_fit, newdata = newdata)) + off_n - q
      upper <- as.numeric(stats::predict(hi_fit, newdata = newdata)) + off_n + q
      centre <- (lower + upper) / 2
      meta <- list(n_proper = length(proper), n_calibration = length(cal),
                   quantile = q)
    }
  } else if (method == "jackknife_plus") {
    if (!identical(x$engine, "ols"))
      stop("jackknife_plus uses exact OLS leave-one-out; other engines ",
           "are declared unsupported.", call. = FALSE)
    h <- stats::hatvalues(x$model)
    if (any(h >= 1 - 1e-10))
      stop("Leverage 1 observation(s): leave-one-out undefined.",
           call. = FALSE)
    loo_resid <- stats::residuals(x$model) / (1 - h)
    loo_pred <- y_used - loo_resid
    centre_new <- predict(x, newdata = newdata, offset_new = off_new)
    # LOO prediction at newdata: exact downdate via influence function
    X <- stats::model.matrix(x$model)
    XtX_inv <- tryCatch(solve(crossprod(X * sqrt(x$weights_used %||% 1))),
                        error = function(e) NULL)
    if (is.null(XtX_inv))
      stop("Design is singular; jackknife+ unavailable.", call. = FALSE)
    mf_new <- stats::model.frame(stats::delete.response(stats::terms(x$model)),
                                 newdata, na.action = stats::na.pass)
    X_new <- stats::model.matrix(stats::delete.response(stats::terms(x$model)),
                                 mf_new)
    # align columns
    X_new <- X_new[, colnames(X), drop = FALSE]
    w_used <- x$weights_used %||% rep(1, n)
    # beta_{-i} = beta - XtX_inv x_i w_i e_i/(1-h_i); pred shift:
    infl <- X_new %*% XtX_inv %*% t(X * w_used)  # n_new x n
    loo_pred_new <- matrix(centre_new, length(centre_new), n) -
      infl * matrix(loo_resid, length(centre_new), n, byrow = TRUE)
    R <- abs(loo_resid)
    lo_vals <- loo_pred_new - matrix(R, length(centre_new), n, byrow = TRUE)
    hi_vals <- loo_pred_new + matrix(R, length(centre_new), n, byrow = TRUE)
    k_lo <- max(1L, floor((n + 1) * alpha / 2))
    k_hi <- min(n, ceiling((n + 1) * (1 - alpha / 2)))
    lower <- apply(lo_vals, 1, function(v) sort(v)[k_lo])
    upper <- apply(hi_vals, 1, function(v) sort(v)[k_hi])
    centre <- centre_new
    meta <- list(n_proper = n, n_calibration = n, quantile = NA_real_)
  } else {  # cv_plus
    if (!is.null(groups)) {
      ug <- unique(groups)
      fold_of_group <- .mr_with_seed(seed, sample(rep(seq_len(v),
                                                      length.out = length(ug))))
      names(fold_of_group) <- as.character(ug)
      fold <- unname(fold_of_group[as.character(groups)])
    } else {
      fold <- .mr_fold_id(n, v, seed)
    }
    oof_pred <- rep(NA_real_, n)
    fold_pred_new <- matrix(NA_real_, nrow(newdata), v)
    for (k in seq_len(v)) {
      test_idx <- which(fold == k); train_idx <- which(fold != k)
      fit_k <- .mr_refit(x, train_idx)
      oof_pred[test_idx] <- predict(fit_k,
                                    newdata = .mr_used_data(x)[test_idx, ,
                                                               drop = FALSE],
                                    offset_new = off_at(test_idx))
      fold_pred_new[, k] <- predict(fit_k, newdata = newdata,
                                    offset_new = off_new)
    }
    R <- abs(y_used - oof_pred)
    lo_vals <- fold_pred_new[, fold, drop = FALSE] -
      matrix(R, nrow(newdata), n, byrow = TRUE)
    hi_vals <- fold_pred_new[, fold, drop = FALSE] +
      matrix(R, nrow(newdata), n, byrow = TRUE)
    k_lo <- max(1L, floor((n + 1) * alpha / 2))
    k_hi <- min(n, ceiling((n + 1) * (1 - alpha / 2)))
    lower <- apply(lo_vals, 1, function(z) sort(z)[k_lo])
    upper <- apply(hi_vals, 1, function(z) sort(z)[k_hi])
    centre <- rowMeans(fold_pred_new)
    meta <- list(n_proper = n, n_calibration = n, quantile = NA_real_,
                 folds = v, oof_rmse = sqrt(mean(R^2)))
  }
  tbl <- data.frame(row = seq_len(nrow(newdata)), prediction = centre,
                    lower = lower, upper = upper, width = upper - lower)
  out <- list(table = tbl, method = method, level = level, meta = meta,
              in_sample = in_sample, note = note)
  class(out) <- "mr_conformal"
  out
}

#' @export
print.mr_conformal <- function(x, ...) {
  cat(sprintf("Conformal intervals (%s, marginal level %.2f, median width %.3f)\n",
              x$method, x$level, stats::median(x$table$width)))
  cat(x$note, "\n"); invisible(x)
}
#' @export
tidy.mr_conformal <- function(x, ...) .mr_tib(x$table, note = x$note)
#' @export
glance.mr_conformal <- function(x, ...) .mr_tib(data.frame(
  method = x$method, level = x$level, n_new = nrow(x$table),
  median_width = stats::median(x$table$width),
  n_calibration = x$meta$n_calibration, in_sample = x$in_sample,
  stringsAsFactors = FALSE))

#' Conformal coverage simulation (known truth)
#'
#' Repeatedly simulates a linear DGP, fits split conformal on a
#' training draw and measures coverage/width on fresh test points.
#' Coverage is reported with MCSE against the nominal marginal level.
#' @param n Training size per simulation.
#' @param p Number of predictors.
#' @param level Nominal marginal level.
#' @param method Split conformal or jackknife+.
#' @param nsim,n_test Simulations and test points per simulation.
#' @param sigma,beta_sd DGP noise sd and coefficient scale.
#' @param seed Seed; global RNG preserved.
#' @return An `mr_conformal_coverage` object.
#' @export
mr_conformal_coverage <- function(n = 100L, p = 3L, level = 0.90,
                                  method = c("split", "jackknife_plus"),
                                  nsim = 200L, n_test = 200L, sigma = 1,
                                  beta_sd = 1, seed = 123L) {
  method <- match.arg(method)
  cover <- numeric(nsim); width <- numeric(nsim)
  .mr_with_seed(seed, {
    for (s in seq_len(nsim)) {
      beta <- c(1, stats::rnorm(p, 0, beta_sd))
      mk <- function(nn) {
        X <- matrix(stats::rnorm(nn * p), nn, p)
        colnames(X) <- paste0("x", seq_len(p))
        y <- as.numeric(cbind(1, X) %*% beta) + stats::rnorm(nn, 0, sigma)
        data.frame(y = y, X)
      }
      train <- mk(n); test <- mk(n_test)
      fit <- mr_fit(y ~ ., data = train)
      conf <- mr_conformal(fit, newdata = test, level = level,
                           method = method, seed = seed + s)
      cover[s] <- mean(test$y >= conf$table$lower &
                       test$y <= conf$table$upper)
      width[s] <- mean(conf$table$width)
    }
  })
  cov_mean <- mean(cover)
  out <- list(table = data.frame(
    method = method, level = level, coverage = cov_mean,
    mcse = stats::sd(cover) / sqrt(nsim), mean_width = mean(width),
    nsim = nsim, flag_undercoverage = cov_mean < level - 2 *
      stats::sd(cover) / sqrt(nsim), stringsAsFactors = FALSE),
    note = paste0("Marginal coverage over fresh draws; MCSE from ",
                  "between-simulation variation."))
  class(out) <- "mr_conformal_coverage"
  out
}
#' @export
tidy.mr_conformal_coverage <- function(x, ...) .mr_tib(x$table, note = x$note)
#' @export
glance.mr_conformal_coverage <- function(x, ...) .mr_tib(x$table)

#' TOST equivalence testing with a declared SESOI
#'
#' Two one-sided tests per coefficient against the declared smallest
#' effect size of interest. `sesoi` is mandatory (scalar or named per
#' coefficient): equivalence is never assessed against an undeclared
#' bound. Decisions: `equivalent`, `not_equivalent` (CI entirely
#' outside on one side is not required; see note), or `inconclusive`.
#' @param x An OLS `mr_fit` object.
#' @param sesoi Declared equivalence bound(s), positive.
#' @param vcov,cluster Passed to [mr_inference()].
#' @param alpha One-sided level; equivalence CI is `1 - 2*alpha`.
#' @return An `mr_tost` object.
#' @export
mr_tost <- function(x, sesoi, vcov = "classical", cluster = NULL,
                    alpha = 0.05) {
  if (alpha <= 0 || alpha >= 0.5)
    stop("`alpha` must be in (0, 0.5) for TOST.", call. = FALSE)
  if (missing(sesoi) || is.null(sesoi))
    stop("`sesoi` is mandatory: declare the smallest effect size of ",
         "interest; equivalence is never assessed by default.",
         call. = FALSE)
  inf <- mr_inference(x, vcov = vcov, cluster = cluster, conf = 1 - 2 * alpha)
  bound <- if (!is.null(names(sesoi))) {
    if (!all(inf$term %in% names(sesoi)))
      stop("Named `sesoi` must cover every coefficient.", call. = FALSE)
    unname(sesoi[inf$term])
  } else {
    if (length(sesoi) != 1L) stop("`sesoi` must be scalar or named.",
                                   call. = FALSE)
    rep(sesoi, nrow(inf))
  }
  if (any(!is.finite(bound)) || any(bound <= 0))
    stop("`sesoi` must be positive and finite.", call. = FALSE)
  t_low <- (inf$estimate + bound) / inf$std_error
  t_high <- (inf$estimate - bound) / inf$std_error
  p_low <- stats::pt(t_low, inf$df, lower.tail = FALSE)
  p_high <- stats::pt(t_high, inf$df, lower.tail = TRUE)
  p_tost <- pmax(p_low, p_high)
  decision <- ifelse(p_tost < alpha, "equivalent",
                     ifelse(inf$conf_low > bound | inf$conf_high < -bound,
                            "not_equivalent", "inconclusive"))
  tbl <- data.frame(term = inf$term, estimate = inf$estimate,
                    std_error = inf$std_error, sesoi = bound,
                    ci_low = inf$conf_low, ci_high = inf$conf_high,
                    p_tost = p_tost, decision = decision,
                    stringsAsFactors = FALSE)
  out <- list(table = tbl, alpha = alpha,
              note = paste0("Equivalence CI level is 1-2*alpha. ",
                            "'inconclusive' means neither equivalence ",
                            "nor a beyond-SESOI effect is established; ",
                            "it is not evidence of no effect."))
  class(out) <- "mr_tost"
  out
}
#' @export
print.mr_tost <- function(x, ...) {
  cat("TOST equivalence (declared SESOI)\n")
  print(x$table, row.names = FALSE); invisible(x)
}
#' @export
tidy.mr_tost <- function(x, ...) .mr_tib(x$table, note = x$note)
#' @export
glance.mr_tost <- function(x, ...) .mr_tib(data.frame(
  alpha = x$alpha, n_equivalent = sum(x$table$decision == "equivalent"),
  n_inconclusive = sum(x$table$decision == "inconclusive"),
  stringsAsFactors = FALSE))

#' Sensitivity to unobserved confounding (Cinelli-Hazlett)
#'
#' Partial-R2 robustness values per coefficient: how strong an
#' unobserved confounder (in partial R2 with treatment and outcome)
#' would need to be to bring the estimate to zero (`rv_zero`) or to
#' lose significance at `alpha` (`rv_alpha`). Optionally, adjusted
#' estimates under a declared hypothetical confounder strength
#' (`r2_treatment`, `r2_outcome`) and benchmarking against an observed
#' covariate (`benchmark`: partial R2s of that covariate).
#' @param x An OLS `mr_fit` object.
#' @param alpha Significance level for `rv_alpha`.
#' @param r2_treatment,r2_outcome Declared hypothetical confounder
#'   partial R2s (both or neither).
#' @param benchmark Optional name of an observed covariate to benchmark
#'   confounder strength against (its partial R2 with each term and
#'   with the outcome).
#' @return An `mr_sensitivity` object.
#' @export
mr_sensitivity_confounding <- function(x, alpha = 0.05,
                                       r2_treatment = NULL,
                                       r2_outcome = NULL,
                                       benchmark = NULL) {
  .mr_assert_fit(x)
  if (!identical(x$engine, "ols"))
    stop("Sensitivity analysis requires an OLS mr_fit.", call. = FALSE)
  if (xor(is.null(r2_treatment), is.null(r2_outcome)))
    stop("Declare both `r2_treatment` and `r2_outcome`, or neither.",
         call. = FALSE)
  inf <- mr_inference(x)
  df <- inf$df[1]
  f <- abs(inf$statistic) / sqrt(df)
  rv <- function(fv) 0.5 * (sqrt(fv^4 + 4 * fv^2) - fv^2)
  t_crit <- stats::qt(1 - alpha / 2, df)
  f_alpha <- pmax(abs(inf$statistic) - t_crit, 0) / sqrt(df)
  tbl <- data.frame(
    term = inf$term, estimate = inf$estimate, std_error = inf$std_error,
    statistic = inf$statistic,
    partial_r2 = inf$statistic^2 / (inf$statistic^2 + df),
    rv_zero = rv(f), rv_alpha = rv(f_alpha),
    stringsAsFactors = FALSE)
  if (!is.null(r2_treatment)) {
    if (r2_treatment < 0 || r2_treatment >= 1 ||
        r2_outcome < 0 || r2_outcome >= 1)
      stop("Hypothetical partial R2s must be in [0, 1).", call. = FALSE)
    # Cinelli-Hazlett adjusted estimate/SE under declared strength
    # sd(Y_res|X,D)/sd(D_res|X) = |estimate|/f, f = |t|/sqrt(df)
    bias <- sqrt(r2_outcome * r2_treatment / (1 - r2_treatment)) *
      abs(inf$estimate) / pmax(f, .Machine$double.eps)
    tbl$estimate_adj <- inf$estimate - sign(inf$estimate) * bias
    tbl$std_error_adj <- inf$std_error *
      sqrt((1 - r2_outcome) / (1 - r2_treatment)) * sqrt(df / (df - 1))
    tbl$statistic_adj <- tbl$estimate_adj / tbl$std_error_adj
  }
  bench <- NULL
  if (!is.null(benchmark)) {
    d <- .mr_used_data(x)
    if (!benchmark %in% names(d))
      stop("Benchmark covariate not found in data.", call. = FALSE)
    mf <- .mr_model_frame(x)
    y <- as.numeric(stats::model.response(mf))
    X <- stats::model.matrix(stats::terms(mf), mf)
    if (!benchmark %in% colnames(X))
      stop("Benchmark must be a model-matrix column (numeric covariate).",
           call. = FALSE)
    z <- X[, benchmark]
    partial_r2_of_z <- function(target, others) {
      r_target <- stats::residuals(stats::lm(target ~ others - 1))
      r_z <- stats::residuals(stats::lm(z ~ others - 1))
      stats::cor(r_target, r_z)^2
    }
    bench <- do.call(rbind, lapply(colnames(X), function(nm) {
      others <- X[, setdiff(colnames(X), c(nm, benchmark)), drop = FALSE]
      if (nm == benchmark) return(NULL)
      data.frame(term = nm, benchmark = benchmark,
                 r2_benchmark_with_term = partial_r2_of_z(X[, nm], others),
                 r2_benchmark_with_outcome = partial_r2_of_z(
                   y, X[, setdiff(colnames(X), benchmark), drop = FALSE]),
                 stringsAsFactors = FALSE)
    }))
  }
  out <- list(table = tbl, benchmark_table = bench, alpha = alpha,
              note = paste0("rv_zero: confounder partial R2 (with both ",
                            "term and outcome) needed to explain the ",
                            "estimate away. Sensitivity is a bound ",
                            "argument, not evidence that such a ",
                            "confounder exists or does not."))
  class(out) <- "mr_sensitivity"
  out
}
#' @export
print.mr_sensitivity <- function(x, ...) {
  cat("Sensitivity to unobserved confounding (Cinelli-Hazlett)\n")
  print(x$table, row.names = FALSE); invisible(x)
}
#' @export
tidy.mr_sensitivity <- function(x, component = c("robustness", "benchmark"),
                                ...) {
  component <- match.arg(component)
  if (component == "benchmark") {
    if (is.null(x$benchmark_table))
      stop("No benchmark table; supply `benchmark=`.", call. = FALSE)
    return(.mr_tib(x$benchmark_table, note = x$note))
  }
  .mr_tib(x$table, note = x$note)
}
#' @export
glance.mr_sensitivity <- function(x, ...) .mr_tib(data.frame(
  alpha = x$alpha, min_rv_zero = min(x$table$rv_zero),
  stringsAsFactors = FALSE))

#' Out-of-fold stacking of regression models
#'
#' K-fold out-of-fold predictions for each model (refit contract
#' carried, grouped folds optional), then simplex weights minimising
#' out-of-fold squared error. Weights are fitted on the same OOF
#' predictions, so the stacked OOF error is optimistic as an estimate
#' of future error (declared); use nested validation for that.
#' @param models Named list of `mr_fit` objects on the same used rows.
#' @param v Number of folds.
#' @param groups Optional group vector aligned to used rows.
#' @param seed Seed; global RNG preserved.
#' @return An `mr_stacking` object.
#' @export
mr_stacking <- function(models, v = 5L, groups = NULL, seed = 123L) {
  if (!is.list(models) || length(models) < 2L ||
      !all(vapply(models, inherits, logical(1), "mr_fit")))
    stop("`models` must be a list of at least two mr_fit objects.",
         call. = FALSE)
  if (is.null(names(models)) || any(names(models) == ""))
    names(models) <- paste0("model", seq_along(models))
  ns <- vapply(models, function(m) m$n, integer(1))
  y0 <- as.numeric(stats::model.response(.mr_model_frame(models[[1]])))
  same <- vapply(models[-1], function(m)
    identical(m$used_rows, models[[1]]$used_rows) &&
    isTRUE(all.equal(as.numeric(stats::model.response(
      .mr_model_frame(m))), y0)), logical(1))
  if (length(unique(ns)) != 1L || !all(same))
    stop("All models must share the same used rows and response ",
         "(identical rows/y, not merely the same n).", call. = FALSE)
  n <- ns[1]
  y <- as.numeric(stats::model.response(.mr_model_frame(models[[1]])))
  if (!is.null(groups)) {
    if (length(groups) != n) stop("`groups` must align to used rows.",
                                  call. = FALSE)
    ug <- unique(groups)
    fog <- .mr_with_seed(seed, sample(rep(seq_len(v), length.out = length(ug))))
    names(fog) <- as.character(ug)
    fold <- unname(fog[as.character(groups)])
  } else {
    fold <- .mr_fold_id(n, v, seed)
  }
  P <- matrix(NA_real_, n, length(models),
              dimnames = list(NULL, names(models)))
  for (j in seq_along(models)) {
    for (k in seq_len(v)) {
      test_idx <- which(fold == k); train_idx <- which(fold != k)
      fit_k <- .mr_refit(models[[j]], train_idx)
      P[test_idx, j] <- predict(
        fit_k, newdata = .mr_used_data(models[[j]])[test_idx, , drop = FALSE],
        offset_new = if (!is.null(models[[j]]$offset_used))
                       models[[j]]$offset_used[test_idx] else NULL)
    }
  }
  if (anyNA(P)) stop("Out-of-fold predictions contain NA.", call. = FALSE)
  objective <- list(
    value = function(w) -sum((y - as.numeric(P %*% w))^2),
    grad = function(w) as.numeric(2 * crossprod(P, y - as.numeric(P %*% w))))
  w <- .mr_simplex_weights(objective, length(models))
  stacked <- as.numeric(P %*% w)
  tbl <- data.frame(
    model = names(models), weight = w,
    oof_rmse = sqrt(colMeans((y - P)^2)),
    oof_mae = colMeans(abs(y - P)),
    stringsAsFactors = FALSE)
  out <- list(table = tbl, oof_predictions = P, stacked_oof = stacked,
              y = y, stacked_oof_rmse = sqrt(mean((y - stacked)^2)),
              folds = v,
              note = paste0("Simplex weights fitted on the same OOF ",
                            "predictions: stacked OOF RMSE is optimistic ",
                            "for future error (declared). Prediction ",
                            "only; weights are not importance/causal."))
  class(out) <- "mr_stacking"
  out
}
#' @export
print.mr_stacking <- function(x, ...) {
  cat("Out-of-fold stacking (simplex weights)\n")
  print(x$table, row.names = FALSE)
  cat("Stacked OOF RMSE (optimistic, declared):",
      round(x$stacked_oof_rmse, 4), "\n"); invisible(x)
}
#' @export
tidy.mr_stacking <- function(x, ...) .mr_tib(x$table, note = x$note)
#' @export
glance.mr_stacking <- function(x, ...) .mr_tib(data.frame(
  n_models = nrow(x$table), folds = x$folds,
  stacked_oof_rmse = x$stacked_oof_rmse, stringsAsFactors = FALSE))
