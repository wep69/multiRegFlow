# Fase 4 (B18-B23, P7): Bayesian linear regression with a mandatory
# declared prior. The core is a base-R Gibbs sampler for the
# independent-prior normal model (beta ~ N(m0, diag(beta_sd^2)),
# sigma^2 ~ InvGamma(shape, rate); weights are precision weights,
# offset carried). No silent default prior, no Bayes factor by default,
# ROPE only when declared, HDI and equal-tailed intervals side by side.
# brms is an optional guarded backend (Suggests, never Imports).

.mr_bayes_xy <- function(x) {
  .mr_assert_fit(x)
  if (!identical(x$engine, "ols"))
    stop("Bayesian core requires an OLS mr_fit; other engines are ",
         "declared unsupported, not approximated.", call. = FALSE)
  mf <- .mr_model_frame(x)
  y <- as.numeric(stats::model.response(mf))
  X <- stats::model.matrix(stats::terms(mf), mf)
  cf <- stats::coef(x$model)
  aliased <- colnames(X)[is.na(cf[colnames(X)])]
  if (length(aliased)) {
    warning("Aliased coefficient(s) dropped from the Bayesian model: ",
            paste(aliased, collapse = ", "), call. = FALSE)
    X <- X[, !(colnames(X) %in% aliased), drop = FALSE]
  }
  list(X = X, y = y, w = x$weights_used %||% rep(1, length(y)),
       offset = x$offset_used %||% rep(0, length(y)),
       aliased = aliased)
}

.mr_check_prior <- function(prior, p, terms) {
  if (is.null(prior) || !is.list(prior))
    stop("`prior` is mandatory and must be a declared list with ",
         "`beta_sd`, `sigma_shape` and `sigma_rate`; there is no ",
         "silent default prior.", call. = FALSE)
  allowed <- c("beta_mean", "beta_sd", "sigma_shape", "sigma_rate")
  unknown <- setdiff(names(prior), allowed)
  if (length(unknown))
    stop("Unknown prior key(s): ", paste(unknown, collapse = ", "),
         " (allowed: ", paste(allowed, collapse = ", "),
         "). A typo must not fall back to a default.", call. = FALSE)
  for (nm in c("beta_sd", "sigma_shape", "sigma_rate"))
    if (is.null(prior[[nm]]))
      stop("`prior$", nm, "` is mandatory (declared prior, no default).",
           call. = FALSE)
  expand <- function(v, nm) {
    if (!is.null(names(v))) {
      if (!all(terms %in% names(v)))
        stop("Named `prior$", nm, "` must cover every coefficient: ",
             paste(terms, collapse = ", "), call. = FALSE)
      v <- unname(v[terms])
    }
    if (length(v) == 1L) v <- rep(v, p)
    if (length(v) != p || any(!is.finite(v)))
      stop("`prior$", nm, "` must be finite, scalar or one per coefficient.",
           call. = FALSE)
    as.numeric(v)
  }
  beta_sd <- expand(prior$beta_sd, "beta_sd")
  beta_mean <- if (is.null(prior$beta_mean)) rep(0, p)
               else expand(prior$beta_mean, "beta_mean")
  if (any(beta_sd <= 0)) stop("`prior$beta_sd` must be > 0.", call. = FALSE)
  if (length(prior$sigma_shape) != 1L || prior$sigma_shape <= 0 ||
      length(prior$sigma_rate) != 1L || prior$sigma_rate <= 0)
    stop("`prior$sigma_shape`/`sigma_rate` must be positive scalars ",
         "(InvGamma(shape, rate) for sigma^2).", call. = FALSE)
  list(beta_mean = beta_mean, beta_sd = beta_sd,
       sigma_shape = prior$sigma_shape, sigma_rate = prior$sigma_rate,
       beta_mean_declared = !is.null(prior$beta_mean))
}

.mr_gibbs <- function(X, y, w, offset, prior, chains, iter, warmup, seed) {
  n <- length(y); p <- ncol(X)
  Xw <- X * sqrt(w); yw <- (y - offset) * sqrt(w)
  XtX <- crossprod(Xw); Xty <- as.numeric(crossprod(Xw, yw))
  prec0 <- 1 / prior$beta_sd^2
  ols <- tryCatch(as.numeric(solve(XtX, Xty)), error = function(e) prior$beta_mean)
  s2_ols <- max(sum(w * (y - offset - as.numeric(X %*% ols))^2) /
                  max(n - p, 1), 1e-8)
  draws <- array(NA_real_, dim = c(chains, iter, p),
                 dimnames = list(NULL, NULL, colnames(X)))
  sigma_draws <- matrix(NA_real_, chains, iter)
  .mr_with_seed(seed, {
    for (ch in seq_len(chains)) {
      beta <- ols + stats::rnorm(p, 0, 0.5 * prior$beta_sd / sqrt(ch))
      s2 <- s2_ols * stats::runif(1, 0.5, 2)
      for (it in seq_len(warmup + iter)) {
        A <- XtX / s2; diag(A) <- diag(A) + prec0
        R <- chol(A)
        rhs <- Xty / s2 + prior$beta_mean * prec0
        mu <- as.numeric(backsolve(R, forwardsolve(t(R), rhs)))
        beta <- mu + as.numeric(backsolve(R, stats::rnorm(p)))
        resid <- y - offset - as.numeric(X %*% beta)
        s2 <- 1 / stats::rgamma(1, shape = prior$sigma_shape + n / 2,
                                rate = prior$sigma_rate +
                                  0.5 * sum(w * resid^2))
        if (it > warmup) {
          draws[ch, it - warmup, ] <- beta
          sigma_draws[ch, it - warmup] <- sqrt(s2)
        }
      }
    }
  })
  list(draws = draws, sigma_draws = sigma_draws)
}

