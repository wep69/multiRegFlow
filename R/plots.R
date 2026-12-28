#' @importFrom ggplot2 autoplot
NULL

utils::globalVariables(".data")

# Fase 3: graphics. Every autoplot() returns a ggplot object and never
# prints (B13); plot() methods print it and return it invisibly. Figures
# are built from the same tidy()/result objects as the tables, carry
# labelled uncertainty or a declared absence, count NA/downsampling in
# the caption, and state that associations are not by themselves causal.
# "Figuras S7" = ggplot2 4.x (S7-based) objects with an own theme; the
# mr_* result classes stay S3 (B14 rejected converting them).

#' multiRegFlow plot theme and palette
#'
#' Okabe-Ito colourblind-safe palette; colour is never the only encoding
#' (shape/labels accompany it where categories matter).
#' @param base_size Base font size.
#' @param ... Passed to [ggplot2::theme_minimal()].
#' @return A ggplot2 theme / character vector of colours / scale.
#' @export
theme_mr <- function(base_size = 11, ...) {
  ggplot2::theme_minimal(base_size = base_size, ...) +
    ggplot2::theme(
      plot.title = ggplot2::element_text(face = "bold"),
      plot.caption = ggplot2::element_text(hjust = 0, colour = "grey35",
                                           size = ggplot2::rel(0.78)),
      panel.grid.minor = ggplot2::element_blank(),
      legend.position = "bottom")
}

#' @rdname theme_mr
#' @export
theme_mr_pub <- function(base_size = 12, ...) {
  theme_mr(base_size = base_size, ...) +
    ggplot2::theme(panel.border = ggplot2::element_rect(fill = NA,
                                                        colour = "grey70"),
                   plot.title = ggplot2::element_text(face = "bold",
                                                      size = ggplot2::rel(1.05)))
}

#' @rdname theme_mr
#' @export
mr_palette <- function() {
  c(black = "#000000", orange = "#E69F00", sky = "#56B4E9",
    green = "#009E73", yellow = "#F0E442", blue = "#0072B2",
    vermillion = "#D55E00", purple = "#CC79A7")
}

#' @rdname theme_mr
#' @export
scale_colour_mr <- function(...) {
  ggplot2::scale_colour_manual(values = unname(mr_palette()), ...)
}

#' @rdname theme_mr
#' @export
scale_fill_mr <- function(...) {
  ggplot2::scale_fill_manual(values = unname(mr_palette()), ...)
}

#' Autoplot a multiRegFlow result
#'
#' Re-exported from ggplot2 so `autoplot()` works after
#' `library(multiRegFlow)` alone; methods are registered on the ggplot2
#' generic and return ggplot objects without printing.
#' @name autoplot
#' @importFrom ggplot2 autoplot
#' @export
NULL

.mr_cap <- function(..., n_na = 0L, n_down = 0L) {
  bits <- c(...)
  if (n_na > 0L) bits <- c(bits, sprintf("%d NA value(s) omitted.", n_na))
  if (n_down > 0L) bits <- c(bits, sprintf(
    "Display downsampled by %d point(s) (deterministic thinning); statistics use all data.", n_down))
  paste(bits, collapse = " ")
}

.mr_thin <- function(df, max_points = 2000L) {
  n <- nrow(df)
  if (n <= max_points) return(list(df = df, n_down = 0L))
  idx <- unique(round(seq(1, n, length.out = max_points)))
  list(df = df[idx, , drop = FALSE], n_down = n - length(idx))
}

.mr_finish <- function(p, caption, alt) {
  caption <- paste(strwrap(caption, width = 105), collapse = "\n")
  p + ggplot2::labs(caption = caption, alt = alt) + theme_mr()
}
.mr_wrap_title <- function(z) paste(strwrap(z, width = 72), collapse = "\n")

.mr_coef_plot <- function(df, title, xlab, caption, alt, sesoi = NULL,
                          colour_by = NULL) {
  df <- df[is.finite(df$estimate), , drop = FALSE]
  df$term <- factor(df$term, levels = rev(unique(df$term)))
  p <- ggplot2::ggplot(df, ggplot2::aes(x = .data$estimate, y = .data$term))
  if (!is.null(sesoi)) {
    if (length(sesoi) != 1L || !is.finite(sesoi) || sesoi < 0)
      stop("`sesoi` must be a single non-negative number (declared smallest effect of interest).",
           call. = FALSE)
    p <- p + ggplot2::annotate("rect", xmin = -sesoi, xmax = sesoi,
                               ymin = -Inf, ymax = Inf, fill = "#56B4E9",
                               alpha = 0.18) +
      ggplot2::geom_vline(xintercept = c(-sesoi, sesoi), linetype = "dotted",
                          colour = "#56B4E9")
  }
  has_ci <- all(c("conf_low", "conf_high") %in% names(df)) &&
    any(is.finite(df$conf_low) & is.finite(df$conf_high))
  if (has_ci)
    p <- p + ggplot2::geom_errorbar(
      ggplot2::aes(xmin = .data$conf_low, xmax = .data$conf_high),
      orientation = "y", width = 0.22, colour = "#0072B2")
  p <- p + ggplot2::geom_vline(xintercept = 0, linetype = "dashed",
                               colour = "grey45") +
    ggplot2::geom_point(size = 2.4, colour = "#D55E00") +
    ggplot2::labs(title = title, x = xlab, y = NULL)
  if (!is.null(sesoi))
    caption <- paste0(caption, sprintf(
      " Shaded band = equivalence region +/-%g (declared SESOI).", sesoi))
  .mr_finish(p, caption, alt)
}

