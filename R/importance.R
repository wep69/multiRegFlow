#' Variable importance for multiple regression
#'
#' Provides standardized coefficients, coefficient-level partial R-squared and
#' term-level semi-partial R-squared without optional packages. LMG relative
#' importance and additive SHAP are delegated to specialized packages.
#'
#' @param x An OLS `mr_fit` object.
#' @param method "standardized", "partial_r2", "semi_partial_r2", "lmg", or "shap".
#' @param ... Additional arguments passed to the backend.
#' @return A method-specific importance object.
#' @export
mr_importance <- function(x,
                          method = c("standardized", "partial_r2",
                                     "semi_partial_r2", "lmg", "shap"), ...) {
  .mr_assert_fit(x)
  if (x$engine != "ols") stop("mr_importance() currently targets OLS fits.", call. = FALSE)
  method <- match.arg(method)
  m <- x$model
  if (method == "standardized") {
    mf <- stats::model.frame(m)
    y <- stats::model.response(mf)
    X <- mf[-1]; X <- X[, !names(X) %in% c("(weights)", "(offset)"), drop = FALSE]
    ok <- vapply(X, is.numeric, logical(1))
    if (!any(ok)) stop("No numeric predictors available for standardized coefficients.", call. = FALSE)
    w <- stats::weights(m); if (is.null(w)) w <- rep(1, length(y))
    wsd <- function(z) sqrt(sum(w * (z - stats::weighted.mean(z, w))^2) / sum(w))
    sdy <- wsd(y); cf <- stats::coef(m)
    ans <- lapply(names(X), function(nm) {
      if (!is.numeric(X[[nm]]) || !nm %in% names(cf))
        return(data.frame(term = nm, standardized_beta = NA_real_,
          note = "not a single numeric coefficient (factor/interaction/transform); use partial/semi-partial R2 per term"))
      data.frame(term = nm, standardized_beta = unname(cf[nm]) * wsd(X[[nm]]) / sdy,
                 note = "")
    })
    return(structure(do.call(rbind, ans),
                     class = c("mr_importance", "data.frame"),
                     method = method))
  }
  if (method == "partial_r2") {
    tab <- summary(m)$coefficients
    tab <- tab[rownames(tab) != "(Intercept)", , drop = FALSE]
    tval <- tab[, "t value"]
    df <- stats::df.residual(m)
    return(structure(data.frame(term = rownames(tab),
                      partial_R2 = tval^2 / (tval^2 + df),
                      row.names = NULL),
                     class = c("mr_importance", "data.frame"),
                     method = method))
  }
  if (method == "semi_partial_r2") {
    dr <- stats::drop1(m, test = "none")
    dr <- dr[rownames(dr) != "<none>", , drop = FALSE]
    w <- stats::weights(m); if (is.null(w)) w <- rep(1, length(stats::residuals(m)))
    rss_full <- sum(w * stats::residuals(m)^2)
    y <- stats::model.response(stats::model.frame(m))
    sst <- sum(w * (y - stats::weighted.mean(y, w))^2)
    rss_col <- if ("RSS" %in% names(dr)) "RSS" else stop("Could not obtain reduced-model RSS.", call. = FALSE)
    sr2 <- (dr[[rss_col]] - rss_full) / sst
    return(structure(data.frame(term = rownames(dr), semi_partial_R2 = pmax(sr2, 0),
                      row.names = NULL),
                     class = c("mr_importance", "data.frame"),
                     method = method))
  }
  if (method == "lmg") {
    .mr_require("relaimpo", "for LMG relative importance")
    return(relaimpo::calc.relimp(m, type = "lmg", rela = TRUE, ...))
  }
  .mr_require("kernelshap", "for SHAP values")
  X <- stats::model.frame(m)[-1]; X <- X[, !names(X) %in% c("(weights)", "(offset)"), drop = FALSE]
  kernelshap::additive_shap(m, X = X, ...)
}

#' Average marginal effects or slopes
#'
#' Uses `marginaleffects` when available. Effects are intentionally kept
#' separate from coefficient tables because the two answer different questions,
#' particularly for interactions and nonlinear specifications.
#'
#' @param x An `mr_fit` object.
#' @param variables Optional variables passed to `marginaleffects::avg_slopes()`.
#' @param ... Additional arguments.
#' @return A marginaleffects object.
#' @export
mr_effects <- function(x, variables = NULL, ...) {
  .mr_assert_fit(x)
  .mr_require("marginaleffects", "for average slopes")
  marginaleffects::avg_slopes(x$model, variables = variables, ...)
}
