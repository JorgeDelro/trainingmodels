# trainingmodels 0.0.7

* New `error_map()` computes, for every pair of time constants of the grid
  searched by `fit_banister()`, the smallest residual sum of squares
  attainable with that pair (Vermeire et al. 2022), and marks the region of
  time constants that the data cannot distinguish from the best fit by
  Beale's criterion at 95% by default (Baty et al. 2015; MODELS.md, M-14;
  DECISIONS.md, D-041). It reports the ranges of tau1 and tau2 over the
  region, open on a side that reaches a search bound, and indicative ranges
  of `time_to_recover` and `time_to_peak`. Fitness-only fits are mapped
  along tau1. Class `banister_error_map` with `print()` and `plot()` (base
  graphics).
* New `compare_models()` gives AICc and Akaike weights of the two-component
  model, the fitness-only model, a line and the mean (Busso & Chalencon
  2023, Eqs. 20-22; M-15). The parameter count is that of the source, model
  parameters only (D-042).
* The printed fit now ends by saying that the fit alone does not show how
  well determined the estimates are, and points to `error_map()` and
  `compare_models()` (D-039 as amended). `fit$settings` also stores
  `missing_load` (A-015).
* New article "How well determined is a fit?": the criterion and AICc, both
  example datasets with their regions next to the truth, and limitations.
* `graphics` is now an imported package (base R).

# trainingmodels 0.0.6

* New `fit_banister()` estimates the parameters of the Banister model
  (two-component or fitness-only) from a `daily_load` with performance tests,
  by two-level least squares (MODELS.md, M-13; Busso & Chalencon 2023):
  baseline and gains by linear regression for fixed time constants, and the
  time constants by a deterministic search, a grid of whole days followed by
  a local refinement (DECISIONS.md, A-014). The user must say whether higher
  performance is better (D-029).
* Time constants are searched within tau1 in [10, 100] and tau2 in [1, 30]
  days by default, with tau2 + 1 <= tau1; the ranges can be changed and are
  always printed (D-036). Gains are not constrained to be positive (D-037).
  A fit needs at least 6 tests (4 for fitness-only), and a note is given
  below 15 (D-038). A fit is refused when all tests have the same value.
* Every fit reports its RSS, R2 and RMSE next to the other Banister model, a
  straight line on the day number and the mean (D-027). The print method
  follows D-039 and states that this version does not quantify uncertainty.
  `fitted()` and `residuals()` return the values on the test days.
* New article "Fitting the Banister model": the method, fits of both example
  datasets compared with their true parameters, and limitations.
* `stats` is now an imported package (base R).

# trainingmodels 0.0.5

* Two simulated example datasets, labelled as simulated (DECISIONS.md, D-030,
  D-032 to D-035): `swimmer_two_seasons`, one swimmer over 61 weeks with 106
  tests, modelled on the design of Busso & Chalencon (2023), and
  `cyclist_few_tests`, one cyclist over 166 days with 9 tests, modelled on
  the example of Clarke & Skiba (2013). Each has one row per day with
  `date`, `rpe`, `duration`, `load` (session RPE x minutes) and
  `performance`, and stores the true parameters, the noise SD and the seed
  in the attribute `"truth"`. The scripts that generate them are in
  `data-raw/` in the source repository.
* New article "Example data and collecting your own": the data format, how
  the source studies collected their data, what the two datasets show, and
  what to collect. No model is fitted.

# trainingmodels 0.0.4

* New teaching app "Response to a single session", in `inst/app`: sliders
  for the parameters of the Banister model (two-component or fitness-only)
  and the timing convention, the curve of `session_response()` with
  `time_to_recover` and `time_to_peak` marked, and its printed summary. Every
  number comes from `session_response()`. It is published as a Shinylive
  static site at <https://jorgedelro.github.io/trainingmodels/app/>, as a
  proof of concept before 0.1.0 (DECISIONS.md, D-031; A-013).
* New `run_app()` runs the same app locally. shiny is a suggested package;
  `run_app()` gives an error saying how to install it when it is missing.
* The package is built by R-universe, which also provides the WebAssembly
  binary used by the app in the browser.

# trainingmodels 0.0.3

* New `simulate_banister()` simulates the Banister impulse-response model
  from a `daily_load` object and parameters given by the user: fitness,
  fatigue and predicted performance for every day, within each athlete. The
  fitness-only model is an option of the same function (DECISIONS.md,
  D-023). Both timing conventions are offered through `same_day_load`, with
  default `"exclude"` (D-012). Initial fitness and fatigue are 0 by default
  and can be set (D-025). Missing loads are an error unless
  `missing_load = "zero"` (D-016). The result prints its model, convention,
  parameters and half-lives (A-012).
* New `session_response()` gives the effect of one session on the following
  days, `time_to_recover`, `time_to_peak` and `peak_effect`; new
  `constant_training()` gives the closed-form response to constant daily
  training, its asymptote and `time_of_minimum`. Times that do not exist are
  `NA` (D-026).
* New `half_life()` and `time_constant()` convert between time constants and
  half-lives (D-024).
* New article "The Banister model" reproduces the example of Morton et al.
  (1990) and discusses the limitations of the model. Nothing is fitted in
  this version.

# trainingmodels 0.0.2

* New `srpe_load()` computes session RPE load, RPE x duration (Foster 1998;
  Foster et al. 2001).
* New `rolling_load()` gives the rolling sum and mean of the daily load over
  a window of days, and `monotony_strain()` gives Foster's monotony and
  strain over a rolling window (7 days by default). Both work within each
  athlete, return `NA` for windows with a missing day, and offer both timing
  options through `same_day_load`, with default `"include"` (DECISIONS.md,
  D-020 to D-022).
* Functions that take a `daily_load` now check it first and refuse an object
  that was changed after it was built, for example by subsetting (#4).
* New article "Monotony and strain" reproduces Foster (1998, Table 1) and
  discusses the limitations of the descriptors.
* Ratios of rolling loads and EWMA-based loads are left to the ACWR package
  (D-019).

# trainingmodels 0.0.1

* New `as_daily_load()` builds a complete daily calendar from session data:
  same-day sessions are summed, every day is marked as training, rest or
  missing, and days without a row are filled as rest (default) or missing,
  with a warning for long runs of filled days (DECISIONS.md, D-015 to D-017).
  Supports several athletes and an optional performance column.
* New `print()` and `summary()` methods for `daily_load` objects.

# trainingmodels 0.0.0.9000

* Initial package skeleton (milestone 0). No user-facing functionality yet.