#' @export
autoplot.mr_inference <- function(object, sesoi = NULL, ...) {
  df <- as.data.frame(object)
  .mr_coef_plot(df, "Coefficient estimates",
    sprintf("Estimate (interval: %s covariance)", df$covariance[1L]),
    .mr_cap("Intervals use the declared covariance estimator.",
            "Associations conditional on the specification; not by themselves causal."),
    sprintf("Coefficient plot for %d terms with confidence intervals.", nrow(df)),
    sesoi = sesoi)
}

#' @export
autoplot.mr_fit <- function(object,
                            type = c("diagnostics", "coefficients",
                                     "added_variable"),
                            term = NULL, vcov = "classical", cluster = NULL,
                            conf = 0.95, sesoi = NULL, ...) {
  .mr_assert_fit(object)
  type <- match.arg(type)
  if (object$engine != "ols")
    stop("autoplot.mr_fit() currently targets OLS fits; engine '",
         object$engine, "' has no declared diagnostic plot (not silently ",
         "approximated).", call. = FALSE)
  if (type == "coefficients") {
    inf <- mr_inference(object, vcov = vcov, cluster = cluster, conf = conf)
    p <- autoplot(inf, sesoi = sesoi)
    return(p + ggplot2::labs(title = .mr_wrap_title(sprintf(
      "Coefficient estimates (%s)", paste(deparse(object$formula), collapse = " ")))))
  }
  m <- object$model
  if (type == "added_variable") {
    labs <- attr(stats::terms(m), "term.labels")
    if (is.null(term)) term <- labs[1L]
    if (!term %in% labs)
      stop("`term` must be a model term: ", paste(labs, collapse = ", "),
           call. = FALSE)
    X <- stats::model.matrix(m)
    assignv <- attr(X, "assign")
    sel <- which(assignv == match(term, labs))
    if (length(sel) != 1L)
      stop("Added-variable plot needs a single-column term; '", term,
           "' has ", length(sel), " columns (factor/interaction): use ",
           "partial/semi-partial R2 per term instead.", call. = FALSE)
    y <- as.numeric(stats::model.response(stats::model.frame(m)))
    w <- stats::weights(m); if (is.null(w)) w <- rep(1, length(y))
    off <- stats::model.offset(stats::model.frame(m))
    if (is.null(off)) off <- rep(0, length(y))
    Xo <- X[, -sel, drop = FALSE]
    ry <- stats::lm.wfit(Xo, y - off, w)$residuals
    rx <- stats::lm.wfit(Xo, X[, sel], w)$residuals
    df <- data.frame(rx = rx, ry = ry, original_row = object$used_rows)
    th <- .mr_thin(df)
    slope <- unname(stats::coef(m)[colnames(X)[sel]])
    p <- ggplot2::ggplot(th$df, ggplot2::aes(x = .data$rx, y = .data$ry)) +
      ggplot2::geom_hline(yintercept = 0, linetype = "dashed", colour = "grey45") +
      ggplot2::geom_vline(xintercept = 0, linetype = "dashed", colour = "grey45") +
      ggplot2::geom_point(alpha = 0.75, colour = "#0072B2") +
      ggplot2::geom_abline(intercept = 0, slope = slope, colour = "#D55E00",
                           linewidth = 0.9) +
      ggplot2::labs(title = sprintf("Added-variable plot: %s", term),
                    x = sprintf("%s | other terms (residual)", term),
                    y = sprintf("%s | other terms (residual)", object$response_expr))
    return(.mr_finish(p, .mr_cap(
      sprintf("Slope = full-model coefficient %.4g; weights/offset carried.", slope),
      "Partial association conditional on the other terms; not by itself causal.",
      n_down = th$n_down),
      sprintf("Added-variable plot for %s, slope %.4g.", term, slope)))
  }
  # diagnostics: 4 panels from mr_influence() (same source as tables)
  inf <- mr_influence(object)
  n <- nrow(inf)
  qq <- stats::qqnorm(inf$rstandard, plot.it = FALSE)
  mk <- function(panel, x, y) data.frame(panel = panel, x = x, y = y,
                                         original_row = inf$original_row,
                                         flag = inf$flag_cook | inf$flag_leverage)
  df <- rbind(
    mk("Residuals vs fitted", inf$fitted, inf$residual),
    mk("Normal Q-Q (standardized residuals)", qq$x, qq$y),
    mk("Scale-location", inf$fitted, sqrt(abs(inf$rstandard))),
    mk("Residuals vs leverage", inf$leverage, inf$rstandard))
  df$panel <- factor(df$panel, levels = unique(df$panel))
  th <- .mr_thin(df, max_points = 8000L)
  dg <- mr_diagnose(object)
  p <- ggplot2::ggplot(th$df, ggplot2::aes(x = .data$x, y = .data$y)) +
    ggplot2::geom_hline(yintercept = 0, linetype = "dashed", colour = "grey55") +
    ggplot2::geom_point(ggplot2::aes(colour = .data$flag,
                                     shape = .data$flag), alpha = 0.75) +
    ggplot2::scale_colour_manual(values = c("FALSE" = "#0072B2",
                                            "TRUE" = "#D55E00"),
                                 labels = c("not flagged", "flagged (Cook/leverage)"),
                                 name = NULL) +
    ggplot2::scale_shape_manual(values = c("FALSE" = 16, "TRUE" = 17),
                                labels = c("not flagged", "flagged (Cook/leverage)"),
                                name = NULL) +
    ggplot2::facet_wrap(~panel, scales = "free", ncol = 2) +
    ggplot2::labs(title = .mr_wrap_title(sprintf("Regression diagnostics (%s)",
                                  paste(deparse(object$formula), collapse = " "))),
                  x = NULL, y = NULL)
  .mr_finish(p, .mr_cap(
    sprintf("n = %d, R2 = %.3f, sigma = %.3g. Breusch-Pagan p = %s; RESET p = %s.",
            n, unname(dg$fit["R2"]), unname(dg$fit["sigma"]),
            mr_format_p(unname(dg$heteroscedasticity["p.value"])),
            mr_format_p(unname(dg$specification["p.value"]))),
    "Screens guide investigation; flagged points are inspected, never deleted automatically.",
    n_down = th$n_down),
    sprintf("Four diagnostic panels for n = %d.", n))
}

