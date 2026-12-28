#' @importFrom ggplot2 aes ggplot
#' @importFrom tibble tibble
#' @importFrom tinytable format_tt save_tt tt
NULL

#' Convert a multiRegFlow result to a tibble
#'
#' Re-exported from tibble so `as_tibble()` works after
#' `library(multiRegFlow)` alone; methods delegate to [tidy()].
#' @name as_tibble
#' @importFrom tibble as_tibble
#' @export
NULL

# Fase 2: tidy/glance (broom convention, own generics) and a single
# tinytable renderer. Tables are built from the same objects the inference
# functions return -- never re-derived from a backend -- so a table can
# never disagree with mr_inference()/mr_compare()/mr_diagnose().

#' Tidy a multiRegFlow result
#'
#' One row per estimable unit (coefficient, term, diagnostic test, metric).
#' @param x A multiRegFlow result object.
#' @param ... Method arguments (e.g. `vcov`, `cluster`, `conf` for
#'   `mr_fit`; `component` where a result has several tables).
#' @return A tibble.
#' @export
tidy <- function(x, ...) UseMethod("tidy")

#' Glance at a multiRegFlow result
#'
#' Exactly one row summarising the result.
#' @param x A multiRegFlow result object.
#' @param ... Method arguments.
#' @return A one-row tibble.
#' @export
glance <- function(x, ...) UseMethod("glance")

#' @export
tidy.default <- function(x, ...)
  stop("No tidy() method for class ", paste(class(x), collapse = "/"),
       "; supported: mr_fit, mr_inference, mr_diagnostics, mr_collinearity, ",
       "mr_influence, mr_bootstrap, mr_validation, mr_comparison, ",
       "mr_selection, mr_regularization, mr_quantile, mr_kernel, ",
       "mr_importance, mr_recommendations.", call. = FALSE)

#' @export
glance.default <- function(x, ...)
  stop("No glance() method for class ", paste(class(x), collapse = "/"), ".",
       call. = FALSE)

.mr_tib <- function(df, note = NULL) {
  out <- tibble::as_tibble(as.data.frame(df, stringsAsFactors = FALSE))
  attr(out, "n_na") <- sum(is.na(out))
  if (!is.null(note)) attr(out, "note") <- note
  out
}

.mr_component <- function(component, choices) {
  component <- match.arg(component, choices)
  component
}

# --- mr_fit -----------------------------------------------------------------

#' @export
tidy.mr_fit <- function(x, vcov = "classical", cluster = NULL, conf = 0.95, ...) {
  if (identical(x$engine, "ols"))
    return(.mr_tib(mr_inference(x, vcov = vcov, cluster = cluster, conf = conf),
      note = paste0("Covariance: ", vcov, ". Associations conditional on the ",
                    "specification; not by themselves causal.")))
  cf <- tryCatch(stats::coef(x$model), error = function(e) NULL)
  if (is.null(cf) || !length(cf))
    return(.mr_tib(data.frame(term = character(), estimate = numeric()),
      note = paste0("Engine '", x$engine, "' exposes no coefficients; ",
                    "uncertainty not computed (declared absence).")))
  .mr_tib(data.frame(term = names(cf), estimate = unname(cf),
                     std_error = NA_real_, statistic = NA_real_,
                     p_value = NA_real_, conf_low = NA_real_,
                     conf_high = NA_real_, row.names = NULL),
    note = paste0("Engine '", x$engine, "': point estimates only; standard ",
                  "errors/intervals not computed by tidy() (declared absence, ",
                  "not zero uncertainty)."))
}

#' @export
glance.mr_fit <- function(x, ...) {
  dg <- if (identical(x$engine, "ols")) mr_diagnose(x)$fit else NULL
  getv <- function(nm) if (!is.null(dg) && nm %in% names(dg)) unname(dg[nm]) else NA_real_
  .mr_tib(data.frame(
    engine = x$engine, goal = x$goal, response = x$response_expr, n = x$n,
    n_terms = length(x$predictors), weighted = !is.null(x$weights_used),
    offset = !is.null(x$offset_used),
    R2 = getv("R2"), adjusted_R2 = getv("adjusted_R2"), sigma = getv("sigma"),
    AIC = getv("AIC"), BIC = getv("BIC"),
    residual_df = getv("residual_df"), stringsAsFactors = FALSE))
}

# --- data-frame results ------------------------------------------------------

