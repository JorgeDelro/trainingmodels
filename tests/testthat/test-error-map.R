# Tests for error_map() and its methods (MODELS.md, M-14; DECISIONS.md, D-041,
# A-015). Reference values were computed in chat with a separate program
# (default fits of the example datasets, "exclude", level 0.95); other
# expected values come from stats::qf(), stats::lm(), the formulas of M-05,
# the true parameters stored with the simulated datasets, or exact
# properties of the criterion.

as_daily <- function(data, ...) {
  as_daily_load(data, date = "date", load = "load",
                performance = "performance", ...)
}

swimmer <- as_daily(swimmer_two_seasons)
cyclist <- as_daily(cyclist_few_tests)

truth_of <- function(data) attr(data, "truth")$parameters

simulate_on <- function(x, p) {
  simulate_banister(x, k1 = p[["k1"]], tau1 = p[["tau1"]], k2 = p[["k2"]],
                    tau2 = p[["tau2"]], p0 = p[["p0"]])
}

with_performance <- function(data, values) {
  tested <- !is.na(data$performance)
  data$performance[tested] <- values[tested]
  data
}

noise_free <- function(data) {
  with_performance(data, simulate_on(as_daily(data), truth_of(data))$predicted)
}

rss_at_tests <- function(observed, predicted) {
  ok <- !is.na(observed)
  sum((observed[ok] - predicted[ok])^2)
}

fit_rss <- function(fit) fit$quality$rss[fit$quality$model == fit$model]

range_row <- function(em, quantity) {
  row <- em$ranges[em$ranges$quantity == quantity, ]
  expect_identical(nrow(row), 1L)
  row
}

# Time to recover and time to peak from the formulas of M-05, written here
# independently of the package.
times_m05 <- function(k1, tau1, k2, tau2) {
  a <- tau1 * tau2 / (tau1 - tau2)
  ok <- tau1 > tau2 & k1 > 0
  recover <- ifelse(ok & k2 > k1, a * log(k2 / k1), NA_real_)
  peak <- ifelse(ok & k2 * tau1 > k1 * tau2, a * log(k2 * tau1 / (k1 * tau2)),
                 NA_real_)
  list(time_to_recover = recover, time_to_peak = peak)
}

fit_swimmer <- fit_banister(swimmer, higher_is_better = TRUE)
fit_cyclist <- fit_banister(cyclist, higher_is_better = TRUE)
em_swimmer <- error_map(fit_swimmer)
em_cyclist <- error_map(fit_cyclist)

# 1. Beale's criterion (Baty et al. 2015, Eq. 3) --------------------------------

test_that("the threshold follows Beale's criterion with stats::qf()", {
  for (em in list(em_swimmer, em_cyclist)) {
    n <- em$n_tests
    p <- 5L
    expect_identical(em$n_parameters, p)
    expect_equal(em$f_quantile, stats::qf(0.95, p, n - p), tolerance = 1e-12)
    expect_equal(em$threshold,
                 em$rss_min * (1 + p / (n - p) * stats::qf(0.95, p, n - p)),
                 tolerance = 1e-12)
    expect_identical(em$map$inside, em$map$rss < em$threshold)
  }
  em <- error_map(fit_swimmer, level = 0.8)
  expect_equal(em$f_quantile, stats::qf(0.8, 5, 101), tolerance = 1e-12)
  expect_identical(em$level, 0.8)
})

test_that("the minimum RSS is that of the fit", {
  for (pair in list(list(fit_swimmer, em_swimmer),
                    list(fit_cyclist, em_cyclist))) {
    expect_equal(pair[[2]]$rss_min, fit_rss(pair[[1]]), tolerance = 1e-12)
  }
})

# 2. Reference values from the independent program ------------------------------

test_that("swimmer_two_seasons reproduces the reference values", {
  em <- em_swimmer
  expect_equal(em$f_quantile, 2.30440, tolerance = 1e-5)
  expect_equal(em$threshold, 175.57989, tolerance = 1e-6)
  expect_identical(nrow(em$map), 2499L)
  expect_identical(sum(em$map$inside), 293L)

  tau1 <- range_row(em, "tau1")
  expect_equal(c(tau1$lower, tau1$upper), c(10, 60), tolerance = 0.01)
  expect_true(tau1$lower_open)
  expect_false(tau1$upper_open)
  tau2 <- range_row(em, "tau2")
  expect_equal(c(tau2$lower, tau2$upper), c(1, 13), tolerance = 0.01)
  expect_true(tau2$lower_open)
  expect_false(tau2$upper_open)

  recover <- range_row(em, "time_to_recover")
  expect_equal(recover$lower, 2.87, tolerance = 0.01 / 2.87)
  expect_equal(recover$upper, 10.61, tolerance = 0.01 / 10.61)
  peak <- range_row(em, "time_to_peak")
  expect_equal(peak$lower, 6.44, tolerance = 0.01 / 6.44)
  expect_equal(peak$upper, 24.89, tolerance = 0.01 / 24.89)
  expect_identical(em$ranges$n_undefined, rep(0L, 4L))
})