.mr_hdi <- function(v, prob) {
  v <- sort(v[is.finite(v)]); n <- length(v)
  if (!n) return(c(NA_real_, NA_real_))
  k <- max(1L, floor(prob * n))
  widths <- v[k:n] - v[seq_len(n - k + 1L)]
  i <- which.min(widths)
  c(v[i], v[i + k - 1L])
}

.mr_split_rhat <- function(chain_mat) {  # chains x iter
  half <- floor(ncol(chain_mat) / 2)
  if (half < 2L) return(NA_real_)
  parts <- rbind(chain_mat[, seq_len(half), drop = FALSE],
                 chain_mat[, ncol(chain_mat) - half + seq_len(half),
                           drop = FALSE])
  m <- nrow(parts); nn <- ncol(parts)
  W <- mean(apply(parts, 1, stats::var))
  B <- nn * stats::var(rowMeans(parts))
  if (!is.finite(W) || W <= 0) return(NA_real_)
  sqrt(((nn - 1) / nn * W + B / nn) / W)
}

.mr_ess <- function(chain_mat) {
  # Bulk ESS approximation: pooled autocorrelation, Geyer-style truncation
  # at the first non-positive adjacent pair sum.
  m <- nrow(chain_mat); nn <- ncol(chain_mat)
  if (nn < 4L) return(NA_real_)
  ac <- vapply(seq_len(m), function(ch) {
    v <- chain_mat[ch, ] - mean(chain_mat[ch, ])
    denom <- sum(v^2)
    if (denom <= 0) return(rep(0, nn))
    as.numeric(stats::acf(v, lag.max = nn - 1L, plot = FALSE)$acf)
  }, numeric(nn))
  rho <- rowMeans(ac)
  tau <- -1; lag <- 1L  # Geyer: tau = -1 + 2*sum(rho_{2t}+rho_{2t+1})
  while (lag + 1L <= nn) {
    pair <- rho[lag] + rho[lag + 1L]
    if (!is.finite(pair) || pair < 0) break
    tau <- tau + 2 * pair; lag <- lag + 2L
  }
  min(m * nn, m * nn / max(tau, 1e-8))
}

.mr_bayes_summary_table <- function(draws, sigma_draws, rope) {
  terms <- dimnames(draws)[[3L]]
  rows <- lapply(seq_along(terms), function(j) {
    cm <- draws[, , j]; v <- as.numeric(cm)
    h95 <- .mr_hdi(v, 0.95); h89 <- .mr_hdi(v, 0.89)
    et95 <- stats::quantile(v, c(0.025, 0.975), names = FALSE)
    et89 <- stats::quantile(v, c(0.055, 0.945), names = FALSE)
    ess <- .mr_ess(cm)
    data.frame(term = terms[j], median = stats::median(v),
               mean = mean(v), sd = stats::sd(v),
               hdi89_low = h89[1], hdi89_high = h89[2],
               hdi95_low = h95[1], hdi95_high = h95[2],
               et89_low = et89[1], et89_high = et89[2],
               et95_low = et95[1], et95_high = et95[2],
               pd = max(mean(v > 0), mean(v < 0)),
               rope_pct = if (is.null(rope)) NA_real_
                          else mean(v >= rope[1] & v <= rope[2]),
               ess_bulk = ess,
               mcse_mean = if (is.finite(ess) && ess > 0)
                             stats::sd(v) / sqrt(ess) else NA_real_,
               rhat = .mr_split_rhat(cm),
               stringsAsFactors = FALSE)
  })
  out <- do.call(rbind, rows)
  sv <- as.numeric(sigma_draws)
  attr(out, "sigma_median") <- stats::median(sv)
  attr(out, "sigma_hdi95") <- .mr_hdi(sv, 0.95)
  out
}

