\name{mr_conformal}
\alias{mr_conformal}
\alias{mr_conformal_coverage}
\alias{mr_tost}
\alias{mr_sensitivity_confounding}
\alias{mr_stacking}
\title{Conformal intervals, equivalence, sensitivity and stacking}
\description{
\code{mr_conformal()} gives split (optionally grouped), jackknife+
(exact OLS leave-one-out), CV+ and CQR prediction intervals. The
guarantee is marginal at the declared level under exchangeability; it
is not conditional and not a confidence interval for the mean.
\code{mr_conformal_coverage()} is a known-truth coverage harness with
MCSE.

\code{mr_tost()} is TOST equivalence testing against a mandatory
declared SESOI. \code{mr_sensitivity_confounding()} reports
Cinelli-Hazlett partial-R2 robustness values, adjusted estimates under
a declared hypothetical confounder, and observed-covariate
benchmarking. \code{mr_stacking()} fits simplex weights on out-of-fold
predictions; the stacked OOF error is optimistic for future error and
that is declared.
}
\usage{
mr_conformal(x, newdata = NULL, level = 0.90,
  method = c("split", "jackknife_plus", "cv_plus", "cqr"),
  calibration_prop = 0.5, v = 5L, groups = NULL, seed = 123L,
  offset_new = NULL)
mr_conformal_coverage(n = 100L, p = 3L, level = 0.90,
  method = c("split", "jackknife_plus"), nsim = 200L, n_test = 200L,
  sigma = 1, beta_sd = 1, seed = 123L)
mr_tost(x, sesoi, vcov = "classical", cluster = NULL, alpha = 0.05)
mr_sensitivity_confounding(x, alpha = 0.05, r2_treatment = NULL,
  r2_outcome = NULL, benchmark = NULL)
mr_stacking(models, v = 5L, groups = NULL, seed = 123L)
}
\arguments{
\item{x}{An OLS \code{mr_fit} object.}
\item{newdata}{Data frame to predict; default used data (in-sample,
labelled).}
\item{level}{Marginal coverage level.}
\item{method}{Conformal method.}
\item{calibration_prop}{Calibration fraction (split/CQR).}
\item{v}{Number of folds.}
\item{groups}{Optional group vector aligned to used rows.}
\item{seed}{Seed; global RNG preserved.}
\item{offset_new}{Offset values for \code{newdata} when the fit has an offset; never guessed.}
\item{n, p, nsim, n_test, sigma, beta_sd}{Coverage-simulation design.}
\item{sesoi}{Declared smallest effect size of interest (mandatory).}
\item{vcov, cluster}{Passed to \code{\link{mr_inference}}.}
\item{alpha}{One-sided TOST level / sensitivity significance level.}
\item{r2_treatment, r2_outcome}{Declared hypothetical confounder
partial R2s (both or neither).}
\item{benchmark}{Optional observed covariate name for benchmarking.}
\item{models}{Named list of at least two \code{mr_fit} objects.}
}
\value{Result objects with \code{tidy()}/\code{glance()}/
\code{autoplot()} methods.}
\details{
Conformal coverage is marginal at the declared level under
exchangeability of calibration and future observations; it is not
conditional coverage and not a confidence interval for the mean, and
the result note says so. Grouped splitting keeps whole groups on one
side of the calibration split. \code{mr_tost()} requires a declared
SESOI: equivalence is never assessed against an unstated bound.
\code{mr_sensitivity_confounding()} is a bound argument (how strong
an unobserved confounder would have to be), not evidence for or
against such a confounder. In \code{mr_stacking()} the weights are
fitted on the same out-of-fold predictions used to report the stacked
error, so that error is optimistic for future data; nested validation
is the honest route for the stacking procedure itself.
}
\seealso{
\code{\link{multiRegFlow}} for the core workflow and validation,
\code{\link{mr_table}} and \code{\link{mr_plot}} for tabulating
and plotting these results, \code{\link{mr_bayes}} for the Bayesian
workflow.
}
\examples{
set.seed(1)
d <- data.frame(x1 = rnorm(80), x2 = rnorm(80))
d$y <- 1 + 2 * d$x1 + 0.5 * d$x2 + rnorm(80)
fit <- mr_fit(y ~ x1 + x2, data = d)
mr_conformal(fit, newdata = d[1:3, ], method = "jackknife_plus")
mr_conformal(fit, newdata = d[1:3, ], method = "split")
mr_conformal_coverage(nsim = 20, n_test = 50)
mr_tost(fit, sesoi = 0.5)
mr_sensitivity_confounding(fit, benchmark = "x2")
mr_stacking(list(full = fit,
                 reduced = mr_fit(y ~ x1, data = d)), v = 5)
}