#' @export
tidy.mr_inference <- function(x, ...) .mr_tib(x)

#' @export
glance.mr_inference <- function(x, ...) .mr_tib(data.frame(
  covariance = x$covariance[1L], clusters = x$clusters[1L],
  n_terms = nrow(x), df = x$df[1L], stringsAsFactors = FALSE))

#' @export
tidy.mr_influence <- function(x, ...) .mr_tib(x)

#' @export
glance.mr_influence <- function(x, ...) .mr_tib(data.frame(
  n = nrow(x), n_flag_leverage = sum(x$flag_leverage),
  n_flag_cook = sum(x$flag_cook), n_flag_dffits = sum(x$flag_dffits),
  n_flag_dfbeta = sum(x$flag_dfbeta),
  max_cooks_distance = max(x$cooks_distance),
  note = "Flags screen observations for inspection, never automatic deletion.",
  stringsAsFactors = FALSE))

#' @export
tidy.mr_importance <- function(x, ...) .mr_tib(x)

#' @export
glance.mr_importance <- function(x, ...) {
  num <- vapply(x, is.numeric, logical(1))
  .mr_tib(data.frame(method = attr(x, "method") %||% NA_character_,
                     n_terms = nrow(x),
                     max_value = if (any(num)) max(as.matrix(x[num]), na.rm = TRUE) else NA_real_,
                     stringsAsFactors = FALSE))
}

#' @export
tidy.mr_recommendations <- function(x, ...) .mr_tib(x)

#' @export
glance.mr_recommendations <- function(x, ...) .mr_tib(data.frame(
  n_findings = nrow(x),
  n_high = sum(x$priority == "high"), n_medium = sum(x$priority == "medium"),
  n_low = sum(x$priority == "low"), stringsAsFactors = FALSE))

`%||%` <- function(a, b) if (is.null(a)) b else a

# --- list results ------------------------------------------------------------

#' @export
tidy.mr_diagnostics <- function(x, component = c("tests", "fit", "residuals",
                                                 "influence"), ...) {
  component <- .mr_component(component, c("tests", "fit", "residuals", "influence"))
  if (component == "tests") {
    return(.mr_tib(data.frame(
      test = c("Shapiro-Wilk (residual normality)",
               "Breusch-Pagan (heteroscedasticity)",
               "RESET fitted-value powers (specification)"),
      statistic = c(unname(x$residuals["shapiro_W"]),
                    unname(x$heteroscedasticity["statistic"]),
                    unname(x$specification["statistic"])),
      p_value = c(unname(x$residuals["shapiro_p"]),
                  unname(x$heteroscedasticity["p.value"]),
                  unname(x$specification["p.value"])),
      reading = c("Exact small-sample inference only; not a model accept/reject rule.",
                  "If small, compare HC3/HC4 or wild bootstrap; mean model may stand.",
                  "If small, inspect residual patterns and plausible nonlinear terms."),
      stringsAsFactors = FALSE),
      note = "Diagnostic screens guide investigation; they are not automatic accept/reject rules."))
  }
  v <- x[[component]]
  .mr_tib(data.frame(quantity = names(v), value = unname(v),
                     stringsAsFactors = FALSE))
}

#' @export
glance.mr_diagnostics <- function(x, ...) .mr_tib(data.frame(
  goal = x$goal, n = unname(x$fit["n"]), R2 = unname(x$fit["R2"]),
  adjusted_R2 = unname(x$fit["adjusted_R2"]), sigma = unname(x$fit["sigma"]),
  AIC = unname(x$fit["AIC"]), BIC = unname(x$fit["BIC"]),
  rank_deficient = unname(x$rank["rank_deficient"]) == 1,
  breusch_pagan_p = unname(x$heteroscedasticity["p.value"]),
  reset_p = unname(x$specification["p.value"]),
  n_cook_gt_4_over_n = unname(x$influence["n_cook_gt_4_over_n"]),
  stringsAsFactors = FALSE))

#' @export
tidy.mr_collinearity <- function(x, component = c("vif", "condition",
                                                  "correlations"), ...) {
  component <- .mr_component(component, c("vif", "condition", "correlations"))
  switch(component,
         vif = .mr_tib(x$VIF, note = x$interpretation),
         condition = .mr_tib(x$condition_index,
                             note = paste("Belsley unit-length uncentred scaling",
                                          "with intercept; thresholds 15/30.")),
         correlations = .mr_tib(x$correlations))
}