test_that("cyclist_few_tests reproduces the reference values", {
  em <- em_cyclist
  expect_equal(em$f_quantile, 6.25606, tolerance = 1e-5)
  expect_equal(em$threshold, 37.25331, tolerance = 1e-6)
  expect_identical(nrow(em$map), 2499L)
  expect_identical(sum(em$map$inside), 1877L)

  tau1 <- range_row(em, "tau1")
  expect_equal(c(tau1$lower, tau1$upper), c(21, 100), tolerance = 0.01)
  expect_false(tau1$lower_open)
  expect_true(tau1$upper_open)
  tau2 <- range_row(em, "tau2")
  expect_equal(c(tau2$lower, tau2$upper), c(1, 30), tolerance = 0.01)
  expect_true(tau2$lower_open)
  expect_true(tau2$upper_open)

  peak <- range_row(em, "time_to_peak")
  expect_equal(peak$lower, 5.88, tolerance = 0.01 / 5.88)
  expect_equal(peak$upper, 43.80, tolerance = 0.01 / 43.80)
  recover <- range_row(em, "time_to_recover")
  expect_equal(recover$upper, 15.99, tolerance = 0.01 / 15.99)
  expect_identical(recover$n_undefined, 317L)
})

# 3. Properties of the map and the region ---------------------------------------

test_that("each row of the map is the level-1 regression of its pair", {
  tested <- !is.na(swimmer$performance)
  y <- swimmer$performance[tested]
  tss <- sum((y - mean(y))^2)
  for (pair in list(c(45, 15), c(17, 6), c(10, 1), c(100, 30), c(31, 30))) {
    sim <- simulate_banister(swimmer, k1 = 1, tau1 = pair[1], k2 = 1,
                             tau2 = pair[2])
    g <- sim$fitness[tested]
    h <- sim$fatigue[tested]
    ref <- stats::lm(y ~ g + h)
    b <- unname(stats::coef(ref))
    row <- em_swimmer$map[em_swimmer$map$tau1 == pair[1] &
                            em_swimmer$map$tau2 == pair[2], ]
    expect_identical(nrow(row), 1L)
    rss <- sum(stats::residuals(ref)^2)
    expect_equal(row$rss, rss, tolerance = 1e-10)
    expect_equal(row$r_squared, 1 - rss / tss, tolerance = 1e-10)
    expect_equal(c(row$p0, row$k1, row$k2), c(b[1], b[2], -b[3]),
                 tolerance = 1e-10)
    times <- times_m05(row$k1, row$tau1, row$k2, row$tau2)
    expect_equal(row$time_to_recover, times$time_to_recover,
                 tolerance = 1e-10)
    expect_equal(row$time_to_peak, times$time_to_peak, tolerance = 1e-10)
  }
})

test_that("the map covers the grid of the fit", {
  map <- em_swimmer$map
  expect_identical(names(map),
                   c("tau1", "tau2", "rss", "r_squared", "p0", "k1", "k2",
                     "time_to_recover", "time_to_peak", "inside"))
  expect_true(all(map$tau2 + 1 <= map$tau1))
  expect_identical(range(map$tau1), c(10, 100))
  expect_identical(range(map$tau2), c(1, 30))
  expect_false(anyDuplicated(map[c("tau1", "tau2")]) > 0)

  fit <- fit_banister(swimmer, higher_is_better = TRUE,
                      tau1_range = c(12, 40), tau2_range = c(2, 10))
  em <- error_map(fit)
  expect_identical(range(em$map$tau1), c(12, 40))
  expect_identical(range(em$map$tau2), c(2, 10))
})

test_that("the true parameters lie inside the region", {
  for (pair in list(list(swimmer_two_seasons, em_swimmer),
                    list(cyclist_few_tests, em_cyclist))) {
    data <- pair[[1]]
    em <- pair[[2]]
    rss <- rss_at_tests(data$performance,
                        simulate_on(as_daily(data), truth_of(data))$predicted)
    expect_lt(rss, em$threshold)
  }
})

