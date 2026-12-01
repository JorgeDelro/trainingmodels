# Fit the Banister impulse-response model

Estimates the parameters of the two-component or the fitness-only
Banister model from a daily training-load series with performance tests,
by two-level least squares (MODELS.md, M-13; Busso & Chalencon 2023).
Every fit also reports simpler models as comparators (DECISIONS.md,
D-027).

## Usage

``` r
fit_banister(
  x,
  higher_is_better,
  model = c("two_component", "fitness_only"),
  same_day_load = c("exclude", "include"),
  tau1_range = c(10, 100),
  tau2_range = c(1, 30),
  athlete = NULL,
  missing_load = c("error", "zero")
)
```

## Arguments

- x:

  A `daily_load` object with a performance column, from
  [`as_daily_load()`](https://jorgedelro.github.io/trainingmodels/reference/as_daily_load.md).
  It is checked first. Tests are the days with a non-missing
  performance.

- higher_is_better:

  `TRUE` if a higher performance value is better (for example power or
  speed), `FALSE` if a lower value is better (for example a time). There
  is no default (D-029).

- model:

  `"two_component"` (the default; fitness and fatigue) or
  `"fitness_only"`.

- same_day_load:

  Timing convention: `"exclude"` (the default) or `"include"`; see
  [`simulate_banister()`](https://jorgedelro.github.io/trainingmodels/reference/simulate_banister.md).
  Gains fitted under one convention are not comparable with the other
  (D-012).

- tau1_range, tau2_range:

  Search ranges of the time constants of fitness and fatigue, in days:
  two finite numbers, the first `> 0` and smaller than the second.
  Defaults \[10, 100\] and \[1, 30\] (D-036). They must contain at least
  one pair of whole days with \\\tau_2 + 1 \le \tau_1\\.

- athlete:

  The athlete to fit, required when `x` has more than one.

- missing_load:

  What to do with missing loads: `"error"` (the default) or `"zero"` to
  count them as load 0, as in
  [`simulate_banister()`](https://jorgedelro.github.io/trainingmodels/reference/simulate_banister.md).

## Value

A list of class `"banister_fit"` with the elements

- `model`: the model fitted;

- `parameters`: named numeric vector `p0`, `k1`, `tau1` and, for the
  two-component model, `k2`, `tau2`, in the order of
  [`simulate_banister()`](https://jorgedelro.github.io/trainingmodels/reference/simulate_banister.md);

- `response`: the
  [`session_response()`](https://jorgedelro.github.io/trainingmodels/reference/session_response.md)
  of the estimates, with `time_to_recover` and `time_to_peak` (`NA` when
  they do not exist, D-026, and when `k1` is negative);

- `quality`: a data frame with the columns `model`, `n_parameters`,
  `rss`, `r_squared` and `rmse`, one row for each of `two_component`,
  `fitness_only`, `line` and `mean`, the model fitted first;

- `fitted`: a data frame with the columns `athlete`, `date`, `load`,
  `fitness`, `fatigue` (`NA` for the fitness-only model), `predicted`
  and `observed`, one row per day of the athlete;

- `notes`: a character vector, possibly empty;

- `settings`: a list with `higher_is_better`, `same_day_load`,
  `tau1_range`, `tau2_range`, `n_tests`, `n_days` and `athlete`.

## Method

Fitness \\g\\ and fatigue \\h\\ are the exponential filters of the daily
load used by
[`simulate_banister()`](https://jorgedelro.github.io/trainingmodels/reference/simulate_banister.md),
with zero initial state (D-025). With direction \\s = +1\\ when higher
performance is better and \\s = -1\\ when lower is better, the model is
\$\$p(t) = p_0 + s\\(k_1\\g(t) - k_2\\h(t)),\$\$ fitted in the original
units of performance, so that positive gains mean a positive effect that
improves performance and a negative effect that worsens it, whichever
the direction (D-039).

- **Level 1.** For fixed time constants, \\p_0\\, \\k_1\\ and \\k_2\\
  are the ordinary least-squares coefficients of the observed
  performance on \\\[1, g, h\]\\ at the test days (with the sign rule
  \\k_1 = s \times\\ coefficient of \\g\\, \\k_2 = -s \times\\
  coefficient of \\h\\).

- **Level 2.** The time constants minimise the residual sum of squares
  (RSS) of level 1. They are searched on a grid of whole days within
  `tau1_range` and `tau2_range`, keeping only pairs with \\\tau_2 + 1
  \le \tau_1\\ (fatigue at least one day shorter than fitness; D-036)
  and discarding pairs whose regression is rank-deficient. The best grid
  point is then refined (A-014): for the two-component model by
  Nelder-Mead ([`stats::optim()`](https://rdrr.io/r/stats/optim.html),
  relative tolerance \\10^{-12}\\, restarted once from its result) over
  the whole search region, with an objective that is infinite outside
  it; for the fitness-only model by
  [`stats::optimize()`](https://rdrr.io/r/stats/optimize.html) within
  one day of the best grid value, inside the range. The better of the
  grid and refined solutions is kept. There are no random starts: two
  runs give the same result.

The fitness-only model regresses on \\\[1, g\]\\ and searches \\\tau_1\\
only.

Fit quality is computed on the \\n\\ test days: \\R^2 = 1 -
\mathrm{RSS}/\mathrm{TSS}\\ and \\\mathrm{RMSE} =
\sqrt{\mathrm{RSS}/n}\\.

## Choices that differ from the source

Busso & Chalencon (2023) search the rate constants from one starting
point. This function differs in these ways:

- a full grid followed by a local refinement, instead of one starting
  point (A-014);

- default ranges \\\tau_1\\ in \[10, 100\] and \\\tau_2\\ in \[1, 30\]
  days (D-036); the source bounded the rate constants to \[0.01, 0.07\]
  and \[0.06, 1\], that is \\\tau_1\\ from 14.3 to 100 days and
  \\\tau_2\\ from 1 to 16.7 days;

- the direction of performance is declared by the user (D-029), and the
  model is fitted in the original units;

- zero initial state (D-025).

## Comparators

Every fit also reports, in `quality`, the other Banister model
(fitness-only when the two-component model is requested, and the
reverse), a straight line on the day number (1 on the first day of the
series) and the mean of the observed performance (D-027). The other
Banister model is fitted with the same ranges, and only when it has
enough tests (see below); otherwise its row is `NA`. A model that fits
no better than these comparators explains nothing beyond a trend or the
mean.

## Notes

Notes are stored in `notes` and printed; they are not R warnings
(A-014). A note is given when:

- a time constant lies on a bound of its range (within 0.01 day), or the
  pair lies on the limit \\\tau_2 + 1 = \tau_1\\: the best fit may lie
  outside the region searched (D-036);

- a gain is negative: it is reported as estimated, but the result cannot
  be read as fitness or fatigue (D-037);

- there are fewer than 15 tests (D-038). The value 15, three tests per
  parameter of the two-component model, is a practical rule of this
  package, not a published threshold.

A fit is refused when there are fewer tests than the number of
parameters plus one: 6 for the two-component model, 4 for the
fitness-only model (D-038). It is also refused when all tests have the
same performance: the tests show no variation, so there is nothing to
fit.

## Not done in this version

- The uncertainty of the estimates is not quantified: there are no
  standard errors, intervals or profiles. Several parameter sets can fit
  almost equally well (MODELS.md, M-02), so single parameters may be
  poorly determined even when the fit is good.

- There is no model selection (for example AICc) between the models of
  the quality table.

- There is no validation on data not used for fitting: a good fit does
  not show that the model predicts well.

- The initial state is fixed at 0 (D-025): training before the first day
  of the series is ignored, which affects the first weeks.

The fit describes an observed sequence of training and tests; see the
author's note in the article "Fitting the Banister model" before using
fitted parameters to compare training plans.

## References

Busso T, Chalencon S (2023). Validity and accuracy of impulse-response
models for modeling and predicting training effects on performance of
swimmers. *Medicine & Science in Sports & Exercise*, 55(7), 1274-1285.

Vermeire K, Ghijs M, Bourgois JG, Boone J (2022). The fitness-fatigue
model: what's in the numbers? *International Journal of Sports
Physiology and Performance*, 17, 810-813.

## See also

[`fitted.banister_fit()`](https://jorgedelro.github.io/trainingmodels/reference/fitted.banister_fit.md)
and
[`residuals.banister_fit()`](https://jorgedelro.github.io/trainingmodels/reference/fitted.banister_fit.md)
for the values on the test days;
[`simulate_banister()`](https://jorgedelro.github.io/trainingmodels/reference/simulate_banister.md),
[`session_response()`](https://jorgedelro.github.io/trainingmodels/reference/session_response.md).
The article "Fitting the Banister model" on the package website.

## Examples

``` r
x <- as_daily_load(cyclist_few_tests, date = "date", load = "load",
                   performance = "performance")
fit <- fit_banister(x, higher_is_better = TRUE)
fit
#> <banister_fit> Banister model fit: two-component model
#> Data: athlete 1, 9 tests over 166 days (2025-03-03 to 2025-08-15)
#> Timing convention: same_day_load = "exclude" (a day's load affects performance from the next day)
#> Direction: higher performance values are better
#> 
#> Response to a single session (from the estimates; effect per unit of load, positive = improving performance, negative = worsening):
#>   Time to recover: 11.6 days
#>   Time to peak: 38.04 days (effect 0.001015 per unit of load)
#> 
#> Fit quality on the 9 test days, next to the comparators:
#>  model         n_parameters rss   r_squared rmse  
#>  two_component 5            4.224 0.9968    0.6851
#>  fitness_only  3            22.98 0.9824    1.598 
#>  line          2            51.14 0.9609    2.384 
#>  mean          1            1309  0.0000    12.06 
#> 
#> Parameters (search ranges: tau1 in [10, 100] days, tau2 in [1, 30] days, tau2 + 1 <= tau1):
#>   Baseline and gains: p0 = 262.5, k1 = 0.002484, k2 = 0.004729
#>   Time constants: tau1 = 60.14 days (half-life 41.69 days), tau2 = 13.86 days (half-life 9.608 days)
#> 
#> Notes:
#>   * Only 9 tests: fewer than 15 tests (three per parameter of the two-component model), a practical rule of this package, not a published threshold. The estimates may change a lot with one test more or less.
#> 
#> This version does not quantify the uncertainty of the estimates: there are no standard errors or intervals, and other parameter sets may fit almost equally well.
fit$quality
#>           model n_parameters         rss r_squared       rmse
#> 1 two_component            5    4.223697 0.9967732  0.6850545
#> 2  fitness_only            3   22.982687 0.9824419  1.5980087
#> 3          line            2   51.144287 0.9609272  2.3838411
#> 4          mean            1 1308.948889 0.0000000 12.0597996

# True parameters of the simulated data
attr(cyclist_few_tests, "truth")$parameters
#>           p0           k1         tau1           k2         tau2 
#> 262.00000000   0.00800000  35.82100000   0.01008478  21.34000000 
```
