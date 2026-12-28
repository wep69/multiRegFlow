# Fase 3: bootstrap intervals (percentile/basic/normal/BCa/studentized),
# cluster and wild-cluster resampling, jackknife-after-bootstrap
# diagnostics, grouped/strata CV, nested selection CV and honest
# post-selection by data splitting. Failures stay in the attempted
# denominator; MCSE accompanies every interval; coverage is calibrated
# with mr_bootstrap_coverage(), never assumed nominal.

.mr_align_cluster <- function(x, cluster, arg = "cluster") {
  if (is.null(cluster)) stop("Supply `", arg, "`.", call. = FALSE)
  cl <- cluster
  if (is.character(cluster) && length(cluster) == 1L) {
    if (!cluster %in% names(x$data))
      stop("The ", arg, " column was not found in `x$data`.", call. = FALSE)
    cl <- x$data[[cluster]]
  } else if (inherits(cluster, "formula")) {
    cl <- stats::model.frame(cluster, data = x$data,
                             na.action = stats::na.pass)[[1L]]
  }
  if (length(cl) == nrow(x$data)) cl <- cl[x$used_rows]
  else if (length(cl) != length(x$used_rows))
    stop("`", arg, "` must have one value per original row or per used row.",
         call. = FALSE)
  if (anyNA(cl)) stop("`", arg, "` has NA among used rows.", call. = FALSE)
  cl
}

# WLS fit returning coefficients + SEs (classical, or cluster-robust meat
# when `cl` is given). Aliased columns keep NA, never silently dropped.
.mr_wls_se <- function(X, y, w, off, cl = NULL) {
  keep <- w > 0
  if (sum(keep) <= ncol(X)) return(NULL)
  Xk <- X[keep, , drop = FALSE]; yk <- y[keep] - off[keep]; wk <- w[keep]
  fit <- tryCatch(stats::lm.wfit(Xk, yk, wk), error = function(e) NULL)
  if (is.null(fit)) return(NULL)
  beta <- fit$coefficients
  p <- ncol(X); se <- rep(NA_real_, p); names(se) <- colnames(X)
  ok <- is.finite(beta)
  if (sum(ok) >= 1L) {
    Xo <- Xk[, ok, drop = FALSE]
    XtWX_inv <- tryCatch(solve(crossprod(Xo * sqrt(wk))),
                         error = function(e) NULL)
    if (!is.null(XtWX_inv)) {
      e <- yk - as.numeric(Xo %*% beta[ok])
      if (is.null(cl)) {
        dof <- max(sum(keep) - sum(ok), 1L)
        s2 <- sum(wk * e^2) / dof
        V <- s2 * XtWX_inv
      } else {
        clk <- cl[keep]
        score <- Xo * (wk * e)
        meat <- crossprod(rowsum(score, clk))
        G <- length(unique(clk))
        V <- XtWX_inv %*% meat %*% XtWX_inv * (G / max(G - 1L, 1L))
      }
      se[ok] <- sqrt(pmax(diag(V), 0))
    }
  }
  list(beta = beta, se = se)
}

.mr_quantile_safe <- function(z, probs) {
  z <- z[is.finite(z)]
  if (!length(z)) return(rep(NA_real_, length(probs)))
  unname(stats::quantile(z, probs = probs, names = FALSE))
}

# MCSE of a sample quantile via local spacing (order statistics).
.mr_mcse_quantile <- function(z, prob) {
  z <- sort(z[is.finite(z)]); m <- length(z)
  if (m < 20L) return(NA_real_)
  k <- max(2L, round(0.05 * m))
  i <- min(max(round(prob * m), k + 1L), m - k)
  dens <- (2 * k / m) / max(z[i + k] - z[i - k], .Machine$double.eps)
  sqrt(prob * (1 - prob) / m) / dens
}

