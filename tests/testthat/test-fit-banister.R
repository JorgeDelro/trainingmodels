# Tests for fit_banister() and its methods (MODELS.md, M-13; DECISIONS.md,
# D-025 to D-029, D-036 to D-039, A-014). Expected values come from
# stats::lm() on the same regressors, from the true parameters stored with
# the simulated example datasets, or from exact invariances of the model.

as_daily <- function(data, ...) {
  as_daily_load(data, date = "date", load = "load",
                performance = "performance", ...)
}

swimmer <- as_daily(swimmer_two_seasons)
cyclist <- as_daily(cyclist_few_tests)

truth_of <- function(data) attr(data, "truth")$parameters

# Simulation of a two-component model on the loads of `x`, without fitting.
simulate_on <- function(x, p, same_day_load = "exclude") {
  simulate_banister(x, k1 = p[["k1"]], tau1 = p[["tau1"]], k2 = p[["k2"]],
                    tau2 = p[["tau2"]], p0 = p[["p0"]],
                    same_day_load = same_day_load)
}

# The dataset with its performance replaced, on the same test days, by
# `values` (a vector over all days).
with_performance <- function(data, values) {
  tested <- !is.na(data$performance)
  data$performance[tested] <- values[tested]
  data
}

# Noise-free version of a dataset: the predictions of its true model on its
# test days.
noise_free <- function(data) {
  with_performance(data, simulate_on(as_daily(data), truth_of(data))$predicted)
}

rss_at_tests <- function(observed, predicted) {
  ok <- !is.na(observed)
  sum((observed[ok] - predicted[ok])^2)
}

relative_error <- function(estimate, truth) abs(estimate / truth - 1)

quality_row <- function(fit, model) fit$quality[fit$quality$model == model, ]

fit_swimmer <- fit_banister(swimmer, higher_is_better = TRUE)
fit_cyclist <- fit_banister(cyclist, higher_is_better = TRUE)

# 1. Level 1: linear regression at fixed time constants (M-13) -----------------

test_that("level 1 equals lm() on the filtered loads, with the sign rule", {
  tested <- !is.na(swimmer$performance)
  y <- swimmer$performance[tested]
  pairs <- list(c(16.53, 6.37), c(45, 15), c(10, 1), c(100, 30), c(30, 29))
  for (pair in pairs) {
    sim <- simulate_banister(swimmer, k1 = 1, tau1 = pair[1], k2 = 1,
                             tau2 = pair[2])
    g <- sim$fitness[tested]
    h <- sim$fatigue[tested]
    ref <- stats::lm(y ~ g + h)
    b <- unname(stats::coef(ref))
    for (higher in c(TRUE, FALSE)) {
      s <- if (higher) 1 else -1
      out <- banister_level1(y, g, h, direction = s)
      expect_equal(unname(out$coefficients[c("p0", "k1", "k2")]),
                   c(b[1], s * b[2], -s * b[3]), tolerance = 1e-10)
      expect_equal(out$rss, sum(stats::residuals(ref)^2), tolerance = 1e-10)
    }
  }
})

test_that("level 1 of the fitness-only model equals lm() on fitness", {
  tested <- !is.na(cyclist$performance)
  y <- cyclist$performance[tested]
  for (tau1 in c(10, 35.821, 100)) {
    g <- simulate_banister(cyclist, k1 = 1, tau1 = tau1,
                           model = "fitness_only")$fitness[tested]
    ref <- stats::lm(y ~ g)
    b <- unname(stats::coef(ref))
    for (s in c(1, -1)) {
      out <- banister_level1(y, g, NULL, direction = s)
      expect_equal(unname(out$coefficients[c("p0", "k1")]),
                   c(b[1], s * b[2]), tolerance = 1e-10)
      expect_equal(out$rss, sum(stats::residuals(ref)^2), tolerance = 1e-10)
    }
  }
})