#' @export
autoplot.mr_diagnostics <- function(object, ...) {
  if (is.null(object$plot_data))
    stop("This mr_diagnostics object predates plot_data; re-run mr_diagnose().",
         call. = FALSE)
  df <- object$plot_data
  qq <- stats::qqnorm(df$rstandard, plot.it = FALSE)
  long <- rbind(
    data.frame(panel = "Residuals vs fitted", x = df$fitted, y = df$residual),
    data.frame(panel = "Normal Q-Q (standardized residuals)", x = qq$x, y = qq$y),
    data.frame(panel = "Scale-location", x = df$fitted,
               y = sqrt(abs(df$rstandard))),
    data.frame(panel = "Residuals vs leverage", x = df$leverage,
               y = df$rstandard))
  long$panel <- factor(long$panel, levels = unique(long$panel))
  th <- .mr_thin(long, max_points = 8000L)
  p <- ggplot2::ggplot(th$df, ggplot2::aes(x = .data$x, y = .data$y)) +
    ggplot2::geom_hline(yintercept = 0, linetype = "dashed", colour = "grey55") +
    ggplot2::geom_point(alpha = 0.75, colour = "#0072B2") +
    ggplot2::facet_wrap(~panel, scales = "free", ncol = 2) +
    ggplot2::labs(title = "Regression diagnostics", x = NULL, y = NULL)
  .mr_finish(p, .mr_cap(
    sprintf("Breusch-Pagan p = %s; RESET p = %s. Screens, not accept/reject rules.",
            mr_format_p(unname(object$heteroscedasticity["p.value"])),
            mr_format_p(unname(object$specification["p.value"]))),
    n_down = th$n_down),
    "Four diagnostic panels.")
}

#' @export
autoplot.mr_influence <- function(object, label_top = 5L, ...) {
  df <- as.data.frame(object)
  n <- nrow(df); p_rank <- max(1L, round(mean(df$leverage) * n))
  df$flagged <- df$flag_cook | df$flag_leverage | df$flag_dffits
  top <- df[order(-df$cooks_distance), , drop = FALSE]
  top <- utils::head(top[top$flagged, , drop = FALSE], label_top)
  th <- .mr_thin(df)
  p <- ggplot2::ggplot(th$df, ggplot2::aes(x = .data$leverage,
                                           y = .data$cooks_distance)) +
    ggplot2::geom_hline(yintercept = 4 / n, linetype = "dashed",
                        colour = "grey45") +
    ggplot2::geom_vline(xintercept = 2 * p_rank / n, linetype = "dashed",
                        colour = "grey45") +
    ggplot2::geom_point(ggplot2::aes(colour = .data$flagged,
                                     shape = .data$flagged), alpha = 0.8) +
    ggplot2::scale_colour_manual(values = c("FALSE" = "#0072B2",
                                            "TRUE" = "#D55E00"),
                                 labels = c("not flagged", "flagged"), name = NULL) +
    ggplot2::scale_shape_manual(values = c("FALSE" = 16, "TRUE" = 17),
                                labels = c("not flagged", "flagged"), name = NULL) +
    ggplot2::labs(title = "Influence: Cook's distance vs leverage",
                  x = "Leverage (hat value)", y = "Cook's distance")
  if (nrow(top))
    p <- p + ggplot2::geom_text(data = top,
      ggplot2::aes(label = .data$original_row), vjust = -0.7, size = 3,
      colour = "#D55E00")
  .mr_finish(p, .mr_cap(
    "Dashed lines: Cook 4/n and leverage 2p/n screens. Labels are original row ids.",
    "Flagged observations are inspected / sensitivity-checked, never deleted automatically.",
    n_down = th$n_down),
    sprintf("Influence plot, %d of %d flagged.", sum(df$flagged), n))
}