#' Bayesian linear regression with a declared prior
#'
#' Base-R Gibbs sampler for the independent-prior normal model.
#' `prior` is mandatory: `beta_sd` (scalar, per-coefficient, or named),
#' `sigma_shape` and `sigma_rate` (InvGamma for sigma^2) must all be
#' declared; `beta_mean` defaults to 0 and that is recorded. Unknown
#' prior keys error (a typo never falls back to a default). Weights are
#' precision weights and the offset is carried, as in [mr_fit()].
#' No Bayes factor is computed. ROPE summaries appear only when `rope`
#' is declared. Run [mr_bayes_prior_predictive()] before trusting the
#' prior and [mr_bayes_sensitivity()] after fitting.
#' @param x An OLS `mr_fit` object.
#' @param prior Declared prior list (see Details in the report).
#' @param rope Optional length-2 declared region of practical equivalence.
#' @param chains,iter,warmup MCMC size (per chain).
#' @param seed Seed; the global RNG state is preserved.
#' @return An `mr_bayes` object with draws, summary table (HDI and
#'   equal-tailed 89/95 side by side, pd, ESS, MCSE, split-Rhat) and
#'   diagnostics flags. Rhat > 1.10 or ESS < 100 flags the fit as
#'   not converged (fail-closed: flagged, never silently accepted).
#' @export
mr_bayes <- function(x, prior = NULL, rope = NULL, chains = 4L, iter = 2000L,
                     warmup = 1000L, seed = 123L) {
  d <- .mr_bayes_xy(x)
  pr <- .mr_check_prior(prior, ncol(d$X), colnames(d$X))
  if (!is.null(rope) && (length(rope) != 2L || any(!is.finite(rope)) ||
                         rope[1] >= rope[2]))
    stop("`rope` must be a finite length-2 interval with rope[1] < rope[2].",
         call. = FALSE)
  if (chains < 2L) warning("chains < 2: split-Rhat is unreliable; ",
                           "use at least 4 chains.", call. = FALSE)
  fit <- .mr_gibbs(d$X, d$y, d$w, d$offset, pr, chains, iter, warmup, seed)
  summ <- .mr_bayes_summary_table(fit$draws, fit$sigma_draws, rope)
  pooled <- matrix(fit$draws, nrow = chains * iter,
                   dimnames = list(NULL, colnames(d$X)))
  sigma_pooled <- as.numeric(fit$sigma_draws)
  mu <- pooled %*% t(d$X) + matrix(d$offset, nrow(pooled), length(d$y),
                                   byrow = TRUE)
  loglik <- stats::dnorm(matrix(d$y, nrow(pooled), length(d$y), byrow = TRUE),
                         mean = mu,
                         sd = sigma_pooled / sqrt(matrix(
                           d$w, nrow(pooled), length(d$y), byrow = TRUE)),
                         log = TRUE)
  flags <- character()
  if (any(summ$rhat > 1.10, na.rm = TRUE))
    flags <- c(flags, "split-Rhat > 1.10 for at least one coefficient: NOT converged")
  if (any(summ$ess_bulk < 100, na.rm = TRUE))
    flags <- c(flags, "ESS < 100 for at least one coefficient")
  out <- list(summary = summ, draws = fit$draws,
              sigma_draws = fit$sigma_draws, pooled = pooled,
              sigma_pooled = sigma_pooled, loglik = loglik,
              prior = pr, rope = rope, chains = chains, iter = iter,
              warmup = warmup, X = d$X, y = d$y, w = d$w,
              offset = d$offset, aliased = d$aliased,
              formula = x$formula, n = length(d$y),
              converged = length(flags) == 0L, flags = flags,
              note = paste0("pd is a posterior probability, never converted ",
                            "to a p-value. No Bayes factor computed. ",
                            "Associations conditional on the specification ",
                            "and the declared prior; not by themselves causal."))
  class(out) <- "mr_bayes"
  if (length(flags)) warning(paste(flags, collapse = "; "), call. = FALSE)
  out
}

#' @export
print.mr_bayes <- function(x, ...) {
  cat("multiRegFlow Bayesian linear regression (Gibbs, declared prior)\n")
  cat(" chains:", x$chains, " iter/chain:", x$iter, " n:", x$n,
      " converged:", x$converged, "\n")
  tab <- x$summary[, c("term", "median", "sd", "hdi95_low",
                       "hdi95_high", "pd", "ess_bulk", "rhat")]
  num <- vapply(tab, is.numeric, logical(1))
  tab[num] <- lapply(tab[num], round, 4)
  print(tab, row.names = FALSE)
  cat(" sigma median:", round(attr(x$summary, "sigma_median"), 4), "\n")
  if (length(x$flags)) cat(" FLAGS:", paste(x$flags, collapse = "; "), "\n")
  invisible(x)
}

#' @export
summary.mr_bayes <- function(object, ...) object$summary

#' @export
coef.mr_bayes <- function(object, ...) {
  stats::setNames(object$summary$median, object$summary$term)
}

