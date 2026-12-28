# Multicollinearity: VIF, condition indices and agronomic interpretation

*Package version: multiRegFlow 0.3.0.*

## Collinearity is not merely a threshold problem

In agronomy, correlated predictors are often expected. Soil organic
matter, CEC and clay can co-vary; N rate, N uptake and canopy N
represent related processes; plant height, leaf area and biomass can
track plant vigor. The question is not simply whether two predictors
correlate, but whether the data contain enough independent information
to estimate their conditional effects.

For predictor $`X_j`$, VIF is based on the coefficient of determination
from regressing $`X_j`$ on the remaining predictors. Large VIF therefore
indicates that the unique variation available for estimating its slope
is limited.

## Example 1: deliberately collinear N-status indicators

\
`d`` ``<-`` `[`mr_example_data`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md)`(``"agronomy_collinear"``)`\
`fit`` ``<-`` `[`mr_fit`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md)`(``yield_t_ha`` ``~`` ``.``, ``d``)`\
`col`` ``<-`` `[`mr_collinearity`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md)`(``fit``)`\
`col``$``VIF`\
`#>                   term df       VIF      GVIF GVIF_adj  tolerance flag_vif5`\
`#> 1         N_rate_kg_ha  1 11.449832 11.449832 3.383760 0.08733752      TRUE`\
`#> 2       N_uptake_kg_ha  1  8.485220  8.485220 2.912940 0.11785198      TRUE`\
`#> 3        canopy_N_g_m2  1  1.707740  1.707740 1.306805 0.58556922     FALSE`\
`#> 4                 NDVI  1  3.597993  3.597993 1.896838 0.27793270     FALSE`\
`#> 5       season_rain_mm  1  1.033892  1.033892 1.016805 0.96721862     FALSE`\
`#> 6 soil_mineral_N_mg_kg  1  1.024386  1.024386 1.012120 0.97619415     FALSE`\
`#>   flag_vif10`\
`#> 1       TRUE`\
`#> 2      FALSE`\
`#> 3      FALSE`\
`#> 4      FALSE`\
`#> 5      FALSE`\
`#> 6      FALSE`