test_that("level 1 returns NULL for a rank-deficient design", {
  y <- c(1, 2, 3, 4, 5, 6)
  g <- c(1, 2, 3, 4, 5, 6)
  expect_null(banister_level1(y, g, 2 * g, direction = 1))
  expect_null(banister_level1(y, rep(0, 6), NULL, direction = 1))
})

# 2. Noise-free recovery -------------------------------------------------------

for (name in c("swimmer_two_seasons", "cyclist_few_tests")) {
  test_that(paste("the true parameters are recovered without noise:", name), {
    data <- get(name)
    truth <- truth_of(data)
    fit <- fit_banister(as_daily(noise_free(data)), higher_is_better = TRUE)
    p <- fit$parameters
    expect_lt(abs(p[["tau1"]] - truth[["tau1"]]), 0.01)
    expect_lt(abs(p[["tau2"]] - truth[["tau2"]]), 0.01)
    for (gain in c("p0", "k1", "k2")) {
      expect_lt(relative_error(p[[gain]], truth[[gain]]), 0.001)
    }
    expect_gt(quality_row(fit, "two_component")$r_squared, 0.999999)
  })
}

test_that("a fitness-only model is recovered without noise", {
  sim <- simulate_banister(swimmer, k1 = 0.001, tau1 = 30, p0 = 100,
                           model = "fitness_only")
  x <- as_daily(with_performance(swimmer_two_seasons, sim$predicted))
  fit <- fit_banister(x, higher_is_better = TRUE, model = "fitness_only")
  p <- fit$parameters
  expect_lt(abs(p[["tau1"]] - 30), 0.01)
  expect_lt(relative_error(p[["k1"]], 0.001), 0.001)
  expect_lt(relative_error(p[["p0"]], 100), 0.001)
  expect_gt(quality_row(fit, "fitness_only")$r_squared, 0.999999)
})

# 2b. Independent reference values -------------------------------------------
# Computed in chat with a separate program from scratch/*.csv (the stored
# datasets written with full precision), convention "exclude", default
# ranges, higher_is_better = TRUE. Tolerances: as stated with the values;
# otherwise one unit of the last digit given.

expect_abs <- function(object, expected, tol) {
  expect_lte(abs(object - expected), tol)
}
expect_rel <- function(object, expected, tol) {
  expect_lte(abs(object / expected - 1), tol)
}

test_that("swimmer_two_seasons matches the independent reference fit", {
  p <- fit_swimmer$parameters
  expect_abs(p[["tau1"]], 18.78, 0.05)
  expect_abs(p[["tau2"]], 4.64, 0.05)
  expect_rel(p[["p0"]], 99.708, 0.01)
  expect_rel(p[["k1"]], 0.000649, 0.01)
  expect_rel(p[["k2"]], 0.002187, 0.01)
  q <- quality_row(fit_swimmer, "two_component")
  expect_rel(q$rss, 157.60093, 1e-5)
  expect_abs(q$r_squared, 0.41109, 1e-5)
  expect_abs(q$rmse, 1.21934, 1e-5)
  expect_abs(fit_swimmer$response$time_to_recover, 7.47, 0.05)
  expect_abs(fit_swimmer$response$time_to_peak, 16.09, 0.05)
  truth_rss <- rss_at_tests(swimmer$performance,
                            simulate_on(swimmer,
                                        truth_of(swimmer_two_seasons))$predicted)
  expect_rel(truth_rss, 159.45861, 1e-5)
  expect_abs(quality_row(fit_swimmer, "line")$r_squared, 0.01419, 1e-5)
  expect_abs(quality_row(fit_swimmer, "fitness_only")$r_squared, 0.13317,
             1e-5)
  fo <- fit_banister(swimmer, higher_is_better = TRUE, model = "fitness_only")
  expect_abs(fo$parameters[["tau1"]], 45.8, 0.1)
})