#' @export
autoplot.mr_collinearity <- function(object,
                                     type = c("vif", "condition",
                                              "correlations"), ...) {
  type <- match.arg(type)
  if (type == "vif") {
    df <- object$VIF
    df$value <- df$GVIF_adj^2
    df <- df[is.finite(df$value), , drop = FALSE]
    df$term <- factor(df$term, levels = df$term[order(df$value)])
    p <- ggplot2::ggplot(df, ggplot2::aes(x = .data$value, y = .data$term)) +
      ggplot2::geom_vline(xintercept = c(5, 10), linetype = "dashed",
                          colour = "grey45") +
      ggplot2::geom_col(fill = "#0072B2", width = 0.62) +
      ggplot2::coord_cartesian(xlim = c(0, max(5.5, min(11, max(df$value) * 1.15)))) +
      ggplot2::labs(title = "Collinearity by term (GVIF, df-adjusted)",
                    x = "GVIF_adj^2 (comparable to VIF; screens at 5 and 10)",
                    y = NULL)
    return(.mr_finish(p, .mr_cap(object$interpretation,
      "Thresholds are screens; a term is never removed automatically."),
      sprintf("GVIF bar chart for %d terms.", nrow(df))))
  }
  if (type == "condition") {
    df <- object$condition_index
    df$dimension <- factor(df$dimension, levels = df$dimension)
    p <- ggplot2::ggplot(df, ggplot2::aes(x = .data$dimension,
                                          y = .data$condition_index)) +
      ggplot2::geom_hline(yintercept = c(15, 30), linetype = "dashed",
                          colour = "grey45") +
      ggplot2::geom_col(fill = "#009E73", width = 0.62) +
      ggplot2::labs(title = "Condition indices (Belsley scaling)",
                    x = "Dimension", y = "Condition index (screens at 15/30)")
    return(.mr_finish(p, .mr_cap(
      "Unit-length uncentred columns, intercept included.",
      "High indices implicate the variance-decomposition proportions, not a single variable."),
      "Condition-index bar chart."))
  }
  co <- object$correlations
  if (!nrow(co)) stop("No numeric predictor pairs to plot.", call. = FALSE)
  vars <- unique(c(co$term1, co$term2))
  grid <- expand.grid(term1 = vars, term2 = vars, stringsAsFactors = FALSE)
  key <- paste(co$term1, co$term2); key2 <- paste(co$term2, co$term1)
  grid$correlation <- ifelse(grid$term1 == grid$term2, 1,
    co$correlation[match(paste(grid$term1, grid$term2), key)])
  miss <- is.na(grid$correlation)
  grid$correlation[miss] <- co$correlation[match(
    paste(grid$term1, grid$term2)[miss], key2)]
  grid$term1 <- factor(grid$term1, levels = vars)
  grid$term2 <- factor(grid$term2, levels = rev(vars))
  p <- ggplot2::ggplot(grid, ggplot2::aes(x = .data$term1, y = .data$term2,
                                          fill = .data$correlation)) +
    ggplot2::geom_tile(colour = "white") +
    ggplot2::geom_text(ggplot2::aes(label = sprintf("%.2f", .data$correlation)),
                       size = 3) +
    ggplot2::scale_fill_gradient2(low = "#D55E00", mid = "white",
                                  high = "#0072B2", midpoint = 0,
                                  limits = c(-1, 1), name = "r") +
    ggplot2::labs(title = "Predictor correlations (model-matrix columns)",
                  x = NULL, y = NULL) +
    ggplot2::theme(axis.text.x = ggplot2::element_text(angle = 35, hjust = 1))
  .mr_finish(p, .mr_cap(
    "Pairwise correlations of numeric model-matrix columns; numbers shown (colour is not the only encoding)."),
    "Correlation heatmap with numeric labels.")
}

#' @export
autoplot.mr_validation <- function(object,
                                   type = c("calibration", "metrics"), ...) {
  type <- match.arg(type)
  if (type == "metrics") {
    df <- object$summary
    df$metric <- factor(df$metric, levels = rev(df$metric))
    p <- ggplot2::ggplot(df, ggplot2::aes(x = .data$mean, y = .data$metric)) +
      ggplot2::geom_errorbar(ggplot2::aes(xmin = .data$mean - .data$sd,
                                          xmax = .data$mean + .data$sd),
                             orientation = "y", width = 0.22, colour = "#0072B2") +
      ggplot2::geom_point(size = 2.4, colour = "#D55E00") +
      ggplot2::facet_wrap(~metric, scales = "free_x", ncol = 2) +
      ggplot2::labs(title = "Out-of-fold performance by repeat",
                    x = "Mean across repeats (+/- 1 sd across repeats)", y = NULL)
    return(.mr_finish(p, .mr_cap(
      sprintf("%d-fold CV, %d repeat(s)%s. Bars are +/-1 sd across repeats, NOT a confidence interval.",
              object$v, nrow(object$metrics),
              if (isTRUE(object$grouped)) sprintf(", grouped by %d clusters (whole groups held out)", object$n_groups) else ""),
      "Out-of-fold predictions only; never training-set fit."),
      "Out-of-fold metric summary plot."))
  }
  df <- object$predictions
  df <- df[is.finite(df$observed) & is.finite(df$predicted), , drop = FALSE]
  th <- .mr_thin(df)
  s <- object$summary
  pick <- function(m) s$mean[s$metric == m]
  p <- ggplot2::ggplot(th$df, ggplot2::aes(x = .data$predicted,
                                           y = .data$observed)) +
    ggplot2::geom_abline(intercept = 0, slope = 1, linetype = "dashed",
                         colour = "grey45") +
    ggplot2::geom_point(alpha = 0.55, colour = "#0072B2") +
    ggplot2::labs(title = "Out-of-fold calibration",
                  x = "Predicted (out-of-fold)", y = "Observed (modelled scale)")
  .mr_finish(p, .mr_cap(
    sprintf("RMSE = %.3g, R2_oof = %.3f, calibration intercept = %.3g, slope = %.3f (means over repeats).",
            pick("RMSE"), pick("R2"), pick("calibration_intercept"),
            pick("calibration_slope")),
    "Dashed line is identity. Out-of-fold predictions only.",
    n_down = th$n_down),
    "Out-of-fold calibration scatter with identity line.")
}

.mr_importance_value_col <- function(df) {
  cand <- intersect(c("standardized_beta", "partial_R2", "semi_partial_R2",
                      "value", "importance"), names(df))
  if (length(cand)) return(cand[1L])
  num <- names(df)[vapply(df, is.numeric, logical(1))]
  setdiff(num, c("conf_low", "conf_high", "std_error", "mcse"))[1L]
}