#' @export
glance.mr_collinearity <- function(x, ...) .mr_tib(data.frame(
  n_terms = nrow(x$VIF),
  max_GVIF_adj = suppressWarnings(max(x$VIF$GVIF_adj, na.rm = TRUE)),
  max_condition_index = max(x$condition_index$condition_index),
  n_flag_vif5 = sum(x$VIF$flag_vif5), n_flag_vif10 = sum(x$VIF$flag_vif10),
  stringsAsFactors = FALSE))

#' @export
tidy.mr_bootstrap <- function(x, ...) {
  dr <- x$coefficients
  se <- apply(dr, 2, stats::sd, na.rm = TRUE)
  n_ok <- colSums(is.finite(dr))
  .mr_tib(data.frame(
    term = colnames(dr), estimate = unname(x$original),
    boot_median = unname(x$intervals[, "median"]),
    std_error = unname(se),
    mcse_mean = unname(if (!is.null(x$mcse)) x$mcse[, "mcse_mean"]
                        else se / sqrt(pmax(n_ok, 1L))),
    mcse_lower = unname(if (!is.null(x$mcse)) x$mcse[, "mcse_lower"] else NA_real_),
    mcse_upper = unname(if (!is.null(x$mcse)) x$mcse[, "mcse_upper"] else NA_real_),
    failed_replicates = as.integer(x$failed_replicates %||% (x$R - x$successful_replicates)),
    conf_low = unname(x$intervals[, "lower"]),
    conf_high = unname(x$intervals[, "upper"]),
    sign_stability = unname(x$sign_stability[colnames(dr)]),
    successful_replicates = as.integer(n_ok),
    row.names = NULL, stringsAsFactors = FALSE),
    note = paste0("Bootstrap type '", x$type, "', interval '", x$interval,
                  "', R = ", x$R, " attempted, ", x$successful_replicates,
                  " successful. Coverage is not guaranteed nominal; ",
                  "calibrate with mr_bootstrap_coverage()."))
}

#' @export
glance.mr_bootstrap <- function(x, ...) .mr_tib(data.frame(
  type = x$type, interval = x$interval, R_attempted = x$R,
  successful_replicates = x$successful_replicates,
  conf = x$conf %||% NA_real_, n_terms = length(x$original),
  stringsAsFactors = FALSE))

#' @export
tidy.mr_validation <- function(x, component = c("summary", "metrics",
                                                "predictions"), ...) {
  component <- .mr_component(component, c("summary", "metrics", "predictions"))
  .mr_tib(x[[component]],
          note = "Out-of-fold predictions only; never training-set fit.")
}

#' @export
glance.mr_validation <- function(x, ...) {
  s <- x$summary
  pick <- function(m) { v <- s$mean[s$metric == m]; if (length(v)) v else NA_real_ }
  .mr_tib(data.frame(engine = x$engine, repeats = nrow(x$metrics),
                     v = x$v %||% NA_integer_,
                     RMSE = pick("RMSE"), MAE = pick("MAE"), R2_oof = pick("R2"),
                     calibration_intercept = pick("calibration_intercept"),
                     calibration_slope = pick("calibration_slope"),
                     stringsAsFactors = FALSE))
}

#' @export
tidy.mr_comparison <- function(x, component = c("inference", "prediction"), ...) {
  component <- .mr_component(component, c("inference", "prediction"))
  if (component == "prediction" && is.null(x$prediction))
    stop("This comparison has no predictive component (validation = FALSE).",
         call. = FALSE)
  .mr_tib(x[[component]], note = x$note)
}

#' @export
glance.mr_comparison <- function(x, ...) .mr_tib(data.frame(
  n_models = nrow(x$inference), aic_comparable = x$aic_comparable,
  has_prediction = !is.null(x$prediction), stringsAsFactors = FALSE))

#' @export
tidy.mr_selection <- function(x, ...) {
  cf <- tryCatch(stats::coef(x), error = function(e) NULL)
  if (!is.null(cf) && is.numeric(cf))
    return(.mr_tib(data.frame(term = names(cf), estimate = unname(cf),
                              selected = names(cf) %in% c("(Intercept)", x$selected),
                              row.names = NULL, stringsAsFactors = FALSE),
                   note = x$post_selection_note %||%
                     "Exploratory selection; naive p-values/CIs are invalid post-selection."))
  .mr_tib(data.frame(term = x$selected %||% character(),
                     selected = rep(TRUE, length(x$selected %||% character())),
                     stringsAsFactors = FALSE),
          note = "No coefficients for this selection method (declared).")
}