test_that("cyclist_few_tests matches the independent reference fit", {
  p <- fit_cyclist$parameters
  expect_abs(p[["tau1"]], 60.14, 0.05)
  expect_abs(p[["tau2"]], 13.86, 0.05)
  expect_rel(p[["p0"]], 262.459, 0.01)
  expect_rel(p[["k1"]], 0.002484, 0.01)
  expect_rel(p[["k2"]], 0.004729, 0.01)
  q <- quality_row(fit_cyclist, "two_component")
  expect_rel(q$rss, 4.223697, 1e-5)
  expect_abs(q$r_squared, 0.99677, 1e-5)
  expect_abs(q$rmse, 0.68505, 1e-5)
  expect_abs(fit_cyclist$response$time_to_recover, 11.60, 0.05)
  expect_abs(fit_cyclist$response$time_to_peak, 38.04, 0.05)
  truth_rss <- rss_at_tests(cyclist$performance,
                            simulate_on(cyclist,
                                        truth_of(cyclist_few_tests))$predicted)
  expect_rel(truth_rss, 18.724485, 1e-5)
  expect_abs(quality_row(fit_cyclist, "line")$r_squared, 0.96093, 1e-5)
  expect_abs(quality_row(fit_cyclist, "line")$rmse, 2.38384, 1e-5)
  expect_abs(quality_row(fit_cyclist, "fitness_only")$r_squared, 0.98244,
             1e-5)
  fo <- fit_banister(cyclist, higher_is_better = TRUE, model = "fitness_only")
  expect_abs(fo$parameters[["tau1"]], 100, 0.01)
  expect_true(any(grepl("tau1", fo$notes) & grepl("bound", fo$notes)))
})

# 3. Optimality ----------------------------------------------------------------

test_that("the fit is not worse than any pair of a coarse grid (lm)", {
  tested <- !is.na(swimmer$performance)
  y <- swimmer$performance[tested]
  best <- Inf
  for (tau1 in seq(10, 100, by = 5)) {
    for (tau2 in seq(1, 29, by = 2)) {
      if (tau2 + 1 > tau1) next
      sim <- simulate_banister(swimmer, k1 = 1, tau1 = tau1, k2 = 1,
                               tau2 = tau2)
      g <- sim$fitness[tested]
      h <- sim$fatigue[tested]
      best <- min(best, sum(stats::residuals(stats::lm(y ~ g + h))^2))
    }
  }
  expect_lte(quality_row(fit_swimmer, "two_component")$rss,
             best * (1 + 1e-12))
})

for (name in c("swimmer_two_seasons", "cyclist_few_tests")) {
  test_that(paste("the fit is not worse than the true parameters:", name), {
    data <- get(name)
    fit <- if (name == "swimmer_two_seasons") fit_swimmer else fit_cyclist
    truth_rss <- rss_at_tests(data$performance,
                              simulate_on(as_daily(data),
                                          truth_of(data))$predicted)
    expect_lte(quality_row(fit, "two_component")$rss, truth_rss)
  })
}

# 4. Invariances ---------------------------------------------------------------

test_that("multiplying the loads by 10 divides the gains by 10", {
  data <- swimmer_two_seasons
  data$load <- data$load * 10
  fit <- fit_banister(as_daily(data), higher_is_better = TRUE)
  p <- fit$parameters
  q <- fit_swimmer$parameters
  expect_equal(p[["tau1"]], q[["tau1"]], tolerance = 1e-6)
  expect_equal(p[["tau2"]], q[["tau2"]], tolerance = 1e-6)
  expect_equal(p[["p0"]], q[["p0"]], tolerance = 1e-6)
  expect_equal(p[["k1"]], q[["k1"]] / 10, tolerance = 1e-6)
  expect_equal(p[["k2"]], q[["k2"]] / 10, tolerance = 1e-6)
  expect_equal(quality_row(fit, "two_component")$r_squared,
               quality_row(fit_swimmer, "two_component")$r_squared,
               tolerance = 1e-8)
})

