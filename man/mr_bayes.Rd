\name{mr_bayes}
\alias{mr_bayes}
\alias{mr_bayes_prior_predictive}
\alias{mr_bayes_ppc}
\alias{mr_bayes_sensitivity}
\alias{mr_bayes_sbc}
\alias{mr_bayes_loo}
\alias{mr_bayes_compare}
\alias{mr_bayes_brms}
\title{Bayesian linear regression with a declared prior}
\description{
\code{mr_bayes()} is a base-R Gibbs sampler for the independent-prior
normal model (beta normal, sigma^2 inverse-gamma; weights are precision
weights, offset carried). The prior is mandatory and declared:
\code{beta_sd}, \code{sigma_shape} and \code{sigma_rate} have no silent
defaults, and unknown prior keys error. No Bayes factor is computed.
Summaries report HDI and equal-tailed 89/95 intervals side by side, pd
(never converted to a p-value), ROPE only when declared, ESS, MCSE and
split-Rhat with fail-closed convergence flags.

\code{mr_bayes_prior_predictive()} checks the prior on the response
scale before fitting; \code{mr_bayes_ppc()} is the posterior predictive
check; \code{mr_bayes_sensitivity()} refits exactly under scaled priors;
\code{mr_bayes_sbc()} is simulation-based calibration;
\code{mr_bayes_loo()} is PSIS-LOO with Pareto-k bands and no automatic
method switch; \code{mr_bayes_compare()} gives ELPD differences with
standard errors and stacking weights. \code{mr_bayes_brms()} is the
optional guarded brms backend (Suggests, never Imports) and also
requires a declared prior.
}
\usage{
mr_bayes(x, prior = NULL, rope = NULL, chains = 4L, iter = 2000L,
  warmup = 1000L, seed = 123L)
mr_bayes_prior_predictive(x, prior = NULL, nsim = 1000L, seed = 123L)
mr_bayes_ppc(object, seed = 123L)
mr_bayes_sensitivity(x, prior = NULL, scales = c(0.5, 2), chains = 4L,
  iter = 1000L, warmup = 500L, seed = 123L)
mr_bayes_sbc(x, prior = NULL, nsim = 100L, chains = 2L, iter = 500L,
  warmup = 250L, seed = 123L)
mr_bayes_loo(object)
mr_bayes_compare(models)
mr_bayes_brms(x, prior, chains = 4L, iter = 2000L, warmup = 1000L,
  seed = 123L, ...)
}
\arguments{
\item{x}{An OLS \code{mr_fit} object.}
\item{prior}{Declared prior list: \code{beta_sd} (scalar, per
coefficient, or named), \code{sigma_shape}, \code{sigma_rate}, and
optionally \code{beta_mean} (default 0, recorded). For
\code{mr_bayes_brms()}, a declared brms prior.}
\item{rope}{Optional declared length-2 region of practical equivalence.}
\item{chains, iter, warmup}{MCMC size per chain.}
\item{seed}{Seed; the global RNG state is preserved.}
\item{nsim}{Number of simulations.}
\item{object}{An \code{mr_bayes} object.}
\item{scales}{Multiplicative prior-scaling factors, applied one at a time.}
\item{models}{Named list of at least two \code{mr_bayes} objects on the
same observations.}
\item{...}{Further \code{brms::brm()} arguments.}
}
\value{Result objects with \code{tidy()}/\code{glance()}/
\code{autoplot()} methods; see the function documentation in the
source for fields.}
\details{
The prior is part of the analysis and is recorded in every result:
there are no silent default priors, and an undeclared or incomplete
prior errors. Convergence is fail-closed (split-Rhat and ESS flags
warn and mark the fit not converged). \code{mr_bayes_sbc()} checks the
implementation itself by simulation-based calibration under the
declared prior; \code{mr_bayes_loo()} flags Pareto-k above 0.7 as
unreliable instead of switching method silently, and
\code{mr_bayes_compare()} reports ELPD differences with standard
errors, never Bayes factors. \code{mr_bayes_brms()} is the optional
\pkg{brms} backend (Suggests, never Imports) and likewise requires a
declared prior.
}
\seealso{
\code{\link{multiRegFlow}} for the OLS workflow the Bayesian fit
builds on; \code{\link{mr_table}} and \code{\link{mr_plot}} for
tabulating and plotting these results; \code{\link{mr_conformal}}
for prediction intervals and model stacking.
}
\examples{
set.seed(1)
d <- data.frame(y = rnorm(60), x1 = rnorm(60))
d$y <- 1 + 2 * d$x1 + rnorm(60)
fit <- mr_fit(y ~ x1, data = d)
prior <- list(beta_sd = 5, sigma_shape = 2, sigma_rate = 1)
mr_bayes_prior_predictive(fit, prior, nsim = 200)
b <- mr_bayes(fit, prior, chains = 2, iter = 500, warmup = 250)
tidy(b)
mr_bayes_ppc(b)
mr_bayes_sensitivity(fit, prior, scales = 2, chains = 2,
                     iter = 300, warmup = 150)
mr_bayes_sbc(fit, prior, nsim = 10, chains = 2, iter = 200,
             warmup = 100)
mr_bayes_loo(b)
b0 <- mr_bayes(mr_fit(y ~ 1, data = d), prior, chains = 2,
               iter = 500, warmup = 250)
mr_bayes_compare(list(full = b, intercept = b0))
if (requireNamespace("brms", quietly = TRUE))
  mr_bayes_brms(fit, prior = brms::set_prior("normal(0, 5)"),
                chains = 2, iter = 500, warmup = 250)
}
