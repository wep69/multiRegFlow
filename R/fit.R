#' Fit a guided multiple-regression model
#'
#' The refit contract: `weights`, `subset` and `offset` are recorded in the
#' object (used row positions, weights/offsets aligned to them) and carried
#' by every downstream refit. The formula environment is preserved.
#' @param formula Model formula; transformed responses (e.g. `log(y)`) work.
#' @param data A data frame.
#' @param goal "explanation" or "prediction".
#' @param engine "ols", "robust", "quantile", "kernel", or "gam".
#' @param tau Quantile for `engine = "quantile"`.
#' @param weights Case weights: vector, column name, or one-sided formula.
#' @param subset Logical or index vector selecting rows of `data`.
#' @param offset Offset: vector, column name, or formula.
#' @param ... Backend arguments.
#' @return An `mr_fit` object.
#' @export
mr_fit <- function(formula, data, goal = c("explanation", "prediction"),
                   engine = c("ols", "robust", "quantile", "kernel", "gam"),
                   tau = 0.5, weights = NULL, subset = NULL, offset = NULL, ...) {
  goal <- match.arg(goal); engine <- match.arg(engine)
  if (!inherits(formula, "formula")) stop("`formula` must be a formula.", call. = FALSE)
  if (!is.data.frame(data)) stop("`data` must be a data frame.", call. = FALSE)
  backend_args <- list(...)
  for (nm in c("weights", "subset", "offset")) if (nm %in% names(backend_args)) {
    if (!is.null(get(nm))) stop("Supply `", nm, "` once.", call. = FALSE)
    assign(nm, backend_args[[nm]]); backend_args[[nm]] <- NULL
  }
  response <- all.vars(formula)[1L]
  if (!response %in% names(data)) stop("The response variable was not found in `data`.", call. = FALSE)
  if (!is.numeric(data[[response]])) stop("multiRegFlow currently supports numeric responses.", call. = FALSE)
  if (engine == "quantile" && (any(!is.finite(tau)) || any(tau <= 0 | tau >= 1)))
    stop("`tau` must contain quantiles strictly between 0 and 1.", call. = FALSE)
  n0 <- nrow(data)
  w_full <- .mr_resolve_vector(weights, data, "weights")
  o_full <- .mr_resolve_vector(offset, data, "offset")
  if (!is.null(w_full) && (!is.numeric(w_full) || length(w_full) != n0 || anyNA(w_full) || any(w_full < 0)))
    stop("`weights` must be non-negative numeric, one per row of `data`.", call. = FALSE)
  if (!is.null(o_full) && (!is.numeric(o_full) || length(o_full) != n0 || anyNA(o_full)))
    stop("`offset` must be numeric, one per row of `data`.", call. = FALSE)
  if (is.null(subset)) rows <- seq_len(n0)
  else if (is.logical(subset)) {
    if (length(subset) != n0) stop("Logical `subset` must have one value per row.", call. = FALSE)
    rows <- which(subset %in% TRUE)
  } else if (is.numeric(subset)) {
    rows <- if (all(subset < 0)) setdiff(seq_len(n0), abs(subset)) else subset
    if (any(rows < 1 | rows > n0)) stop("`subset` index out of range.", call. = FALSE)
  } else stop("`subset` must be logical or an index vector.", call. = FALSE)
  if (engine == "kernel" && (!is.null(w_full) || !is.null(o_full)))
    stop("Kernel engine does not support `weights`/`offset`; declared, not ignored.", call. = FALSE)
  d_fit <- data[rows, , drop = FALSE]
  w_fit <- if (!is.null(w_full)) w_full[rows] else NULL
  o_fit <- if (!is.null(o_full)) o_full[rows] else NULL
  f_fit <- formula
  call_backend <- function(fun, extra = list(), f = f_fit) {
    a <- c(list(formula = f, data = d_fit), extra, backend_args)
    if (!is.null(w_fit) && !"weights" %in% names(a)) a$weights <- w_fit
    if (!is.null(o_fit) && !"offset" %in% names(a)) a$offset <- o_fit
    do.call(fun, a)
  }
  model <- switch(engine,
    ols = call_backend(stats::lm),
    robust = { .mr_require("robustbase", "for robust regression"); call_backend(robustbase::lmrob) },
    quantile = { .mr_require("quantreg", "for quantile regression"); call_backend(quantreg::rq, list(tau = tau)) },
    kernel = { .mr_require("np", "for kernel regression")
               bw <- do.call(np::npregbw, c(list(formula = f_fit, data = d_fit), backend_args))
               np::npreg(bws = bw) },
    gam = { .mr_require("mgcv", "for generalized additive models")
            env_gam <- new.env(parent = environment(f_fit))
            env_gam$s <- mgcv::s; env_gam$te <- mgcv::te; env_gam$ti <- mgcv::ti; env_gam$t2 <- mgcv::t2
            f_gam <- f_fit; environment(f_gam) <- env_gam
            call_backend(mgcv::gam, f = f_gam) })
  mf <- tryCatch(stats::model.frame(model), error = function(e) NULL)
  used_rows <- rows
  if (!is.null(mf) && is.data.frame(mf)) {
    na_act <- attr(mf, "na.action")
    if (!is.null(na_act)) used_rows <- rows[-as.integer(na_act)]
  }
  predictors <- tryCatch(attr(stats::terms(model), "term.labels"), error = function(e) NULL)
  if (is.null(predictors) || !length(predictors)) predictors <- setdiff(all.vars(formula), response)
  out <- list(call = match.call(), formula = formula, data = data, goal = goal,
              engine = engine, model = model, tau = tau, backend_args = backend_args,
              n = length(used_rows), response = response,
              response_expr = paste(deparse(formula[[2L]]), collapse = " "),
              predictors = predictors, used_rows = used_rows,
              weights_used = if (!is.null(w_full)) w_full[used_rows] else NULL,
              offset_used = if (!is.null(o_full)) o_full[used_rows] else NULL,
              subset_rows = rows)
  class(out) <- "mr_fit"; out
}
#' @export
print.mr_fit <- function(x, ...) {
  cat("multiRegFlow model\n Engine:", x$engine, "\n Goal:", x$goal,
      "\n Formula:", paste(deparse(x$formula), collapse = " "),
      "\n Complete observations:", x$n, "\n")
  if (!is.null(x$weights_used)) cat(" Weighted fit (weights carried in refits)\n")
  if (!is.null(x$offset_used)) cat(" Offset present (carried in refits)\n")
  invisible(x)
}
#' @export
summary.mr_fit <- function(object, ...) {
  .mr_assert_fit(object); s <- summary(object$model, ...)
  attr(s, "multiRegFlow_goal") <- object$goal; s
}
#' @export
coef.mr_fit <- function(object, ...) { .mr_assert_fit(object); stats::coef(object$model, ...) }
#' @export
predict.mr_fit <- function(object, newdata = NULL, ...) {
  .mr_assert_fit(object)
  if (is.null(newdata)) {
    newdata <- .mr_used_data(object)
    if (!is.null(object$offset_used) && !"offset_new" %in% names(list(...)))
      return(.mr_engine_predict(object, newdata = newdata,
                                offset_new = object$offset_used, ...))
  }
  .mr_engine_predict(object, newdata = newdata, ...)
}
#' @export
plot.mr_fit <- function(x, ...) {
  .mr_assert_fit(x); p <- autoplot(x, ...); print(p); invisible(p)
}