test_that("adding a constant to the performance shifts p0 only", {
  data <- swimmer_two_seasons
  data$performance <- data$performance + 25
  p <- fit_banister(as_daily(data), higher_is_better = TRUE)$parameters
  q <- fit_swimmer$parameters
  expect_equal(p[["p0"]], q[["p0"]] + 25, tolerance = 1e-8)
  for (name in c("k1", "tau1", "k2", "tau2")) {
    expect_equal(p[[name]], q[[name]], tolerance = 1e-6)
  }
})

test_that("200 - performance with higher_is_better = FALSE mirrors the fit", {
  data <- swimmer_two_seasons
  data$performance <- 200 - data$performance
  fit <- fit_banister(as_daily(data), higher_is_better = FALSE)
  p <- fit$parameters
  q <- fit_swimmer$parameters
  for (name in c("k1", "tau1", "k2", "tau2")) {
    expect_equal(p[[name]], q[[name]], tolerance = 1e-6)
  }
  expect_equal(p[["p0"]], 200 - q[["p0"]], tolerance = 1e-8)
  expect_equal(quality_row(fit, "two_component")$r_squared,
               quality_row(fit_swimmer, "two_component")$r_squared,
               tolerance = 1e-8)
  # Predicted performance is in the original units: lower is better.
  expect_equal(fitted(fit), 200 - fitted(fit_swimmer), tolerance = 1e-6)
})

# 5. Timing convention ---------------------------------------------------------

test_that("'include' and 'exclude' give different gains on the same data", {
  inc <- fit_banister(swimmer, higher_is_better = TRUE,
                      same_day_load = "include")
  expect_identical(fit_swimmer$settings$same_day_load, "exclude")
  expect_identical(inc$settings$same_day_load, "include")
  expect_gt(relative_error(inc$parameters[["k1"]],
                           fit_swimmer$parameters[["k1"]]), 1e-3)
  expect_gt(relative_error(inc$parameters[["k2"]],
                           fit_swimmer$parameters[["k2"]]), 1e-3)
})

# 6. Comparators (D-027) -------------------------------------------------------

test_that("the quality table has the stated rows and columns", {
  q <- fit_swimmer$quality
  expect_s3_class(q, "data.frame")
  expect_identical(names(q),
                   c("model", "n_parameters", "rss", "r_squared", "rmse"))
  expect_identical(q$model, c("two_component", "fitness_only", "line", "mean"))
  expect_equal(q$n_parameters, c(5, 3, 2, 1))
  fo <- fit_banister(swimmer, higher_is_better = TRUE, model = "fitness_only")
  expect_identical(fo$quality$model,
                   c("fitness_only", "two_component", "line", "mean"))
  expect_equal(fo$quality$n_parameters, c(3, 5, 2, 1))
})

test_that("R2 and RMSE follow their definitions", {
  y <- swimmer$performance[!is.na(swimmer$performance)]
  tss <- sum((y - mean(y))^2)
  q <- fit_swimmer$quality
  expect_equal(q$r_squared, 1 - q$rss / tss)
  expect_equal(q$rmse, sqrt(q$rss / length(y)))
  expect_equal(quality_row(fit_swimmer, "two_component")$rss,
               sum(residuals(fit_swimmer)^2))
})

test_that("the mean has R2 0 and the line equals lm(y ~ day)", {
  for (x in list(swimmer, cyclist)) {
    fit <- fit_banister(x, higher_is_better = TRUE)
    tested <- !is.na(x$performance)
    y <- x$performance[tested]
    day <- seq_len(nrow(x))[tested]
    expect_equal(quality_row(fit, "mean")$r_squared, 0)
    expect_equal(quality_row(fit, "mean")$rss, sum((y - mean(y))^2))
    expect_equal(quality_row(fit, "line")$rss,
                 sum(stats::residuals(stats::lm(y ~ day))^2))
  }
})

