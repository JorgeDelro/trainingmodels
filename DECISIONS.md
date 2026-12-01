# Design decisions

Each entry: id, date, status (approved / proposed / pending), decision,
reason. Approved entries are decided by the author.

## Approved
- D-001 (2026-11-20) Package name `trainingmodels`. Checked with
  pak::pkg_name_check: valid, free on CRAN and Bioconductor.
- D-002 (2026-11-18) First version scope: daily-series core, load
  descriptors, Banister impulse-response model. Later: Busso variable
  dose-response, fitness delay, Kalman filter, Bayesian version, DLNM via
  the dlnm package (wrapped, not reimplemented).
- D-003 (2026-11-18) Every formula is verified against its source before
  implementation; the verification source is recorded per method.
- D-004 (2026-11-18) Every method is documented with its limitations
  (identifiability, wide intervals, assumptions), not only its computation.
- D-005 (2026-11-18) Public repository from day one; issues, pull requests
  and releases; AI use disclosed (see AI_USAGE.md).
- D-006 (2026-11-18) pkgdown site from the start, one article per method.
- D-007 (2026-11-18) Numerical tests against published examples and against
  an independent reference implementation.
- D-008 (2026-11-18) Code, documentation and commits in English.
- D-009 (2026-11-19) All package code is written from the verified formulas;
  third-party code is used only as an external reference for tests, never
  copied.
- D-010 (2026-11-20) The `bib/` folder (copyrighted papers) is never
  committed.
- D-011 (2026-11-24) Impulse-response functions implement both timing
  conventions found in the literature, selected with the argument
  `same_day_load`: "exclude" (sum to n-1; Busso & Chalencon 2023) and
  "include" (Morton et al. 1990, Eqs. 4-5). Reason: the two forms are not
  equivalent and both are in use; see MODELS.md, M-01.
- D-012 (2026-11-24) The default is `same_day_load = "exclude"`. Every
  fitted object stores and prints its convention, because gains fitted under
  one convention are not comparable with the other.
- D-013 (2026-11-24) MODELS.md is the model registry and single source of
  truth for formulas, verification sources, reference values and literature
  discrepancies. Its first version (entries M-01 to M-09) was approved by the
  author on 2026-11-24.
- D-014 (2026-11-25) The package and the app ship pre-built example datasets
  modelled on published studies; they are simulated and labelled as
  simulated. All impulse-response models share one data format (daily load
  plus performance on some days). The app explains the format and the
  variables to collect for users who upload their own data.
- D-015 (2026-11-25) Every day has one of three states: training (load > 0),
  rest (load = 0), missing (load not available). Days with no row between an
  athlete's first and last date are treated as rest by default, with a
  message listing how many were filled, and a warning when more than 7
  consecutive days are filled. The user can request that such days be
  treated as missing instead.
- D-016 (2026-11-25) Missing loads are never silently replaced. Descriptors
  return NA for windows containing a missing day. Impulse-response models
  refuse to run on series with missing loads unless the user explicitly
  chooses how to fill them; in the first version the only option is zero.
- D-017 (2026-11-25) A data file may contain several athletes (optional
  identifier column) and several load columns; each analysis uses one load
  column chosen by the user.
- D-018 (2026-11-26) A second model family, training load -> injury, enters
  the package from version 0.3: distributed lag non-linear models (wrapping
  dlnm), the piece-wise exponential additive mixed model with cumulative
  effects of Zumeta-Olaskoaga et al. 2025 (wrapping pammtools and mgcv), and
  tools to evaluate predictions (discrimination, calibration).
  Neural-network and structural-equation approaches are not implemented.
- D-019 (2026-11-26) Everything related to the acute:chronic workload ratio
  (ratios, EWMA-based loads, FWF matrices of Matas-Bustos et al. 2025) lives
  only in the author's ACWR package. trainingmodels does not reimplement it;
  the documentation refers to ACWR.
- D-020 (2026-11-26) Window-based descriptors offer both timing options
  through `same_day_load` ("include": the window ends on the current day;
  "exclude": it ends on the previous day, as in Carey et al. 2017, Eq. 1).
- D-021 (2026-11-26) The default for descriptors is
  `same_day_load = "include"`. This differs from the impulse-response
  default (D-012) and must be stated in the help of every descriptor.