#' Prior-predictive check (mandatory before trusting a prior)
#'
#' Simulates responses from the declared prior alone on the used design
#' and compares their scale with the observed response. A prior that
#' puts most mass on implausible response values is flagged.
#' @param x An OLS `mr_fit` object.
#' @param prior Declared prior list, as in [mr_bayes()].
#' @param nsim Number of prior draws.
#' @param seed Seed; global RNG preserved.
#' @return An `mr_bayes_prior_predictive` object.
#' @export
mr_bayes_prior_predictive <- function(x, prior = NULL, nsim = 1000L, seed = 123L) {
  d <- .mr_bayes_xy(x)
  pr <- .mr_check_prior(prior, ncol(d$X), colnames(d$X))
  yrep <- .mr_with_seed(seed, {
    beta <- matrix(stats::rnorm(nsim * ncol(d$X),
                                mean = rep(pr$beta_mean, each = nsim),
                                sd = rep(pr$beta_sd, each = nsim)),
                   nrow = nsim)
    sigma <- sqrt(1 / stats::rgamma(nsim, pr$sigma_shape, pr$sigma_rate))
    mu <- beta %*% t(d$X) + matrix(d$offset, nsim, length(d$y), byrow = TRUE)
    mu + stats::rnorm(length(mu), 0,
                      sigma / sqrt(matrix(d$w, nsim, length(d$y),
                                          byrow = TRUE)))
  })
  obs_sd <- stats::sd(d$y); obs_range <- range(d$y)
  rep_sd <- apply(yrep, 1, stats::sd)
  out <- list(
    table = data.frame(
      quantity = c("sd(y)", "mean(y)", "min(y)", "max(y)"),
      observed = c(obs_sd, mean(d$y), obs_range[1], obs_range[2]),
      prior_pred_median = c(stats::median(rep_sd),
                            stats::median(rowMeans(yrep)),
                            stats::median(apply(yrep, 1, min)),
                            stats::median(apply(yrep, 1, max))),
      stringsAsFactors = FALSE),
    prop_sd_gt_5x_observed = mean(rep_sd > 5 * obs_sd),
    prop_outside_10x_range = mean(yrep < obs_range[1] - 10 * obs_sd |
                                  yrep > obs_range[2] + 10 * obs_sd),
    prior = pr, nsim = nsim)
  out$flag <- if (out$prop_sd_gt_5x_observed > 0.5)
    "Prior-predictive sd exceeds 5x the observed sd in most draws: prior is very diffuse on the response scale"
  else "Prior-predictive scale is not grossly incompatible with the observed response"
  class(out) <- "mr_bayes_prior_predictive"
  out
}

#' Posterior predictive check
#'
#' Replicated responses from the posterior; discrepancy statistics with
#' Bayesian predictive p-values (declared as such, not frequentist).
#' @param object An `mr_bayes` object.
#' @param seed Seed; global RNG preserved.
#' @return An `mr_bayes_ppc` object.
#' @export
mr_bayes_ppc <- function(object, seed = 123L) {
  if (!inherits(object, "mr_bayes"))
    stop("`object` must be an mr_bayes object.", call. = FALSE)
  S <- nrow(object$pooled); n <- object$n
  mu <- object$pooled %*% t(object$X) +
    matrix(object$offset, S, n, byrow = TRUE)
  yrep <- .mr_with_seed(seed, mu + stats::rnorm(
    length(mu), 0, object$sigma_pooled /
      sqrt(matrix(object$w, S, n, byrow = TRUE))))
  stats_fun <- function(v) c(mean = mean(v), sd = stats::sd(v),
                             min = min(v), max = max(v),
                             skew = mean((v - mean(v))^3) / stats::sd(v)^3)
  obs <- stats_fun(object$y)
  rep_stats <- t(apply(yrep, 1, stats_fun))
  tbl <- data.frame(statistic = names(obs), observed = unname(obs),
                    rep_median = apply(rep_stats, 2, stats::median),
                    rep_hdi95_low = apply(rep_stats, 2,
                                          function(v) .mr_hdi(v, 0.95)[1]),
                    rep_hdi95_high = apply(rep_stats, 2,
                                           function(v) .mr_hdi(v, 0.95)[2]),
                    bayes_p = vapply(seq_along(obs), function(j)
                      mean(rep_stats[, j] >= obs[j]), numeric(1)),
                    row.names = NULL, stringsAsFactors = FALSE)
  out <- list(table = tbl, yrep_summary = list(
    mean = colMeans(yrep),
    hdi95 = t(apply(yrep, 2, function(v) .mr_hdi(v, 0.95)))),
    y = object$y,
    note = paste0("Bayesian predictive p-values near 0/1 flag misfit of ",
                  "that statistic; they are not frequentist p-values."))
  class(out) <- "mr_bayes_ppc"
  out
}

