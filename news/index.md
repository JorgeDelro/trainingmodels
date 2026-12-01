# Changelog

## trainingmodels 0.0.6

- New
  [`fit_banister()`](https://jorgedelro.github.io/trainingmodels/reference/fit_banister.md)
  estimates the parameters of the Banister model (two-component or
  fitness-only) from a `daily_load` with performance tests, by two-level
  least squares (MODELS.md, M-13; Busso & Chalencon 2023): baseline and
  gains by linear regression for fixed time constants, and the time
  constants by a deterministic search, a grid of whole days followed by
  a local refinement (DECISIONS.md, A-014). The user must say whether
  higher performance is better (D-029).
- Time constants are searched within tau1 in \[10, 100\] and tau2 in
  \[1, 30\] days by default, with tau2 + 1 \<= tau1; the ranges can be
  changed and are always printed (D-036). Gains are not constrained to
  be positive (D-037). A fit needs at least 6 tests (4 for
  fitness-only), and a note is given below 15 (D-038). A fit is refused
  when all tests have the same value.
- Every fit reports its RSS, R2 and RMSE next to the other Banister
  model, a straight line on the day number and the mean (D-027). The
  print method follows D-039 and states that this version does not
  quantify uncertainty.
  [`fitted()`](https://rdrr.io/r/stats/fitted.values.html) and
  [`residuals()`](https://rdrr.io/r/stats/residuals.html) return the
  values on the test days.
- New article “Fitting the Banister model”: the method, fits of both
  example datasets compared with their true parameters, and limitations.
- `stats` is now an imported package (base R).

## trainingmodels 0.0.5

- Two simulated example datasets, labelled as simulated (DECISIONS.md,
  D-030, D-032 to D-035): `swimmer_two_seasons`, one swimmer over 61
  weeks with 106 tests, modelled on the design of Busso & Chalencon
  (2023), and `cyclist_few_tests`, one cyclist over 166 days with 9
  tests, modelled on the example of Clarke & Skiba (2013). Each has one
  row per day with `date`, `rpe`, `duration`, `load` (session RPE x
  minutes) and `performance`, and stores the true parameters, the noise
  SD and the seed in the attribute `"truth"`. The scripts that generate
  them are in `data-raw/` in the source repository.
- New article “Example data and collecting your own”: the data format,
  how the source studies collected their data, what the two datasets
  show, and what to collect. No model is fitted.

## trainingmodels 0.0.4

- New teaching app “Response to a single session”, in `inst/app`:
  sliders for the parameters of the Banister model (two-component or
  fitness-only) and the timing convention, the curve of
  [`session_response()`](https://jorgedelro.github.io/trainingmodels/reference/session_response.md)
  with `time_to_recover` and `time_to_peak` marked, and its printed
  summary. Every number comes from
  [`session_response()`](https://jorgedelro.github.io/trainingmodels/reference/session_response.md).
  It is published as a Shinylive static site at
  <https://jorgedelro.github.io/trainingmodels/app/>, as a proof of
  concept before 0.1.0 (DECISIONS.md, D-031; A-013).
- New
  [`run_app()`](https://jorgedelro.github.io/trainingmodels/reference/run_app.md)
  runs the same app locally. shiny is a suggested package;
  [`run_app()`](https://jorgedelro.github.io/trainingmodels/reference/run_app.md)
  gives an error saying how to install it when it is missing.
- The package is built by R-universe, which also provides the
  WebAssembly binary used by the app in the browser.

## trainingmodels 0.0.3

- New
  [`simulate_banister()`](https://jorgedelro.github.io/trainingmodels/reference/simulate_banister.md)
  simulates the Banister impulse-response model from a `daily_load`
  object and parameters given by the user: fitness, fatigue and
  predicted performance for every day, within each athlete. The
  fitness-only model is an option of the same function (DECISIONS.md,
  D-023). Both timing conventions are offered through `same_day_load`,
  with default `"exclude"` (D-012). Initial fitness and fatigue are 0 by
  default and can be set (D-025). Missing loads are an error unless
  `missing_load = "zero"` (D-016). The result prints its model,
  convention, parameters and half-lives (A-012).
- New
  [`session_response()`](https://jorgedelro.github.io/trainingmodels/reference/session_response.md)
  gives the effect of one session on the following days,
  `time_to_recover`, `time_to_peak` and `peak_effect`; new
  [`constant_training()`](https://jorgedelro.github.io/trainingmodels/reference/constant_training.md)
  gives the closed-form response to constant daily training, its
  asymptote and `time_of_minimum`. Times that do not exist are `NA`
  (D-026).
- New
  [`half_life()`](https://jorgedelro.github.io/trainingmodels/reference/half_life.md)
  and
  [`time_constant()`](https://jorgedelro.github.io/trainingmodels/reference/half_life.md)
  convert between time constants and half-lives (D-024).
- New article “The Banister model” reproduces the example of Morton et
  al.
  1990. and discusses the limitations of the model. Nothing is fitted in
        this version.

## trainingmodels 0.0.2

- New
  [`srpe_load()`](https://jorgedelro.github.io/trainingmodels/reference/srpe_load.md)
  computes session RPE load, RPE x duration (Foster 1998; Foster et
  al. 2001).
- New
  [`rolling_load()`](https://jorgedelro.github.io/trainingmodels/reference/rolling_load.md)
  gives the rolling sum and mean of the daily load over a window of
  days, and
  [`monotony_strain()`](https://jorgedelro.github.io/trainingmodels/reference/monotony_strain.md)
  gives Foster’s monotony and strain over a rolling window (7 days by
  default). Both work within each athlete, return `NA` for windows with
  a missing day, and offer both timing options through `same_day_load`,
  with default `"include"` (DECISIONS.md, D-020 to D-022).
- Functions that take a `daily_load` now check it first and refuse an
  object that was changed after it was built, for example by subsetting
  ([\#4](https://github.com/JorgeDelro/trainingmodels/issues/4)).
- New article “Monotony and strain” reproduces Foster (1998, Table 1)
  and discusses the limitations of the descriptors.
- Ratios of rolling loads and EWMA-based loads are left to the ACWR
  package (D-019).

## trainingmodels 0.0.1

- New
  [`as_daily_load()`](https://jorgedelro.github.io/trainingmodels/reference/as_daily_load.md)
  builds a complete daily calendar from session data: same-day sessions
  are summed, every day is marked as training, rest or missing, and days
  without a row are filled as rest (default) or missing, with a warning
  for long runs of filled days (DECISIONS.md, D-015 to D-017). Supports
  several athletes and an optional performance column.
- New [`print()`](https://rdrr.io/r/base/print.html) and
  [`summary()`](https://rdrr.io/r/base/summary.html) methods for
  `daily_load` objects.

## trainingmodels 0.0.0.9000

- Initial package skeleton (milestone 0). No user-facing functionality
  yet.