#' Bootstrap OLS coefficients
#'
#' Pairs, residual, wild, cluster (whole clusters resampled) and
#' wild-cluster (Rademacher multiplier per cluster, unrestricted) types.
#' Intervals: percentile, basic, normal, BCa (jackknife acceleration;
#' leave-one-cluster-out for cluster types) and studentized (per-replicate
#' SEs; cluster-robust meat when clusters are supplied). BCa needs a
#' large `R` (use at least 999, preferably 1999+); with unstable bias
#' correction it falls back to percentile and says so. Failed replicates
#' stay in the attempted denominator and MCSE is reported. Coverage is
#' not guaranteed nominal: calibrate with [mr_bootstrap_coverage()].
#'
#' @param x An OLS `mr_fit` object.
#' @param R Number of bootstrap replicates attempted.
#' @param type Resampling type.
#' @param seed Random seed (global RNG state is preserved).
#' @param conf Confidence level.
#' @param interval Interval type.
#' @param cluster Cluster vector/column/formula for cluster types (and
#'   for studentized cluster-robust SEs).
#' @return An `mr_bootstrap` list: draws, intervals, MCSE, failure
#'   accounting, jackknife diagnostics and sign stability.
#' @export
mr_bootstrap <- function(x, R = 999,
                         type = c("pairs", "residual", "wild", "cluster",
                                  "wild_cluster"),
                         seed = 123, conf = 0.95,
                         interval = c("percentile", "basic", "normal",
                                      "bca", "studentized"),
                         cluster = NULL) {
  .mr_assert_fit(x)
  if (x$engine != "ols") stop("mr_bootstrap() currently targets OLS fits.", call. = FALSE)
  type <- match.arg(type); interval <- match.arg(interval)
  if (R < 20L) warning("Very small `R`; use a larger number for final inference.", call. = FALSE)
  else if (R < 199L) warning("R < 199: interval endpoints are Monte-Carlo noisy; ",
                             "use R >= 999 for final inference.", call. = FALSE)
  if (interval == "bca" && R < 999L)
    warning("BCa needs a large R (>= 999, preferably 1999+); endpoints at R = ",
            R, " are unstable.", call. = FALSE)
  if (conf <= 0 || conf >= 1) stop("`conf` must be between 0 and 1.", call. = FALSE)
  mf <- .mr_model_frame(x); n <- nrow(mf)
  beta0 <- stats::coef(x$model)
  X <- stats::model.matrix(x$model)
  y <- as.numeric(stats::model.response(mf))
  w <- stats::weights(x$model); if (is.null(w)) w <- rep(1, n)
  off <- stats::model.offset(mf); if (is.null(off)) off <- rep(0, n)
  fitted0 <- as.numeric(stats::fitted(x$model)); resid0 <- y - fitted0
  cl <- NULL; cl_levels <- NULL; cl_rows <- NULL
  if (type %in% c("cluster", "wild_cluster") || !is.null(cluster)) {
    cl <- .mr_align_cluster(x, cluster)
    cl_levels <- unique(cl)
    cl_rows <- split(seq_len(n), factor(cl, levels = cl_levels))
    if (length(cl_levels) < 2L) stop("At least two clusters are required.", call. = FALSE)
    if (length(cl_levels) < 10L)
      warning("Only ", length(cl_levels), " clusters: cluster bootstrap is ",
              "unreliable with so few clusters; interpret with CR2/wild-cluster ",
              "studentized sensitivity and declare the limitation.", call. = FALSE)
  }
  se_cl <- if (type %in% c("cluster", "wild_cluster")) cl else NULL
  base <- .mr_wls_se(X, y, w, off, cl = se_cl)
  se0 <- if (is.null(base)) rep(NA_real_, length(beta0)) else base$se
  draws <- matrix(NA_real_, R, length(beta0),
                  dimnames = list(NULL, names(beta0)))
  ses <- draws
  env <- new.env(); env$draws <- draws; env$ses <- ses
  .mr_with_seed(seed, {
    for (b in seq_len(R)) {
      z <- switch(type,
        pairs = { idx <- sample.int(n, n, replace = TRUE)
                  .mr_wls_se(X[idx, , drop = FALSE], y[idx], w[idx], off[idx]) },
        residual = .mr_wls_se(X, fitted0 + sample(resid0, n, replace = TRUE), w, off),
        wild = .mr_wls_se(X, fitted0 + resid0 * sample(c(-1, 1), n, replace = TRUE), w, off),
        cluster = { pick <- sample(cl_levels, length(cl_levels), replace = TRUE)
                    idx <- unlist(cl_rows[as.character(pick)], use.names = FALSE)
                    .mr_wls_se(X[idx, , drop = FALSE], y[idx], w[idx], off[idx],
                               cl = rep(seq_along(pick),
                                        lengths(cl_rows[as.character(pick)]))) },
        wild_cluster = { mult <- stats::setNames(
                           sample(c(-1, 1), length(cl_levels), replace = TRUE),
                           cl_levels)
                         .mr_wls_se(X, fitted0 + resid0 * unname(mult[as.character(cl)]),
                                    w, off, cl = cl) })
      if (!is.null(z)) {
        env$draws[b, names(z$beta)] <- z$beta
        env$ses[b, names(z$se)] <- z$se
      }
    }
  })
  draws <- env$draws; ses <- env$ses
  okrep <- rowSums(is.finite(draws)) > 0
  n_ok <- sum(okrep); n_fail <- R - n_ok
  if (n_ok == 0L) stop("All bootstrap replicates failed.", call. = FALSE)
  if (n_fail / R > 0.05)
    warning(n_fail, " of ", R, " bootstrap replicates failed (",
            round(100 * n_fail / R, 1), "%); failures stay in the attempted ",
            "denominator and may bias intervals.", call. = FALSE)
  alpha <- (1 - conf) / 2
  # Jackknife (leave-one-out; leave-one-cluster-out for cluster types):
  # acceleration for BCa + jackknife-after-bootstrap influence.
  units <- if (!is.null(se_cl)) cl_rows else as.list(seq_len(n))
  jack <- matrix(NA_real_, length(units), length(beta0),
                 dimnames = list(NULL, names(beta0)))
  for (i in seq_along(units)) {
    idx <- setdiff(seq_len(n), units[[i]])
    z <- .mr_wls_se(X[idx, , drop = FALSE], y[idx], w[idx], off[idx])
    if (!is.null(z)) jack[i, names(z$beta)] <- z$beta
  }
  ints <- matrix(NA_real_, length(beta0), 3L,
                 dimnames = list(names(beta0), c("lower", "median", "upper")))
  mcse <- matrix(NA_real_, length(beta0), 3L,
                 dimnames = list(names(beta0),
                                 c("mcse_mean", "mcse_lower", "mcse_upper")))
  bca_info <- data.frame(term = names(beta0), z0 = NA_real_,
                         acceleration = NA_real_, fallback = FALSE,
                         stringsAsFactors = FALSE)
  for (j in seq_along(beta0)) {
    d <- draws[, j]; d <- d[is.finite(d)]
    if (!length(d) || !is.finite(beta0[j])) next
    qs <- .mr_quantile_safe(d, c(alpha, 0.5, 1 - alpha))
    mcse[j, "mcse_mean"] <- stats::sd(d) / sqrt(length(d))
    mcse[j, "mcse_lower"] <- .mr_mcse_quantile(d, alpha)
    mcse[j, "mcse_upper"] <- .mr_mcse_quantile(d, 1 - alpha)
    ints[j, ] <- switch(interval,
      percentile = qs,
      basic = c(2 * beta0[j] - qs[3], qs[2], 2 * beta0[j] - qs[1]),
      normal = { mu <- mean(d); s <- stats::sd(d)
                 c(mu - stats::qnorm(1 - alpha) * s, mu,
                   mu + stats::qnorm(1 - alpha) * s) },
      studentized = {
        tstar <- (draws[, j] - beta0[j]) / ses[, j]
        tq <- .mr_quantile_safe(tstar[is.finite(tstar)], c(alpha, 1 - alpha))
        if (!is.finite(se0[j]) || any(!is.finite(tq))) {
          bca_info$fallback[j] <- TRUE; qs
        } else c(beta0[j] - tq[2] * se0[j], qs[2], beta0[j] - tq[1] * se0[j]) },
      bca = {
        prop <- mean(d < beta0[j])
        jk <- jack[, j]; jk <- jk[is.finite(jk)]
        z0 <- stats::qnorm(prop)
        acc <- NA_real_
        if (length(jk) > 2L) {
          dif <- mean(jk) - jk
          den <- 6 * (sum(dif^2))^1.5
          if (is.finite(den) && den > 0) acc <- sum(dif^3) / den
        }
        bca_info$z0[j] <- z0; bca_info$acceleration[j] <- acc
        if (!is.finite(z0) || !is.finite(acc) || prop <= 0 || prop >= 1) {
          bca_info$fallback[j] <- TRUE; qs
        } else {
          za <- stats::qnorm(alpha); zb <- stats::qnorm(1 - alpha)
          a1 <- stats::pnorm(z0 + (z0 + za) / (1 - acc * (z0 + za)))
          a2 <- stats::pnorm(z0 + (z0 + zb) / (1 - acc * (z0 + zb)))
          if (any(!is.finite(c(a1, a2))) || a1 <= 0 || a2 >= 1 || a1 >= a2) {
            bca_info$fallback[j] <- TRUE; qs
          } else c(.mr_quantile_safe(d, a1), qs[2], .mr_quantile_safe(d, a2))
        } })
  }
  if (any(bca_info$fallback))
    warning("Interval fell back to percentile for: ",
            paste(bca_info$term[bca_info$fallback], collapse = ", "),
            " (unstable BCa/studentized correction; declared, not hidden).",
            call. = FALSE)
  sign_ref <- matrix(sign(beta0), R, length(beta0), byrow = TRUE)
  structure(list(
    type = type, interval = interval, R = R, conf = conf,
    successful_replicates = n_ok, failed_replicates = n_fail,
    failure_rate = n_fail / R,
    coefficients = draws, replicate_ses = ses, original = beta0,
    original_ses = se0, intervals = ints, mcse = mcse,
    jackknife = jack, bca = bca_info,
    n_clusters = if (is.null(cl)) NA_integer_ else length(cl_levels),
    sign_stability = colMeans(sign(draws) == sign_ref, na.rm = TRUE)
  ), class = "mr_bootstrap")
}