#' Prior sensitivity by exact refit
#'
#' Refits with `beta_sd` and `sigma_rate` scaled by each factor in
#' `scales` and compares posterior medians and HDI widths with the base
#' fit. Declared refit sensitivity, not priorsense power-scaling.
#' @param x An OLS `mr_fit` object.
#' @param prior Declared prior list, as in [mr_bayes()].
#' @param scales Multiplicative factors applied one at a time.
#' @param iter,warmup,chains,seed Passed to [mr_bayes()].
#' @return An `mr_bayes_sensitivity` object.
#' @export
mr_bayes_sensitivity <- function(x, prior = NULL, scales = c(0.5, 2),
                                 chains = 4L, iter = 1000L, warmup = 500L,
                                 seed = 123L) {
  base <- mr_bayes(x, prior, chains = chains, iter = iter,
                   warmup = warmup, seed = seed)
  variants <- list()
  for (s in scales) {
    p1 <- prior; p1$beta_sd <- prior$beta_sd * s
    variants[[paste0("beta_sd x", s)]] <- mr_bayes(
      x, p1, chains = chains, iter = iter, warmup = warmup, seed = seed)
    p2 <- prior; p2$sigma_rate <- prior$sigma_rate * s
    variants[[paste0("sigma_rate x", s)]] <- mr_bayes(
      x, p2, chains = chains, iter = iter, warmup = warmup, seed = seed)
  }
  rows <- lapply(names(variants), function(nm) {
    v <- variants[[nm]]$summary; b <- base$summary
    data.frame(variant = nm, term = b$term,
               median_base = b$median, median_variant = v$median,
               median_shift_sd = (v$median - b$median) / b$sd,
               width_ratio = (v$hdi95_high - v$hdi95_low) /
                 (b$hdi95_high - b$hdi95_low),
               flag_location = abs((v$median - b$median) / b$sd) > 0.5,
               flag_width = abs(log((v$hdi95_high - v$hdi95_low) /
                                      (b$hdi95_high - b$hdi95_low))) > log(1.5),
               stringsAsFactors = FALSE)
  })
  out <- list(table = do.call(rbind, rows), base = base,
              note = paste0("Exact refits under scaled priors (not ",
                            "priorsense). Flags: median shift > 0.5 ",
                            "posterior sd, or HDI width ratio outside ",
                            "[2/3, 1.5]."))
  class(out) <- "mr_bayes_sensitivity"
  out
}

#' Simulation-based calibration of the Bayesian core
#'
#' Simulates coefficients and sigma from the declared prior, generates
#' responses on the used design, refits, and records the rank of the
#' true value among posterior draws. Uniform ranks support a correctly
#' implemented posterior for this prior/design.
#' @param x An OLS `mr_fit` object (design source).
#' @param prior Declared prior list, as in [mr_bayes()].
#' @param nsim Number of simulations.
#' @param iter,warmup,chains Gibbs size per refit.
#' @param seed Seed; global RNG preserved.
#' @return An `mr_bayes_sbc` object with ranks and a chi-square
#'   uniformity check per coefficient (declared diagnostic).
#' @export
mr_bayes_sbc <- function(x, prior = NULL, nsim = 100L, chains = 2L, iter = 500L,
                         warmup = 250L, seed = 123L) {
  d <- .mr_bayes_xy(x)
  pr <- .mr_check_prior(prior, ncol(d$X), colnames(d$X))
  p <- ncol(d$X)
  ranks <- matrix(NA_integer_, nsim, p, dimnames = list(NULL, colnames(d$X)))
  cover95 <- matrix(NA, nsim, p)
  .mr_with_seed(seed, {
    for (s in seq_len(nsim)) {
      beta_true <- stats::rnorm(p, pr$beta_mean, pr$beta_sd)
      sigma_true <- sqrt(1 / stats::rgamma(1, pr$sigma_shape, pr$sigma_rate))
      y_sim <- d$offset + as.numeric(d$X %*% beta_true) +
        stats::rnorm(length(d$y), 0, sigma_true / sqrt(d$w))
      fit <- .mr_gibbs(d$X, y_sim, d$w, d$offset, pr, chains, iter,
                       warmup, seed = seed + s)
      pooled <- matrix(fit$draws, nrow = chains * iter)
      for (j in seq_len(p)) {
        ranks[s, j] <- sum(pooled[, j] < beta_true[j])
        h <- .mr_hdi(pooled[, j], 0.95)
        cover95[s, j] <- beta_true[j] >= h[1] && beta_true[j] <= h[2]
      }
    }
  })
  max_rank <- chains * iter
  tbl <- do.call(rbind, lapply(seq_len(p), function(j) {
    bins <- cut(ranks[, j] / max_rank, breaks = seq(0, 1, length.out = 11),
                include.lowest = TRUE)
    counts <- as.numeric(table(bins))
    chi <- sum((counts - nsim / 10)^2 / (nsim / 10))
    data.frame(term = colnames(d$X)[j],
               coverage95 = mean(cover95[, j]),
               mcse_coverage = sqrt(mean(cover95[, j]) *
                                      (1 - mean(cover95[, j])) / nsim),
               chi_square_uniform = chi,
               p_uniform = stats::pchisq(chi, 9, lower.tail = FALSE),
               stringsAsFactors = FALSE)
  }))
  out <- list(table = tbl, ranks = ranks, max_rank = max_rank, nsim = nsim,
              note = paste0("Ranks should be uniform; coverage95 should be ",
                            "near 0.95 within MCSE. Small nsim gives a ",
                            "coarse check, declared."))
  class(out) <- "mr_bayes_sbc"
  out
}