#' @export
autoplot.mr_importance <- function(object, ...) {
  df <- as.data.frame(object)
  vc <- .mr_importance_value_col(df)
  if (is.na(vc) || !"term" %in% names(df))
    stop("Importance object has no term/value columns to plot.", call. = FALSE)
  n_na <- sum(!is.finite(df[[vc]]))
  df <- df[is.finite(df[[vc]]), , drop = FALSE]
  df$value <- df[[vc]]
  df$term <- factor(df$term, levels = df$term[order(df$value)])
  p <- ggplot2::ggplot(df, ggplot2::aes(x = .data$value, y = .data$term)) +
    ggplot2::geom_vline(xintercept = 0, linetype = "dashed", colour = "grey45") +
    ggplot2::geom_col(fill = "#009E73", width = 0.62) +
    ggplot2::labs(title = sprintf("Variable importance (%s)",
                                  attr(object, "method") %||% vc),
                  x = vc, y = NULL)
  has_ci <- all(c("conf_low", "conf_high") %in% names(df)) &&
    any(is.finite(df$conf_low))
  if (has_ci)
    p <- p + ggplot2::geom_errorbar(
      ggplot2::aes(xmin = .data$conf_low, xmax = .data$conf_high),
      orientation = "y", width = 0.22, colour = "#0072B2")
  .mr_finish(p, .mr_cap(
    if (has_ci) "Intervals are bootstrap percentile intervals (see mr_importance_boot())."
    else "No interval computed for this importance measure (declared absence, not zero uncertainty); use mr_importance_boot() for bootstrap intervals.",
    "Importance is associational and specification-dependent; not a causal ranking.",
    n_na = n_na),
    sprintf("Importance bar chart for %d terms.", nrow(df)))
}

#' @export
autoplot.mr_importance_boot <- function(object, ...) {
  df <- object$summary
  df$term <- factor(df$term, levels = df$term[order(df$estimate)])
  p <- ggplot2::ggplot(df, ggplot2::aes(x = .data$estimate, y = .data$term)) +
    ggplot2::geom_vline(xintercept = 0, linetype = "dashed", colour = "grey45") +
    ggplot2::geom_errorbar(ggplot2::aes(xmin = .data$conf_low,
                                        xmax = .data$conf_high),
                           orientation = "y", width = 0.22, colour = "#0072B2") +
    ggplot2::geom_point(size = 2.4, colour = "#D55E00") +
    ggplot2::labs(title = sprintf("Variable importance with bootstrap intervals (%s)",
                                  object$method),
                  x = "Importance (percentile interval)", y = NULL)
  .mr_finish(p, .mr_cap(
    sprintf("Pairs bootstrap R = %d attempted, %d successful; MCSE in tidy().",
            object$R, object$successful_replicates),
    "Importance is associational and specification-dependent; not a causal ranking."),
    sprintf("Importance plot with bootstrap intervals for %d terms.", nrow(df)))
}

#' @export
autoplot.mr_bootstrap <- function(object,
                                  type = c("distribution", "intervals"),
                                  sesoi = NULL, ...) {
  type <- match.arg(type)
  td <- as.data.frame(tidy(object))
  if (type == "intervals") {
    return(.mr_coef_plot(td,
      sprintf("Bootstrap intervals (%s, %s)", object$type, object$interval),
      sprintf("Coefficient (%.0f%% %s interval)", 100 * object$conf,
              object$interval),
      .mr_cap(sprintf("R = %d attempted, %d successful, %d failed.",
                      object$R, object$successful_replicates,
                      object$failed_replicates %||% (object$R - object$successful_replicates)),
              "Coverage is not guaranteed nominal; see mr_bootstrap_coverage()."),
      "Bootstrap interval plot.", sesoi = sesoi))
  }
  dr <- object$coefficients
  long <- do.call(rbind, lapply(colnames(dr), function(nm)
    data.frame(term = nm, draw = dr[, nm], stringsAsFactors = FALSE)))
  n_na <- sum(!is.finite(long$draw))
  long <- long[is.finite(long$draw), , drop = FALSE]
  th <- .mr_thin(long, max_points = 20000L)
  ref <- data.frame(term = td$term, estimate = td$estimate,
                    conf_low = td$conf_low, conf_high = td$conf_high)
  p <- ggplot2::ggplot(th$df, ggplot2::aes(x = .data$draw)) +
    ggplot2::geom_histogram(bins = 40, fill = "#56B4E9", colour = "white",
                            linewidth = 0.2) +
    ggplot2::geom_vline(data = ref, ggplot2::aes(xintercept = .data$estimate),
                        colour = "#D55E00", linewidth = 0.9) +
    ggplot2::geom_vline(data = ref, ggplot2::aes(xintercept = .data$conf_low),
                        linetype = "dashed", colour = "grey35") +
    ggplot2::geom_vline(data = ref, ggplot2::aes(xintercept = .data$conf_high),
                        linetype = "dashed", colour = "grey35") +
    ggplot2::facet_wrap(~term, scales = "free", ncol = 2) +
    ggplot2::labs(title = sprintf("Bootstrap distributions (%s, %s interval)",
                                  object$type, object$interval),
                  x = "Coefficient draw", y = "Count")
  .mr_finish(p, .mr_cap(
    sprintf("Orange line = original estimate; dashed = %.0f%% interval. R = %d attempted, %d successful.",
            100 * object$conf, object$R, object$successful_replicates),
    "Coverage is not guaranteed nominal; calibration is checked with mr_bootstrap_coverage().",
    n_na = n_na, n_down = th$n_down),
    sprintf("Bootstrap histograms for %d terms.", length(unique(long$term))))
}