- D-022 (2026-11-26) Monotony and strain: rolling 7-day window computed
  every day; rest days count as load 0; when all loads in the window are
  equal the standard deviation is 0 and monotony and strain are NA.
- D-023 (2026-11-27) The fitness-only model (MODELS.md, M-03) is included,
  as an option of the same simulation function as the two-component model.
  Closes P-007.
- D-024 (2026-11-27) Half-life (tau x ln 2) is shown in printed output next
  to each time constant. Function arguments are always time constants, never
  half-lives. Closes P-010.
- D-025 (2026-11-27) Initial fitness and fatigue are 0 by default and can be
  set by the user in simulation. Fitting (0.1.0) (implemented in 0.0.6) will keep them fixed at 0 in
  its first version, documented as a limitation. Closes P-013.
- D-026 (2026-11-27) Characteristic times are named in words:
  `time_to_recover` and `time_to_peak` (single session, M-05),
  `time_of_minimum` (constant daily training, M-04). They are NA, with the
  reason stated in the help, when they do not exist. No function or argument
  is named `t_n`. Closes the naming question of MODELS.md, M-05.
- D-027 (2026-11-30) Every fit reports trivial comparators (mean of the
  observed performance, straight line in time) and they cannot be hidden.
  Closes P-008.
- D-028 (2026-11-30) Fit output shows the response to a single session
  before the parameter table. Closes P-009.
- D-029 (2026-11-30) The user must declare whether a higher performance
  value is better or worse. There is no default. Closes P-011.
- D-030 (2026-11-30) Two simulated example datasets, labelled as simulated:
  one with frequent tests, modelled on Busso & Chalencon 2023 (about 100
  tests in two seasons), and one with few tests, modelled on Clarke & Skiba
  2013 (9 tests in 166 days). Extends D-014.
- D-031 (2026-11-30) The app is published as a Shinylive static site
  (public URL, main route) and can also be run locally from R. A proof of
  concept is built before 0.1.0. Closes P-003.
- D-032 (2026-11-30) Load in both example datasets is session RPE x minutes
  (MODELS.md, M-10), not the load measures of the source articles (weighted
  swimming kilometres; BikeScore), so that students can collect the same
  variable in any sport. The help pages state this difference.
- D-033 (2026-11-30) Noise in `swimmer_two_seasons` is deliberately larger
  than the reliability of the test in the source study (CV 0.40%),
  calibrated so that the true model has an R2 between 0.3 and 0.5, as the
  mean R2 in that study was 0.29. Noise in `cyclist_few_tests` is low, so
  that the true model has an R2 above 0.95, as in its source (0.98 with 9
  tests).
- D-034 (2026-11-30) Both example datasets are generated under
  `same_day_load = "exclude"`.
- D-035 (2026-11-30) One athlete per example dataset; names
  `swimmer_two_seasons` and `cyclist_few_tests`.
- D-036 (2026-12-01) Time constants are searched within tau1 in [10, 100]
  and tau2 in [1, 30] days by default, with tau2 at least one day shorter
  than tau1 (tau2 + 1 <= tau1); the user can change the ranges. The ranges used are always printed, and a note is given when
  the solution lies on a bound.
- D-037 (2026-12-01) Gains are not constrained to be positive. A negative
  gain is reported as estimated, with a note that the result cannot be read
  as fitness or fatigue.
- D-038 (2026-12-01) A fit is refused when the number of tests is below the
  number of parameters plus one (6 for the two-component model, 4 for
  fitness-only). A note is given below 15 tests. The value 15 (three tests
  per parameter of the two-component model) is a practical rule of this
  package, not a published threshold, and the help says so.
- D-039 (2026-12-01) Printed fit output, in this order: data summary (tests,
  days, convention, direction); response to a single session; fit quality
  next to the comparators; parameters with half-lives; notes; and a fixed
  statement that this version does not quantify uncertainty. When lower
  values are better, the model is fitted in the original units and the
  output speaks of improving and worsening performance.
  Amended 2026-12-01: the closing statement now says that the fit alone does
  not show how well determined the estimates are, and points to
  `error_map()` and `compare_models()`.
- D-040 (2026-12-01) The work planned as one milestone is split: 0.0.7 has
  the error map and model comparison; 0.0.8 the out-of-sample validation.