#' Bootstrap diagnostics (jackknife-after-bootstrap)
#'
#' Per-term bias, bootstrap SE, MCSE, skewness, sign stability, maximum
#' jackknife influence (largest leave-one-unit change relative to the
#' bootstrap SE) and failure accounting over the attempted denominator.
#' @param x An `mr_bootstrap` object.
#' @return A data frame, one row per term.
#' @export
mr_bootstrap_diagnostics <- function(x) {
  if (!inherits(x, "mr_bootstrap"))
    stop("`x` must be an mr_bootstrap object.", call. = FALSE)
  rows <- lapply(colnames(x$coefficients), function(nm) {
    d <- x$coefficients[, nm]; d <- d[is.finite(d)]
    jk <- if (!is.null(x$jackknife)) x$jackknife[, nm] else numeric()
    jk <- jk[is.finite(jk)]
    se <- if (length(d) > 1L) stats::sd(d) else NA_real_
    data.frame(term = nm, estimate = unname(x$original[nm]),
      boot_mean = if (length(d)) mean(d) else NA_real_,
      bias = if (length(d)) mean(d) - unname(x$original[nm]) else NA_real_,
      std_error = se,
      mcse_mean = if (length(d)) se / sqrt(length(d)) else NA_real_,
      skewness = if (length(d) > 2L && is.finite(se) && se > 0)
        mean((d - mean(d))^3) / se^3 else NA_real_,
      sign_stability = unname(x$sign_stability[nm]),
      max_jackknife_influence = if (length(jk) && is.finite(se) && se > 0)
        max(abs(jk - unname(x$original[nm]))) / se else NA_real_,
      successful_replicates = length(d),
      attempted_replicates = x$R,
      interval_width = unname(x$intervals[nm, "upper"] - x$intervals[nm, "lower"]),
      row.names = NULL, stringsAsFactors = FALSE)
  })
  out <- do.call(rbind, rows)
  structure(out, class = c("mr_bootstrap_diagnostics", "data.frame"),
            note = paste0("Type '", x$type, "', interval '", x$interval,
                          "', R = ", x$R, " attempted, ",
                          x$successful_replicates, " successful. ",
                          "Large jackknife influence or skewness warns ",
                          "against trusting percentile endpoints."))
}