\
[`head`](https://rdrr.io/r/utils/head.html)`(``col``$``correlations``, ``10``)`\
`#>             term1                term2 correlation abs_correlation`\
`#> 1    N_rate_kg_ha       N_uptake_kg_ha  0.93898235      0.93898235`\
`#> 4    N_rate_kg_ha                 NDVI  0.84737848      0.84737848`\
`#> 5  N_uptake_kg_ha                 NDVI  0.79671287      0.79671287`\
`#> 2    N_rate_kg_ha        canopy_N_g_m2  0.63003106      0.63003106`\
`#> 3  N_uptake_kg_ha        canopy_N_g_m2  0.60092016      0.60092016`\
`#> 6   canopy_N_g_m2                 NDVI  0.55493868      0.55493868`\
`#> 13  canopy_N_g_m2 soil_mineral_N_mg_kg -0.14581160      0.14581160`\
`#> 8  N_uptake_kg_ha       season_rain_mm  0.10920771      0.10920771`\
`#> 7    N_rate_kg_ha       season_rain_mm  0.10514353      0.10514353`\
`#> 12 N_uptake_kg_ha soil_mineral_N_mg_kg -0.07916093      0.07916093`\
`col``$``condition_index`\
`#>   dimension condition_index flag_ci15 flag_ci30`\
`#> 1      Dim1        1.000000     FALSE     FALSE`\
`#> 2      Dim2        7.958194     FALSE     FALSE`\
`#> 3      Dim3       11.602125     FALSE     FALSE`\
`#> 4      Dim4       17.055871      TRUE     FALSE`\
`#> 5      Dim5       30.035204      TRUE      TRUE`\
`#> 6      Dim6       38.927145      TRUE      TRUE`\
`#> 7      Dim7       50.357935      TRUE      TRUE`

Variance-decomposition proportions help identify which coefficient
dimensions are associated with high condition indices.

\
[`round`](https://rdrr.io/r/base/Round.html)`(``col``$``variance_decomposition``, ``3``)`\
`#>                       Dim1  Dim2  Dim3  Dim4  Dim5  Dim6  Dim7`\
`#> (Intercept)          0.000 0.001 0.009 0.057 0.083 0.438 0.412`\
`#> N_rate_kg_ha         0.000 0.007 0.007 0.009 0.001 0.165 0.811`\
`#> N_uptake_kg_ha       0.000 0.013 0.015 0.035 0.019 0.588 0.330`\
`#> canopy_N_g_m2        0.000 0.001 0.002 0.127 0.664 0.110 0.096`\
`#> NDVI                 0.000 0.001 0.000 0.012 0.292 0.183 0.512`\
`#> season_rain_mm       0.001 0.007 0.378 0.451 0.030 0.086 0.048`\
`#> soil_mineral_N_mg_kg 0.002 0.464 0.360 0.080 0.046 0.027 0.022`

A high condition index becomes more informative when two or more
variables have large variance proportions concentrated in the same
high-index dimension.

## Example 2: soil fertility variables

\
`soil`` ``<-`` `[`mr_example_data`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md)`(``"soil_fertility"``)`\
`fit_soil`` ``<-`` `[`mr_fit`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md)`(`\
`  ``yield_t_ha`` ``~`` ``soil_pH`` ``+`` ``organic_matter_pct`` ``+`` ``clay_pct`` ``+`` ``CEC_cmolc_dm3`` ``+`\
`    ``available_P_mg_dm3`` ``+`` ``exchangeable_K_mg_dm3`` ``+`` ``soil_moisture_pct``,`\
`  ``soil`\
`)`\
`col_soil`` ``<-`` `[`mr_collinearity`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md)`(``fit_soil``)`\
`col_soil``$``VIF`\
`#>                    term df      VIF     GVIF GVIF_adj tolerance flag_vif5`\
`#> 1               soil_pH  1 1.079348 1.079348 1.038917 0.9264855     FALSE`\
`#> 2    organic_matter_pct  1 1.598825 1.598825 1.264447 0.6254592     FALSE`\
`#> 3              clay_pct  1 3.713320 3.713320 1.926998 0.2693008     FALSE`\
`#> 4         CEC_cmolc_dm3  1 4.281042 4.281042 2.069068 0.2335880     FALSE`\
`#> 5    available_P_mg_dm3  1 1.017423 1.017423 1.008674 0.9828751     FALSE`\
`#> 6 exchangeable_K_mg_dm3  1 1.044288 1.044288 1.021904 0.9575906     FALSE`\
`#> 7     soil_moisture_pct  1 1.024203 1.024203 1.012029 0.9763686     FALSE`\
`#>   flag_vif10`\
`#> 1      FALSE`\
`#> 2      FALSE`\
`#> 3      FALSE`\
`#> 4      FALSE`\
`#> 5      FALSE`\
`#> 6      FALSE`\
`#> 7      FALSE`\
[`head`](https://rdrr.io/r/utils/head.html)`(``col_soil``$``correlations``, ``8``)`\
`#>                 term1                 term2 correlation abs_correlation`\
`#> 6            clay_pct         CEC_cmolc_dm3  0.78397595      0.78397595`\
`#> 5  organic_matter_pct         CEC_cmolc_dm3  0.39062683      0.39062683`\
`#> 13           clay_pct exchangeable_K_mg_dm3  0.18659494      0.18659494`\
`#> 14      CEC_cmolc_dm3 exchangeable_K_mg_dm3  0.18610336      0.18610336`\
`#> 2             soil_pH              clay_pct  0.17079525      0.17079525`\
`#> 1             soil_pH    organic_matter_pct -0.11147098      0.11147098`\
`#> 16            soil_pH     soil_moisture_pct  0.09309839      0.09309839`\
`#> 20 available_P_mg_dm3     soil_moisture_pct  0.08405767      0.08405767`

Here CEC, clay and organic matter have an agronomic reason to share
information. If the goal is to estimate the effect of available P while
adjusting for soil buffering properties, dropping all correlated soil
descriptors merely to reduce VIF can change the scientific estimand.

## Example 3: plant growth indicators

\
`plant`` ``<-`` `[`mr_example_data`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md)`(``"plant_growth"``)`\
`fit_plant`` ``<-`` `[`mr_fit`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md)`(`\
`  ``biomass_g`` ``~`` ``leaf_area_cm2`` ``+`` ``chlorophyll_spad`` ``+`` ``leaf_N_pct`` ``+`\
`    ``stomatal_conductance`` ``+`` ``plant_height_cm`` ``+`` ``root_mass_g`` ``+`\
`    ``specific_leaf_area_cm2_g``,`\
`  ``plant`\
`)`\
[`mr_collinearity`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md)`(``fit_plant``)``$``VIF`\
`#>                       term df      VIF     GVIF GVIF_adj tolerance flag_vif5`\
`#> 1            leaf_area_cm2  1 1.023202 1.023202 1.011534 0.9773243     FALSE`\
`#> 2         chlorophyll_spad  1 1.033957 1.033957 1.016837 0.9671583     FALSE`\
`#> 3               leaf_N_pct  1 1.013308 1.013308 1.006632 0.9868669     FALSE`\
`#> 4     stomatal_conductance  1 1.038567 1.038567 1.019101 0.9628651     FALSE`\
`#> 5          plant_height_cm  1 1.028080 1.028080 1.013943 0.9726870     FALSE`\
`#> 6              root_mass_g  1 1.029847 1.029847 1.014814 0.9710178     FALSE`\
`#> 7 specific_leaf_area_cm2_g  1 1.012667 1.012667 1.006314 0.9874915     FALSE`\
`#>   flag_vif10`\
`#> 1      FALSE`\
`#> 2      FALSE`\
`#> 3      FALSE`\
`#> 4      FALSE`\
`#> 5      FALSE`\
`#> 6      FALSE`\
`#> 7      FALSE`

This third example demonstrates that the same diagnostics can be used
when predictors represent physiology and morphology rather than soil
attributes.

## Why VIF = 5 or 10 is not a universal decision rule

Thresholds are useful for screening, but their practical meaning depends
on the scientific objective, sample size, effect size, measurement
precision and the role of the predictor. A high VIF may be acceptable
for a nuisance covariate that must remain in the model, while it may
seriously limit attempts to separate the effects of two competing
treatments or nutrient indicators.

`multiRegFlow` therefore returns two flags, VIF \>= 5 and VIF \>= 10,
but never automatically removes a term.

## Compare OLS with ridge under collinearity

\
`if`` ``(`[`requireNamespace`](https://rdrr.io/r/base/ns-load.html)`(``"glmnet"``, quietly ``=`` ``TRUE``)``)`` ``{`\
`  ``ridge`` ``<-`` `[`mr_regularize`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md)`(``fit``, ``"ridge"``, nfolds ``=`` ``5``, seed ``=`` ``44``)`\
`  ``ridge``$``coefficients`\
`}`

Ridge does not make collinearity disappear. It changes the estimation
problem by shrinking coefficients, which can greatly improve stability
and prediction. For explanatory work, this makes ridge a useful
sensitivity analysis rather than an automatic replacement for the
prespecified OLS estimand.

## Compare selection stability

\
`# Stability selection delegates to the Suggests backends stabs + glmnet;`\
`# the chunk runs whenever both are installed and is skipped, with this`\
`# declared guard, otherwise.`\
`if`` ``(`[`requireNamespace`](https://rdrr.io/r/base/ns-load.html)`(``"stabs"``, quietly ``=`` ``TRUE``)`` ``&&`\
`    `[`requireNamespace`](https://rdrr.io/r/base/ns-load.html)`(``"glmnet"``, quietly ``=`` ``TRUE``)``)`` ``{`\
`  ``stab`` ``<-`` `[`mr_select`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md)`(``fit``, ``"stability"``, cutoff ``=`` ``0.75``, PFER ``=`` ``1``)`\
`  ``stab``$``selected`\
`  `[`sort`](https://rdrr.io/r/base/sort.html)`(``stab``$``selection_probabilities``, decreasing ``=`` ``TRUE``)`\
`}`` ``else`` ``{`\
`  `[`message`](https://rdrr.io/r/base/message.html)`(``"Skipped: stability selection requires Suggests packages "``,`\
`          ``"'stabs' and 'glmnet', not installed."``)`\
`}`\
`#> Skipped: stability selection requires Suggests packages 'stabs' and 'glmnet', not installed.`

If two correlated indicators alternate across resamples, the instability
itself is scientifically informative. It suggests that the dataset
supports a shared signal more strongly than a unique ranking between the
indicators.

## Practical decisions

When multicollinearity is substantial, consider:

- retaining scientifically mandatory variables and emphasizing their
  joint role;
- choosing one indicator based on measurement quality or biological
  priority, not p-value alone;
- creating a justified composite if several measurements represent one
  construct;
- using ridge for coefficient stabilization or prediction;
- using stability selection when variable-screening reproducibility is
  important;
- collecting data that separate the predictors more effectively in
  future experiments.

The final decision should follow the research question rather than an
arbitrary VIF target.
