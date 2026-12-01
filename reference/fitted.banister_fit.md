# Fitted values and residuals of a Banister model fit

Predicted performance and residuals (observed minus predicted) on the
test days, in date order.

## Usage

``` r
# S3 method for class 'banister_fit'
fitted(object, ...)

# S3 method for class 'banister_fit'
residuals(object, ...)
```

## Arguments

- object:

  A `banister_fit` object, from
  [`fit_banister()`](https://jorgedelro.github.io/trainingmodels/reference/fit_banister.md).

- ...:

  Not used.

## Value

A numeric vector with one value per test day.

## Examples

``` r
x <- as_daily_load(cyclist_few_tests, date = "date", load = "load",
                   performance = "performance")
fit <- fit_banister(x, higher_is_better = TRUE)
cbind(fitted = fitted(fit), residual = residuals(fit))
#>         fitted     residual
#>  [1,] 258.1098 -0.009833188
#>  [2,] 263.6631  0.336923061
#>  [3,] 268.3274 -1.027383493
#>  [4,] 274.9095  1.190522840
#>  [5,] 282.7949 -0.494892412
#>  [6,] 285.7187  0.481300112
#>  [7,] 288.6757 -0.675689950
#>  [8,] 290.9854 -0.485403357
#>  [9,] 293.4155  0.684456387
```