test_that("the estimate is inside and no pair of the map fits better", {
  for (pair in list(list(fit_swimmer, em_swimmer),
                    list(fit_cyclist, em_cyclist))) {
    fit <- pair[[1]]
    em <- pair[[2]]
    expect_equal(em$estimates, fit$parameters)
    expect_true(all(em$map$rss >= em$rss_min * (1 - 1e-10)))
    expect_lt(em$rss_min, em$threshold)
    for (quantity in c("tau1", "tau2")) {
      row <- range_row(em, quantity)
      expect_identical(row$estimate, fit$parameters[[quantity]])
      expect_lte(row$lower, row$estimate)
      expect_gte(row$upper, row$estimate)
    }
    for (quantity in c("time_to_recover", "time_to_peak")) {
      row <- range_row(em, quantity)
      expect_identical(row$estimate, fit$response[[quantity]])
      if (!is.na(row$estimate)) {
        expect_lte(row$lower, row$estimate)
        expect_gte(row$upper, row$estimate)
      }
    }
  }
})

test_that("a higher level gives a region that contains the lower one", {
  em90 <- error_map(fit_cyclist, level = 0.9)
  em99 <- error_map(fit_cyclist, level = 0.99)
  expect_gt(em99$threshold, em_cyclist$threshold)
  expect_gt(em_cyclist$threshold, em90$threshold)
  expect_true(all(em90$map$inside <= em_cyclist$map$inside))
  expect_true(all(em_cyclist$map$inside <= em99$map$inside))
  expect_gte(sum(em99$map$inside), sum(em_cyclist$map$inside))
})

test_that("noise-free data give a single neighbourhood around the truth", {
  for (data in list(swimmer_two_seasons, cyclist_few_tests)) {
    truth <- truth_of(data)
    em <- error_map(fit_banister(as_daily(noise_free(data)),
                                 higher_is_better = TRUE))
    inside <- em$map[em$map$inside, ]
    expect_true(all(abs(inside$tau1 - truth[["tau1"]]) <= 1))
    expect_true(all(abs(inside$tau2 - truth[["tau2"]]) <= 1))
    for (quantity in c("tau1", "tau2")) {
      row <- range_row(em, quantity)
      expect_lte(abs(row$lower - truth[[quantity]]), 1)
      expect_lte(abs(row$upper - truth[[quantity]]), 1)
      expect_false(row$lower_open)
      expect_false(row$upper_open)
    }
  }
})

test_that("the region uses the stored loads, tests and convention", {
  data <- swimmer_two_seasons
  data$load[10] <- NA
  fit <- suppressMessages(fit_banister(as_daily(data), higher_is_better = TRUE,
                                       missing_load = "zero"))
  em <- error_map(fit)
  expect_equal(em$rss_min, fit_rss(fit), tolerance = 1e-12)
  expect_true(all(em$map$rss >= em$rss_min * (1 - 1e-10)))

  fit <- fit_banister(swimmer, higher_is_better = TRUE,
                      same_day_load = "include")
  em <- error_map(fit)
  expect_equal(em$rss_min, fit_rss(fit), tolerance = 1e-12)
  expect_true(all(em$map$rss >= em$rss_min * (1 - 1e-10)))

  data <- swimmer_two_seasons
  data$performance <- 200 - data$performance
  fit <- fit_banister(as_daily(data), higher_is_better = FALSE)
  em <- error_map(fit)
  expect_identical(em$map$inside, em_swimmer$map$inside)
  expect_equal(em$map$k1, em_swimmer$map$k1, tolerance = 1e-8)
  expect_equal(em$map$k2, em_swimmer$map$k2, tolerance = 1e-8)
})

# 4. Fitness-only model ----------------------------------------------------------