#' @export
glance.mr_selection <- function(x, ...) .mr_tib(data.frame(
  method = x$method, n_selected = length(x$selected %||% character()),
  criterion = x$criterion %||% NA_real_,
  lambda_rule = x$lambda_rule %||% NA_character_, stringsAsFactors = FALSE))

#' @export
tidy.mr_regularization <- function(x, ...) {
  cf <- x$coefficients
  est <- if (is.matrix(cf)) cf[, 1L] else cf
  .mr_tib(data.frame(term = names(est), estimate = unname(est),
                     nonzero = unname(est) != 0, row.names = NULL,
                     stringsAsFactors = FALSE),
          note = paste0("Penalized estimates at lambda.", x$lambda_rule,
                        "; shrinkage biases coefficients towards zero and ",
                        "no standard errors are attached (declared absence)."))
}

#' @export
glance.mr_regularization <- function(x, ...) .mr_tib(data.frame(
  method = x$method, alpha = x$alpha, lambda_rule = x$lambda_rule,
  lambda_min = x$lambda_min, lambda_1se = x$lambda_1se,
  n_nonzero = length(x$selected), stringsAsFactors = FALSE))

#' @export
tidy.mr_quantile <- function(x, ...) {
  cf <- stats::coef(x)
  if (is.null(dim(cf))) cf <- matrix(cf, ncol = 1L,
                                     dimnames = list(names(cf), NULL))
  out <- do.call(rbind, lapply(seq_len(ncol(cf)), function(j)
    data.frame(term = rownames(cf), tau = x$tau[j],
               estimate = unname(cf[, j]), std_error = NA_real_,
               row.names = NULL, stringsAsFactors = FALSE)))
  .mr_tib(out, note = paste("Quantile point estimates per tau; standard",
                            "errors not computed here (declared absence)."))
}

#' @export
glance.mr_quantile <- function(x, ...) .mr_tib(data.frame(
  n_tau = length(x$tau), tau = paste(x$tau, collapse = ", "),
  n = nrow(x$data), stringsAsFactors = FALSE))

#' @export
tidy.mr_kernel <- function(x, ...) {
  bw <- tryCatch(x$bandwidth$bw, error = function(e) NULL)
  if (is.null(bw) || !length(bw))
    return(.mr_tib(data.frame(term = character(), bandwidth = numeric()),
                   note = "Bandwidth vector not exposed by the backend (declared)."))
  .mr_tib(data.frame(term = names(bw) %||% paste0("bw", seq_along(bw)),
                     bandwidth = unname(bw), stringsAsFactors = FALSE),
          note = "Kernel regression has no coefficients; bandwidths shown.")
}

#' @export
glance.mr_kernel <- function(x, ...) .mr_tib(data.frame(
  engine = "kernel", n = nrow(x$data),
  formula = paste(deparse(x$formula), collapse = " "),
  stringsAsFactors = FALSE))


# --- Fase 3 result classes --------------------------------------------------

#' @export
tidy.mr_importance_boot <- function(x, ...)
  .mr_tib(x$summary, note = sprintf(
    "Pairs bootstrap R = %d attempted, %d successful; percentile intervals.",
    x$R, x$successful_replicates))

#' @export
glance.mr_importance_boot <- function(x, ...) .mr_tib(data.frame(
  method = x$method, R_attempted = x$R,
  successful_replicates = x$successful_replicates,
  failed_replicates = x$failed_replicates, conf = x$conf,
  n_terms = nrow(x$summary), stringsAsFactors = FALSE))

#' @export
tidy.mr_split_selection <- function(x, ...)
  .mr_tib(x$inference, note = x$note)

#' @export
glance.mr_split_selection <- function(x, ...) .mr_tib(data.frame(
  method = x$method, n_selected = length(x$selected),
  selected = paste(x$selected, collapse = ", "),
  n_select = x$n_select, n_infer = x$n_infer, conf = x$conf,
  stringsAsFactors = FALSE))

#' @export
tidy.mr_bootstrap_diagnostics <- function(x, ...)
  .mr_tib(x, note = attr(x, "note"))