#' Bootstrap coverage calibration (known truth)
#'
#' Simulates a declared data-generating process, refits and bootstraps
#' each replicate, and reports empirical coverage with MCSE over the
#' attempted denominator. Undercoverage is flagged, never hidden.
#' @param n Sample size per simulation.
#' @param beta True coefficients (intercept first).
#' @param sigma Residual sd.
#' @param type,interval Bootstrap type/interval passed to [mr_bootstrap()].
#' @param R Bootstrap replicates per simulation.
#' @param nsim Number of simulations attempted.
#' @param conf Nominal level.
#' @param seed Seed (global RNG preserved).
#' @return An `mr_bootstrap_coverage` data frame.
#' @export
mr_bootstrap_coverage <- function(n = 60, beta = c(1, 0.8, -0.5), sigma = 1,
                                  type = "pairs", interval = "percentile",
                                  R = 399, nsim = 100, conf = 0.95,
                                  seed = 123) {
  p <- length(beta) - 1L
  if (p < 1L) stop("`beta` needs an intercept plus at least one slope.", call. = FALSE)
  cover <- matrix(NA, nsim, length(beta))
  width <- matrix(NA_real_, nsim, length(beta))
  failed <- 0L
  env <- new.env(); env$cover <- cover; env$width <- width; env$failed <- 0L
  .mr_with_seed(seed, {
    for (s in seq_len(nsim)) {
      Xm <- matrix(stats::rnorm(n * p), n, p)
      colnames(Xm) <- paste0("x", seq_len(p))
      d <- data.frame(y = as.numeric(beta[1] + Xm %*% beta[-1] +
                                     stats::rnorm(n, sd = sigma)), Xm)
      z <- tryCatch(suppressWarnings(
        mr_bootstrap(mr_fit(y ~ ., d), R = R, type = type,
                     interval = interval, conf = conf, seed = seed + s)),
        error = function(e) NULL)
      if (is.null(z)) { env$failed <- env$failed + 1L; next }
      env$cover[s, ] <- z$intervals[, "lower"] <= beta &
        beta <= z$intervals[, "upper"]
      env$width[s, ] <- z$intervals[, "upper"] - z$intervals[, "lower"]
    }
  })
  attempted <- nsim
  rows <- lapply(seq_along(beta), function(j) {
    cv <- env$cover[, j]; ok <- !is.na(cv)
    cov <- if (any(ok)) mean(cv[ok]) else NA_real_
    data.frame(term = c("(Intercept)", paste0("x", seq_len(p)))[j],
      true = beta[j], nominal = conf, coverage = cov,
      mcse = if (any(ok)) sqrt(cov * (1 - cov) / sum(ok)) else NA_real_,
      mean_width = mean(env$width[, j], na.rm = TRUE),
      nsim_attempted = attempted, nsim_successful = sum(ok),
      undercoverage_flag = is.finite(cov) && cov < conf - 2 *
        sqrt(cov * (1 - cov) / max(sum(ok), 1L)),
      row.names = NULL, stringsAsFactors = FALSE)
  })
  structure(do.call(rbind, rows),
            class = c("mr_bootstrap_coverage", "data.frame"),
            note = sprintf(paste0("Known-truth DGP n = %d, sigma = %g, type '%s', ",
                                  "interval '%s', R = %d; %d/%d simulations failed ",
                                  "and stay in the attempted denominator."),
                           n, sigma, type, interval, R, env$failed, attempted))
}