test_that("the map of a fitness-only fit runs along tau1", {
  fit <- fit_banister(swimmer, higher_is_better = TRUE, model = "fitness_only")
  em <- error_map(fit)
  expect_s3_class(em, "banister_error_map")
  expect_identical(em$model, "fitness_only")
  expect_identical(names(em$map),
                   c("tau1", "rss", "r_squared", "p0", "k1", "inside"))
  expect_identical(em$map$tau1, as.numeric(10:100))
  expect_identical(em$n_parameters, 3L)
  expect_equal(em$threshold,
               em$rss_min * (1 + 3 / 103 * stats::qf(0.95, 3, 103)),
               tolerance = 1e-12)
  expect_equal(em$rss_min, fit_rss(fit), tolerance = 1e-12)
  expect_true(all(em$map$rss >= em$rss_min * (1 - 1e-10)))
  expect_identical(em$map$inside, em$map$rss < em$threshold)
  expect_identical(em$ranges$quantity, "tau1")
  row <- range_row(em, "tau1")
  expect_identical(row$estimate, fit$parameters[["tau1"]])
  expect_lte(row$lower, row$estimate)
  expect_gte(row$upper, row$estimate)
  expect_identical(row$lower_open, any(em$map$inside & em$map$tau1 == 10))
  expect_identical(row$upper_open, any(em$map$inside & em$map$tau1 == 100))

  tested <- !is.na(swimmer$performance)
  y <- swimmer$performance[tested]
  g <- simulate_banister(swimmer, k1 = 1, tau1 = 30,
                         model = "fitness_only")$fitness[tested]
  ref <- stats::lm(y ~ g)
  at30 <- em$map[em$map$tau1 == 30, ]
  expect_equal(at30$rss, sum(stats::residuals(ref)^2), tolerance = 1e-10)
  expect_equal(c(at30$p0, at30$k1), unname(stats::coef(ref)),
               tolerance = 1e-10)
})

# 5. Structure, print and plot ---------------------------------------------------

test_that("the result has the stated structure", {
  em <- em_swimmer
  expect_s3_class(em, "banister_error_map")
  for (name in c("model", "map", "threshold", "level", "f_quantile",
                 "rss_min", "n_tests", "n_parameters", "estimates", "ranges",
                 "notes", "settings")) {
    expect_true(name %in% names(em), info = name)
  }
  expect_identical(em$model, "two_component")
  expect_identical(em$level, 0.95)
  expect_identical(em$n_tests, 106L)
  expect_identical(em$ranges$quantity,
                   c("tau1", "tau2", "time_to_recover", "time_to_peak"))
  expect_identical(names(em$ranges),
                   c("quantity", "estimate", "lower", "upper", "lower_open",
                     "upper_open", "n_undefined"))
  expect_true(all(is.na(em$ranges$lower_open[3:4])))
  expect_true(all(is.na(em$ranges$upper_open[3:4])))
  expect_type(em$notes, "character")
  expect_identical(error_map(fit_swimmer), em)
})

test_that("print gives the threshold, the share inside and the ranges", {
  out <- capture.output(print(em_cyclist))
  text <- paste(out, collapse = "\n")
  expect_match(text, "banister_error_map")
  expect_match(text, "95%")
  expect_match(text, "Beale")
  expect_match(text, "37.25")
  expect_match(text, "1877 of 2499")
  for (quantity in c("tau1", "tau2", "time_to_recover", "time_to_peak")) {
    expect_match(text, quantity)
  }
  expect_match(text, "open")
  expect_match(text, "317")
  capture.output(expect_invisible(print(em_cyclist)))

  # The response-time ranges are labelled indicative, never confidence
  for (quantity in c("time_to_recover", "time_to_peak")) {
    line <- out[grep(quantity, out)]
    expect_gte(length(line), 1L)
    expect_true(all(grepl("indicative", line)), info = quantity)
    expect_false(any(grepl("confidence", line)), info = quantity)
  }

  fo <- error_map(fit_banister(cyclist, higher_is_better = TRUE,
                               model = "fitness_only"))
  capture.output(expect_invisible(print(fo)))
})

test_that("plot runs without error and returns invisibly", {
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off())
  expect_invisible(plot(em_swimmer))
  expect_invisible(plot(em_cyclist, what = "rss"))
  expect_invisible(plot(em_cyclist, what = "r_squared"))
  fo <- error_map(fit_banister(cyclist, higher_is_better = TRUE,
                               model = "fitness_only"))
  expect_invisible(plot(fo))
  expect_error(plot(em_swimmer, what = "x"), "what")
})

# 6. Invalid arguments -----------------------------------------------------------

test_that("invalid arguments are errors", {
  expect_error(error_map(swimmer), "banister_fit")
  expect_error(error_map(list()), "banister_fit")
  for (level in list(0, 1, -0.5, 1.5, NA, c(0.9, 0.95), "0.95")) {
    expect_error(error_map(fit_swimmer, level = level), "level")
  }
})