#' @export
autoplot.mr_comparison <- function(object,
                                   type = c("prediction", "inference"), ...) {
  type <- match.arg(type)
  if (type == "prediction") {
    if (is.null(object$prediction))
      stop("This comparison has no predictive component (validation = FALSE).",
           call. = FALSE)
    df <- object$prediction[is.finite(object$prediction$mean), , drop = FALSE]
    p <- ggplot2::ggplot(df, ggplot2::aes(x = .data$mean, y = .data$model,
                                          colour = .data$model,
                                          shape = .data$model)) +
      ggplot2::geom_errorbar(ggplot2::aes(xmin = .data$mean - .data$sd,
                                          xmax = .data$mean + .data$sd),
                             orientation = "y", width = 0.22) +
      ggplot2::geom_point(size = 2.6) +
      scale_colour_mr() +
      ggplot2::facet_wrap(~metric, scales = "free_x", ncol = 2) +
      ggplot2::labs(title = "Model comparison: out-of-fold prediction",
                    x = "Mean across repeats (+/- 1 sd, not a CI)", y = NULL,
                    colour = NULL, shape = NULL)
    return(.mr_finish(p, .mr_cap(object$note,
      "Bars are +/-1 sd across repeats, NOT a confidence interval."),
      "Out-of-fold model comparison plot."))
  }
  df <- object$inference
  long <- rbind(
    data.frame(model = df$model, criterion = "AIC", value = df$AIC),
    data.frame(model = df$model, criterion = "BIC", value = df$BIC))
  long <- long[is.finite(long$value), , drop = FALSE]
  p <- ggplot2::ggplot(long, ggplot2::aes(x = .data$value, y = .data$model,
                                          colour = .data$model,
                                          shape = .data$model)) +
    ggplot2::geom_point(size = 2.6) + scale_colour_mr() +
    ggplot2::facet_wrap(~criterion, scales = "free_x", ncol = 2) +
    ggplot2::labs(title = "Model comparison: information criteria (in-sample)",
                  x = "Criterion (lower is better, only if comparable)",
                  y = NULL, colour = NULL, shape = NULL)
  .mr_finish(p, .mr_cap(
    if (isTRUE(object$aic_comparable))
      "AIC/BIC comparable: same response, n and weights."
    else "WARNING: AIC/BIC are NOT comparable across these models (response/n/weights differ); shown for audit only.",
    "In-sample criteria are not predictive performance."),
    "Information-criterion comparison plot.")
}

#' @export
autoplot.mr_selection <- function(object, ...) {
  td <- as.data.frame(tidy(object))
  if (!"estimate" %in% names(td) || !any(is.finite(td$estimate)))
    stop("This selection object exposes no coefficients to plot (declared).",
         call. = FALSE)
  td$conf_low <- NA_real_; td$conf_high <- NA_real_
  .mr_coef_plot(td, sprintf("Selected-model coefficients (%s)", object$method),
    "Estimate (no interval: post-selection)",
    .mr_cap(object$post_selection_note %||%
      "Exploratory selection; naive p-values/CIs are invalid post-selection.",
      "No interval is drawn (declared absence, not zero uncertainty)."),
    "Selected-model coefficient plot without intervals.")
}

#' @export
autoplot.mr_regularization <- function(object, ...) {
  td <- as.data.frame(tidy(object))
  td <- td[td$term != "(Intercept)", , drop = FALSE]
  td$conf_low <- NA_real_; td$conf_high <- NA_real_
  .mr_coef_plot(td, sprintf("Penalized coefficients (%s, lambda.%s)",
                            object$method, object$lambda_rule),
    "Penalized estimate (shrunk towards zero; no SE)",
    .mr_cap("Shrinkage biases coefficients towards zero; no standard errors are attached (declared absence).",
            "Zero means shrunk out at this lambda, not proven irrelevant."),
    "Penalized coefficient plot.")
}

#' @export
autoplot.mr_quantile <- function(object, ...) {
  td <- as.data.frame(tidy(object))
  td <- td[is.finite(td$estimate), , drop = FALSE]
  p <- ggplot2::ggplot(td, ggplot2::aes(x = .data$tau, y = .data$estimate,
                                        colour = .data$term,
                                        shape = .data$term)) +
    ggplot2::geom_hline(yintercept = 0, linetype = "dashed", colour = "grey45") +
    ggplot2::geom_line() + ggplot2::geom_point(size = 2.2) +
    scale_colour_mr() +
    ggplot2::labs(title = "Quantile coefficients by tau",
                  x = "Quantile (tau)", y = "Coefficient",
                  colour = NULL, shape = NULL)
  .mr_finish(p, .mr_cap(
    "Point estimates per tau; standard errors not computed here (declared absence, not zero uncertainty).",
    "Crossing lines suggest effect heterogeneity across the conditional distribution."),
    "Quantile coefficient paths.")
}

#' @export
autoplot.mr_kernel <- function(object, ...) {
  td <- as.data.frame(tidy(object))
  if (!nrow(td))
    stop("Bandwidth vector not exposed by the backend (declared).", call. = FALSE)
  td$term <- factor(td$term, levels = td$term[order(td$bandwidth)])
  p <- ggplot2::ggplot(td, ggplot2::aes(x = .data$bandwidth, y = .data$term)) +
    ggplot2::geom_col(fill = "#CC79A7", width = 0.62) +
    ggplot2::labs(title = "Kernel regression bandwidths",
                  x = "Bandwidth", y = NULL)
  .mr_finish(p, .mr_cap(
    "Kernel regression has no coefficients; larger bandwidth = smoother fit."),
    "Kernel bandwidth bar chart.")
}