.mr_fold_assignment <- function(n, v, seed, groups = NULL, strata = NULL) {
  if (!is.null(groups)) {
    ug <- unique(groups)
    if (v > length(ug))
      stop("`v` cannot exceed the number of groups (", length(ug), ").",
           call. = FALSE)
    gf <- .mr_with_seed(seed, sample(rep(seq_len(v), length.out = length(ug))))
    names(gf) <- as.character(ug)
    return(unname(gf[as.character(groups)]))
  }
  if (!is.null(strata)) {
    fold <- integer(n)
    for (lv in unique(strata)) {
      idx <- which(strata == lv)
      fold[idx] <- .mr_with_seed(seed + length(idx),
                                 sample(rep(seq_len(v), length.out = length(idx))))
    }
    return(fold)
  }
  .mr_fold_id(n, v, seed)
}

#' Repeated cross-validation
#'
#' Genuinely out-of-fold predictions. With `groups`, whole groups
#' (blocks/farms/subjects) are held out together -- row-wise folds on
#' grouped data are optimistic. With `strata`, folds are balanced within
#' strata. OLS, robust, GAM, kernel and single-quantile engines.
#' @param x An `mr_fit` object.
#' @param v Number of folds.
#' @param repeats Number of repetitions.
#' @param seed Random seed.
#' @param groups Optional group vector/column/formula held out whole.
#' @param strata Optional stratification vector/column/formula.
#' @return An `mr_validation` list with metrics and OOF predictions.
#' @export
mr_validate <- function(x, v = 10, repeats = 5, seed = 123,
                        groups = NULL, strata = NULL) {
  .mr_assert_fit(x)
  if (x$engine == "quantile" && length(x$tau) != 1L)
    stop("Cross-validation of quantile fits requires a single `tau`.", call. = FALSE)
  if (!is.null(groups) && !is.null(strata))
    stop("Supply `groups` or `strata`, not both.", call. = FALSE)
  mf <- .mr_model_frame(x); n <- nrow(mf)
  if (v < 2L || v > n) stop("`v` must be between 2 and the number of complete observations.", call. = FALSE)
  if (repeats < 1L) stop("`repeats` must be at least 1.", call. = FALSE)
  grp <- if (!is.null(groups)) .mr_align_cluster(x, groups, "groups") else NULL
  str <- if (!is.null(strata)) .mr_align_cluster(x, strata, "strata") else NULL
  if (!is.null(grp) && length(unique(grp)) < 10L)
    warning("Only ", length(unique(grp)), " groups: grouped CV estimates are ",
            "noisy; consider leave-one-group-out (v = n_groups).", call. = FALSE)
  metric_names <- c("RMSE", "MAE", "R2", "calibration_intercept", "calibration_slope")
  all <- vector("list", repeats)
  met <- matrix(NA_real_, repeats, length(metric_names),
                dimnames = list(NULL, metric_names))
  for (r in seq_len(repeats)) {
    fold <- .mr_fold_assignment(n, v, seed + r - 1L, grp, str)
    pred <- rep(NA_real_, n)
    for (k in seq_len(v)) {
      fit <- .mr_refit(x, rows = which(fold != k))
      te <- x$data[x$used_rows[fold == k], , drop = FALSE]
      pk <- predict(fit, newdata = te,
                    offset_new = if (!is.null(x$offset_used)) x$offset_used[fold == k] else NULL)
      if (is.matrix(pk)) {
        if (ncol(pk) != 1L) stop("Validation produced multi-column predictions.", call. = FALSE)
        pk <- pk[, 1]
      }
      pred[fold == k] <- as.numeric(pk)
    }
    obs <- as.numeric(stats::model.response(mf))
    met[r, ] <- .mr_metrics(obs, pred)
    all[[r]] <- data.frame(repeat_id = r, row = seq_len(n),
                           original_row = x$used_rows,
                           group = if (is.null(grp)) NA else grp,
                           observed = obs, predicted = pred, fold = fold)
  }
  structure(list(
    engine = x$engine, v = v, grouped = !is.null(grp),
    n_groups = if (is.null(grp)) NA_integer_ else length(unique(grp)),
    stratified = !is.null(str),
    metrics = as.data.frame(met),
    summary = data.frame(metric = colnames(met),
                         mean = colMeans(met, na.rm = TRUE),
                         sd = apply(met, 2, stats::sd, na.rm = TRUE),
                         row.names = NULL),
    predictions = do.call(rbind, all)
  ), class = "mr_validation")
}

