\name{mr_plot}
\alias{mr_plot}
\alias{theme_mr}
\alias{theme_mr_pub}
\alias{mr_palette}
\alias{scale_colour_mr}
\alias{scale_fill_mr}
\alias{autoplot}
\alias{mr_bootstrap_diagnostics}
\alias{mr_bootstrap_coverage}
\alias{mr_validate_nested}
\alias{mr_split_select}
\alias{mr_importance_boot}
\title{Graphics and resampling diagnostics (Fase 3)}
\description{
Every \code{autoplot()} method returns a ggplot object without printing;
\code{plot()} methods print it and return it invisibly. Figures are built
from the same result objects as the tables, carry labelled uncertainty or
a declared absence, count NA/downsampling in the caption, and state that
associations are not by themselves causal. The palette is Okabe-Ito;
colour is never the only encoding.
}
\usage{
autoplot(object, ...)
theme_mr(base_size = 11, ...)
theme_mr_pub(base_size = 12, ...)
mr_palette()
scale_colour_mr(...)
scale_fill_mr(...)
mr_bootstrap_diagnostics(x)
mr_bootstrap_coverage(n = 60, beta = c(1, 0.8, -0.5), sigma = 1,
                      type = "pairs", interval = "percentile",
                      R = 399, nsim = 100, conf = 0.95, seed = 123)
mr_validate_nested(x, method = c("aic", "bic"), v = 5, repeats = 2,
                   seed = 123, groups = NULL)
mr_split_select(x, method = c("aic", "bic"), prop = 0.5, seed = 123,
                conf = 0.95)
mr_importance_boot(x, method = c("semi_partial_r2", "partial_r2",
                                 "standardized"),
                   R = 399, seed = 123, conf = 0.95)
}
\arguments{
\item{object}{A multiRegFlow result object (\code{autoplot()} method
dispatch; re-exported \pkg{ggplot2} generic).}
\item{base_size}{Base font size.}
\item{...}{Passed to the underlying ggplot2 function.}
\item{x}{A multiRegFlow result object.}
\item{n, beta, sigma}{Known-truth data-generating process for coverage
calibration (intercept first in \code{beta}).}
\item{type, interval}{Bootstrap type/interval; see \code{mr_bootstrap}.}
\item{R}{Bootstrap replicates attempted (failures stay in the denominator).}
\item{nsim}{Simulations attempted for coverage calibration.}
\item{conf}{Confidence level.}
\item{seed}{Random seed; the global RNG state is preserved.}
\item{method}{Selection or importance method.}
\item{v, repeats}{Cross-validation folds and repetitions.}
\item{groups}{Group vector/column/formula held out whole.}
\item{prop}{Fraction of rows used for selection in data splitting.}
}
\value{
Themes/scales/palette; diagnostic and coverage data frames; an
\code{mr_validation} object with selection frequencies; an
\code{mr_split_selection} list; an \code{mr_importance_boot} list.
}
\details{
\code{autoplot()} methods exist for \code{mr_fit} (diagnostics,
coefficients with optional declared SESOI equivalence band, and
added-variable plots), diagnostics, influence, collinearity (GVIF,
condition indices, correlation heatmap), validation (out-of-fold
calibration and metrics; bars are +/-1 sd across repeats, not a
confidence interval), importance (with bootstrap intervals via
\code{mr_importance_boot()}), bootstrap (distributions and intervals),
comparison, inference, selection, regularization, quantile, kernel,
recommendations and split selection.

Bootstrap types include cluster (whole clusters resampled) and
wild-cluster (Rademacher multiplier per cluster); intervals include BCa
(jackknife acceleration; needs large R, falls back to percentile with a
warning when unstable) and studentized (per-replicate SEs). Coverage is
calibrated with \code{mr_bootstrap_coverage()}, never assumed nominal.
Nested CV re-runs selection inside each training fold; data splitting
selects and estimates on disjoint halves.
}
\seealso{
\code{\link{multiRegFlow}} for the core workflow,
\code{\link{mr_table}} for the matching tables,
\code{\link{mr_bayes}} and \code{\link{mr_conformal}} for the
result classes plotted here.
}
\examples{
soil <- mr_example_data("soil_fertility")
fit <- mr_fit(yield_t_ha ~ soil_pH + organic_matter_pct +
                available_P_mg_dm3 + season_rain_mm, soil)
autoplot(fit)
autoplot(fit, type = "coefficients", sesoi = 0.1)
autoplot(mr_collinearity(fit))
b <- mr_bootstrap(fit, R = 199, interval = "bca", seed = 1)
autoplot(b)
mr_bootstrap_diagnostics(b)
mr_validate(fit, v = 5, repeats = 1,
            groups = rep(seq_len(12), length.out = nrow(soil)))

## Themes, palette and scales
theme_mr()
mr_palette()
ggplot2::ggplot(data.frame(x = 1:2, y = 1:2, g = c("a", "b")),
                ggplot2::aes(x, y, colour = g, fill = g)) +
  ggplot2::geom_point() + scale_colour_mr() + scale_fill_mr() +
  theme_mr_pub()

## Resampling diagnostics at small, fast sizes
mr_bootstrap_coverage(n = 40, R = 49, nsim = 5)
mr_validate_nested(fit, v = 3, repeats = 1)
mr_split_select(fit)
mr_importance_boot(fit, R = 49)
}
