# Reporting, audit trails and reproducible regression workflows

*Package version: multiRegFlow 0.3.0.*

## Why an audit trail matters

A multiple-regression result is not just a final coefficient table.
Reproducible analysis requires a record of the scientific goal,
candidate variables, model formula, diagnostics, treatment of
heteroscedasticity, influence assessment, selection or regularization
decisions, resampling settings and predictive validation.

[`mr_report()`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md)
creates a compact Markdown record from an OLS reference model. It is
designed to accompany, not replace, scientific interpretation.

## Example 1: explanatory soil report

\
`soil`` ``<-`` `[`mr_example_data`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md)`(``"soil_fertility"``)`\
`fit_soil`` ``<-`` `[`mr_fit`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md)`(`\
`  ``yield_t_ha`` ``~`` ``soil_pH`` ``+`` ``organic_matter_pct`` ``+`` ``clay_pct`` ``+`\
`    ``available_P_mg_dm3`` ``+`` ``exchangeable_K_mg_dm3`` ``+`\
`    ``soil_moisture_pct`` ``+`` ``season_rain_mm``,`\
`  ``soil``,`\
`  goal ``=`` ``"explanation"`\
`)`\
`rep1`` ``<-`` `[`mr_report`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md)`(``fit_soil``)`\
[`cat`](https://rdrr.io/r/base/cat.html)`(`[`substr`](https://rdrr.io/r/base/substr.html)`(``rep1``, ``1``, ``1600``)``)`\
`#> # multiRegFlow analysis report`\
`#> `\
`` #> - Engine: `ols` ``\
`` #> - Goal: `explanation` ``\
`` #> - Formula: `yield_t_ha ~ soil_pH + organic_matter_pct + clay_pct + available_P_mg_dm3 +      exchangeable_K_mg_dm3 + soil_moisture_pct + season_rain_mm` ``\
`#> - Complete observations: 180`\
`#> `\
`#> ## Model fit`\
`#> `\
`#> - R-squared: 0.4182`\
`#> - Adjusted R-squared: 0.3945`\
`#> - Residual sigma: 0.5777`\
`#> - AIC: 323.12`\
`#> - BIC: 351.85`\
`#> `\
`#> ## Diagnostic screens`\
`#> `\
`#> - Breusch-Pagan p-value: 0.955`\
`#> - Fitted-value-power specification p-value: 0.270`\
`#> - Shapiro-Wilk p-value: 0.232`\
`#> `\
`#> ## Coefficient inference (classical)`\
`#> `\
`#> | term | estimate | std_error | p_value | conf_low | conf_high |`\
`#> | --- | --- | --- | --- | --- | --- |`\
`#> | (Intercept) | 1.595 | 0.594 | 0.008 | 0.423 | 2.768 |`\
`#> | soil_pH | -0.03938 | 0.0735 | 0.593 | -0.1845 | 0.1057 |`\
`#> | organic_matter_pct | 0.1614 | 0.0566 | 0.005 | 0.04969 | 0.2731 |`\
`#> | clay_pct | -0.002612 | 0.004969 | 0.600 | -0.01242 | 0.007196 |`\
`#> | available_P_mg_dm3 | 0.02725 | 0.004622 | <0.001 | 0.01813 | 0.03638 |`\
`#> | exchangeable_K_mg_dm3 | 0.007142 | 0.001276 | <0.001 | 0.004622 | 0.009662 |`\
`#> | soil_moisture_pct | 0.02481 | 0.01026 | 0.017 | 0.004546 | 0.04506 |`\
`#> | season_rain_mm | 0.003263 | 0.0004952 | <0.001 | 0.002285 | 0.00424 |`\
`#> `\
`#> ## Collinearity`\
`#> `\
`#> | term | df | VIF | GVIF | GVIF_adj | tolerance | flag_vif5 | flag_vif10 |`\
`#> | --- | --- | --- | --- | --- | --- | --- | --- |`\
`#> | clay_pct |     1 | 1.074 | 1.074 | 1.037 | 0.9308 | FALSE | FALSE |`\
`#> | soil_pH |     1 | 1.067 | 1.067 | 1.033 | 0.9373 | FALSE | FALSE |`\
`#> | exchangeable_K_mg_dm3 |     1 | 1.041 | 1.041 |  1.02 | 0.9604 | FALSE | FALSE |`\
`#> | season_rain_mm |     1 | 1.027 | 1.027 | 1.`

When heteroscedasticity is detected and `sandwich` is available, the
default `vcov = "auto"` changes the reported coefficient uncertainty to
HC3 while leaving the OLS coefficients unchanged.

## Example 2: explicitly classical report

\
`rep2`` ``<-`` `[`mr_report`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md)`(``fit_soil``, vcov ``=`` ``"classical"``)`\
[`cat`](https://rdrr.io/r/base/cat.html)`(`[`substr`](https://rdrr.io/r/base/substr.html)`(``rep2``, ``1``, ``800``)``)`\
`#> # multiRegFlow analysis report`\
`#> `\
`` #> - Engine: `ols` ``\
`` #> - Goal: `explanation` ``\
`` #> - Formula: `yield_t_ha ~ soil_pH + organic_matter_pct + clay_pct + available_P_mg_dm3 +      exchangeable_K_mg_dm3 + soil_moisture_pct + season_rain_mm` ``\
`#> - Complete observations: 180`\
`#> `\
`#> ## Model fit`\
`#> `\
`#> - R-squared: 0.4182`\
`#> - Adjusted R-squared: 0.3945`\
`#> - Residual sigma: 0.5777`\
`#> - AIC: 323.12`\
`#> - BIC: 351.85`\
`#> `\
`#> ## Diagnostic screens`\
`#> `\
`#> - Breusch-Pagan p-value: 0.955`\
`#> - Fitted-value-power specification p-value: 0.270`\
`#> - Shapiro-Wilk p-value: 0.232`\
`#> `\
`#> ## Coefficient inference (classical)`\
`#> `\
`#> | term | estimate | std_error | p_value | conf_low | conf_high |`\
`#> | --- | --- | --- | --- | --- | --- |`\
`#> | (Intercept) | 1.595 | 0.594 | 0.008 | 0.423 | 2.768 |`\
`#> | soil_pH | -0.03938 | 0.0735 | 0.593 | -0.1845 | 0.1057 |`\
`#> | organic_matter_pct | 0.1614 | 0.0566`

This is useful when the analyst needs to show exactly which covariance
estimator was used rather than rely on the automatic choice.

## Example 3: predictive report with cross-validation

\
`plant`` ``<-`` `[`mr_example_data`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md)`(``"plant_growth"``)`\
`fit_pred`` ``<-`` `[`mr_fit`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md)`(`\
`  ``biomass_g`` ``~`` ``leaf_area_cm2`` ``+`` ``chlorophyll_spad`` ``+`` ``leaf_N_pct`` ``+`\
`    ``stomatal_conductance`` ``+`` ``plant_height_cm`` ``+`` ``root_mass_g``,`\
`  ``plant``,`\
`  goal ``=`` ``"prediction"`\
`)`\
`rep3`` ``<-`` `[`mr_report`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md)`(``fit_pred``, validation ``=`` ``TRUE``,`\
`                  v ``=`` ``5``, repeats ``=`` ``3``, seed ``=`` ``90``)`\
[`cat`](https://rdrr.io/r/base/cat.html)`(`[`substr`](https://rdrr.io/r/base/substr.html)`(``rep3``, ``1``, ``1200``)``)`\
`#> # multiRegFlow analysis report`\
`#> `\
`` #> - Engine: `ols` ``\
`` #> - Goal: `prediction` ``\
`` #> - Formula: `biomass_g ~ leaf_area_cm2 + chlorophyll_spad + leaf_N_pct + stomatal_conductance +      plant_height_cm + root_mass_g` ``\
`#> - Complete observations: 160`\
`#> `\
`#> ## Model fit`\
`#> `\
`#> - R-squared: 0.7047`\
`#> - Adjusted R-squared: 0.6931`\
`#> - Residual sigma: 1.3604`\
`#> - AIC: 561.39`\
`#> - BIC: 585.99`\
`#> `\
`#> ## Diagnostic screens`\
`#> `\
`#> - Breusch-Pagan p-value: 0.008`\
`#> - Fitted-value-power specification p-value: <0.001`\
`#> - Shapiro-Wilk p-value: 0.473`\
`#> `\
`#> ## Coefficient inference (HC3)`\
`#> `\
`#> | term | estimate | std_error | p_value | conf_low | conf_high |`\
`#> | --- | --- | --- | --- | --- | --- |`\
`#> | (Intercept) | 1.104 | 1.639 | 0.501 | -2.133 | 4.342 |`\
`#> | leaf_area_cm2 | 0.1481 | 0.01504 | <0.001 | 0.1184 | 0.1778 |`\
`#> | chlorophyll_spad | 0.1767 | 0.01851 | <0.001 | 0.1402 | 0.2133 |`\
`#> | leaf_N_pct | 1.477 | 0.2659 | <0.001 | 0.9515 | 2.002 |`\
`#> | stomatal_conductance | 8.236 | 1.413 | <0.001 | 5.444 | 11.03 |`\
`#> | plant_height_cm | 0.02617 | 0.009823 | 0.009 | 0.006762 | 0.04558 |`\
`#> | root_mass_g | 0.09227 | 0.02817 | 0.001 | 0.03663 | 0.1479 |`\
`#> `\
`#> ## Collinearity`\
`#> `\
`#> | term | df | VIF | GVIF | GVIF_adj | tolerance | flag_vif5 | flag_vif10 |`\
`#> | --- | --- | --- | --- | --- | --- | --- |`

## Writing the report to disk

\
`tmp1`` ``<-`` `[`tempfile`](https://rdrr.io/r/base/tempfile.html)`(``fileext ``=`` ``".md"``)`\
[`mr_report`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md)`(``fit_soil``, file ``=`` ``tmp1``)`\
[`file.exists`](https://rdrr.io/r/base/files.html)`(``tmp1``)`\
`#> [1] TRUE`

\
`tmp2`` ``<-`` `[`tempfile`](https://rdrr.io/r/base/tempfile.html)`(``fileext ``=`` ``".md"``)`\
[`mr_report`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md)`(``fit_pred``, file ``=`` ``tmp2``, validation ``=`` ``TRUE``,`\
`          v ``=`` ``5``, repeats ``=`` ``2``, seed ``=`` ``91``)`\
[`file.info`](https://rdrr.io/r/base/file.info.html)`(``tmp2``)``$``size`\
`#> [1] 3812`

A project workflow can store these reports next to scripts, frozen data
and session information.

## Recommendation examples

The recommendation engine is most useful when compared across different
statistical problems.

\
[`mr_recommend`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md)`(``fit_soil``)`\
`#>         domain                                                finding`\
`#> 1 collinearity No strong VIF signal under the package screening rule.`\
`#> 2    influence    7 observation(s) exceed Cook's 4/n screening value.`\
`#> 3    selection            The declared goal is explanation/inference.`\
`#>                                                                                                      recommendation`\
`#> 1                                Still inspect correlated predictor groups when scientific redundancy is plausible.`\
`#> 2                Inspect leverage, DFFITS and DFBETAS; conduct sensitivity analysis rather than automatic deletion.`\
`#> 3 Treat automated selection as exploratory; prioritize prespecified scientific terms, effect sizes and uncertainty.`\
`#>   priority`\
`#> 1      low`\
`#> 2   medium`\
`#> 3     high`

\
`coll`` ``<-`` `[`mr_example_data`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md)`(``"agronomy_collinear"``)`\
`fit_coll`` ``<-`` `[`mr_fit`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md)`(``yield_t_ha`` ``~`` ``.``, ``coll``)`\
[`mr_recommend`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md)`(``fit_coll``)`\
`#>         domain                                              finding`\
`#> 1 collinearity                                Maximum VIF is 11.45.`\
`#> 2    influence 12 observation(s) exceed Cook's 4/n screening value.`\
`#> 3    selection          The declared goal is explanation/inference.`\
`#>                                                                                                                                 recommendation`\
`#> 1 Inspect condition indices and variance decomposition; retain scientifically required terms and compare OLS with ridge coefficient stability.`\
`#> 2                                           Inspect leverage, DFFITS and DFBETAS; conduct sensitivity analysis rather than automatic deletion.`\
`#> 3                            Treat automated selection as exploratory; prioritize prespecified scientific terms, effect sizes and uncertainty.`\
`#>   priority`\
`#> 1     high`\
`#> 2   medium`\
`#> 3     high`

\
`nl`` ``<-`` `[`mr_example_data`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md)`(``"irrigation_nonlinear"``)`\
`fit_nl`` ``<-`` `[`mr_fit`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md)`(`\
`  ``yield_t_ha`` ``~`` ``irrigation_mm`` ``+`` ``N_rate_kg_ha`` ``+`` ``mean_temp_C``,`\
`  ``nl`\
`)`\
[`mr_recommend`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md)`(``fit_nl``)`\
`#>         domain                                                finding`\
`#> 1 collinearity No strong VIF signal under the package screening rule.`\
`#> 2    influence   10 observation(s) exceed Cook's 4/n screening value.`\
`#> 3    selection            The declared goal is explanation/inference.`\
`#>                                                                                                      recommendation`\
`#> 1                                Still inspect correlated predictor groups when scientific redundancy is plausible.`\
`#> 2                Inspect leverage, DFFITS and DFBETAS; conduct sensitivity analysis rather than automatic deletion.`\
`#> 3 Treat automated selection as exploratory; prioritize prespecified scientific terms, effect sizes and uncertainty.`\
`#>   priority`\
`#> 1      low`\
`#> 2   medium`\
`#> 3     high`

The outputs differ because the problems differ. Collinearity motivates
stability analysis, a functional-form signal motivates nonlinear
sensitivity, and an explanatory goal discourages treating automated
selection as confirmatory.

## Capability audit

\
`cap`` ``<-`` `[`mr_capabilities`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md)`(``)`\
`cap`\
`#>                         module                  backend         package`\
`#> 1                          OLS                    stats            <NA>`\
`#> 2                  diagnostics             multiRegFlow            <NA>`\
`#> 3              influence flags             multiRegFlow            <NA>`\
`#> 4        VIF/condition indices multiRegFlow/performance     performance`\
`#> 5  robust covariance inference                 sandwich        sandwich`\
`#> 6            AIC/BIC selection                    stats            <NA>`\
`#> 7                 best subsets                    leaps           leaps`\
`#> 8      ridge/lasso/elastic net                   glmnet          glmnet`\
`#> 9          stability selection             stabs+glmnet           stabs`\
`#> 10                   bootstrap             multiRegFlow                `\
`#> 11     cross-engine validation             multiRegFlow                `\
`#> 12           robust regression               robustbase      robustbase`\
`#> 13         quantile regression                 quantreg        quantreg`\
`#> 14           kernel regression                       np              np`\
`#> 15                         GAM                     mgcv            mgcv`\
`#> 16     partial/semi-partial R2             multiRegFlow                `\
`#> 17              LMG importance                 relaimpo        relaimpo`\
`#> 18                        SHAP               kernelshap      kernelshap`\
`#> 19            marginal effects          marginaleffects marginaleffects`\
`#>    available`\
`#> 1       TRUE`\
`#> 2       TRUE`\
`#> 3       TRUE`\
`#> 4      FALSE`\
`#> 5       TRUE`\
`#> 6       TRUE`\
`#> 7      FALSE`\
`#> 8      FALSE`\
`#> 9      FALSE`\
`#> 10      TRUE`\
`#> 11      TRUE`\
`#> 12     FALSE`\
`#> 13      TRUE`\
`#> 14     FALSE`\
`#> 15      TRUE`\
`#> 16      TRUE`\
`#> 17     FALSE`\
`#> 18     FALSE`\
`#> 19     FALSE`

\
[`subset`](https://rdrr.io/r/base/subset.html)`(``cap``, ``!``available``)`\
`#>                     module                  backend         package available`\
`#> 4    VIF/condition indices multiRegFlow/performance     performance     FALSE`\
`#> 7             best subsets                    leaps           leaps     FALSE`\
`#> 8  ridge/lasso/elastic net                   glmnet          glmnet     FALSE`\
`#> 9      stability selection             stabs+glmnet           stabs     FALSE`\
`#> 12       robust regression               robustbase      robustbase     FALSE`\
`#> 14       kernel regression                       np              np     FALSE`\
`#> 17          LMG importance                 relaimpo        relaimpo     FALSE`\
`#> 18                    SHAP               kernelshap      kernelshap     FALSE`\
`#> 19        marginal effects          marginaleffects marginaleffects     FALSE`

\
[`table`](https://rdrr.io/r/base/table.html)`(``cap``$``backend``)`\
`#> `\
`#>                   glmnet               kernelshap                    leaps `\
`#>                        1                        1                        1 `\
`#>          marginaleffects                     mgcv             multiRegFlow `\
`#>                        1                        1                        5 `\
`#> multiRegFlow/performance                       np                 quantreg `\
`#>                        1                        1                        1 `\
`#>                 relaimpo               robustbase                 sandwich `\
`#>                        1                        1                        1 `\
`#>             stabs+glmnet                    stats `\
`#>                        1                        2`

This information is useful when a report depends on optional backends
that may not be installed on another computer.

## Minimum reproducibility record

For an analysis intended for publication or project review, save at
least:

- the original or analysis-ready data with provenance;
- the exact model formula and declared goal;
- package version and
  [`sessionInfo()`](https://rdrr.io/r/utils/sessionInfo.html);
- random seeds for bootstrap and validation;
- bootstrap type and number of replicates;
- covariance estimator used for inference;
- selection criterion, lambda rule or stability-selection settings;
- all exclusions and transformations with justification;
- out-of-fold metrics for predictive claims;
- scripts that regenerate tables and figures.

## Suggested Methods wording

A transparent Methods description should state that multiple linear
regression was fitted as a reference model, specify the candidate
predictors, describe residual and influence diagnostics, explain how
multicollinearity was evaluated, identify any robust covariance or
bootstrap analysis, and state whether variable selection or
regularization was exploratory. Predictive analyses should describe
cross-validation design and metrics.

## Suggested Results wording

Results should focus on estimates, uncertainty, effect sizes and
patterns that address the scientific question. Avoid repeating every
diagnostic statistic. Report material sensitivity to influential
observations, covariance estimators, selection procedures or flexible
alternatives when those analyses change the scientific conclusion.

## What the automated report intentionally does not do

[`mr_report()`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md)
does not infer the experimental design, decide whether a predictor is a
confounder, convert associations into causal effects, determine
biological relevance from p-values, or decide whether an influential
observation is invalid. Those decisions remain the analyst’s scientific
responsibility.

## Final integrated audit

\
[`list`](https://rdrr.io/r/base/list.html)`(`\
`  diagnostics ``=`` `[`mr_diagnose`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md)`(``fit_soil``)``,`\
`  collinearity ``=`` `[`mr_collinearity`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md)`(``fit_soil``)``$``VIF``,`\
`  importance ``=`` `[`mr_importance`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md)`(``fit_soil``, ``"semi_partial_r2"``)``,`\
`  recommendation ``=`` `[`mr_recommend`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md)`(``fit_soil``)`\
`)`\
`#> $diagnostics`\
`#> $goal`\
`#> [1] "explanation"`\
`#> `\
`#> $fit`\
`#>              n              p effective_rank    residual_df             R2 `\
`#>    180.0000000      7.0000000      8.0000000    172.0000000      0.4181638 `\
`#>    adjusted_R2          sigma            AIC            BIC `\
`#>      0.3944845      0.5777249    323.1179645    351.8545762 `\
`#> `\
`#> $rank`\
`#>                 rank_deficient n_to_effective_predictor_ratio `\
`#>                        0.00000                       25.71429 `\
`#> `\
`#> $residuals`\
`#>         mean           sd    shapiro_W    shapiro_p `\
`#> 1.394992e-17 5.663160e-01 9.898918e-01 2.324635e-01 `\
`#> `\
`#> $heteroscedasticity`\
`#> statistic        df   p.value `\
`#> 2.0886930 7.0000000 0.9547686 `\
`#> `\
`#> $specification`\
`#>   statistic         df1         df2     p.value `\
`#>   1.3209121   2.0000000 170.0000000   0.2696168 `\
`#> `\
`#> $influence`\
`#>            max_hat max_cooks_distance n_cook_gt_4_over_n `\
`#>         0.14240600         0.04164969         7.00000000 `\
`#> `\
`#> $plot_data`\
`#>     original_row   fitted     residual    rstandard   leverage cooks_distance`\
`#> 1              1 5.274500 -0.335301871 -0.591810834 0.03824615   1.741003e-03`\
`#> 2              2 5.939647 -0.141542522 -0.249516335 0.03587423   2.895722e-04`\
`#> 3              3 5.286434  0.315942022  0.564383271 0.06108922   2.590589e-03`\
`#> 4              4 5.230785 -0.165351644 -0.295440493 0.06149888   7.149612e-04`\
`#> 5              5 5.229481  0.642446271  1.150415013 0.06562256   1.161850e-02`\
`#> 6              6 5.797659 -0.283375366 -0.504040947 0.05299919   1.777299e-03`\
`#> 7              7 5.992944 -0.141216380 -0.251207240 0.05318824   4.431250e-04`\
`#> 8              8 5.577130 -0.212210539 -0.374539029 0.03817173   6.959026e-04`\
`#> 9              9 5.284302  0.567851001  0.992257763 0.01875471   2.352296e-03`\
`#> 10            10 5.170090  0.421144936  0.738330384 0.02519110   1.760918e-03`\
`#> 11            11 5.948691  0.656955992  1.154003207 0.02900649   4.972822e-03`\
`#> 12            12 6.487176  1.096471618  1.962096877 0.06435372   3.309885e-02`\
`#> 13            13 5.618991 -0.956480496 -1.696973745 0.04816911   1.821668e-02`\
`#> 14            14 5.276585  0.929667606  1.629515457 0.02479430   8.438838e-03`\
`#> 15            15 5.406258 -0.089303836 -0.160111735 0.06792320   2.335193e-04`\
`#> 16            16 5.781229  0.132598956  0.234634670 0.04312845   3.101735e-04`\
`#> 17            17 4.890195 -0.844160173 -1.488191320 0.03597125   1.032983e-02`\
`#> 18            18 6.205945  0.016571788  0.029217592 0.03615393   4.002642e-06`\
`#> 19            19 5.663563 -1.005250453 -1.765903626 0.02910479   1.168520e-02`\
`#> 20            20 5.429546 -0.178632906 -0.312003033 0.01788330   2.215706e-04`\
`#> 21            21 5.388378  0.282036111  0.498457251 0.04079507   1.320876e-03`\
`#> 22            22 5.827577 -0.283480667 -0.505587081 0.05808273   1.970318e-03`\
`#> 23            23 5.791065  0.323810347  0.564664170 0.01472201   5.955232e-04`\
`#> 24            24 5.608252 -0.740500653 -1.316576021 0.05219977   1.193311e-02`\
`#> 25            25 5.228284 -0.131695747 -0.234709642 0.05672258   4.140840e-04`\
`#> 26            26 5.486078 -0.265378333 -0.468725031 0.03959938   1.132354e-03`\
`#> 27            27 5.363231 -0.016724797 -0.029678668 0.04853962   5.617001e-06`\
`#> 28            28 5.972939 -0.735036434 -1.317813156 0.06788852   1.581052e-02`\
`#> 29            29 5.480567  0.756007437  1.322064470 0.02027392   4.521144e-03`\
`#> 30            30 5.387549  1.506241608  2.627009240 0.01502801   1.316166e-02`\
`#> 31            31 5.764942  0.670025466  1.173419375 0.02313644   4.076422e-03`\
`#> 32            32 5.356267  0.107520200  0.192613413 0.06639133   3.297840e-04`\
`#> 33            33 6.153588  0.254866413  0.454633087 0.05841195   1.602776e-03`\
`#> 34            34 6.436059 -0.102456433 -0.183289299 0.06381421   2.862461e-04`\
`#> 35            35 5.123160  1.125541990  1.990928801 0.04243173   2.195546e-02`\
`#> 36            36 5.883578  0.545415121  0.956846057 0.02651782   3.117482e-03`\
`#> 37            37 5.632924 -0.157588018 -0.280511336 0.05440894   5.659496e-04`\
`#> 38            38 5.078267 -0.438921181 -0.784375467 0.06182712   5.068204e-03`\
`#> 39            39 5.588068  0.244658602  0.429673105 0.02859029   6.792075e-04`\
`#> 40            40 5.775317  0.834569155  1.494304869 0.06544678   1.954667e-02`\
`#> 41            41 6.478771 -0.548517863 -0.977699564 0.05696348   7.217535e-03`\
`#> 42            42 5.929417 -0.670434345 -1.187179093 0.04448429   8.201842e-03`\
`#> 43            43 6.457136  0.079435587  0.140610567 0.04379260   1.131865e-04`\
`#> 44            44 6.376474  0.547847531  0.964504589 0.03335141   4.012030e-03`\
`#> 45            45 5.654331  0.467069161  0.831513232 0.05467344   4.998537e-03`\
`#> 46            46 5.502356 -0.585050213 -1.045776518 0.06229482   9.081831e-03`\
`#> 47            47 6.336004 -0.908332427 -1.587065070 0.01857307   5.958338e-03`\
`#> 48            48 6.221552  0.706518827  1.268985575 0.07126480   1.544566e-02`\
`#> 49            49 6.260805 -0.607271144 -1.082509998 0.05711385   8.872704e-03`\
`#> 50            50 6.125288 -0.104089915 -0.183551973 0.03648829   1.594868e-04`\
`#> 51            51 5.774633  0.138552145  0.241813543 0.01638971   1.217922e-04`\
`#> 52            52 6.015662  0.029135600  0.051294827 0.03337372   1.135542e-05`\
`#> 53            53 6.000037  0.113938055  0.200644497 0.03385813   1.763545e-04`\
`#> 54            54 5.463268  0.437578504  0.767407738 0.02586889   1.954892e-03`\
`#> 55            55 5.267613 -0.237267228 -0.422414466 0.05473027   1.291396e-03`\
`#> 56            56 6.107433  0.435819641  0.775122561 0.05282409   4.188439e-03`\
`#> 57            57 5.622943  1.172095386  2.043200953 0.01403488   7.428129e-03`\
`#> 58            58 5.701651  0.388070451  0.679967698 0.02410658   1.427644e-03`\
`#> 59            59 6.282291  0.073255207  0.130745488 0.05945110   1.350647e-04`\
`#> 60            60 5.826086 -0.105636734 -0.189875390 0.07263570   3.529776e-04`\
`#> 61            61 5.759410  0.184998300  0.326227047 0.03649639   5.039025e-04`\
`#> 62            62 5.132079 -0.271961609 -0.484538482 0.05612071   1.744911e-03`\
`#> 63            63 5.661133 -0.229734626 -0.413896923 0.07694767   1.785104e-03`\
`#> 64            64 6.087018  1.114571616  1.973866325 0.04470329   2.279012e-02`\
`#> 65            65 5.261480 -0.446062726 -0.787217174 0.03803217   3.062596e-03`\
`#> 66            66 5.781914  0.755843824  1.329496648 0.03161636   7.213547e-03`\
`#> 67            67 5.518032 -0.529945105 -0.928373847 0.02372139   2.617713e-03`\
`#> 68            68 5.556783  1.083284079  1.909113977 0.03532992   1.668544e-02`\
`#> 69            69 5.038395  0.943221440  1.668440342 0.04244492   1.542387e-02`\
`#> 70            70 5.480052  0.637908563  1.123381434 0.03390423   5.536027e-03`\
`#> 71            71 6.379073 -0.042940238 -0.076113639 0.04640994   3.524392e-05`\
`#> 72            72 5.462413  0.077065199  0.135419729 0.02968997   7.014119e-05`\
`#> 73            73 5.851826 -1.097046840 -1.978106446 0.07847138   4.164969e-02`\
`#> 74            74 5.715875 -0.890809827 -1.558200400 0.02077797   6.439891e-03`\
`#> 75            75 4.016755 -0.540611827 -0.989584435 0.10582366   1.448690e-02`\
`#> 76            76 5.872265  0.453790966  0.789964601 0.01132345   8.934081e-04`\
`#> 77            77 5.446473 -0.943911440 -1.671935751 0.04504890   1.648361e-02`\
`#> 78            78 6.154606  0.724178815  1.271917903 0.02874946   5.985861e-03`\
`#> 79            79 4.937620  0.092571305  0.162130641 0.02325684   7.823672e-05`\
`#> 80            80 5.583782 -0.130353093 -0.233102958 0.06307482   4.572531e-04`\
`#> 81            81 5.599613  0.039066051  0.068117171 0.01452954   8.551284e-06`\
`#> 82            82 5.703161  1.059945672  1.866914802 0.03422488   1.543920e-02`\
`#> 83            83 6.647795 -0.245109189 -0.434375895 0.04600620   1.137397e-03`\
`#> 84            84 5.418271  0.675251117  1.193896465 0.04158172   7.730199e-03`\
`#> 85            85 5.397084  0.501870883  0.877455796 0.01985279   1.949354e-03`\
`#> 86            86 5.473741  0.090870837  0.161992793 0.05720891   1.990442e-04`\
`#> 87            87 5.254344  0.562422159  0.997418585 0.04736237   6.182592e-03`\
`#> 88            88 6.295399 -0.608824997 -1.077088012 0.04271695   6.471013e-03`\
`#> 89            89 5.608476  0.232920821  0.407787581 0.02252326   4.789639e-04`\
`#> 90            90 5.577185 -0.039498734 -0.069886271 0.04293724   2.738971e-05`\
`#> 91            91 6.458851  0.632143354  1.123876225 0.05212300   8.682092e-03`\
`#> 92            92 5.756848 -0.523224441 -0.945953602 0.08336977   1.017335e-02`\
`#> 93            93 5.363125 -0.070265875 -0.123826218 0.03523509   6.999857e-05`\
`#> 94            94 5.570186  0.644432086  1.136993648 0.03751042   6.297700e-03`\
`#> 95            95 5.852502 -0.941038050 -1.647108125 0.02202455   7.637187e-03`\
`#> 96            96 5.595842 -0.614419745 -1.086931718 0.04262164   6.574476e-03`\
`#> 97            97 5.389361  0.072195060  0.127139211 0.03391856   7.094024e-05`\
`#> 98            98 6.168380  0.441411655  0.784167680 0.05064746   4.100700e-03`\
`#> 99            99 6.170162 -0.170104205 -0.305837491 0.07315640   9.228632e-04`\
`#> 100          100 6.080852  0.546203444  0.963896504 0.03793180   4.578977e-03`\
`#> 101          101 5.807581 -0.049076797 -0.086486677 0.03525661   3.416938e-05`\
`#> 102          102 5.503093 -0.437545449 -0.777506947 0.05115431   4.073852e-03`\
`#> 103          103 5.368085 -0.216161252 -0.385579132 0.05835663   1.151704e-03`\
`#> 104          104 6.306476  0.124693368  0.220478033 0.04167270   2.642278e-04`\
`#> 105          105 6.298035 -0.296370633 -0.539660346 0.09637732   3.882744e-03`\
`#> 106          106 5.224720 -1.086629206 -1.948934044 0.06862138   3.498142e-02`\
`#> 107          107 4.540974  0.343063139  0.613004335 0.06161982   3.084457e-03`\
`#> 108          108 4.910723 -0.629577318 -1.118970603 0.05154093   8.505131e-03`\
`#> 109          109 5.266649  0.270078772  0.478458656 0.04533749   1.358959e-03`\
`#> 110          110 5.471804 -0.475569350 -0.833267725 0.02407511   2.141071e-03`\
`#> 111          111 5.776672 -0.782640678 -1.379374520 0.03546446   8.744792e-03`\
`#> 112          112 5.824116 -0.174160490 -0.306469782 0.03243142   3.935225e-04`\
`#> 113          113 5.562539  0.076196040  0.133077288 0.01776655   4.004113e-05`\
`#> 114          114 6.130440  1.184599983  2.097220292 0.04409850   2.536348e-02`\
`#> 115          115 4.810211 -0.791086922 -1.420155840 0.07031847   1.906853e-02`\
`#> 116          116 4.669286  0.292305640  0.520616842 0.05551348   1.991357e-03`\
`#> 117          117 6.063319  0.767638804  1.364052169 0.05112352   1.253092e-02`\
`#> 118          118 4.776725  0.266213627  0.479814759 0.07770223   2.424485e-03`\
`#> 119          119 5.980966 -0.936368117 -1.643462788 0.02740667   9.513816e-03`\
`#> 120          120 5.252085  0.731103506  1.285372642 0.03070175   6.541446e-03`\
`#> 121          121 5.662883 -0.431841859 -0.758216120 0.02810075   2.077747e-03`\
`#> 122          122 5.696340 -0.787059502 -1.395792241 0.04735438   1.210543e-02`\
`#> 123          123 5.818462  0.491781359  0.873981522 0.05136875   5.170304e-03`\
`#> 124          124 5.967947 -0.593341260 -1.040867781 0.02641075   3.673721e-03`\
`#> 125          125 6.136455 -0.613274949 -1.073683049 0.02250159   3.317107e-03`\
`#> 126          126 6.903345  0.274282264  0.512667466 0.14240600   5.455418e-03`\
`#> 127          127 5.479859 -0.696979635 -1.233682190 0.04370609   8.694952e-03`\
`#> 128          128 5.652588 -0.947176870 -1.705914526 0.07635425   3.007131e-02`\
`#> 129          129 5.295179 -0.413758727 -0.730711157 0.03936002   2.734615e-03`\
`#> 130          130 6.749930  0.750887655  1.332086630 0.04798719   1.118040e-02`\
`#> 131          131 5.382730  0.012852717  0.022572605 0.02863073   1.877247e-06`\
`#> 132          132 5.680263 -0.586682303 -1.052143051 0.06843279   1.016505e-02`\
`#> 133          133 6.675381 -0.314809199 -0.565160606 0.07037271   3.022381e-03`\
`#> 134          134 6.568181  0.546213395  0.964950253 0.03999688   4.849236e-03`\
`#> 135          135 5.623732 -0.448574423 -0.787800690 0.02860894   2.284812e-03`\
`#> 136          136 5.366254  0.562983146  0.983129996 0.01751327   2.153636e-03`\
`#> 137          137 6.105930 -0.181806116 -0.323889886 0.05598259   7.776385e-04`\
`#> 138          138 6.920453 -0.223517545 -0.412942303 0.12218643   2.966945e-03`\
`#> 139          139 5.651855  0.388388721  0.682167225 0.02879856   1.724857e-03`\
`#> 140          140 6.782591  0.064944515  0.117433142 0.08364996   1.573605e-04`\
`#> 141          141 5.566095  0.490540297  0.860769954 0.02695487   2.565597e-03`\
`#> 142          142 4.516454 -0.370481674 -0.672871419 0.09170464   5.713975e-03`\
`#> 143          143 5.149084  0.003854036  0.006814064 0.04153375   2.515051e-07`\
`#> 144          144 5.812520 -0.317639257 -0.557921526 0.02886433   1.156479e-03`\
`#> 145          145 5.598179 -0.309947223 -0.558229694 0.07635001   3.219864e-03`\
`#> 146          146 6.127728 -0.294382104 -0.528723922 0.07119897   2.678668e-03`\
`#> 147          147 5.438389  0.237910205  0.417837455 0.02866462   6.440235e-04`\
`#> 148          148 6.432107 -0.785331057 -1.397823438 0.05428841   1.402049e-02`\
`#> 149          149 5.742917  0.834279402  1.486315992 0.05602924   1.639036e-02`\
`#> 150          150 5.966148 -0.031817686 -0.055854014 0.02773153   1.112260e-05`\
`#> 151          151 4.955836 -0.057349752 -0.101280627 0.03934352   5.251312e-05`\
`#> 152          152 5.479012 -0.799514271 -1.438768806 0.07481578   2.092459e-02`\
`#> 153          153 5.888847  0.126364377  0.221560637 0.02541009   1.599851e-04`\
`#> 154          154 5.060177  1.145681050  2.008768828 0.02540239   1.314678e-02`\
`#> 155          155 5.837259  0.212421875  0.372591286 0.02615264   4.660152e-04`\
`#> 156          156 5.326182  0.950307662  1.656933875 0.01445625   5.033847e-03`\
`#> 157          157 5.902339 -0.102889142 -0.181072309 0.03262956   1.382396e-04`\
`#> 158          158 5.820625 -0.705634250 -1.261351443 0.06234108   1.322244e-02`\
`#> 159          159 5.038777  0.636633269  1.126324603 0.04278538   7.087993e-03`\
`#> 160          160 5.816267 -0.123440210 -0.218673482 0.04527375   2.834457e-04`\
`#> 161          161 4.981969  0.636351891  1.136541597 0.06074869   1.044325e-02`\
`#> 162          162 6.030885  0.046711570  0.081774580 0.02237998   1.913534e-05`\
`#> 163          163 5.606365 -0.021684285 -0.038010784 0.02493319   4.618141e-06`\
`#> 164          164 5.307927 -0.122699974 -0.219313166 0.06218467   3.986625e-04`\
`#> 165          165 5.297770  0.388957858  0.692224106 0.05404721   3.422215e-03`\
`#> 166          166 6.236460 -0.301708172 -0.531054493 0.03293921   1.200736e-03`\
`#> 167          167 5.518770 -0.272914916 -0.480620406 0.03393147   1.014166e-03`\
`#> 168          168 5.962825 -0.385286323 -0.671866369 0.01472110   8.430571e-04`\
`#> 169          169 5.210066 -0.699182534 -1.231656192 0.03448294   6.772255e-03`\
`#> 170          170 6.493581  0.087602984  0.154404445 0.03555825   1.098738e-04`\
`#> 171          171 5.218328 -0.832924558 -1.467676753 0.03504224   9.778097e-03`\
`#> 172          172 5.724039 -0.450582553 -0.784572699 0.01181067   9.196251e-04`\
`#> 173          173 5.609928 -0.347430340 -0.617973911 0.05299341   2.671278e-03`\
`#> 174          174 6.424387  0.491452579  0.864441736 0.03161159   3.049146e-03`\
`#> 175          175 4.598109  0.401628562  0.718711715 0.06438423   4.443257e-03`\
`#> 176          176 5.534891  0.003754347  0.006646725 0.04410283   2.547890e-07`\
`#> 177          177 5.942964 -0.793061798 -1.403340888 0.04314638   1.110031e-02`\
`#> 178          178 5.785560 -0.307016776 -0.536041647 0.01715519   6.269280e-04`\
`#> 179          179 5.609719 -1.304152751 -2.295670337 0.03306856   2.252935e-02`\
`#> 180          180 5.792017 -0.250353511 -0.438844867 0.02491354   6.150696e-04`\
`#> `\
`#> $note`\
`#> [1] "Interpret diagnostics jointly. Normality is mainly relevant to exact small-sample inference; heteroscedasticity can often be addressed with robust covariance or wild bootstrap without changing the mean model."`\
`#> `\
`#> attr(,"class")`\
`#> [1] "mr_diagnostics"`\
`#> `\
`#> $collinearity`\
`#>                    term df      VIF     GVIF GVIF_adj tolerance flag_vif5`\
`#> 1               soil_pH  1 1.066943 1.066943 1.032929 0.9372570     FALSE`\
`#> 2    organic_matter_pct  1 1.015473 1.015473 1.007707 0.9847628     FALSE`\
`#> 3              clay_pct  1 1.074343 1.074343 1.036505 0.9308011     FALSE`\
`#> 4    available_P_mg_dm3  1 1.012495 1.012495 1.006228 0.9876592     FALSE`\
`#> 5 exchangeable_K_mg_dm3  1 1.041205 1.041205 1.020395 0.9604257     FALSE`\
`#> 6     soil_moisture_pct  1 1.020630 1.020630 1.010262 0.9797871     FALSE`\
`#> 7        season_rain_mm  1 1.027173 1.027173 1.013495 0.9735458     FALSE`\
`#>   flag_vif10`\
`#> 1      FALSE`\
`#> 2      FALSE`\
`#> 3      FALSE`\
`#> 4      FALSE`\
`#> 5      FALSE`\
`#> 6      FALSE`\
`#> 7      FALSE`\
`#> `\
`#> $importance`\
`#>                    term semi_partial_R2`\
`#> 1               soil_pH    0.0009711845`\
`#> 2    organic_matter_pct    0.0275086322`\
`#> 3              clay_pct    0.0009347394`\
`#> 4    available_P_mg_dm3    0.1176300654`\
`#> 5 exchangeable_K_mg_dm3    0.1059005899`\
`#> 6     soil_moisture_pct    0.0197575420`\
`#> 7        season_rain_mm    0.1468327939`\
`#> `\
`#> $recommendation`\
`#>         domain                                                finding`\
`#> 1 collinearity No strong VIF signal under the package screening rule.`\
`#> 2    influence    7 observation(s) exceed Cook's 4/n screening value.`\
`#> 3    selection            The declared goal is explanation/inference.`\
`#>                                                                                                      recommendation`\
`#> 1                                Still inspect correlated predictor groups when scientific redundancy is plausible.`\
`#> 2                Inspect leverage, DFFITS and DFBETAS; conduct sensitivity analysis rather than automatic deletion.`\
`#> 3 Treat automated selection as exploratory; prioritize prespecified scientific terms, effect sizes and uncertainty.`\
`#>   priority`\
`#> 1      low`\
`#> 2   medium`\
`#> 3     high`

This final object demonstrates the package philosophy: preserve separate
evidence streams and combine them through interpretation rather than
collapsing them into one automatic score.