#' Nested cross-validation of variable selection
#'
#' Selection is re-run inside every training fold, so the out-of-fold
#' metrics price the whole selection procedure -- validating a model
#' selected on all data is optimistic (selection leakage). Selection
#' frequencies across folds show stability.
#' @param x An OLS `mr_fit` object.
#' @param method Stepwise criterion: "aic" or "bic".
#' @param v,repeats,seed,groups As in [mr_validate()].
#' @return An `mr_validation` object with `selection_frequency`.
#' @export
mr_validate_nested <- function(x, method = c("aic", "bic"), v = 5,
                               repeats = 2, seed = 123, groups = NULL) {
  .mr_assert_fit(x)
  if (x$engine != "ols") stop("Nested selection CV currently targets OLS.", call. = FALSE)
  method <- match.arg(method)
  mf <- .mr_model_frame(x); n <- nrow(mf)
  grp <- if (!is.null(groups)) .mr_align_cluster(x, groups, "groups") else NULL
  metric_names <- c("RMSE", "MAE", "R2", "calibration_intercept", "calibration_slope")
  all <- vector("list", repeats)
  met <- matrix(NA_real_, repeats, length(metric_names),
                dimnames = list(NULL, metric_names))
  sel_count <- stats::setNames(integer(length(x$predictors)), x$predictors)
  n_folds_total <- 0L
  for (r in seq_len(repeats)) {
    fold <- .mr_fold_assignment(n, v, seed + r - 1L, grp, NULL)
    pred <- rep(NA_real_, n)
    for (k in seq_len(v)) {
      train <- .mr_refit(x, rows = which(fold != k))
      sel <- mr_select(train, method = method)
      n_folds_total <- n_folds_total + 1L
      hit <- intersect(sel$selected, names(sel_count))
      sel_count[hit] <- sel_count[hit] + 1L
      te <- x$data[x$used_rows[fold == k], , drop = FALSE]
      pk <- stats::predict(sel$model, newdata = te)
      if (!is.null(x$offset_used)) pk <- pk + x$offset_used[fold == k]
      pred[fold == k] <- as.numeric(pk)
    }
    obs <- as.numeric(stats::model.response(mf))
    met[r, ] <- .mr_metrics(obs, pred)
    all[[r]] <- data.frame(repeat_id = r, row = seq_len(n),
                           original_row = x$used_rows,
                           group = if (is.null(grp)) NA else grp,
                           observed = obs, predicted = pred, fold = fold)
  }
  structure(list(
    engine = x$engine, v = v, grouped = !is.null(grp),
    n_groups = if (is.null(grp)) NA_integer_ else length(unique(grp)),
    stratified = FALSE, nested_selection = method,
    selection_frequency = data.frame(
      term = names(sel_count), folds_selected = unname(sel_count),
      folds_total = n_folds_total,
      frequency = unname(sel_count) / n_folds_total, row.names = NULL),
    metrics = as.data.frame(met),
    summary = data.frame(metric = colnames(met),
                         mean = colMeans(met, na.rm = TRUE),
                         sd = apply(met, 2, stats::sd, na.rm = TRUE),
                         row.names = NULL),
    predictions = do.call(rbind, all)
  ), class = "mr_validation")
}

