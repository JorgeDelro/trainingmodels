# Fitting the Banister model

``` r

library(trainingmodels)
```

[`fit_banister()`](https://jorgedelro.github.io/trainingmodels/reference/fit_banister.md)
estimates the parameters of the Banister model from a daily
training-load series with performance tests. This article explains the
method, applies it to the two simulated example datasets, whose true
parameters are known, and lists what the fit cannot tell you.

## Theory

The model is the one simulated by
[`simulate_banister()`](https://jorgedelro.github.io/trainingmodels/reference/simulate_banister.md)
(see the article “The Banister model”). Fitness $`g(t)`$ and fatigue
$`h(t)`$ are exponential filters of the daily load with time constants
$`\tau_1`$ and $`\tau_2`$, and predicted performance is

``` math
p(t) = p_0 + s\,\bigl(k_1\,g(t) - k_2\,h(t)\bigr),
```

with $`s = +1`$ when a higher performance value is better (power, speed)
and $`s = -1`$ when a lower value is better (a time). The user must say
which (`higher_is_better`, no default). The model is fitted in the
original units of performance, so that positive gains always mean a
positive effect that improves performance and a negative effect that
worsens it.

The parameters are estimated by **two-level least squares** (MODELS.md,
M-13; Busso & Chalencon 2023):

1.  For fixed time constants, $`g`$ and $`h`$ are known numbers on every
    test day, and the model is a linear regression of the observed
    performance on $`[1, g, h]`$. Its coefficients give $`p_0`$,
    $`k_1 = s \times`$ (coefficient of $`g`$) and $`k_2 = -s \times`$
    (coefficient of $`h`$) exactly, by ordinary least squares.
2.  Only the two time constants are searched numerically, to minimise
    the residual sum of squares (RSS) over the test days.

The fitness-only model regresses on $`[1, g]`$ and searches $`\tau_1`$
only.

The search is deterministic (DECISIONS.md, A-014). The RSS is computed
on a grid of whole days, $`\tau_1`$ in $`[10, 100]`$ and $`\tau_2`$ in
$`[1, 30]`$ days by default, keeping only pairs where fatigue is at
least one day shorter than fitness ($`\tau_2 + 1 \le \tau_1`$; D-036).
The best grid point is then refined by Nelder-Mead over the whole search
region (for the fitness-only model, by a one-dimensional search within
one day of the best grid value), and the better of the two is kept.
There are no random starts: two runs give the same result. Busso &
Chalencon (2023) searched from a single starting point, with rate
constants bounded to $`[0.01, 0.07]`$ and $`[0.06, 1]`$, that is
$`\tau_1`$ from 14.3 to 100 days and $`\tau_2`$ from 1 to 16.7 days; the
ranges used here are wider, can be changed, and are always printed.

Fit quality is measured on the $`n`$ test days by the RSS,
$`R^2 = 1 - \mathrm{RSS}/\mathrm{TSS}`$ and
$`\mathrm{RMSE} = \sqrt{\mathrm{RSS}/n}`$. Every fit also reports three
comparators that cannot be hidden (D-027): the other Banister model, a
straight line on the day number, and the mean. A Banister model that
does no better than a straight line explains nothing beyond a trend.

A fit is refused with fewer tests than parameters plus one (6 for the
two-component model, 4 for fitness-only), and a note is given below 15
tests. The value 15, three tests per parameter of the two-component
model, is a practical rule of this package, not a published threshold
(D-038). Notes are also given when a time constant lies on a bound of
its range and when a gain is negative: a negative gain is reported as
estimated, but it cannot be read as fitness or fatigue (D-037).

## Computation

The estimates of this package were reproduced by an independent
implementation, written separately and run on the same data exported
from the package, as recorded in `AI_USAGE.md`. The two programs agree
to all compared digits; the reference values are part of the package
tests.

### Frequent tests: `swimmer_two_seasons`

One simulated swimmer, 427 days, 106 tests, with noise deliberately
larger than the reliability of the test in the source study (see the
article “Example data and collecting your own”).

``` r

x <- as_daily_load(swimmer_two_seasons, date = "date", load = "load",
                   performance = "performance")
swimmer_fit <- fit_banister(x, higher_is_better = TRUE)
swimmer_fit
#> <banister_fit> Banister model fit: two-component model
#> Data: athlete 1, 106 tests over 427 days (2025-01-06 to 2026-03-08)
#> Timing convention: same_day_load = "exclude" (a day's load affects performance from the next day)
#> Direction: higher performance values are better
#> 
#> Response to a single session (from the estimates; effect per unit of load, positive = improving performance, negative = worsening):
#>   Time to recover: 7.474 days
#>   Time to peak: 16.08 days (effect 0.0002077 per unit of load)
#> 
#> Fit quality on the 106 test days, next to the comparators:
#>  model         n_parameters rss   r_squared rmse 
#>  two_component 5            157.6 0.4111    1.219
#>  fitness_only  3            232   0.1332    1.479
#>  line          2            263.8 0.0142    1.578
#>  mean          1            267.6 0.0000    1.589
#> 
#> Parameters (search ranges: tau1 in [10, 100] days, tau2 in [1, 30] days, tau2 + 1 <= tau1):
#>   Baseline and gains: p0 = 99.71, k1 = 0.0006492, k2 = 0.002187
#>   Time constants: tau1 = 18.78 days (half-life 13.02 days), tau2 = 4.635 days (half-life 3.213 days)
#> 
#> Notes: none.
#> 
#> This version does not quantify the uncertainty of the estimates: there are no standard errors or intervals, and other parameter sets may fit almost equally well.
```

| quantity               | truth | estimate |
|:-----------------------|------:|---------:|
| tau1 (days)            | 16.53 |    18.78 |
| tau2 (days)            |  6.37 |     4.64 |
| time_to_recover (days) |  8.87 |     7.47 |
| time_to_peak (days)    | 18.75 |    16.08 |

swimmer_two_seasons: truth and estimate. {.table}

![Observed swimming performance on 106 test days over 427 days, with the
fitted model and the true model. The two curves rise and fall together
with training cycles and breaks; the observed values scatter widely
around both.](fitting-banister_files/figure-html/swimmer-plot-1.png)

The two-component model explains about 41% of the variation in the
tests, against 13% for the fitness-only model and 1% for a straight
line. The true parameters, with no estimation error, give a slightly
larger RSS than the estimates: with this much noise, the best fit to the
data is not the truth. The time constants are off by about two days and
the times of the response to a session by one to three days.

### Few tests: `cyclist_few_tests`

One simulated cyclist, 166 days, 9 tests, with little noise.

``` r

x <- as_daily_load(cyclist_few_tests, date = "date", load = "load",
                   performance = "performance")
cyclist_fit <- fit_banister(x, higher_is_better = TRUE)
cyclist_fit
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
```

| quantity               | truth | estimate |
|:-----------------------|------:|---------:|
| tau1 (days)            | 35.82 |    60.14 |
| tau2 (days)            | 21.34 |    13.86 |
| time_to_recover (days) | 12.22 |    11.60 |
| time_to_peak (days)    | 39.57 |    38.04 |

cyclist_few_tests: truth and estimate. {.table}

![Observed time-trial power on 9 test days over 166 days, with the
fitted model and the true model. Both curves pass close to the nine
points; they agree until about day 110 and then the fitted curve stays
above the true
one.](fitting-banister_files/figure-html/cyclist-plot-1.png)

Here the fit is excellent ($`R^2`$ above 0.99) and its RSS is about a
quarter of that of the true parameters, yet $`\tau_1`$ is about 60 days
against a true 36, and the gains are between a third and a half of the
true ones. Nine tests cannot tell these parameter sets apart. The times
of the response to a session, which combine all four parameters, are
much closer to the truth than the parameters themselves. A straight line
already gives $`R^2`$ 0.96: most of the variation in these tests is a
trend.

## Limitations

- The search region matters: in Busso & Chalencon (2023, Supplemental
  Digital Content 3) a narrower bound on one rate constant gave
  different parameters with a similar fit.
- Because several parameter sets can fit almost equally well, single
  parameters are uncertain; those authors recommend characterising an
  athlete by the response to a session rather than by each parameter.
- Local optimisers depend on their starting values (Vermeire et
  al. 2022). The grid used here removes the dependence on a starting
  point within the search region, not the dependence on the region.
- A good fit to the data used for fitting does not show that the model
  predicts well. Validation on data not used for fitting comes in the
  next version.
- The initial state is taken as zero: training before the first day of
  data is ignored, which affects the first weeks.

**Author’s note.** In real training data, the load is not assigned
independently of the athlete’s state. A coach who sees an athlete tired,
ill or in good form changes the next sessions accordingly, and that same
state also affects the next test. The fitted parameters therefore mix
two things that these data cannot separate: the effect of training on
performance, and the way training was decided. The fit describes what
happened. By itself it does not show what would have happened under a
different training plan, so a simulation run with fitted parameters
answers “what does this model predict?”, not “what would happen to this
athlete?”. The two example datasets are an exception: their loads were
generated by a script that never looked at performance, so this problem
is absent there, and the difficulty they show is a different one, that
of recovering the parameters from few or noisy tests.

## References

Busso T, Chalencon S (2023). Validity and accuracy of impulse-response
models for modeling and predicting training effects on performance of
swimmers. *Medicine & Science in Sports & Exercise*, 55(7), 1274-1285.

Vermeire K, Ghijs M, Bourgois JG, Boone J (2022). The fitness-fatigue
model: what’s in the numbers? *International Journal of Sports
Physiology and Performance*, 17, 810-813.