test_that("fitness-only RSS is not smaller than two-component RSS", {
  for (fit in list(fit_swimmer, fit_cyclist)) {
    expect_gte(quality_row(fit, "fitness_only")$rss,
               quality_row(fit, "two_component")$rss)
  }
})

test_that("the comparator fitness-only fit equals a fitness-only request", {
  fo <- fit_banister(swimmer, higher_is_better = TRUE, model = "fitness_only")
  expect_equal(quality_row(fo, "fitness_only"),
               quality_row(fit_swimmer, "fitness_only"), ignore_attr = TRUE)
  expect_equal(quality_row(fo, "two_component"),
               quality_row(fit_swimmer, "two_component"), ignore_attr = TRUE)
})

test_that("a comparator without enough tests is reported as NA", {
  data <- cyclist_few_tests
  tested <- which(!is.na(data$performance))
  data$performance[tested[6:9]] <- NA
  fit <- fit_banister(as_daily(data), higher_is_better = TRUE,
                      model = "fitness_only")
  row <- quality_row(fit, "two_component")
  expect_true(is.na(row$rss) && is.na(row$r_squared) && is.na(row$rmse))
  expect_false(anyNA(quality_row(fit, "fitness_only")$rss))
})

# 7. Notes (D-036 to D-038) ----------------------------------------------------

test_that("fewer than 15 tests gives a note", {
  expect_true(any(grepl("15 tests", fit_cyclist$notes)))
  expect_false(any(grepl("15 tests", fit_swimmer$notes)))
})

test_that("a solution on a bound of the ranges gives a note", {
  x <- as_daily(noise_free(swimmer_two_seasons))
  fit <- fit_banister(x, higher_is_better = TRUE, tau1_range = c(25, 60))
  expect_lt(abs(fit$parameters[["tau1"]] - 25), 0.01)
  expect_true(any(grepl("tau1", fit$notes) & grepl("bound", fit$notes)))
  expect_false(any(grepl("bound", fit_swimmer$notes)))
})

test_that("a negative gain is reported as estimated, with a note", {
  # Fatigue that raises performance: k2 = -0.002.
  sim <- simulate_banister(swimmer, k1 = 0.001, tau1 = 30, k2 = 0.002,
                           tau2 = 5, p0 = 100)
  x <- as_daily(with_performance(swimmer_two_seasons,
                                 sim$predicted + 2 * 0.002 * sim$fatigue))
  fit <- fit_banister(x, higher_is_better = TRUE)
  expect_lt(relative_error(fit$parameters[["k2"]], -0.002), 0.001)
  expect_true(any(grepl("negative", fit$notes)))
  expect_s3_class(fit$response, "session_response")
  expect_true(is.na(fit$response$time_to_recover))
  expect_true(is.na(fit$response$time_to_peak))
  expect_false(any(grepl("negative", fit_swimmer$notes)))

  # Fitness-only model with performance that falls with fitness: k1 < 0.
  sim <- simulate_banister(swimmer, k1 = 0.001, tau1 = 30,
                           model = "fitness_only")
  x <- as_daily(with_performance(swimmer_two_seasons,
                                 100 - sim$fitness * 0.001))
  fo <- fit_banister(x, higher_is_better = TRUE, model = "fitness_only")
  expect_lt(relative_error(fo$parameters[["k1"]], -0.001), 0.001)
  expect_true(any(grepl("negative", fo$notes)))
})

test_that("notes are stored, not given as warnings (A-014)", {
  expect_no_warning(fit_banister(cyclist, higher_is_better = TRUE))
  expect_type(fit_cyclist$notes, "character")
})

# 8. Errors --------------------------------------------------------------------

test_that("higher_is_better is required and must be TRUE or FALSE", {
  expect_error(fit_banister(swimmer), "higher_is_better")
  expect_error(fit_banister(swimmer, higher_is_better = NA), "higher_is_better")
  expect_error(fit_banister(swimmer, higher_is_better = "yes"),
               "higher_is_better")
})

