\name{mr_table}
\alias{mr_table}
\alias{mr_table_coefs}
\alias{mr_table_models}
\alias{mr_table_diagnostics}
\alias{mr_format_p}
\alias{tidy}
\alias{glance}
\alias{as_tibble}
\title{Tidy/glance results and tinytable tables}
\description{
\code{tidy()} returns one row per estimable unit (coefficient, term,
diagnostic test, metric) and \code{glance()} exactly one summary row, for
\code{mr_fit} and every result class (\code{mr_inference},
\code{mr_diagnostics}, \code{mr_collinearity}, \code{mr_influence},
\code{mr_bootstrap}, \code{mr_validation}, \code{mr_comparison},
\code{mr_selection}, \code{mr_regularization}, \code{mr_quantile},
\code{mr_kernel}, \code{mr_importance}, \code{mr_recommendations}).
Results with several tables take a validated \code{component} argument.
Uncertainty is labelled when present and its absence is declared in the
\code{note} attribute when not computed; NA cells are counted in
\code{n_na}. \code{as_tibble()} delegates to \code{tidy()}.

\code{mr_table()} is the single tinytable renderer for the package;
\code{mr_table_coefs()}, \code{mr_table_models()} and
\code{mr_table_diagnostics()} build on \code{\link{mr_inference}},
\code{\link{mr_compare}} and \code{\link{mr_diagnose}} respectively, so a
table can never disagree with the underlying inference. With
\code{format = "tibble"} the underlying data are returned unchanged.
Inferential fit and out-of-fold predictive performance stay in separate
tables, and non-comparable AIC/BIC are flagged in the table notes.

\code{mr_format_p()} formats exact p-values without significance stars and
never prints zero (values below \eqn{10^{-\mathrm{digits}}} appear as
e.g. \code{"<0.001"}).
}
\usage{
tidy(x, ...)
glance(x, ...)
as_tibble(x, ..., .rows = NULL,
  .name_repair = c("check_unique", "unique", "universal", "minimal",
    "unique_quiet", "universal_quiet"),
  rownames = pkgconfig::get_config("tibble::rownames", NULL))
mr_format_p(p, digits = 3L)
mr_table(x, format = c("tinytable", "tibble", "markdown", "html", "latex",
  "typst"), digits = 4L, caption = NULL, notes = NULL, ...)
mr_table_coefs(x, vcov = "classical", cluster = NULL, conf = 0.95,
  format = c("tinytable", "tibble", "markdown", "html", "latex", "typst"),
  digits = 4L, caption = NULL)
mr_table_models(..., component = c("inference", "prediction"),
  validation = TRUE, v = 10, repeats = 3, seed = 123,
  format = c("tinytable", "tibble", "markdown", "html", "latex", "typst"),
  digits = 4L, caption = NULL)
mr_table_diagnostics(x, component = c("tests", "fit", "residuals",
  "influence"), format = c("tinytable", "tibble", "markdown", "html",
  "latex", "typst"), digits = 4L, caption = NULL)
}
\arguments{
\item{x}{A multiRegFlow result object (or data frame for \code{mr_table}).}
\item{...}{Method arguments, e.g. \code{vcov}/\code{cluster}/\code{conf}
for \code{tidy.mr_fit}, \code{component} where applicable; \code{mr_fit}
objects for \code{mr_table_models}.}
\item{p}{Numeric vector of p-values in [0, 1].}
\item{digits}{Significant digits (rendering) or decimal places
(\code{mr_format_p}).}
\item{format}{\code{"tinytable"}, \code{"tibble"}, \code{"markdown"},
\code{"html"}, \code{"latex"} or \code{"typst"}.}
\item{caption}{Optional table caption.}
\item{notes}{Optional table notes; notes carried by the tidy result are
appended.}
\item{vcov, cluster, conf}{Passed to \code{\link{mr_inference}}.}
\item{component}{Which table of a multi-table result.}
\item{validation, v, repeats, seed}{Passed to \code{\link{mr_compare}}.}
\item{.rows}{Number of rows (\pkg{tibble} generic argument; the
\code{mr_*} methods delegate to \code{tidy()} through \code{...}).}
\item{.name_repair}{Treatment of problematic column names, as in
\code{tibble::as_tibble()}.}
\item{rownames}{How to treat existing row names, as in
\code{tibble::as_tibble()}.}
}
\value{A tibble, a tinytable object, or rendered text, per \code{format};
a character vector for \code{mr_format_p}.}
\details{
\code{tidy()}, \code{glance()} and \code{as_tibble()} are the single
extraction route for every result class, and the \code{mr_table*()}
renderers consume exactly those results, so a printed table can never
disagree with the underlying inference. \code{as_tibble()} is
re-exported from \pkg{tibble}; its \code{mr_*} methods delegate to
\code{tidy()}. Multi-table results select their table with the
validated \code{component} argument; an unknown component errors
instead of silently returning another table. Notes carried by a tidy
result (covariance used, declared absence of uncertainty, NA count)
are appended to the rendered table notes.
}
\seealso{
\code{\link{mr_fit}} and the core workflow in
\code{\link{multiRegFlow}}; \code{\link{mr_plot}} for the matching
figures; \code{\link{mr_bayes}} and \code{\link{mr_conformal}} for
the result classes tabulated here.
}
\examples{
d <- mr_example_data("soil_fertility")
fit <- mr_fit(yield_t_ha ~ organic_matter_pct + available_P_mg_dm3, d)
tidy(fit)
glance(fit)
as_tibble(fit)
mr_table(fit, format = "tibble")
mr_table_coefs(fit, format = "tibble")
reduced <- mr_fit(yield_t_ha ~ organic_matter_pct, d)
mr_table_models(full = fit, reduced = reduced, validation = FALSE,
                format = "tibble")
mr_table_diagnostics(fit, format = "tibble")
mr_format_p(c(1e-9, 0.04))
}
