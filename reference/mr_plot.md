# Graphics and resampling diagnostics (Fase 3)

Every `autoplot()` method returns a ggplot object without printing;
[`plot()`](https://rdrr.io/r/graphics/plot.default.html) methods print
it and return it invisibly. Figures are built from the same result
objects as the tables, carry labelled uncertainty or a declared absence,
count NA/downsampling in the caption, and state that associations are
not by themselves causal. The palette is Okabe-Ito; colour is never the
only encoding.

## Usage

``` r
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
```

## Arguments

- object:

  A multiRegFlow result object (`autoplot()` method dispatch;
  re-exported ggplot2 generic).

- base_size:

  Base font size.

- ...:

  Passed to the underlying ggplot2 function.

- x:

  A multiRegFlow result object.

- n, beta, sigma:

  Known-truth data-generating process for coverage calibration
  (intercept first in `beta`).

- type, interval:

  Bootstrap type/interval; see `mr_bootstrap`.

- R:

  Bootstrap replicates attempted (failures stay in the denominator).

- nsim:

  Simulations attempted for coverage calibration.

- conf:

  Confidence level.

- seed:

  Random seed; the global RNG state is preserved.

- method:

  Selection or importance method.

- v, repeats:

  Cross-validation folds and repetitions.

- groups:

  Group vector/column/formula held out whole.

- prop:

  Fraction of rows used for selection in data splitting.

## Value

Themes/scales/palette; diagnostic and coverage data frames; an
`mr_validation` object with selection frequencies; an
`mr_split_selection` list; an `mr_importance_boot` list.

## Details

`autoplot()` methods exist for `mr_fit` (diagnostics, coefficients with
optional declared SESOI equivalence band, and added-variable plots),
diagnostics, influence, collinearity (GVIF, condition indices,
correlation heatmap), validation (out-of-fold calibration and metrics;
bars are +/-1 sd across repeats, not a confidence interval), importance
(with bootstrap intervals via `mr_importance_boot()`), bootstrap
(distributions and intervals), comparison, inference, selection,
regularization, quantile, kernel, recommendations and split selection.

Bootstrap types include cluster (whole clusters resampled) and
wild-cluster (Rademacher multiplier per cluster); intervals include BCa
(jackknife acceleration; needs large R, falls back to percentile with a
warning when unstable) and studentized (per-replicate SEs). Coverage is
calibrated with `mr_bootstrap_coverage()`, never assumed nominal. Nested
CV re-runs selection inside each training fold; data splitting selects
and estimates on disjoint halves.

## See also

[`multiRegFlow`](https://wep69.github.io/multiRegFlow/reference/multiRegFlow.md)
for the core workflow,
[`mr_table`](https://wep69.github.io/multiRegFlow/reference/mr_table.md)
for the matching tables,
[`mr_bayes`](https://wep69.github.io/multiRegFlow/reference/mr_bayes.md)
and
[`mr_conformal`](https://wep69.github.io/multiRegFlow/reference/mr_conformal.md)
for the result classes plotted here.

## Examples

``` r
soil <- mr_example_data("soil_fertility")
fit <- mr_fit(yield_t_ha ~ soil_pH + organic_matter_pct +
                available_P_mg_dm3 + season_rain_mm, soil)
autoplot(fit)

autoplot(fit, type = "coefficients", sesoi = 0.1)

autoplot(mr_collinearity(fit))

b <- mr_bootstrap(fit, R = 199, interval = "bca", seed = 1)
#> Warning: BCa needs a large R (>= 999, preferably 1999+); endpoints at R = 199 are unstable.
autoplot(b)

mr_bootstrap_diagnostics(b)
#>                 term     estimate    boot_mean          bias    std_error
#> 1        (Intercept)  2.836102671  2.859719138  2.361647e-02 0.5516563096
#> 2            soil_pH -0.030783358 -0.035042471 -4.259113e-03 0.0835144857
#> 3 organic_matter_pct  0.162433941  0.161385179 -1.048762e-03 0.0573141980
#> 4 available_P_mg_dm3  0.028151382  0.027934827 -2.165550e-04 0.0048676119
#> 5     season_rain_mm  0.003373274  0.003383027  9.753038e-06 0.0005172951
#>      mcse_mean   skewness sign_stability max_jackknife_influence
#> 1 3.910588e-02  0.2136263      1.0000000               0.3870524
#> 2 5.920185e-03 -0.1303668      0.6281407               0.3705214
#> 3 4.062896e-03  0.2921758      1.0000000               0.3169122
#> 4 3.450559e-04 -0.6024300      1.0000000               0.4583073
#> 5 3.667008e-05  0.2903400      1.0000000               0.3565885
#>   successful_replicates attempted_replicates interval_width
#> 1                   199                  199    2.209015113
#> 2                   199                  199    0.316364397
#> 3                   199                  199    0.229033178
#> 4                   199                  199    0.018602201
#> 5                   199                  199    0.001903911
mr_validate(fit, v = 5, repeats = 1,
            groups = rep(seq_len(12), length.out = nrow(soil)))
#> $engine
#> [1] "ols"
#> 
#> $v
#> [1] 5
#> 
#> $grouped
#> [1] TRUE
#> 
#> $n_groups
#> [1] 12
#> 
#> $stratified
#> [1] FALSE
#> 
#> $metrics
#>        RMSE       MAE        R2 calibration_intercept calibration_slope
#> 1 0.6464948 0.5353006 0.2375128             0.6826372         0.8790481
#> 
#> $summary
#>                  metric      mean sd
#> 1                  RMSE 0.6464948 NA
#> 2                   MAE 0.5353006 NA
#> 3                    R2 0.2375128 NA
#> 4 calibration_intercept 0.6826372 NA
#> 5     calibration_slope 0.8790481 NA
#> 
#> $predictions
#>     repeat_id row original_row group observed predicted fold
#> 1           1   1            1     1 4.939198  5.479424    3
#> 2           1   2            2     2 5.798104  6.146599    2
#> 3           1   3            3     3 5.602376  5.890024    5
#> 4           1   4            4     4 5.065433  5.422869    2
#> 5           1   5            5     5 5.871927  4.977078    1
#> 6           1   6            6     6 5.514284  5.773894    1
#> 7           1   7            7     7 5.851728  5.861713    5
#> 8           1   8            8     8 5.364920  5.320373    4
#> 9           1   9            9     9 5.852153  5.373180    4
#> 10          1  10           10    10 5.591235  5.081975    3
#> 11          1  11           11    11 6.605647  5.668309    1
#> 12          1  12           12    12 7.583648  6.324390    2
#> 13          1  13           13     1 4.662510  5.509232    3
#> 14          1  14           14     2 6.206253  5.429136    2
#> 15          1  15           15     3 5.316954  5.955416    5
#> 16          1  16           16     4 5.913828  5.623040    2
#> 17          1  17           17     5 4.046035  5.011425    1
#> 18          1  18           18     6 6.222517  5.749393    1
#> 19          1  19           19     7 4.658313  5.684150    5
#> 20          1  20           20     8 5.250913  5.374276    4
#> 21          1  21           21     9 5.670414  5.707893    4
#> 22          1  22           22    10 5.544096  5.831275    3
#> 23          1  23           23    11 6.114875  5.743003    1
#> 24          1  24           24    12 4.867752  5.822324    2
#> 25          1  25           25     1 5.096588  5.305729    3
#> 26          1  26           26     2 5.220699  5.448795    2
#> 27          1  27           27     3 5.346507  5.467865    5
#> 28          1  28           28     4 5.237903  5.909961    2
#> 29          1  29           29     5 6.236574  5.505713    1
#> 30          1  30           30     6 6.893790  5.229490    1
#> 31          1  31           31     7 6.434967  5.624762    5
#> 32          1  32           32     8 5.463787  5.065626    4
#> 33          1  33           33     9 6.408455  5.754649    4
#> 34          1  34           34    10 6.333603  5.934951    3
#> 35          1  35           35    11 6.248702  5.320374    1
#> 36          1  36           36    12 6.428993  5.882734    2
#> 37          1  37           37     1 5.475336  6.033864    3
#> 38          1  38           38     2 4.639346  5.658265    2
#> 39          1  39           39     3 5.832726  5.422749    5
#> 40          1  40           40     4 6.609886  6.060643    2
#> 41          1  41           41     5 5.930253  6.434582    1
#> 42          1  42           42     6 5.258983  5.977362    1
#> 43          1  43           43     7 6.536572  6.220469    5
#> 44          1  44           44     8 6.924322  6.227808    4
#> 45          1  45           45     9 6.121401  5.434500    4
#> 46          1  46           46    10 4.917306  6.067038    3
#> 47          1  47           47    11 5.427672  6.164383    1
#> 48          1  48           48    12 6.928071  6.243644    2
#> 49          1  49           49     1 5.653534  6.478457    3
#> 50          1  50           50     2 6.021198  6.220485    2
#> 51          1  51           51     3 5.913185  5.724203    5
#> 52          1  52           52     4 6.044798  6.151127    2
#> 53          1  53           53     5 6.113975  5.819603    1
#> 54          1  54           54     6 5.900847  5.396644    1
#> 55          1  55           55     7 5.030346  5.699601    5
#> 56          1  56           56     8 6.543253  6.457177    4
#> 57          1  57           57     9 6.795038  5.531567    4
#> 58          1  58           58    10 6.089722  5.415431    3
#> 59          1  59           59    11 6.355546  6.054548    1
#> 60          1  60           60    12 5.720449  5.487445    2
#> 61          1  61           61     1 5.944408  5.923675    3
#> 62          1  62           62     2 4.860117  5.180596    2
#> 63          1  63           63     3 5.431398  5.851974    5
#> 64          1  64           64     4 7.201589  5.926540    2
#> 65          1  65           65     5 4.815417  5.427525    1
#> 66          1  66           66     6 6.537757  5.557056    1
#> 67          1  67           67     7 4.988087  5.531641    5
#> 68          1  68           68     8 6.640067  5.906217    4
#> 69          1  69           69     9 5.981617  5.164996    4
#> 70          1  70           70    10 6.117960  5.494312    3
#> 71          1  71           71    11 6.336132  6.313500    1
#> 72          1  72           72    12 5.539478  5.354794    2
#> 73          1  73           73     1 4.754780  5.169661    3
#> 74          1  74           74     2 4.825065  5.507905    2
#> 75          1  75           75     3 3.476143  4.919694    5
#> 76          1  76           76     4 6.326056  5.847676    2
#> 77          1  77           77     5 4.502561  5.738845    1
#> 78          1  78           78     6 6.878785  5.711904    1
#> 79          1  79           79     7 5.030191  5.253034    5
#> 80          1  80           80     8 5.453428  5.647932    4
#> 81          1  81           81     9 5.638679  5.644202    4
#> 82          1  82           82    10 6.763106  5.484247    3
#> 83          1  83           83    11 6.402685  6.518894    1
#> 84          1  84           84    12 6.093523  5.774263    2
#> 85          1  85           85     1 5.898955  5.558038    3
#> 86          1  86           86     2 5.564612  5.116576    2
#> 87          1  87           87     3 5.816766  5.691608    5
#> 88          1  88           88     4 5.686574  6.080095    2
#> 89          1  89           89     5 5.841397  5.630928    1
#> 90          1  90           90     6 5.537686  5.592485    1
#> 91          1  91           91     7 7.090994  6.522868    5
#> 92          1  92           92     8 5.233623  5.466568    4
#> 93          1  93           93     9 5.292859  5.133334    4
#> 94          1  94           94    10 6.214618  5.559613    3
#> 95          1  95           95    11 4.911464  5.682089    1
#> 96          1  96           96    12 4.981423  5.847873    2
#> 97          1  97           97     1 5.461556  5.227694    3
#> 98          1  98           98     2 6.609792  6.232145    2
#> 99          1  99           99     3 6.000058  6.374688    5
#> 100         1 100          100     4 6.627055  5.930821    2
#> 101         1 101          101     5 5.758504  5.566421    1
#> 102         1 102          102     6 5.065547  5.737307    1
#> 103         1 103          103     7 5.151923  5.667655    5
#> 104         1 104          104     8 6.431169  5.857409    4
#> 105         1 105          105     9 6.001664  5.545332    4
#> 106         1 106          106    10 4.138091  5.874290    3
#> 107         1 107          107    11 4.884037  4.998945    1
#> 108         1 108          108    12 4.281146  5.117510    2
#> 109         1 109          109     1 5.536728  5.387282    3
#> 110         1 110          110     2 4.996235  5.749512    2
#> 111         1 111          111     3 4.994031  5.647067    5
#> 112         1 112          112     4 5.649955  5.900092    2
#> 113         1 113          113     5 5.638735  5.754749    1
#> 114         1 114          114     6 7.315040  6.137197    1
#> 115         1 115          115     7 4.019124  5.336455    5
#> 116         1 116          116     8 4.961592  4.486952    4
#> 117         1 117          117     9 6.830958  6.171565    4
#> 118         1 118          118    10 5.042938  4.548020    3
#> 119         1 119          119    11 5.044598  5.988508    1
#> 120         1 120          120    12 5.983188  5.646309    2
#> 121         1 121          121     1 5.231042  5.680483    3
#> 122         1 122          122     2 4.909280  6.108605    2
#> 123         1 123          123     3 6.310244  6.037995    5
#> 124         1 124          124     4 5.374605  6.073588    2
#> 125         1 125          125     5 5.523180  5.774374    1
#> 126         1 126          126     6 7.177627  6.892953    1
#> 127         1 127          127     7 4.782879  5.741003    5
#> 128         1 128          128     8 4.705411  6.046913    4
#> 129         1 129          129     9 4.881421  5.524586    4
#> 130         1 130          130    10 7.500817  6.468487    3
#> 131         1 131          131    11 5.395582  5.582299    1
#> 132         1 132          132    12 5.093581  5.988878    2
#> 133         1 133          133     1 6.360572  6.303432    3
#> 134         1 134          134     2 7.114395  6.226881    2
#> 135         1 135          135     3 5.175158  5.387426    5
#> 136         1 136          136     4 5.929238  5.372456    2
#> 137         1 137          137     5 5.924123  6.366946    1
#> 138         1 138          138     6 6.696935  7.307740    1
#> 139         1 139          139     7 6.040244  5.870559    5
#> 140         1 140          140     8 6.847536  6.306835    4
#> 141         1 141          141     9 6.056635  5.630880    4
#> 142         1 142          142    10 4.145973  4.932123    3
#> 143         1 143          143    11 5.152939  5.051726    1
#> 144         1 144          144    12 5.494881  5.948261    2
#> 145         1 145          145     1 5.288232  5.379347    3
#> 146         1 146          146     2 5.833346  5.598086    2
#> 147         1 147          147     3 5.676299  5.583422    5
#> 148         1 148          148     4 5.646776  5.799115    2
#> 149         1 149          149     5 6.577196  5.260223    1
#> 150         1 150          150     6 5.934330  5.636997    1
#> 151         1 151          151     7 4.898486  5.204681    5
#> 152         1 152          152     8 4.679498  5.897786    4
#> 153         1 153          153     9 6.015211  5.804033    4
#> 154         1 154          154    10 6.205859  5.131031    3
#> 155         1 155          155    11 6.049681  5.427751    1
#> 156         1 156          156    12 6.276490  5.554730    2
#> 157         1 157          157     1 5.799449  5.887483    3
#> 158         1 158          158     2 5.114991  5.214016    2
#> 159         1 159          159     3 5.675410  5.286284    5
#> 160         1 160          160     4 5.692827  5.896692    2
#> 161         1 161          161     5 5.618321  5.022060    1
#> 162         1 162          162     6 6.077596  5.661100    1
#> 163         1 163          163     7 5.584680  5.617921    5
#> 164         1 164          164     8 5.185227  5.746260    4
#> 165         1 165          165     9 5.686728  5.171249    4
#> 166         1 166          166    10 5.934752  6.086422    3
#> 167         1 167          167    11 5.245855  5.564108    1
#> 168         1 168          168    12 5.577539  6.059807    2
#> 169         1 169          169     1 4.510884  5.222772    3
#> 170         1 170          170     2 6.581184  6.179436    2
#> 171         1 171          171     3 4.385403  5.292857    5
#> 172         1 172          172     4 5.273457  5.758885    2
#> 173         1 173          173     5 5.262497  5.100977    1
#> 174         1 174          174     6 6.915840  5.918494    1
#> 175         1 175          175     7 4.999738  5.134549    5
#> 176         1 176          176     8 5.538645  5.712888    4
#> 177         1 177          177     9 5.149902  5.737189    4
#> 178         1 178          178    10 5.478543  5.965191    3
#> 179         1 179          179    11 4.305566  5.172834    1
#> 180         1 180          180    12 5.541663  5.825824    2
#> 
#> attr(,"class")
#> [1] "mr_validation"

## Themes, palette and scales
theme_mr()
#> <theme>List of 144
#>  $ line                            : <ggplot2::element_line>
#>   ..@ colour       : chr "black"
#>   ..@ linewidth    : num 0.5
#>   ..@ linetype     : num 1
#>   ..@ lineend      : chr "butt"
#>   ..@ linejoin     : chr "round"
#>   ..@ arrow        : logi FALSE
#>   ..@ arrow.fill   : chr "black"
#>   ..@ inherit.blank: logi TRUE
#>  $ rect                            : <ggplot2::element_rect>
#>   ..@ fill         : chr "white"
#>   ..@ colour       : chr "black"
#>   ..@ linewidth    : num 0.5
#>   ..@ linetype     : num 1
#>   ..@ linejoin     : chr "round"
#>   ..@ inherit.blank: logi TRUE
#>  $ text                            : <ggplot2::element_text>
#>   ..@ family       : chr ""
#>   ..@ face         : chr "plain"
#>   ..@ italic       : chr NA
#>   ..@ fontweight   : num NA
#>   ..@ fontwidth    : num NA
#>   ..@ colour       : chr "black"
#>   ..@ size         : num 11
#>   ..@ hjust        : num 0.5
#>   ..@ vjust        : num 0.5
#>   ..@ angle        : num 0
#>   ..@ lineheight   : num 0.9
#>   ..@ margin       : <ggplot2::margin> 'simpleUnit' num [1:4] 0points 0points 0points 0points
#>  .. .. - attr(*, "unit")= int 8
#>   ..@ debug        : logi FALSE
#>   ..@ inherit.blank: logi TRUE
#>  $ title                           : <ggplot2::element_text>
#>   ..@ family       : NULL
#>   ..@ face         : NULL
#>   ..@ italic       : chr NA
#>   ..@ fontweight   : num NA
#>   ..@ fontwidth    : num NA
#>   ..@ colour       : NULL
#>   ..@ size         : NULL
#>   ..@ hjust        : NULL
#>   ..@ vjust        : NULL
#>   ..@ angle        : NULL
#>   ..@ lineheight   : NULL
#>   ..@ margin       : NULL
#>   ..@ debug        : NULL
#>   ..@ inherit.blank: logi TRUE
#>  $ point                           : <ggplot2::element_point>
#>   ..@ colour       : chr "black"
#>   ..@ shape        : num 19
#>   ..@ size         : num 1.5
#>   ..@ fill         : chr "white"
#>   ..@ stroke       : num 0.5
#>   ..@ inherit.blank: logi TRUE
#>  $ polygon                         : <ggplot2::element_polygon>
#>   ..@ fill         : chr "white"
#>   ..@ colour       : chr "black"
#>   ..@ linewidth    : num 0.5
#>   ..@ linetype     : num 1
#>   ..@ linejoin     : chr "round"
#>   ..@ inherit.blank: logi TRUE
#>  $ geom                            : <ggplot2::element_geom>
#>   ..@ ink        : chr "black"
#>   ..@ paper      : chr "white"
#>   ..@ accent     : chr "#3366FF"
#>   ..@ linewidth  : num 0.5
#>   ..@ borderwidth: num 0.5
#>   ..@ linetype   : int 1
#>   ..@ bordertype : int 1
#>   ..@ family     : chr ""
#>   ..@ fontsize   : num 3.87
#>   ..@ pointsize  : num 1.5
#>   ..@ pointshape : num 19
#>   ..@ colour     : NULL
#>   ..@ fill       : NULL
#>  $ spacing                         : 'simpleUnit' num 5.5points
#>   ..- attr(*, "unit")= int 8
#>  $ margins                         : <ggplot2::margin> 'simpleUnit' num [1:4] 5.5points 5.5points 5.5points 5.5points
#>  .. - attr(*, "unit")= int 8
#>  $ aspect.ratio                    : NULL
#>  $ axis.title                      : NULL
#>  $ axis.title.x                    : <ggplot2::element_text>
#>   ..@ family       : NULL
#>   ..@ face         : NULL
#>   ..@ italic       : chr NA
#>   ..@ fontweight   : num NA
#>   ..@ fontwidth    : num NA
#>   ..@ colour       : NULL
#>   ..@ size         : NULL
#>   ..@ hjust        : NULL
#>   ..@ vjust        : num 1
#>   ..@ angle        : NULL
#>   ..@ lineheight   : NULL
#>   ..@ margin       : <ggplot2::margin> 'simpleUnit' num [1:4] 2.75points 0points 0points 0points
#>  .. .. - attr(*, "unit")= int 8
#>   ..@ debug        : NULL
#>   ..@ inherit.blank: logi TRUE
#>  $ axis.title.x.top                : <ggplot2::element_text>
#>   ..@ family       : NULL
#>   ..@ face         : NULL
#>   ..@ italic       : chr NA
#>   ..@ fontweight   : num NA
#>   ..@ fontwidth    : num NA
#>   ..@ colour       : NULL
#>   ..@ size         : NULL
#>   ..@ hjust        : NULL
#>   ..@ vjust        : num 0
#>   ..@ angle        : NULL
#>   ..@ lineheight   : NULL
#>   ..@ margin       : <ggplot2::margin> 'simpleUnit' num [1:4] 0points 0points 2.75points 0points
#>  .. .. - attr(*, "unit")= int 8
#>   ..@ debug        : NULL
#>   ..@ inherit.blank: logi TRUE
#>  $ axis.title.x.bottom             : NULL
#>  $ axis.title.y                    : <ggplot2::element_text>
#>   ..@ family       : NULL
#>   ..@ face         : NULL
#>   ..@ italic       : chr NA
#>   ..@ fontweight   : num NA
#>   ..@ fontwidth    : num NA
#>   ..@ colour       : NULL
#>   ..@ size         : NULL
#>   ..@ hjust        : NULL
#>   ..@ vjust        : num 1
#>   ..@ angle        : num 90
#>   ..@ lineheight   : NULL
#>   ..@ margin       : <ggplot2::margin> 'simpleUnit' num [1:4] 0points 2.75points 0points 0points
#>  .. .. - attr(*, "unit")= int 8
#>   ..@ debug        : NULL
#>   ..@ inherit.blank: logi TRUE
#>  $ axis.title.y.left               : NULL
#>  $ axis.title.y.right              : <ggplot2::element_text>
#>   ..@ family       : NULL
#>   ..@ face         : NULL
#>   ..@ italic       : chr NA
#>   ..@ fontweight   : num NA
#>   ..@ fontwidth    : num NA
#>   ..@ colour       : NULL
#>   ..@ size         : NULL
#>   ..@ hjust        : NULL
#>   ..@ vjust        : num 1
#>   ..@ angle        : num -90
#>   ..@ lineheight   : NULL
#>   ..@ margin       : <ggplot2::margin> 'simpleUnit' num [1:4] 0points 0points 0points 2.75points
#>  .. .. - attr(*, "unit")= int 8
#>   ..@ debug        : NULL
#>   ..@ inherit.blank: logi TRUE
#>  $ axis.text                       : <ggplot2::element_text>
#>   ..@ family       : NULL
#>   ..@ face         : NULL
#>   ..@ italic       : chr NA
#>   ..@ fontweight   : num NA
#>   ..@ fontwidth    : num NA
#>   ..@ colour       : chr "#4D4D4DFF"
#>   ..@ size         : 'rel' num 0.8
#>   ..@ hjust        : NULL
#>   ..@ vjust        : NULL
#>   ..@ angle        : NULL
#>   ..@ lineheight   : NULL
#>   ..@ margin       : NULL
#>   ..@ debug        : NULL
#>   ..@ inherit.blank: logi TRUE
#>  $ axis.text.x                     : <ggplot2::element_text>
#>   ..@ family       : NULL
#>   ..@ face         : NULL
#>   ..@ italic       : chr NA
#>   ..@ fontweight   : num NA
#>   ..@ fontwidth    : num NA
#>   ..@ colour       : NULL
#>   ..@ size         : NULL
#>   ..@ hjust        : NULL
#>   ..@ vjust        : num 1
#>   ..@ angle        : NULL
#>   ..@ lineheight   : NULL
#>   ..@ margin       : <ggplot2::margin> 'simpleUnit' num [1:4] 2.2points 0points 0points 0points
#>  .. .. - attr(*, "unit")= int 8
#>   ..@ debug        : NULL
#>   ..@ inherit.blank: logi TRUE
#>  $ axis.text.x.top                 : <ggplot2::element_text>
#>   ..@ family       : NULL
#>   ..@ face         : NULL
#>   ..@ italic       : chr NA
#>   ..@ fontweight   : num NA
#>   ..@ fontwidth    : num NA
#>   ..@ colour       : NULL
#>   ..@ size         : NULL
#>   ..@ hjust        : NULL
#>   ..@ vjust        : NULL
#>   ..@ angle        : NULL
#>   ..@ lineheight   : NULL
#>   ..@ margin       : <ggplot2::margin> 'simpleUnit' num [1:4] 0points 0points 4.95points 0points
#>  .. .. - attr(*, "unit")= int 8
#>   ..@ debug        : NULL
#>   ..@ inherit.blank: logi TRUE
#>  $ axis.text.x.bottom              : <ggplot2::element_text>
#>   ..@ family       : NULL
#>   ..@ face         : NULL
#>   ..@ italic       : chr NA
#>   ..@ fontweight   : num NA
#>   ..@ fontwidth    : num NA
#>   ..@ colour       : NULL
#>   ..@ size         : NULL
#>   ..@ hjust        : NULL
#>   ..@ vjust        : NULL
#>   ..@ angle        : NULL
#>   ..@ lineheight   : NULL
#>   ..@ margin       : <ggplot2::margin> 'simpleUnit' num [1:4] 4.95points 0points 0points 0points
#>  .. .. - attr(*, "unit")= int 8
#>   ..@ debug        : NULL
#>   ..@ inherit.blank: logi TRUE
#>  $ axis.text.y                     : <ggplot2::element_text>
#>   ..@ family       : NULL
#>   ..@ face         : NULL
#>   ..@ italic       : chr NA
#>   ..@ fontweight   : num NA
#>   ..@ fontwidth    : num NA
#>   ..@ colour       : NULL
#>   ..@ size         : NULL
#>   ..@ hjust        : num 1
#>   ..@ vjust        : NULL
#>   ..@ angle        : NULL
#>   ..@ lineheight   : NULL
#>   ..@ margin       : <ggplot2::margin> 'simpleUnit' num [1:4] 0points 2.2points 0points 0points
#>  .. .. - attr(*, "unit")= int 8
#>   ..@ debug        : NULL
#>   ..@ inherit.blank: logi TRUE
#>  $ axis.text.y.left                : <ggplot2::element_text>
#>   ..@ family       : NULL
#>   ..@ face         : NULL
#>   ..@ italic       : chr NA
#>   ..@ fontweight   : num NA
#>   ..@ fontwidth    : num NA
#>   ..@ colour       : NULL
#>   ..@ size         : NULL
#>   ..@ hjust        : NULL
#>   ..@ vjust        : NULL
#>   ..@ angle        : NULL
#>   ..@ lineheight   : NULL
#>   ..@ margin       : <ggplot2::margin> 'simpleUnit' num [1:4] 0points 4.95points 0points 0points
#>  .. .. - attr(*, "unit")= int 8
#>   ..@ debug        : NULL
#>   ..@ inherit.blank: logi TRUE
#>  $ axis.text.y.right               : <ggplot2::element_text>
#>   ..@ family       : NULL
#>   ..@ face         : NULL
#>   ..@ italic       : chr NA
#>   ..@ fontweight   : num NA
#>   ..@ fontwidth    : num NA
#>   ..@ colour       : NULL
#>   ..@ size         : NULL
#>   ..@ hjust        : NULL
#>   ..@ vjust        : NULL
#>   ..@ angle        : NULL
#>   ..@ lineheight   : NULL
#>   ..@ margin       : <ggplot2::margin> 'simpleUnit' num [1:4] 0points 0points 0points 4.95points
#>  .. .. - attr(*, "unit")= int 8
#>   ..@ debug        : NULL
#>   ..@ inherit.blank: logi TRUE
#>  $ axis.text.theta                 : NULL
#>  $ axis.text.r                     : <ggplot2::element_text>
#>   ..@ family       : NULL
#>   ..@ face         : NULL
#>   ..@ italic       : chr NA
#>   ..@ fontweight   : num NA
#>   ..@ fontwidth    : num NA
#>   ..@ colour       : NULL
#>   ..@ size         : NULL
#>   ..@ hjust        : num 0.5
#>   ..@ vjust        : NULL
#>   ..@ angle        : NULL
#>   ..@ lineheight   : NULL
#>   ..@ margin       : <ggplot2::margin> 'simpleUnit' num [1:4] 0points 2.2points 0points 2.2points
#>  .. .. - attr(*, "unit")= int 8
#>   ..@ debug        : NULL
#>   ..@ inherit.blank: logi TRUE
#>  $ axis.ticks                      : <ggplot2::element_blank>
#>  $ axis.ticks.x                    : NULL
#>  $ axis.ticks.x.top                : NULL
#>  $ axis.ticks.x.bottom             : NULL
#>  $ axis.ticks.y                    : NULL
#>  $ axis.ticks.y.left               : NULL
#>  $ axis.ticks.y.right              : NULL
#>  $ axis.ticks.theta                : NULL
#>  $ axis.ticks.r                    : NULL
#>  $ axis.minor.ticks.x.top          : NULL
#>  $ axis.minor.ticks.x.bottom       : NULL
#>  $ axis.minor.ticks.y.left         : NULL
#>  $ axis.minor.ticks.y.right        : NULL
#>  $ axis.minor.ticks.theta          : NULL
#>  $ axis.minor.ticks.r              : NULL
#>  $ axis.ticks.length               : 'rel' num 0.5
#>  $ axis.ticks.length.x             : NULL
#>  $ axis.ticks.length.x.top         : NULL
#>  $ axis.ticks.length.x.bottom      : NULL
#>  $ axis.ticks.length.y             : NULL
#>  $ axis.ticks.length.y.left        : NULL
#>  $ axis.ticks.length.y.right       : NULL
#>  $ axis.ticks.length.theta         : NULL
#>  $ axis.ticks.length.r             : NULL
#>  $ axis.minor.ticks.length         : 'rel' num 0.75
#>  $ axis.minor.ticks.length.x       : NULL
#>  $ axis.minor.ticks.length.x.top   : NULL
#>  $ axis.minor.ticks.length.x.bottom: NULL
#>  $ axis.minor.ticks.length.y       : NULL
#>  $ axis.minor.ticks.length.y.left  : NULL
#>  $ axis.minor.ticks.length.y.right : NULL
#>  $ axis.minor.ticks.length.theta   : NULL
#>  $ axis.minor.ticks.length.r       : NULL
#>  $ axis.line                       : <ggplot2::element_blank>
#>  $ axis.line.x                     : NULL
#>  $ axis.line.x.top                 : NULL
#>  $ axis.line.x.bottom              : NULL
#>  $ axis.line.y                     : NULL
#>  $ axis.line.y.left                : NULL
#>  $ axis.line.y.right               : NULL
#>  $ axis.line.theta                 : NULL
#>  $ axis.line.r                     : NULL
#>  $ legend.background               : <ggplot2::element_blank>
#>  $ legend.margin                   : NULL
#>  $ legend.spacing                  : 'rel' num 2
#>  $ legend.spacing.x                : NULL
#>  $ legend.spacing.y                : NULL
#>  $ legend.key                      : <ggplot2::element_blank>
#>  $ legend.key.size                 : 'simpleUnit' num 1.2lines
#>   ..- attr(*, "unit")= int 3
#>  $ legend.key.height               : NULL
#>  $ legend.key.width                : NULL
#>  $ legend.key.spacing              : NULL
#>  $ legend.key.spacing.x            : NULL
#>  $ legend.key.spacing.y            : NULL
#>  $ legend.key.justification        : NULL
#>  $ legend.frame                    : NULL
#>  $ legend.ticks                    : NULL
#>  $ legend.ticks.length             : 'rel' num 0.2
#>  $ legend.axis.line                : NULL
#>  $ legend.text                     : <ggplot2::element_text>
#>   ..@ family       : NULL
#>   ..@ face         : NULL
#>   ..@ italic       : chr NA
#>   ..@ fontweight   : num NA
#>   ..@ fontwidth    : num NA
#>   ..@ colour       : NULL
#>   ..@ size         : 'rel' num 0.8
#>   ..@ hjust        : NULL
#>   ..@ vjust        : NULL
#>   ..@ angle        : NULL
#>   ..@ lineheight   : NULL
#>   ..@ margin       : NULL
#>   ..@ debug        : NULL
#>   ..@ inherit.blank: logi TRUE
#>  $ legend.text.position            : NULL
#>  $ legend.title                    : <ggplot2::element_text>
#>   ..@ family       : NULL
#>   ..@ face         : NULL
#>   ..@ italic       : chr NA
#>   ..@ fontweight   : num NA
#>   ..@ fontwidth    : num NA
#>   ..@ colour       : NULL
#>   ..@ size         : NULL
#>   ..@ hjust        : num 0
#>   ..@ vjust        : NULL
#>   ..@ angle        : NULL
#>   ..@ lineheight   : NULL
#>   ..@ margin       : NULL
#>   ..@ debug        : NULL
#>   ..@ inherit.blank: logi TRUE
#>  $ legend.title.position           : NULL
#>  $ legend.position                 : chr "bottom"
#>  $ legend.position.inside          : NULL
#>  $ legend.direction                : NULL
#>  $ legend.byrow                    : NULL
#>  $ legend.justification            : chr "center"
#>  $ legend.justification.top        : NULL
#>  $ legend.justification.bottom     : NULL
#>  $ legend.justification.left       : NULL
#>  $ legend.justification.right      : NULL
#>  $ legend.justification.inside     : NULL
#>   [list output truncated]
#>  - attr(*, "class")= chr "gg"
#>  @ complete: logi TRUE
#>  @ validate: logi TRUE
mr_palette()
#>      black     orange        sky      green     yellow       blue vermillion 
#>  "#000000"  "#E69F00"  "#56B4E9"  "#009E73"  "#F0E442"  "#0072B2"  "#D55E00" 
#>     purple 
#>  "#CC79A7" 
ggplot2::ggplot(data.frame(x = 1:2, y = 1:2, g = c("a", "b")),
                ggplot2::aes(x, y, colour = g, fill = g)) +
  ggplot2::geom_point() + scale_colour_mr() + scale_fill_mr() +
  theme_mr_pub()


## Resampling diagnostics at small, fast sizes
mr_bootstrap_coverage(n = 40, R = 49, nsim = 5)
#>          term true nominal coverage mcse mean_width nsim_attempted
#> 1 (Intercept)  1.0    0.95        1    0  0.5011737              5
#> 2          x1  0.8    0.95        1    0  0.6144135              5
#> 3          x2 -0.5    0.95        1    0  0.5880916              5
#>   nsim_successful undercoverage_flag
#> 1               5              FALSE
#> 2               5              FALSE
#> 3               5              FALSE
mr_validate_nested(fit, v = 3, repeats = 1)
#> $engine
#> [1] "ols"
#> 
#> $v
#> [1] 3
#> 
#> $grouped
#> [1] FALSE
#> 
#> $n_groups
#> [1] NA
#> 
#> $stratified
#> [1] FALSE
#> 
#> $nested_selection
#> [1] "aic"
#> 
#> $selection_frequency
#>                 term folds_selected folds_total frequency
#> 1            soil_pH              1           3 0.3333333
#> 2 organic_matter_pct              3           3 1.0000000
#> 3 available_P_mg_dm3              3           3 1.0000000
#> 4     season_rain_mm              3           3 1.0000000
#> 
#> $metrics
#>        RMSE      MAE        R2 calibration_intercept calibration_slope
#> 1 0.6501765 0.535634 0.2288034             0.8670612         0.8459255
#> 
#> $summary
#>                  metric      mean sd
#> 1                  RMSE 0.6501765 NA
#> 2                   MAE 0.5356340 NA
#> 3                    R2 0.2288034 NA
#> 4 calibration_intercept 0.8670612 NA
#> 5     calibration_slope 0.8459255 NA
#> 
#> $predictions
#>     repeat_id row original_row group observed predicted fold
#> 1           1   1            1    NA 4.939198  5.485687    3
#> 2           1   2            2    NA 5.798104  6.246174    2
#> 3           1   3            3    NA 5.602376  5.831442    2
#> 4           1   4            4    NA 5.065433  5.291232    2
#> 5           1   5            5    NA 5.871927  5.030027    2
#> 6           1   6            6    NA 5.514284  5.928290    1
#> 7           1   7            7    NA 5.851728  5.856091    1
#> 8           1   8            8    NA 5.364920  5.348972    1
#> 9           1   9            9    NA 5.852153  5.394213    1
#> 10          1  10           10    NA 5.591235  5.135772    3
#> 11          1  11           11    NA 6.605647  5.645490    3
#> 12          1  12           12    NA 7.583648  6.319110    1
#> 13          1  13           13    NA 4.662510  5.481661    1
#> 14          1  14           14    NA 6.206253  5.389414    2
#> 15          1  15           15    NA 5.316954  5.881976    2
#> 16          1  16           16    NA 5.913828  5.506667    3
#> 17          1  17           17    NA 4.046035  5.093436    3
#> 18          1  18           18    NA 6.222517  5.727649    2
#> 19          1  19           19    NA 4.658313  5.500185    1
#> 20          1  20           20    NA 5.250913  5.431372    1
#> 21          1  21           21    NA 5.670414  5.589509    3
#> 22          1  22           22    NA 5.544096  5.791825    3
#> 23          1  23           23    NA 6.114875  5.697346    3
#> 24          1  24           24    NA 4.867752  5.823825    1
#> 25          1  25           25    NA 5.096588  5.337745    3
#> 26          1  26           26    NA 5.220699  5.521164    1
#> 27          1  27           27    NA 5.346507  5.377382    2
#> 28          1  28           28    NA 5.237903  5.768181    2
#> 29          1  29           29    NA 6.236574  5.701080    1
#> 30          1  30           30    NA 6.893790  5.302325    3
#> 31          1  31           31    NA 6.434967  5.697885    2
#> 32          1  32           32    NA 5.463787  4.968259    2
#> 33          1  33           33    NA 6.408455  5.739996    2
#> 34          1  34           34    NA 6.333603  5.838165    2
#> 35          1  35           35    NA 6.248702  5.325112    3
#> 36          1  36           36    NA 6.428993  5.857954    3
#> 37          1  37           37    NA 5.475336  6.074557    1
#> 38          1  38           38    NA 4.639346  5.651028    3
#> 39          1  39           39    NA 5.832726  5.196920    2
#> 40          1  40           40    NA 6.609886  5.782419    2
#> 41          1  41           41    NA 5.930253  6.276531    3
#> 42          1  42           42    NA 5.258983  6.001158    1
#> 43          1  43           43    NA 6.536572  6.193499    3
#> 44          1  44           44    NA 6.924322  6.303368    2
#> 45          1  45           45    NA 6.121401  5.421394    3
#> 46          1  46           46    NA 4.917306  6.231653    2
#> 47          1  47           47    NA 5.427672  6.082411    3
#> 48          1  48           48    NA 6.928071  6.248820    3
#> 49          1  49           49    NA 5.653534  6.477452    1
#> 50          1  50           50    NA 6.021198  6.021382    2
#> 51          1  51           51    NA 5.913185  5.853446    1
#> 52          1  52           52    NA 6.044798  6.069506    3
#> 53          1  53           53    NA 6.113975  5.970098    2
#> 54          1  54           54    NA 5.900847  5.460344    1
#> 55          1  55           55    NA 5.030346  5.753721    2
#> 56          1  56           56    NA 6.543253  6.272724    3
#> 57          1  57           57    NA 6.795038  5.497760    3
#> 58          1  58           58    NA 6.089722  5.467950    1
#> 59          1  59           59    NA 6.355546  6.088530    1
#> 60          1  60           60    NA 5.720449  5.452619    3
#> 61          1  61           61    NA 5.944408  5.962846    1
#> 62          1  62           62    NA 4.860117  5.361728    2
#> 63          1  63           63    NA 5.431398  6.060283    2
#> 64          1  64           64    NA 7.201589  5.907813    3
#> 65          1  65           65    NA 4.815417  5.551508    1
#> 66          1  66           66    NA 6.537757  5.717354    1
#> 67          1  67           67    NA 4.988087  5.442410    1
#> 68          1  68           68    NA 6.640067  5.933291    1
#> 69          1  69           69    NA 5.981617  5.261157    1
#> 70          1  70           70    NA 6.117960  5.468905    1
#> 71          1  71           71    NA 6.336132  6.480656    2
#> 72          1  72           72    NA 5.539478  5.373551    3
#> 73          1  73           73    NA 4.754780  5.213424    3
#> 74          1  74           74    NA 4.825065  5.529119    3
#> 75          1  75           75    NA 3.476143  4.524848    2
#> 76          1  76           76    NA 6.326056  5.862754    1
#> 77          1  77           77    NA 4.502561  5.639957    3
#> 78          1  78           78    NA 6.878785  5.688395    3
#> 79          1  79           79    NA 5.030191  5.181011    3
#> 80          1  80           80    NA 5.453428  5.701794    2
#> 81          1  81           81    NA 5.638679  5.724636    1
#> 82          1  82           82    NA 6.763106  5.467929    3
#> 83          1  83           83    NA 6.402685  6.562890    2
#> 84          1  84           84    NA 6.093523  5.673333    3
#> 85          1  85           85    NA 5.898955  5.549051    3
#> 86          1  86           86    NA 5.564612  5.075156    2
#> 87          1  87           87    NA 5.816766  5.720486    1
#> 88          1  88           88    NA 5.686574  6.191547    1
#> 89          1  89           89    NA 5.841397  5.821463    1
#> 90          1  90           90    NA 5.537686  5.499812    1
#> 91          1  91           91    NA 7.090994  6.749034    1
#> 92          1  92           92    NA 5.233623  5.544045    2
#> 93          1  93           93    NA 5.292859  5.128243    3
#> 94          1  94           94    NA 6.214618  5.570612    2
#> 95          1  95           95    NA 4.911464  5.720777    2
#> 96          1  96           96    NA 4.981423  5.740786    2
#> 97          1  97           97    NA 5.461556  5.237303    3
#> 98          1  98           98    NA 6.609792  6.280296    1
#> 99          1  99           99    NA 6.000058  6.386370    2
#> 100         1 100          100    NA 6.627055  5.960922    2
#> 101         1 101          101    NA 5.758504  5.618859    2
#> 102         1 102          102    NA 5.065547  5.725394    3
#> 103         1 103          103    NA 5.151923  5.881579    1
#> 104         1 104          104    NA 6.431169  5.876165    3
#> 105         1 105          105    NA 6.001664  5.734952    1
#> 106         1 106          106    NA 4.138091  5.905497    1
#> 107         1 107          107    NA 4.884037  5.069236    1
#> 108         1 108          108    NA 4.281146  5.131554    2
#> 109         1 109          109    NA 5.536728  5.405745    3
#> 110         1 110          110    NA 4.996235  5.676950    3
#> 111         1 111          111    NA 4.994031  5.540393    3
#> 112         1 112          112    NA 5.649955  5.695465    2
#> 113         1 113          113    NA 5.638735  5.719514    3
#> 114         1 114          114    NA 7.315040  6.031842    2
#> 115         1 115          115    NA 4.019124  5.142901    1
#> 116         1 116          116    NA 4.961592  4.578082    1
#> 117         1 117          117    NA 6.830958  6.367530    1
#> 118         1 118          118    NA 5.042938  4.477627    2
#> 119         1 119          119    NA 5.044598  5.960375    3
#> 120         1 120          120    NA 5.983188  5.721918    2
#> 121         1 121          121    NA 5.231042  5.491099    2
#> 122         1 122          122    NA 4.909280  6.158858    1
#> 123         1 123          123    NA 6.310244  6.004951    3
#> 124         1 124          124    NA 5.374605  6.097688    1
#> 125         1 125          125    NA 5.523180  5.786937    2
#> 126         1 126          126    NA 7.177627  6.714783    3
#> 127         1 127          127    NA 4.782879  5.597490    3
#> 128         1 128          128    NA 4.705411  6.168464    1
#> 129         1 129          129    NA 4.881421  5.598797    3
#> 130         1 130          130    NA 7.500817  6.335456    3
#> 131         1 131          131    NA 5.395582  5.811999    1
#> 132         1 132          132    NA 5.093581  6.130578    2
#> 133         1 133          133    NA 6.360572  6.384977    2
#> 134         1 134          134    NA 7.114395  6.183176    3
#> 135         1 135          135    NA 5.175158  5.343810    2
#> 136         1 136          136    NA 5.929238  5.371042    1
#> 137         1 137          137    NA 5.924123  6.190767    3
#> 138         1 138          138    NA 6.696935  7.495166    2
#> 139         1 139          139    NA 6.040244  5.824642    2
#> 140         1 140          140    NA 6.847536  6.307329    1
#> 141         1 141          141    NA 6.056635  5.644104    2
#> 142         1 142          142    NA 4.145973  4.919837    1
#> 143         1 143          143    NA 5.152939  5.232524    2
#> 144         1 144          144    NA 5.494881  5.873250    2
#> 145         1 145          145    NA 5.288232  5.424443    3
#> 146         1 146          146    NA 5.833346  5.640358    2
#> 147         1 147          147    NA 5.676299  5.475276    3
#> 148         1 148          148    NA 5.646776  5.928129    2
#> 149         1 149          149    NA 6.577196  5.347991    3
#> 150         1 150          150    NA 5.934330  5.617374    2
#> 151         1 151          151    NA 4.898486  5.106745    3
#> 152         1 152          152    NA 4.679498  6.051514    2
#> 153         1 153          153    NA 6.015211  5.894456    2
#> 154         1 154          154    NA 6.205859  4.962248    2
#> 155         1 155          155    NA 6.049681  5.410271    2
#> 156         1 156          156    NA 6.276490  5.465502    2
#> 157         1 157          157    NA 5.799449  5.818392    3
#> 158         1 158          158    NA 5.114991  5.193740    1
#> 159         1 159          159    NA 5.675410  5.136285    1
#> 160         1 160          160    NA 5.692827  5.771161    3
#> 161         1 161          161    NA 5.618321  5.129643    1
#> 162         1 162          162    NA 6.077596  5.759484    1
#> 163         1 163          163    NA 5.584680  5.759954    1
#> 164         1 164          164    NA 5.185227  5.825118    1
#> 165         1 165          165    NA 5.686728  5.190902    1
#> 166         1 166          166    NA 5.934752  6.121205    2
#> 167         1 167          167    NA 5.245855  5.556799    3
#> 168         1 168          168    NA 5.577539  6.113777    1
#> 169         1 169          169    NA 4.510884  5.270773    3
#> 170         1 170          170    NA 6.581184  6.131027    3
#> 171         1 171          171    NA 4.385403  5.224354    1
#> 172         1 172          172    NA 5.273457  5.873954    2
#> 173         1 173          173    NA 5.262497  5.271500    1
#> 174         1 174          174    NA 6.915840  5.860508    3
#> 175         1 175          175    NA 4.999738  4.975139    3
#> 176         1 176          176    NA 5.538645  5.829756    2
#> 177         1 177          177    NA 5.149902  5.771439    1
#> 178         1 178          178    NA 5.478543  6.004716    1
#> 179         1 179          179    NA 4.305566  5.275333    3
#> 180         1 180          180    NA 5.541663  5.915877    1
#> 
#> attr(,"class")
#> [1] "mr_validation"
mr_split_select(fit)
#> $method
#> [1] "aic"
#> 
#> $selected
#> [1] "organic_matter_pct" "available_P_mg_dm3" "season_rain_mm"    
#> 
#> $inference
#>                 term    estimate    std_error statistic df      p_value
#> 1        (Intercept) 2.249436472 0.6491163925  3.465382 86 8.283227e-04
#> 2 organic_matter_pct 0.222926881 0.1023177057  2.178771 86 3.208415e-02
#> 3 available_P_mg_dm3 0.025456811 0.0077337093  3.291669 86 1.445858e-03
#> 4     season_rain_mm 0.003751059 0.0008984352  4.175102 86 7.108513e-05
#>      conf_low   conf_high covariance clusters
#> 1 0.959035792 3.539837152  classical       NA
#> 2 0.019526014 0.426327748  classical       NA
#> 3 0.010082706 0.040830916  classical       NA
#> 4 0.001965029 0.005537089  classical       NA
#> 
#> $fit_inference
#> multiRegFlow model
#>  Engine: ols 
#>  Goal: explanation 
#>  Formula: yield_t_ha ~ organic_matter_pct + available_P_mg_dm3 + season_rain_mm 
#>  Complete observations: 90 
#> 
#> $n_select
#> [1] 90
#> 
#> $n_infer
#> [1] 90
#> 
#> $prop
#> [1] 0.5
#> 
#> $conf
#> [1] 0.95
#> 
#> $note
#> [1] "Selection and inference on disjoint halves; intervals valid post-selection, power low by design (declared)."
#> 
#> attr(,"class")
#> [1] "mr_split_selection"
mr_importance_boot(fit, R = 49)
#> $method
#> [1] "semi_partial_r2"
#> 
#> $R
#> [1] 49
#> 
#> $conf
#> [1] 0.95
#> 
#> $successful_replicates
#> [1] 49
#> 
#> $failed_replicates
#> [1] 0
#> 
#> $draws
#>            soil_pH organic_matter_pct available_P_mg_dm3 season_rain_mm
#>  [1,] 4.589930e-03       0.0008732116         0.09193251     0.21559441
#>  [2,] 7.474143e-04       0.0272551096         0.17176788     0.10821243
#>  [3,] 2.429574e-04       0.0735185221         0.15636251     0.14749991
#>  [4,] 1.757787e-02       0.0492516275         0.11096044     0.17649043
#>  [5,] 6.969345e-03       0.0176015105         0.12966086     0.21601667
#>  [6,] 4.501560e-04       0.0176400841         0.09970349     0.12769815
#>  [7,] 1.690339e-03       0.0127467358         0.27220414     0.13918135
#>  [8,] 1.166303e-03       0.0508038953         0.06391288     0.11082377
#>  [9,] 5.186636e-03       0.0166450991         0.09786393     0.23090594
#> [10,] 9.138204e-04       0.0201762734         0.23860750     0.23298732
#> [11,] 5.355537e-06       0.0053335464         0.11798144     0.15663960
#> [12,] 1.165749e-02       0.0307064722         0.05990029     0.10111922
#> [13,] 1.036418e-02       0.0306246567         0.10638500     0.18207456
#> [14,] 9.853991e-03       0.0273162722         0.19681675     0.10992444
#> [15,] 4.265733e-03       0.0587221104         0.15340730     0.16347852
#> [16,] 3.643292e-04       0.0565584757         0.17049098     0.15069293
#> [17,] 4.532422e-03       0.0308126973         0.05100436     0.17728427
#> [18,] 3.336725e-03       0.0143814529         0.22728150     0.19390746
#> [19,] 2.887206e-03       0.0633432922         0.11978463     0.09908123
#> [20,] 1.291675e-03       0.0214095906         0.10756061     0.17612208
#> [21,] 3.457828e-05       0.0565567892         0.07943815     0.12410464
#> [22,] 1.715173e-03       0.0243124465         0.06151988     0.14270195
#> [23,] 1.753510e-03       0.0493275093         0.05843890     0.09169121
#> [24,] 1.602250e-03       0.0177536178         0.11799260     0.14557780
#> [25,] 1.315852e-03       0.0094286216         0.08799937     0.15104470
#> [26,] 7.850939e-03       0.0002399348         0.19748975     0.20001601
#> [27,] 6.270109e-03       0.0131084418         0.09874942     0.19860285
#> [28,] 2.605031e-04       0.0060605641         0.15291407     0.10737999
#> [29,] 1.376210e-03       0.0108498718         0.11178703     0.11702820
#> [30,] 2.259660e-03       0.0199378506         0.13595974     0.13482876
#> [31,] 1.160468e-03       0.0434578572         0.08780206     0.10027106
#> [32,] 8.180748e-04       0.0377046214         0.13182000     0.08783499
#> [33,] 2.788224e-03       0.0093580439         0.21677464     0.13799732
#> [34,] 1.013772e-02       0.0177153952         0.08829214     0.12666052
#> [35,] 1.893806e-03       0.0280861999         0.16536694     0.19440919
#> [36,] 8.770405e-04       0.0396246360         0.17185561     0.10618039
#> [37,] 3.439164e-03       0.0244654656         0.07765626     0.15026605
#> [38,] 2.726852e-03       0.0243161582         0.17601223     0.21056248
#> [39,] 8.086186e-03       0.0409652918         0.10402065     0.17184739
#> [40,] 1.535394e-04       0.0347579597         0.11668875     0.20078356
#> [41,] 9.338005e-05       0.0084938317         0.12009004     0.20425255
#> [42,] 3.620402e-05       0.0005029792         0.13965164     0.20277336
#> [43,] 2.676518e-04       0.0364531575         0.12252070     0.17026495
#> [44,] 8.374037e-04       0.0068263231         0.10445616     0.17107156
#> [45,] 1.406641e-04       0.0227835726         0.08837389     0.18601695
#> [46,] 8.864031e-03       0.0165800635         0.08068503     0.18662685
#> [47,] 1.701205e-06       0.0278915603         0.10133879     0.18087278
#> [48,] 1.349072e-03       0.0417871986         0.05431856     0.17665084
#> [49,] 5.188605e-03       0.0101298004         0.06681951     0.18622471
#> 
#> $summary
#>                 term     estimate     conf_low  conf_high   std_error
#> 1            soil_pH 0.0006165954 1.120009e-05 0.01139882 0.003841336
#> 2 organic_matter_pct 0.0279081499 5.770257e-04 0.06241906 0.017767321
#> 3 available_P_mg_dm3 0.1263523534 5.514263e-02 0.23634230 0.051088275
#> 4     season_rain_mm 0.1581094290 9.316921e-02 0.22792809 0.039816891
#>      mcse_mean successful_replicates
#> 1 0.0005487623                    49
#> 2 0.0025381887                    49
#> 3 0.0072983251                    49
#> 4 0.0056881273                    49
#> 
#> attr(,"class")
#> [1] "mr_importance_boot"
```