test_that("a series without performance is an error", {
  x <- as_daily_load(swimmer_two_seasons, date = "date", load = "load")
  expect_error(fit_banister(x, higher_is_better = TRUE), "performance")
})

test_that("too few tests is an error (D-038)", {
  data <- cyclist_few_tests
  tested <- which(!is.na(data$performance))
  data$performance[tested[6:9]] <- NA
  expect_error(fit_banister(as_daily(data), higher_is_better = TRUE),
               "6 tests")
  data$performance[tested[4:5]] <- NA
  expect_error(fit_banister(as_daily(data), higher_is_better = TRUE,
                            model = "fitness_only"), "4 tests")
})

test_that("tests with no variation are an error", {
  data <- cyclist_few_tests
  data$performance[!is.na(data$performance)] <- 300
  for (model in c("two_component", "fitness_only")) {
    expect_error(fit_banister(as_daily(data), higher_is_better = TRUE,
                              model = model),
                 "no variation")
  }
})

test_that("several athletes need `athlete`", {
  a <- swimmer_two_seasons
  b <- cyclist_few_tests
  a$id <- "swimmer"
  b$id <- "cyclist"
  x <- as_daily(rbind(a, b), athlete = "id")
  expect_error(fit_banister(x, higher_is_better = TRUE), "athlete")
  expect_error(fit_banister(x, higher_is_better = TRUE, athlete = "runner"),
               "runner")
  fit <- fit_banister(x, higher_is_better = TRUE, athlete = "cyclist")
  expect_identical(fit$settings$athlete, "cyclist")
  expect_equal(fit$parameters, fit_cyclist$parameters)
  expect_true(all(fit$fitted$athlete == "cyclist"))
  expect_identical(nrow(fit$fitted), nrow(cyclist))
})

test_that("invalid ranges are errors", {
  bad <- list(c(100, 10), c(0, 10), c(-1, 10), 10, c(10, NA), c(10, Inf),
              c("10", "100"), c(10, 10))
  for (range in bad) {
    expect_error(fit_banister(swimmer, higher_is_better = TRUE,
                              tau1_range = range), "tau1_range")
    expect_error(fit_banister(swimmer, higher_is_better = TRUE,
                              tau2_range = range), "tau2_range")
  }
})

test_that("ranges with no pair tau2 + 1 <= tau1 are an error", {
  expect_error(fit_banister(swimmer, higher_is_better = TRUE,
                            tau1_range = c(10, 12), tau2_range = c(15, 20)),
               "tau2 \\+ 1 <= tau1")
})

test_that("missing loads are an error unless counted as zero", {
  data <- swimmer_two_seasons
  data$load[10] <- NA
  x <- as_daily(data)
  expect_error(fit_banister(x, higher_is_better = TRUE), "missing")
  expect_message(fit <- fit_banister(x, higher_is_better = TRUE,
                                     missing_load = "zero"),
                 "load 0")
  expect_true(is.na(fit$fitted$load[10]))
})

test_that("other arguments are checked", {
  expect_error(fit_banister(swimmer, higher_is_better = TRUE, model = "x"),
               "model")
  expect_error(fit_banister(swimmer, higher_is_better = TRUE,
                            same_day_load = "x"), "same_day_load")
  expect_error(fit_banister(swimmer_two_seasons, higher_is_better = TRUE),
               "daily_load")
})

# 9. Structure, methods, print and determinism ---------------------------------