.mr_psis_loo <- function(loglik) {
  S <- nrow(loglik); n <- ncol(loglik)
  elpd_i <- numeric(n); k_i <- numeric(n); pit_i <- numeric(n)
  for (i in seq_len(n)) {
    ll <- loglik[, i]
    # log importance ratios for LOO: -ll, stabilised
    lr <- -ll - max(-ll)
    r <- exp(lr)
    ord <- order(r)
    M <- min(S %/% 5L, ceiling(3 * sqrt(S)))  # tail size (Vehtari et al.)
    M <- max(M, 5L)
    tail_idx <- ord[(S - M + 1L):S]
    threshold <- r[ord[S - M]]
    exceed <- r[tail_idx] - threshold
    k_hat <- 0; sigma_hat <- mean(exceed)
    if (all(exceed > 0) && stats::sd(exceed) > 0) {
      nll <- function(par) {
        k <- par[1]; sg <- exp(par[2])
        if (any(1 + k * exceed / sg <= 0)) return(1e10)
        if (abs(k) < 1e-6) return(M * log(sg) + sum(exceed) / sg)
        M * log(sg) + (1 + 1 / k) * sum(log1p(k * exceed / sg))
      }
      opt <- tryCatch(stats::optim(c(0.1, log(max(sigma_hat, 1e-12))), nll,
                                   method = "Nelder-Mead"),
                      error = function(e) NULL)
      if (!is.null(opt)) { k_hat <- opt$par[1]; sigma_hat <- exp(opt$par[2]) }
    }
    # smoothed tail: expected order statistics of fitted GPD
    probs <- (seq_len(M) - 0.5) / M
    smoothed <- if (abs(k_hat) < 1e-6) threshold - sigma_hat * log(1 - probs)
                else threshold + sigma_hat / k_hat *
                       ((1 - probs)^(-k_hat) - 1)
    r_smooth <- r
    r_smooth[tail_idx] <- smoothed
    r_smooth <- pmin(r_smooth, S^(3/4) * mean(r_smooth))
    # elpd_i = log( sum(r_smooth * exp(ll)) / sum(r_smooth) ), stabilised
    a <- ll + log(r_smooth)
    m <- max(a)
    elpd_i[i] <- m + log(sum(exp(a - m))) - log(sum(r_smooth))
    k_i[i] <- k_hat
  }
  list(elpd_i = elpd_i, k = k_i)
}

#' PSIS-LOO for a Bayesian fit
#'
#' Pareto-smoothed importance-sampling leave-one-out cross-validation
#' from the stored log-likelihood. Pareto k bands: < 0.5 good,
#' 0.5-0.7 ok, 0.7-1 unreliable, > 1 very bad. No automatic switch to
#' another method: unreliable k is flagged, declared.
#' @param object An `mr_bayes` object.
#' @return An `mr_bayes_loo` object.
#' @export
mr_bayes_loo <- function(object) {
  if (!inherits(object, "mr_bayes"))
    stop("`object` must be an mr_bayes object.", call. = FALSE)
  psis <- .mr_psis_loo(object$loglik)
  lpd_i <- apply(object$loglik, 2, function(ll) {
    m <- max(ll); m + log(mean(exp(ll - m)))
  })
  elpd <- sum(psis$elpd_i)
  out <- list(elpd_loo = elpd,
              se_elpd = sqrt(object$n * stats::var(psis$elpd_i)),
              p_loo = sum(lpd_i - psis$elpd_i),
              looic = -2 * elpd,
              pointwise = data.frame(obs = seq_len(object$n),
                                     elpd_i = psis$elpd_i,
                                     pareto_k = psis$k,
                                     k_band = cut(psis$k,
                                       c(-Inf, 0.5, 0.7, 1, Inf),
                                       labels = c("good", "ok",
                                                  "unreliable",
                                                  "very bad"))),
              note = paste0("PSIS-LOO; k > 0.7 observations make the ",
                            "estimate unreliable (flagged, no automatic ",
                            "method switch)."))
  class(out) <- "mr_bayes_loo"
  if (any(psis$k > 0.7))
    warning(sum(psis$k > 0.7), " observation(s) with Pareto k > 0.7: ",
            "PSIS-LOO unreliable for them.", call. = FALSE)
  out
}

.mr_simplex_weights <- function(objective, k) {
  # Maximise objective(w) over the simplex by subset enumeration with
  # equality-constrained Newton steps; k is small (models).
  scale <- max(abs(objective$value(rep(1 / k, k))), 1e-12)
  raw <- objective
  objective <- list(value = function(w) raw$value(w) / scale,
                    grad = function(w) raw$grad(w) / scale)
  best <- list(value = -Inf, w = rep(1 / k, k))
  subsets <- unlist(lapply(seq_len(k), function(s)
    utils::combn(k, s, simplify = FALSE)), recursive = FALSE)
  for (idx in subsets) {
    w <- rep(0, k); w[idx] <- 1 / length(idx)
    t <- 0.5
    for (step in seq_len(1000L)) {
      g <- objective$grad(w)
      improved <- FALSE
      for (bt in seq_len(50L)) {
        cand <- w + t * g
        cand[-idx] <- 0
        cand <- .mr_project_simplex(cand, idx)
        if (objective$value(cand) > objective$value(w) + 1e-14) {
          w <- cand; improved <- TRUE; t <- min(t * 1.5, 10); break
        }
        t <- t / 2
      }
      if (!improved) break
    }
    val <- objective$value(w)
    if (val > best$value) best <- list(value = val, w = w)
  }
  best$w / sum(best$w)
}