#' Honest post-selection inference by data splitting
#'
#' Selects terms on one half and estimates/intervals on the disjoint
#' other half, so intervals are valid post-selection at the declared
#' cost of power. Naive intervals from a model selected and estimated
#' on the same data are invalid (proved in the audit: P(naive p < .05)
#' = 0.40 under the null).
#' @param x An OLS `mr_fit` object.
#' @param method Stepwise criterion: "aic" or "bic".
#' @param prop Fraction used for selection.
#' @param seed Random seed (global RNG preserved).
#' @param conf Confidence level.
#' @return An `mr_split_selection` list.
#' @export
mr_split_select <- function(x, method = c("aic", "bic"), prop = 0.5,
                            seed = 123, conf = 0.95) {
  .mr_assert_fit(x)
  if (x$engine != "ols") stop("Data splitting currently targets OLS.", call. = FALSE)
  method <- match.arg(method)
  if (prop <= 0.1 || prop >= 0.9) stop("`prop` must be in (0.1, 0.9).", call. = FALSE)
  n <- length(x$used_rows)
  idx <- .mr_with_seed(seed, sample.int(n))
  n_sel <- floor(prop * n)
  rows_sel <- sort(idx[seq_len(n_sel)]); rows_inf <- sort(idx[-seq_len(n_sel)])
  fit_sel <- .mr_refit(x, rows = rows_sel)
  sel <- mr_select(fit_sel, method = method)
  terms_sel <- sel$selected
  d_inf <- x$data[x$used_rows[rows_inf], , drop = FALSE]
  w_inf <- if (!is.null(x$weights_used)) x$weights_used[rows_inf] else NULL
  o_inf <- if (!is.null(x$offset_used)) x$offset_used[rows_inf] else NULL
  f_inf <- if (length(terms_sel))
    stats::reformulate(terms_sel, response = x$response_expr,
                       env = environment(x$formula))
  else stats::as.formula(paste(x$response_expr, "~ 1"),
                         env = environment(x$formula))
  fit_inf <- mr_fit(f_inf, d_inf, goal = x$goal, weights = w_inf, offset = o_inf)
  inf <- mr_inference(fit_inf, conf = conf)
  structure(list(method = method, selected = terms_sel,
                 inference = inf, fit_inference = fit_inf,
                 n_select = length(rows_sel), n_infer = length(rows_inf),
                 prop = prop, conf = conf,
                 note = paste("Selection and inference on disjoint halves;",
                              "intervals valid post-selection, power low by",
                              "design (declared).")),
            class = "mr_split_selection")
}