test_that("the result has the stated structure", {
  fit <- fit_swimmer
  expect_s3_class(fit, "banister_fit")
  expect_identical(names(fit), c("model", "parameters", "response", "quality",
                                 "fitted", "notes", "settings"))
  expect_identical(fit$model, "two_component")
  expect_identical(names(fit$parameters), c("p0", "k1", "tau1", "k2", "tau2"))
  expect_s3_class(fit$response, "session_response")
  expect_equal(fit$response$parameters,
               fit$parameters[c("k1", "tau1", "k2", "tau2")])
  expect_identical(fit$response$same_day_load, "exclude")
  expect_identical(names(fit$fitted), c("athlete", "date", "load", "fitness",
                                        "fatigue", "predicted", "observed"))
  expect_identical(nrow(fit$fitted), nrow(swimmer))
  expect_identical(fit$fitted$date, swimmer$date)
  expect_identical(fit$fitted$observed, swimmer$performance)
  s <- fit$settings
  expect_true(s$higher_is_better)
  expect_identical(s$same_day_load, "exclude")
  expect_equal(s$tau1_range, c(10, 100))
  expect_equal(s$tau2_range, c(1, 30))
  expect_identical(s$n_tests, 106L)
  expect_identical(s$n_days, 427L)
  expect_identical(s$athlete, unique(swimmer$athlete))

  fo <- fit_banister(swimmer, higher_is_better = TRUE, model = "fitness_only")
  expect_identical(names(fo$parameters), c("p0", "k1", "tau1"))
  expect_true(all(is.na(fo$fitted$fatigue)))
  expect_identical(fo$response$model, "fitness_only")
})

test_that("fitted values equal the model at the estimates", {
  p <- fit_swimmer$parameters
  sim <- simulate_on(swimmer, p)
  expect_equal(fit_swimmer$fitted$fitness, sim$fitness)
  expect_equal(fit_swimmer$fitted$fatigue, sim$fatigue)
  expect_equal(fit_swimmer$fitted$predicted, sim$predicted)
})

test_that("fitted() and residuals() return values on the test days", {
  tested <- !is.na(swimmer$performance)
  f <- fitted(fit_swimmer)
  r <- residuals(fit_swimmer)
  expect_type(f, "double")
  expect_length(f, 106L)
  expect_equal(f, fit_swimmer$fitted$predicted[tested])
  expect_equal(f + r, swimmer$performance[tested])
})

test_that("print follows the order of D-039", {
  out <- capture.output(print(fit_swimmer))
  at <- function(pattern) {
    i <- grep(pattern, out)
    expect_gte(length(i), 1L)
    i[1L]
  }
  positions <- c(
    data = at("^Data:"),
    convention = at("same_day_load = \"exclude\""),
    direction = at("^Direction:"),
    response = at("^Response to a single session"),
    quality = at("^Fit quality"),
    parameters = at("^Parameters"),
    notes = at("^Notes"),
    uncertainty = at("how well determined")
  )
  expect_identical(unname(order(positions)), seq_along(positions))
  expect_true(any(grepl("106 tests", out)))
  expect_true(any(grepl("427 days", out)))
  expect_true(any(grepl("tau1 in \\[10, 100\\]", out)))
  expect_true(any(grepl("tau2 in \\[1, 30\\]", out)))
  expect_true(any(grepl("half-life", out)))
  for (model in c("two_component", "fitness_only", "line", "mean")) {
    expect_true(any(grepl(model, out)))
  }
  capture.output(expect_invisible(print(fit_swimmer)))
})

test_that("print speaks of improving performance when lower is better", {
  data <- swimmer_two_seasons
  data$performance <- 200 - data$performance
  out <- capture.output(print(fit_banister(as_daily(data),
                                           higher_is_better = FALSE)))
  expect_true(any(grepl("lower", out[grep("^Direction:", out)])))
  expect_true(any(grepl("improv", out)))
})

test_that("two runs give identical results (A-014)", {
  expect_identical(fit_banister(swimmer, higher_is_better = TRUE),
                   fit_swimmer)
  expect_identical(fit_banister(cyclist, higher_is_better = TRUE,
                                model = "fitness_only"),
                   fit_banister(cyclist, higher_is_better = TRUE,
                                model = "fitness_only"))
})