.mr_project_simplex <- function(v, idx = seq_along(v)) {
  u <- sort(v[idx], decreasing = TRUE)
  css <- cumsum(u)
  rho <- max(which(u - (css - 1) / seq_along(u) > 0))
  theta <- (css[rho] - 1) / rho
  out <- numeric(length(v))
  out[idx] <- pmax(v[idx] - theta, 0)
  out
}

#' Compare Bayesian fits by PSIS-LOO and stacking
#'
#' ELPD differences with standard errors from pointwise contributions,
#' plus stacking weights (simplex, predictive densities from LOO).
#' No Bayes factors. Models must share the same response observations.
#' @param models Named list of `mr_bayes` objects.
#' @return An `mr_bayes_compare` object.
#' @export
mr_bayes_compare <- function(models) {
  if (!is.list(models) || length(models) < 2L ||
      !all(vapply(models, inherits, logical(1), "mr_bayes")))
    stop("`models` must be a list of at least two mr_bayes objects.",
         call. = FALSE)
  if (is.null(names(models)) || any(names(models) == ""))
    names(models) <- paste0("model", seq_along(models))
  ns <- vapply(models, function(m) m$n, integer(1))
  if (length(unique(ns)) != 1L ||
      !all(vapply(models[-1], function(m)
        isTRUE(all.equal(m$y, models[[1]]$y)), logical(1))))
    stop("All models must share the same response observations ",
         "(identical y, not merely the same n).", call. = FALSE)
  loos <- lapply(models, function(m) suppressWarnings(mr_bayes_loo(m)))
  elpd <- vapply(loos, function(z) z$elpd_loo, numeric(1))
  best <- which.max(elpd)
  pointwise <- do.call(cbind, lapply(loos, function(z) z$pointwise$elpd_i))
  colnames(pointwise) <- names(models)
  tbl <- do.call(rbind, lapply(seq_along(models), function(j) {
    d <- pointwise[, j] - pointwise[, best]
    data.frame(model = names(models)[j], elpd_loo = elpd[j],
               se_elpd = loos[[j]]$se_elpd,
               elpd_diff = elpd[j] - elpd[best],
               se_diff = sqrt(ns[1] * stats::var(d)),
               p_loo = loos[[j]]$p_loo,
               max_pareto_k = max(loos[[j]]$pointwise$pareto_k),
               stringsAsFactors = FALSE)
  }))
  # stacking on LOO predictive densities exp(elpd_i)
  logp <- pointwise
  objective <- list(
    value = function(w) {
      m <- apply(logp, 1, max)
      sum(m + log(as.numeric(exp(logp - m) %*% w)))
    },
    grad = function(w) {
      m <- apply(logp, 1, max)
      P <- exp(logp - m)
      as.numeric(crossprod(P, 1 / as.numeric(P %*% w)))
    })
  w_stack <- .mr_simplex_weights(objective, length(models))
  tbl$stacking_weight <- w_stack
  out <- list(table = tbl, pointwise_elpd = pointwise,
              note = paste0("ELPD differences with SEs; stacking weights ",
                            "maximise LOO log predictive density on the ",
                            "simplex. No Bayes factors."))
  class(out) <- "mr_bayes_compare"
  out
}

#' Bayesian fit via brms (optional guarded backend)
#'
#' brms lives in Suggests, never Imports. Priors must be declared
#' explicitly (no brms default prior is accepted silently), and MCMC
#' diagnostics are checked fail-closed (Rhat > 1.10 or ESS < 100
#' flags the fit).
#' @param x An OLS `mr_fit` object (formula/data source).
#' @param prior Declared brms prior (e.g. from `brms::set_prior()`).
#' @param chains,iter,warmup,seed Passed to `brms::brm()`.
#' @param ... Further `brms::brm()` arguments.
#' @return An `mr_bayes_brms` object wrapping the brms fit.
#' @export
mr_bayes_brms <- function(x, prior, chains = 4L, iter = 2000L,
                          warmup = 1000L, seed = 123L, ...) {
  .mr_assert_fit(x)
  if (missing(prior) || is.null(prior))
    stop("`prior` is mandatory: declare brms priors explicitly; ",
         "the brms default prior is not accepted silently.", call. = FALSE)
  .mr_require("brms", "for the brms backend (Suggests, never Imports)")
  d <- .mr_used_data(x)
  args <- list(formula = x$formula, data = d, prior = prior,
               chains = chains, iter = iter, warmup = warmup, seed = seed)
  if (!is.null(x$weights_used)) args$weights <- x$weights_used
  fit <- do.call(brms::brm, c(args, list(...)))
  summ <- summary(fit)$fixed
  flags <- character()
  if ("Rhat" %in% colnames(summ) && any(summ[, "Rhat"] > 1.10, na.rm = TRUE))
    flags <- c(flags, "Rhat > 1.10: NOT converged")
  if ("Bulk_ESS" %in% colnames(summ) &&
      any(summ[, "Bulk_ESS"] < 100, na.rm = TRUE))
    flags <- c(flags, "Bulk ESS < 100")
  out <- list(fit = fit, summary_fixed = summ, flags = flags,
              converged = length(flags) == 0L, prior = prior)
  class(out) <- "mr_bayes_brms"
  if (length(flags)) warning(paste(flags, collapse = "; "), call. = FALSE)
  out
}