- D-041 (2026-12-01) The error map of a fit marks the region of time
  constants that the data cannot distinguish from the best fit, by Beale's
  criterion at 95% by default, and reports the resulting ranges of tau1,
  tau2, time_to_recover and time_to_peak. A range that reaches a search
  bound is reported as open on that side.
- D-042 (2026-12-01) AICc and Akaike weights follow Busso & Chalencon (2023,
  Eqs. 20-22), counting as parameters those of the model only (5 for the
  two-component model). The more common convention also counts the error
  variance; the difference is stated in the help and in the discrepancy
  log.
- D-043 (2026-12-01) Out-of-sample validation (0.0.8) uses an expanding
  window: the first half of the days for the first fit, prediction blocks of
  28 days, and a gap of 5 days between fitting and prediction data. The gap
  follows Marchal et al. (2025); the half and the 28 days are choices of
  this package.

## Proposed (architecture, awaiting author approval)
- A-001 One daily-series class as the single entry point: validates input,
  sums same-day sessions, marks each day as observed, rest or missing.
- A-002 Daily-calendar core adapted from the author's ACWR 0.2.0 package
  (copied, not imported). ACWR may later become a wrapper.
- A-003 Shiny app in the same repository, shiny in Suggests.
- A-004 One exponential-filter engine for all impulse-response models
  (fitness-only, Banister, fitness delay), computed in recursive form.
- A-005 Two-level fit: linear regression for baseline and gains, numerical
  search only over time constants (Busso & Chalencon 2023).
- A-006 Model comparison with AICc and Akaike weights.
- A-007 Reference values for tests generated outside the package from the
  R script of Busso & Chalencon (2023, Supplemental Digital Content 2) and
  from the dorem package; neither is a dependency.
- A-008 dlnm and REDI as Suggests, from version 0.3.
- A-010 The core has no dependencies beyond base R, so that it can run in
  the browser (Shinylive).
- A-011 Every function that takes a daily_load validates it first with one
  internal validator, and returns a plain data frame with one row per row of
  the input, in the same order (athlete, date, load, then results).
- A-012 Simulations return a data frame subclass with a print method whose
  header shows the model, the timing convention (D-012), the parameters and
  the half-lives. This is the one exception to "plain data frame" in A-011.
- A-013 The package reaches the browser as a WebAssembly binary built by
  R-universe from the GitHub repository. The app is exported with
  shinylive::export() in GitHub Actions and deployed to the app/ folder of
  the existing GitHub Pages site, next to the pkgdown site.
- A-014 The search is deterministic: a full grid over the time constants
  (1-day steps) followed by a local refinement from the best grid point. For
  the two-component model the refinement is Nelder-Mead (stats::optim, reltol
  1e-12, restarted once from its result) over the whole search region, with
  an objective that is infinite outside the ranges or when tau2 + 1 > tau1;
  for the fitness-only model it is stats::optimize within one day of the best
  grid value, inside the range. The better of the grid and refined solutions
  is kept. No random starts. Notes about a fit are stored in the object and
  printed; they are not R warnings.
- A-015 `error_map()` and `compare_models()` take a `banister_fit`, which
  stores what they need (loads used, tests, settings).

## Pending (product and domain, author to decide)
- P-001 Which outcome students will have for Banister (repeated performance
  tests or not); whether Banister in the app is simulation plus example data.
- P-002 Closed 2026-11-25: resolved by D-015 to D-017.
- P-003 Closed 2026-11-30: resolved by D-031.
- P-004 Language of the theory documentation and of the app interface.
  Still open; the Shinylive proof of concept (0.0.4) is in English.
- P-005 Planned research use in the next six months (JOSS vs JOSE).
- P-006 Closed 2026-11-24: Morton et al. (1990) was read and uses a
  different timing convention; resolved by D-011 and D-012.
- P-007 Closed 2026-11-27: resolved by D-023.
- P-008 Closed 2026-11-30: resolved by D-027.
- P-009 Closed 2026-11-30: resolved by D-028.
- P-010 Closed 2026-11-27: resolved by D-024.
- P-011 Closed 2026-11-30: resolved by D-029.
- P-012 App shows the link between EWMA and Banister without gains.
- P-013 Closed 2026-11-27: resolved by D-025.
- P-014 Ask T. Busso for the swimmers' dataset.