#' @export
autoplot.mr_recommendations <- function(object, ...) {
  df <- as.data.frame(table(priority = factor(object$priority,
                                              levels = c("high", "medium", "low"))))
  names(df) <- c("priority", "n")
  p <- ggplot2::ggplot(df, ggplot2::aes(x = .data$priority, y = .data$n,
                                        fill = .data$priority)) +
    ggplot2::geom_col(width = 0.55) +
    ggplot2::scale_fill_manual(values = c(high = "#D55E00", medium = "#E69F00",
                                          low = "#009E73"), guide = "none") +
    ggplot2::geom_text(ggplot2::aes(label = .data$n), vjust = -0.4) +
    ggplot2::labs(title = "Recommendation findings by priority",
                  x = NULL, y = "Findings")
  .mr_finish(p, .mr_cap(
    "Rule-based audit summary; it does not choose a model automatically."),
    "Findings-by-priority bar chart.")
}

#' @export
autoplot.mr_split_selection <- function(object, ...) {
  df <- object$inference
  .mr_coef_plot(df, "Post-selection inference by data splitting",
    "Estimate on held-out half (interval from held-out half only)",
    .mr_cap(sprintf("Selection on %d rows, inference on %d disjoint rows; power is low by design (declared).",
                    object$n_select, object$n_infer),
            "Valid post-selection intervals at the cost of sample size; not a causal claim."),
    "Data-splitting coefficient plot.")
}

# plot() prints the autoplot and returns it invisibly.
.mr_plot_method <- function(x, ...) {
  p <- autoplot(x, ...); print(p); invisible(p)
}
#' @export
plot.mr_diagnostics <- .mr_plot_method
#' @export
plot.mr_influence <- .mr_plot_method
#' @export
plot.mr_collinearity <- .mr_plot_method
#' @export
plot.mr_validation <- .mr_plot_method
#' @export
plot.mr_importance <- .mr_plot_method
#' @export
plot.mr_importance_boot <- .mr_plot_method
#' @export
plot.mr_bootstrap <- .mr_plot_method
#' @export
plot.mr_comparison <- .mr_plot_method
#' @export
plot.mr_inference <- .mr_plot_method
#' @export
plot.mr_selection <- .mr_plot_method
#' @export
plot.mr_regularization <- .mr_plot_method
#' @export
plot.mr_quantile <- .mr_plot_method
#' @export
plot.mr_kernel <- .mr_plot_method
#' @export
plot.mr_recommendations <- .mr_plot_method
#' @export
plot.mr_split_selection <- .mr_plot_method

# --- Fase 4 plots: bayes / conformal / tost / sensitivity / stacking -------

#' @export
autoplot.mr_bayes <- function(object, type = c("intervals", "posterior",
                                               "trace"), ...) {
  type <- match.arg(type)
  td <- as.data.frame(tidy(object))
  if (type == "intervals") {
    td2 <- data.frame(term = td$term, estimate = td$median,
                      conf_low = td$hdi95_low, conf_high = td$hdi95_high,
                      stringsAsFactors = FALSE)
    return(.mr_coef_plot(td2, "Posterior medians with 95% HDI",
      "Coefficient (posterior median, 95% HDI)",
      .mr_cap("HDI and equal-tailed intervals are both in tidy().",
              "pd is never converted to a p-value; no Bayes factor."),
      "Posterior interval plot."))
  }
  if (type == "trace") {
    long <- do.call(rbind, lapply(dimnames(object$draws)[[3L]], function(nm)
      do.call(rbind, lapply(seq_len(object$chains), function(ch)
        data.frame(term = nm, chain = factor(ch),
                   iter = seq_len(object$iter),
                   draw = object$draws[ch, , nm],
                   stringsAsFactors = FALSE)))))
    step <- max(1L, ceiling(nrow(long) / 20000L))
    th <- list(df = long[long$iter %% step == 0, , drop = FALSE],
               n_down = nrow(long) - sum(long$iter %% step == 0))
    p <- ggplot2::ggplot(th$df, ggplot2::aes(x = .data$iter,
                                             y = .data$draw,
                                             colour = .data$chain)) +
      ggplot2::geom_line(linewidth = 0.3, alpha = 0.7) +
      ggplot2::facet_wrap(~term, scales = "free_y") +
      scale_colour_mr() +
      ggplot2::labs(title = "MCMC traces by chain", x = "Iteration",
                    y = "Draw", colour = "Chain")
    return(.mr_finish(p, .mr_cap(
      sprintf("max split-Rhat = %.3f, min ESS = %.0f.",
              max(object$summary$rhat), min(object$summary$ess_bulk)),
      n_down = th$n_down), "MCMC trace plot."))
  }
  long <- do.call(rbind, lapply(colnames(object$pooled), function(nm)
    data.frame(term = nm, draw = object$pooled[, nm],
               stringsAsFactors = FALSE)))
  th <- .mr_thin(long, max_points = 20000L)
  p <- ggplot2::ggplot(th$df, ggplot2::aes(x = .data$draw)) +
    ggplot2::geom_histogram(bins = 40, fill = "#0072B2", colour = "white",
                            linewidth = 0.2) +
    ggplot2::geom_vline(xintercept = 0, linetype = "dashed",
                        colour = "#D55E00") +
    ggplot2::facet_wrap(~term, scales = "free") +
    ggplot2::labs(title = "Posterior distributions", x = "Coefficient",
                  y = "Draws")
  .mr_finish(p, .mr_cap("Dashed line at 0. Declared prior; see",
                        "mr_bayes_sensitivity().", n_down = th$n_down),
             "Posterior distribution plot.")
}
#' @export
plot.mr_bayes <- function(x, ...) { p <- autoplot(x, ...); print(p); invisible(p) }