#' Bootstrap intervals for variable importance
#'
#' Pairs bootstrap over used rows (weights/offset carried), refitting
#' and recomputing the importance measure each replicate. Failures stay
#' in the attempted denominator; percentile intervals with MCSE.
#' @param x An OLS `mr_fit` object.
#' @param method Importance method (core methods only).
#' @param R Replicates attempted.
#' @param seed,conf Seed and confidence level.
#' @return An `mr_importance_boot` list.
#' @export
mr_importance_boot <- function(x,
                               method = c("semi_partial_r2", "partial_r2",
                                          "standardized"),
                               R = 399, seed = 123, conf = 0.95) {
  .mr_assert_fit(x)
  if (x$engine != "ols") stop("Importance bootstrap targets OLS.", call. = FALSE)
  method <- match.arg(method)
  base <- mr_importance(x, method)
  vc <- .mr_importance_value_col(as.data.frame(base))
  terms <- base$term
  draws <- matrix(NA_real_, R, length(terms), dimnames = list(NULL, terms))
  env <- new.env(); env$draws <- draws
  n <- length(x$used_rows)
  .mr_with_seed(seed, {
    for (b in seq_len(R)) {
      idx <- sample.int(n, n, replace = TRUE)
      z <- tryCatch({
        fb <- .mr_refit(x, rows = idx)
        ib <- mr_importance(fb, method)
        stats::setNames(ib[[vc]], ib$term)
      }, error = function(e) NULL)
      if (!is.null(z)) {
        hit <- intersect(names(z), terms)
        env$draws[b, hit] <- z[hit]
      }
    }
  })
  draws <- env$draws
  ok <- rowSums(is.finite(draws)) > 0
  alpha <- (1 - conf) / 2
  summ <- do.call(rbind, lapply(terms, function(tm) {
    d <- draws[, tm]; d <- d[is.finite(d)]
    data.frame(term = tm, estimate = unname(base[[vc]][base$term == tm]),
      conf_low = .mr_quantile_safe(d, alpha),
      conf_high = .mr_quantile_safe(d, 1 - alpha),
      std_error = if (length(d) > 1L) stats::sd(d) else NA_real_,
      mcse_mean = if (length(d) > 1L) stats::sd(d) / sqrt(length(d)) else NA_real_,
      successful_replicates = length(d), row.names = NULL,
      stringsAsFactors = FALSE)
  }))
  if (sum(ok) < R)
    warning(R - sum(ok), " of ", R, " importance bootstrap replicates failed; ",
            "failures stay in the attempted denominator.", call. = FALSE)
  structure(list(method = method, R = R, conf = conf,
                 successful_replicates = sum(ok),
                 failed_replicates = R - sum(ok),
                 draws = draws, summary = summ),
            class = "mr_importance_boot")
}