#' @export
tidy.mr_bootstrap_coverage <- function(x, ...)
  .mr_tib(x, note = attr(x, "note"))


# as_tibble / as.data.frame delegate to tidy: the three routes never disagree.
.mr_as_tibble <- function(x, ...) tidy(x, ...)
#' @export
as_tibble.mr_fit <- .mr_as_tibble
#' @export
as_tibble.mr_diagnostics <- .mr_as_tibble
#' @export
as_tibble.mr_collinearity <- .mr_as_tibble
#' @export
as_tibble.mr_bootstrap <- .mr_as_tibble
#' @export
as_tibble.mr_validation <- .mr_as_tibble
#' @export
as_tibble.mr_comparison <- .mr_as_tibble
#' @export
as_tibble.mr_selection <- .mr_as_tibble
#' @export
as_tibble.mr_regularization <- .mr_as_tibble
#' @export
as_tibble.mr_quantile <- .mr_as_tibble
#' @export
as_tibble.mr_kernel <- .mr_as_tibble
#' @export
as_tibble.mr_importance_boot <- .mr_as_tibble
#' @export
as_tibble.mr_split_selection <- .mr_as_tibble

# --- p-value formatting ------------------------------------------------------

#' Format p-values without ever printing zero
#'
#' Exact p-values, no significance stars. Values below `10^-digits` are
#' shown as e.g. `"<0.001"`; a p-value is never rendered as `0`.
#' @param p Numeric vector of p-values in [0, 1].
#' @param digits Decimal places for the threshold/reporting.
#' @return Character vector.
#' @export
mr_format_p <- function(p, digits = 3L) {
  if (!is.numeric(p) || any(p < 0 | p > 1, na.rm = TRUE))
    stop("`p` must contain p-values in [0, 1].", call. = FALSE)
  thr <- 10^(-digits)
  out <- formatC(p, format = "f", digits = digits)
  out[!is.na(p) & p < thr] <- paste0("<", formatC(thr, format = "f", digits = digits))
  # Rounding up to the threshold must not contradict "<thr" neighbours.
  out[is.na(p)] <- "NA"
  unname(out)
}

# --- tinytable renderer ------------------------------------------------------

.mr_format_df <- function(df, digits) {
  y <- as.data.frame(df, stringsAsFactors = FALSE)
  y[] <- lapply(y, function(z) {
    if (is.numeric(z)) {
      out <- formatC(z, format = "g", digits = digits)
      out[is.na(z)] <- "NA"
      out
    } else {
      out <- as.character(z); out[is.na(z)] <- "NA"; out
    }
  })
  y
}

#' Render a multiRegFlow table with tinytable
#'
#' Single renderer for every table in the package. Accepts a data frame /
#' tibble or any result with a [tidy()] method. `format = "tibble"` returns
#' the underlying data unchanged (same source as the rendered table).
#' @param x Data frame, tibble, or multiRegFlow result object.
#' @param format `"tinytable"` (default), `"tibble"`, `"markdown"`, `"html"`,
#'   `"latex"`, or `"typst"`.
#' @param digits Significant digits for numeric columns in rendered output.
#' @param caption Optional caption.
#' @param notes Optional character vector of table notes; uncertainty and
#'   non-causality notes carried by the tidy result are appended.
#' @param ... Passed to [tidy()] for result objects.
#' @return A tinytable object, a tibble, or rendered text, per `format`.
#' @export
mr_table <- function(x, format = c("tinytable", "tibble", "markdown", "html",
                                   "latex", "typst"),
                     digits = 4L, caption = NULL, notes = NULL, ...) {
  format <- match.arg(format)
  df <- if (is.data.frame(x)) tibble::as_tibble(x) else tidy(x, ...)
  if (format == "tibble") return(df)
  all_notes <- c(notes, attr(df, "note"))
  n_na <- attr(df, "n_na") %||% sum(is.na(df))
  if (n_na > 0) all_notes <- c(all_notes, paste0(n_na, " NA cell(s) shown as NA."))
  tt_obj <- tinytable::tt(.mr_format_df(df, digits), caption = caption,
                          notes = if (length(all_notes)) all_notes else NULL)
  if (format == "tinytable") return(tt_obj)
  tinytable::save_tt(tt_obj, output = format)
}