#' @export
autoplot.mr_bayes_ppc <- function(object, ...) {
  df <- data.frame(row = seq_along(object$y), observed = object$y,
                   rep_mean = object$yrep_summary$mean,
                   low = object$yrep_summary$hdi95[, 1],
                   high = object$yrep_summary$hdi95[, 2])
  th <- .mr_thin(df, max_points = 2000L)
  p <- ggplot2::ggplot(th$df, ggplot2::aes(x = .data$rep_mean,
                                           y = .data$observed)) +
    ggplot2::geom_errorbar(ggplot2::aes(xmin = .data$low, xmax = .data$high),
                           colour = "grey70", linewidth = 0.3) +
    ggplot2::geom_point(colour = "#0072B2", size = 1.2) +
    ggplot2::geom_abline(slope = 1, intercept = 0, linetype = "dashed",
                         colour = "#D55E00") +
    ggplot2::labs(title = "Posterior predictive check",
                  x = "Replicated mean (95% HDI)", y = "Observed")
  .mr_finish(p, .mr_cap(object$note, n_down = th$n_down),
             "Posterior predictive check plot.")
}
#' @export
plot.mr_bayes_ppc <- function(x, ...) { p <- autoplot(x, ...); print(p); invisible(p) }

#' @export
autoplot.mr_bayes_loo <- function(object, ...) {
  df <- object$pointwise
  p <- ggplot2::ggplot(df, ggplot2::aes(x = .data$obs,
                                        y = .data$pareto_k,
                                        colour = .data$k_band)) +
    ggplot2::geom_point(size = 1.4) +
    ggplot2::geom_hline(yintercept = c(0.5, 0.7, 1),
                        linetype = "dashed", colour = "grey50") +
    scale_colour_mr() +
    ggplot2::labs(title = "PSIS-LOO Pareto k by observation",
                  x = "Observation", y = "Pareto k", colour = "Band")
  .mr_finish(p, .mr_cap(object$note), "Pareto k plot.")
}
#' @export
plot.mr_bayes_loo <- function(x, ...) { p <- autoplot(x, ...); print(p); invisible(p) }

#' @export
autoplot.mr_conformal <- function(object, ...) {
  df <- object$table
  th <- .mr_thin(df, max_points = 2000L)
  p <- ggplot2::ggplot(th$df, ggplot2::aes(x = .data$row,
                                           y = .data$prediction)) +
    ggplot2::geom_errorbar(ggplot2::aes(ymin = .data$lower,
                                        ymax = .data$upper),
                           colour = "#56B4E9", linewidth = 0.4) +
    ggplot2::geom_point(colour = "#0072B2", size = 1) +
    ggplot2::labs(title = sprintf("Conformal intervals (%s, marginal %.0f%%)",
                                  object$method, 100 * object$level),
                  x = "New observation", y = "Prediction interval")
  .mr_finish(p, .mr_cap(object$note, n_down = th$n_down),
             "Conformal interval plot.")
}
#' @export
plot.mr_conformal <- function(x, ...) { p <- autoplot(x, ...); print(p); invisible(p) }

#' @export
autoplot.mr_tost <- function(object, ...) {
  td <- object$table
  td2 <- data.frame(term = td$term, estimate = td$estimate,
                    conf_low = td$ci_low, conf_high = td$ci_high,
                    stringsAsFactors = FALSE)
  .mr_coef_plot(td2, "TOST equivalence (declared SESOI)",
    sprintf("Coefficient (%.0f%% equivalence CI)",
            100 * (1 - 2 * object$alpha)),
    .mr_cap(object$note), "TOST equivalence plot.",
    sesoi = if (length(unique(td$sesoi)) == 1L) td$sesoi[1] else NULL)
}
#' @export
plot.mr_tost <- function(x, ...) { p <- autoplot(x, ...); print(p); invisible(p) }

#' @export
autoplot.mr_sensitivity <- function(object, ...) {
  df <- object$table
  long <- rbind(
    data.frame(term = df$term, quantity = "rv_zero", value = df$rv_zero),
    data.frame(term = df$term, quantity = "rv_alpha", value = df$rv_alpha),
    data.frame(term = df$term, quantity = "partial_r2",
               value = df$partial_r2))
  p <- ggplot2::ggplot(long, ggplot2::aes(x = .data$value,
                                          y = .data$term,
                                          colour = .data$quantity,
                                          shape = .data$quantity)) +
    ggplot2::geom_point(size = 2.2) +
    scale_colour_mr() +
    ggplot2::labs(title = "Robustness values (Cinelli-Hazlett)",
                  x = "Partial R2", y = NULL, colour = NULL, shape = NULL)
  .mr_finish(p, .mr_cap(object$note), "Robustness value plot.")
}
#' @export
plot.mr_sensitivity <- function(x, ...) { p <- autoplot(x, ...); print(p); invisible(p) }

#' @export
autoplot.mr_stacking <- function(object, ...) {
  df <- object$table
  p <- ggplot2::ggplot(df, ggplot2::aes(x = .data$weight,
                                        y = stats::reorder(.data$model,
                                                           .data$weight))) +
    ggplot2::geom_col(fill = "#009E73") +
    ggplot2::labs(title = "Stacking weights (out-of-fold, simplex)",
                  x = "Weight", y = NULL)
  .mr_finish(p, .mr_cap(object$note), "Stacking weights plot.")
}
#' @export
plot.mr_stacking <- function(x, ...) { p <- autoplot(x, ...); print(p); invisible(p) }
