# Print a Banister model fit

Prints, in this order (DECISIONS.md, D-039): a data summary (tests,
days, timing convention, direction); the response to a single session;
the fit quality next to the comparators; the parameters with their
half-lives and the search ranges; the notes; and a statement that this
version does not quantify uncertainty.

## Usage

``` r
# S3 method for class 'banister_fit'
print(x, ...)
```

## Arguments

- x:

  A `banister_fit` object, from
  [`fit_banister()`](https://jorgedelro.github.io/trainingmodels/reference/fit_banister.md).

- ...:

  Not used.

## Value

`x`, invisibly.

## Examples

``` r
x <- as_daily_load(cyclist_few_tests, date = "date", load = "load",
                   performance = "performance")
print(fit_banister(x, higher_is_better = TRUE))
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
