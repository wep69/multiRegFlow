#' Quantile regression sensitivity analysis
#'
#' Fits the same scientific specification at one or more conditional quantiles.
#' This is useful when associations differ between low-response, median and
#' high-response conditions rather than only at the conditional mean.
#'
#' @param x An OLS `mr_fit` object used for formula and data.
#' @param tau Numeric vector of quantiles strictly between zero and one.
#' @param ... Additional arguments passed to `quantreg::rq()`.
#' @return An `mr_quantile` object.
#' @export
mr_quantile <- function(x, tau = c(0.1, 0.25, 0.5, 0.75, 0.9), ...) {
  .mr_assert_fit(x)
  .mr_require("quantreg", "for quantile regression")
  if (any(!is.finite(tau)) || any(tau <= 0 | tau >= 1)) {
    stop("`tau` must contain quantiles strictly between 0 and 1.", call. = FALSE)
  }
  fit <- do.call(quantreg::rq, c(list(formula = x$formula,
                      data = .mr_used_data(x), tau = tau,
                      weights = x$weights_used), list(...)))
  if (!is.null(x$offset_used)) warning("Offset in the OLS fit is not carried into mr_quantile(); declared.", call. = FALSE)
  structure(list(model = fit, tau = tau, formula = x$formula, data = .mr_used_data(x)),
            class = "mr_quantile")
}

#' Kernel regression sensitivity analysis
#'
#' Uses data-driven bandwidth selection from package `np`. It is intended for
#' genuine nonlinear conditional-mean exploration, particularly when the
#' functional form is uncertain. It should not automatically replace a
#' scientifically interpretable linear model.
#'
#' @param x An OLS `mr_fit` object used for formula and data.
#' @param ... Additional arguments passed to `np::npregbw()`.
#' @return An `mr_kernel` object.
#' @export
mr_kernel <- function(x, ...) {
  .mr_assert_fit(x)
  .mr_require("np", "for kernel regression")
  if (!is.null(x$weights_used) || !is.null(x$offset_used))
    stop("Kernel sensitivity does not support weights/offset; declared, not ignored.", call. = FALSE)
  d_np <- .mr_used_data(x)
  f_np <- x$formula
  bw <- np::npregbw(formula = f_np, data = d_np, ...)
  fit <- np::npreg(bws = bw)
  structure(list(model = fit, bandwidth = bw, formula = x$formula, data = d_np),
            class = "mr_kernel")
}

#' @export
print.mr_quantile <- function(x, ...) {
  cat("multiRegFlow quantile sensitivity analysis\n Tau:",
      paste(x$tau, collapse = ", "), "\n")
  invisible(x)
}

#' @export
print.mr_kernel <- function(x, ...) {
  cat("multiRegFlow kernel regression sensitivity analysis\n")
  print(x$bandwidth)
  invisible(x)
}

#' @export
coef.mr_quantile <- function(object, ...) object$model$coefficients
#' @export
predict.mr_quantile <- function(object, newdata = NULL, tau = NULL, ...) {
  if (is.null(newdata)) newdata <- object$data
  pr <- stats::predict(object$model, newdata = newdata, ...)
  if (is.matrix(pr)) colnames(pr) <- paste0("tau=", object$tau)
  pr
}
#' @export
summary.mr_quantile <- function(object, ...) summary(object$model, ...)
#' @export
coef.mr_kernel <- function(object, ...) {
  warning("Kernel regression has no coefficients; returning NULL declared.", call. = FALSE)
  NULL
}
#' @export
predict.mr_kernel <- function(object, newdata = NULL, ...) {
  if (is.null(newdata)) newdata <- object$data
  as.numeric(stats::predict(object$model, newdata = newdata, ...))
}
#' @export
coef.mr_selection <- function(object, ...) {
  if (object$method %in% c("aic", "bic")) return(stats::coef(object$model, ...))
  if (object$method == "best_subset")
    return(stats::coef(object$model, id = object$best_by_bic, ...))
  if (!is.null(object$coefficients)) return(object$coefficients)
  warning("No coefficients for method '", object$method, "'; declared.", call. = FALSE)
  NULL
}
#' @export
predict.mr_selection <- function(object, newdata = NULL, ...) {
  if (object$method %in% c("aic", "bic"))
    return(as.numeric(stats::predict(object$model, newdata = newdata, ...)))
  stop("predict() not available for selection method '", object$method,
       "'; refit the selected specification with mr_fit().", call. = FALSE)
}
#' @export
summary.mr_selection <- function(object, ...) {
  if (object$method %in% c("aic", "bic")) return(summary(object$model, ...))
  object[c("method", "selected", "post_selection_note")]
}
#' @export
coef.mr_regularization <- function(object, ...) object$coefficients
#' @export
predict.mr_regularization <- function(object, newx = NULL, ...) {
  if (is.null(newx)) stop("Supply `newx` (model matrix without intercept).", call. = FALSE)
  s <- if (object$lambda_rule == "min") "lambda.min" else "lambda.1se"
  as.numeric(stats::predict(object$model, newx = newx, s = s, ...))
}
#' @export
summary.mr_regularization <- function(object, ...)
  object[c("method", "alpha", "lambda_rule", "lambda_min", "lambda_1se", "selected")]