#' Coefficient table (tinytable over mr_inference)
#'
#' Values are exactly those of [mr_inference()] for the chosen covariance --
#' the table never re-derives inference from the backend. P-values are exact
#' (never 0, no stars).
#' @param x An OLS `mr_fit` object.
#' @param vcov,cluster,conf Passed to [mr_inference()].
#' @param format,digits,caption Passed to [mr_table()].
#' @return Per `format`; `"tibble"` returns the numeric data plus `p_label`.
#' @export
mr_table_coefs <- function(x, vcov = "classical", cluster = NULL, conf = 0.95,
                           format = c("tinytable", "tibble", "markdown",
                                      "html", "latex", "typst"),
                           digits = 4L, caption = NULL) {
  format <- match.arg(format)
  inf <- mr_inference(x, vcov = vcov, cluster = cluster, conf = conf)
  df <- tibble::as_tibble(inf)
  df$p_label <- mr_format_p(df$p_value)
  if (format == "tibble") return(df)
  show <- df[, c("term", "estimate", "std_error", "statistic", "df",
                 "p_label", "conf_low", "conf_high")]
  names(show)[names(show) == "p_label"] <- "p_value"
  mr_table(show, format = format, digits = digits,
           caption = caption %||% "Coefficient estimates",
           notes = c(paste0("Covariance: ", vcov,
                            if (vcov %in% c("cluster", "CR2"))
                              paste0(" (", inf$clusters[1L], " clusters)") else "",
                            "; ", round(conf * 100), "% confidence intervals."),
                     "Associations conditional on the specification; not by themselves causal."))
}

#' Model-comparison table (tinytable over mr_compare)
#'
#' Inferential fit and out-of-fold predictive performance stay in separate
#' tables (`component`). When AIC/BIC are not comparable the table says so.
#' @param ... `mr_fit` objects, or a single `mr_comparison`.
#' @param component `"inference"` or `"prediction"`.
#' @param validation,v,repeats,seed Passed to [mr_compare()] when fits are given.
#' @param format,digits,caption Passed to [mr_table()].
#' @return Per `format`.
#' @export
mr_table_models <- function(..., component = c("inference", "prediction"),
                            validation = TRUE, v = 10, repeats = 3, seed = 123,
                            format = c("tinytable", "tibble", "markdown",
                                       "html", "latex", "typst"),
                            digits = 4L, caption = NULL) {
  component <- match.arg(component); format <- match.arg(format)
  args <- list(...)
  cmp <- if (length(args) == 1L && inherits(args[[1L]], "mr_comparison")) args[[1L]]
         else do.call(mr_compare, c(args, list(validation = validation, v = v,
                                               repeats = repeats, seed = seed)))
  df <- tidy(cmp, component = component)
  if (format == "tibble") return(df)
  notes <- if (component == "inference") {
    if (isTRUE(cmp$aic_comparable))
      "AIC/BIC comparable: same response scale, n and weights."
    else
      "AIC/BIC are NOT comparable across these models (see aic_comparable)."
  } else "Predictive metrics are out-of-fold; sd is across repeats."
  mr_table(df, format = format, digits = digits,
           caption = caption %||% paste("Model comparison:", component),
           notes = notes)
}

#' Diagnostics table (tinytable over mr_diagnose)
#'
#' @param x An OLS `mr_fit` object, or an `mr_diagnostics` result.
#' @param component Passed to `tidy.mr_diagnostics()`.
#' @param format,digits,caption Passed to [mr_table()].
#' @return Per `format`; `"tibble"` returns numeric p-values plus `p_label`
#'   for the tests component.
#' @export
mr_table_diagnostics <- function(x, component = c("tests", "fit", "residuals",
                                                  "influence"),
                                 format = c("tinytable", "tibble", "markdown",
                                            "html", "latex", "typst"),
                                 digits = 4L, caption = NULL) {
  component <- match.arg(component); format <- match.arg(format)
  dg <- if (inherits(x, "mr_diagnostics")) x else mr_diagnose(x)
  df <- tidy(dg, component = component)
  if ("p_value" %in% names(df)) df$p_label <- mr_format_p(df$p_value)
  if (format == "tibble") return(df)
  show <- df
  if ("p_label" %in% names(show)) {
    show$p_value <- show$p_label; show$p_label <- NULL
  }
  mr_table(show, format = format, digits = digits,
           caption = caption %||% paste("Diagnostics:", component),
           notes = "Screens guide investigation; not automatic accept/reject rules.")
}