# --- tidy/glance/print for Fase 4 bayesian classes -------------------------

#' @export
tidy.mr_bayes <- function(x, ...) .mr_tib(x$summary, note = x$note)
#' @export
glance.mr_bayes <- function(x, ...) .mr_tib(data.frame(
  n = x$n, chains = x$chains, iter = x$iter,
  sigma_median = attr(x$summary, "sigma_median"),
  max_rhat = max(x$summary$rhat), min_ess = min(x$summary$ess_bulk),
  converged = x$converged, stringsAsFactors = FALSE))
#' @export
tidy.mr_bayes_prior_predictive <- function(x, ...)
  .mr_tib(x$table, note = x$flag)
#' @export
glance.mr_bayes_prior_predictive <- function(x, ...) .mr_tib(data.frame(
  nsim = x$nsim, prop_sd_gt_5x_observed = x$prop_sd_gt_5x_observed,
  prop_outside_10x_range = x$prop_outside_10x_range,
  stringsAsFactors = FALSE))
#' @export
tidy.mr_bayes_ppc <- function(x, ...) .mr_tib(x$table, note = x$note)
#' @export
glance.mr_bayes_ppc <- function(x, ...) .mr_tib(data.frame(
  n_statistics = nrow(x$table),
  min_bayes_p = min(x$table$bayes_p), max_bayes_p = max(x$table$bayes_p),
  stringsAsFactors = FALSE))
#' @export
tidy.mr_bayes_sensitivity <- function(x, ...) .mr_tib(x$table, note = x$note)
#' @export
glance.mr_bayes_sensitivity <- function(x, ...) .mr_tib(data.frame(
  n_variants = length(unique(x$table$variant)),
  any_flag = any(x$table$flag_location | x$table$flag_width),
  stringsAsFactors = FALSE))
#' @export
tidy.mr_bayes_sbc <- function(x, ...) .mr_tib(x$table, note = x$note)
#' @export
glance.mr_bayes_sbc <- function(x, ...) .mr_tib(data.frame(
  nsim = x$nsim, min_coverage95 = min(x$table$coverage95),
  max_coverage95 = max(x$table$coverage95), stringsAsFactors = FALSE))
#' @export
tidy.mr_bayes_loo <- function(x, ...) .mr_tib(x$pointwise, note = x$note)
#' @export
glance.mr_bayes_loo <- function(x, ...) .mr_tib(data.frame(
  elpd_loo = x$elpd_loo, se_elpd = x$se_elpd, p_loo = x$p_loo,
  looic = x$looic, max_pareto_k = max(x$pointwise$pareto_k),
  n_k_gt_0.7 = sum(x$pointwise$pareto_k > 0.7),
  stringsAsFactors = FALSE))
#' @export
tidy.mr_bayes_compare <- function(x, ...) .mr_tib(x$table, note = x$note)
#' @export
glance.mr_bayes_compare <- function(x, ...) .mr_tib(data.frame(
  n_models = nrow(x$table),
  best_model = x$table$model[which.max(x$table$elpd_loo)],
  stringsAsFactors = FALSE))
#' @export
print.mr_bayes_prior_predictive <- function(x, ...) {
  cat("Prior-predictive check\n"); print(x$table, row.names = FALSE)
  cat(x$flag, "\n"); invisible(x)
}
#' @export
print.mr_bayes_ppc <- function(x, ...) {
  cat("Posterior predictive check\n"); print(x$table, row.names = FALSE)
  invisible(x)
}
#' @export
print.mr_bayes_loo <- function(x, ...) {
  cat(sprintf("PSIS-LOO elpd = %.2f (SE %.2f), p_loo = %.2f, looic = %.2f, max k = %.2f\n",
              x$elpd_loo, x$se_elpd, x$p_loo, x$looic,
              max(x$pointwise$pareto_k)))
  invisible(x)
}
#' @export
print.mr_bayes_compare <- function(x, ...) {
  cat("Bayesian model comparison (PSIS-LOO + stacking, no Bayes factors)\n")
  print(x$table, row.names = FALSE); invisible(x)
}
#' @export
tidy.mr_bayes_brms <- function(x, ...) {
  s <- as.data.frame(x$summary_fixed)
  .mr_tib(data.frame(term = rownames(s), s, row.names = NULL,
                     check.names = FALSE),
          note = "brms backend summary; declared prior mandatory.")
}
#' @export
glance.mr_bayes_brms <- function(x, ...) .mr_tib(data.frame(
  converged = x$converged, n_terms = nrow(x$summary_fixed),
  stringsAsFactors = FALSE))
#' @export
print.mr_bayes_brms <- function(x, ...) {
  cat("multiRegFlow Bayesian fit (brms backend, declared prior)\n")
  print(x$summary_fixed)
  if (length(x$flags)) cat("FLAGS:", paste(x$flags, collapse = "; "), "\n")
  invisible(x)
}
