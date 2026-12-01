# Tests for the simulated example datasets swimmer_two_seasons and
# cyclist_few_tests (DECISIONS.md, D-030, D-032 to D-035; MODELS.md, section
# "Simulated example datasets"). Expected values are the literals of the
# specification of milestone 0.0.5.

# Coefficient of determination of the true model: 1 - SS_res / SS_tot over
# the days with an observed performance.
r_squared <- function(observed, predicted) {
  ok <- !is.na(observed)
  1 - sum((observed[ok] - predicted[ok])^2) /
    sum((observed[ok] - mean(observed[ok]))^2)
}

# Simulation of the true model on the dataset, from the "truth" attribute.
true_simulation <- function(data) {
  truth <- attr(data, "truth")
  p <- truth$parameters
  x <- as_daily_load(data, date = "date", load = "load",
                     performance = "performance")
  simulate_banister(x, k1 = p[["k1"]], tau1 = p[["tau1"]], k2 = p[["k2"]],
                    tau2 = p[["tau2"]], p0 = p[["p0"]],
                    model = truth$model, same_day_load = truth$same_day_load)
}

# ISO weekday, 1 = Monday ... 7 = Sunday, independent of the locale.
weekday <- function(date) as.integer(format(date, "%u"))

# Week number from the first day of the dataset, 1 = first week.
week <- function(date) as.integer(date - date[1L]) %/% 7L + 1L

# Common checks ---------------------------------------------------------------

for (name in c("swimmer_two_seasons", "cyclist_few_tests")) {

  test_that(paste(name, "is a plain data frame with the stated columns"), {
    data <- get(name)
    expect_identical(class(data), "data.frame")
    expect_identical(names(data),
                     c("date", "rpe", "duration", "load", "performance"))
    expect_s3_class(data$date, "Date")
    for (column in c("rpe", "duration", "load", "performance")) {
      expect_type(data[[column]], "double")
    }
    expect_false(anyNA(data[c("date", "rpe", "duration", "load")]))
  })

  test_that(paste(name, "has load = rpe * duration (M-10, D-032)"), {
    data <- get(name)
    expect_identical(data$load, data$rpe * data$duration)
    expect_identical(data$load, srpe_load(data$rpe, data$duration))
    expect_true(all(data$rpe >= 0 & data$rpe <= 10))
    expect_true(all((data$rpe == 0) == (data$duration == 0)))
  })

  test_that(paste(name, "has finite performance on test days only"), {
    data <- get(name)
    tested <- !is.na(data$performance)
    expect_gt(sum(tested), 0L)
    expect_true(all(is.finite(data$performance[tested])))
  })

  test_that(paste(name, "is accepted by as_daily_load() without messages"), {
    data <- get(name)
    expect_no_message(
      x <- as_daily_load(data, date = "date", load = "load",
                         performance = "performance")
    )
    expect_no_warning(
      as_daily_load(data, date = "date", load = "load",
                    performance = "performance")
    )
    expect_identical(nrow(x), nrow(data))
    expect_identical(x$load, data$load)
    expect_identical(x$performance, data$performance)
    expect_false(any(x$filled))
  })

  test_that(paste(name, "stores the true model under 'exclude' (D-034)"), {
    data <- get(name)
    truth <- attr(data, "truth")
    expect_type(truth, "list")
    expect_identical(names(truth), c("model", "same_day_load", "parameters",
                                     "noise_sd", "seed"))
    expect_identical(truth$model, "two_component")
    expect_identical(truth$same_day_load, "exclude")
    expect_identical(names(truth$parameters),
                     c("p0", "k1", "tau1", "k2", "tau2"))
    expect_true(is.numeric(truth$seed) && length(truth$seed) == 1L)
  })

  test_that(paste(name, "predictions of the true model start at p0"), {
    data <- get(name)
    sim <- true_simulation(data)
    p <- attr(data, "truth")$parameters
    # Zero initial state and "exclude": no effect on day 1.
    expect_equal(sim$predicted[1L], p[["p0"]])
    expect_identical(sim$observed, data$performance)
  })
}

# swimmer_two_seasons ----------------------------------------------------------

swimmer_training_weeks <- c(1:9, 10:19, 20:28, 34:48, 52:61)

test_that("swimmer: 427 consecutive days from Monday 2025-01-06", {
  swimmer <- swimmer_two_seasons
  expect_identical(nrow(swimmer), 427L)
  expect_identical(swimmer$date, as.Date("2025-01-06") + 0:426)
  expect_identical(weekday(swimmer$date[1L]), 1L)
})

test_that("swimmer: training on weekdays of training weeks only", {
  swimmer <- swimmer_two_seasons
  wk <- week(swimmer$date)
  wd <- weekday(swimmer$date)
  training <- wk %in% swimmer_training_weeks & wd <= 5L
  expect_true(all(swimmer$load[training] > 0))
  expect_true(all(swimmer$load[!training] == 0))
  expect_true(all(swimmer$rpe[!training] == 0))
  expect_true(all(swimmer$duration[!training] == 0))
})

test_that("swimmer: no training in weeks 29-33 and 49-51", {
  swimmer <- swimmer_two_seasons
  wk <- week(swimmer$date)
  expect_true(all(swimmer$load[wk %in% c(29:33, 49:51)] == 0))
})

test_that("swimmer: weekends are rest days", {
  swimmer <- swimmer_two_seasons
  expect_true(all(swimmer$load[weekday(swimmer$date) >= 6L] == 0))
})

test_that("swimmer: 106 tests, on Monday and Friday of every training week", {
  swimmer <- swimmer_two_seasons
  tested <- !is.na(swimmer$performance)
  expect_identical(sum(tested), 106L)
  expected <- week(swimmer$date) %in% swimmer_training_weeks &
    weekday(swimmer$date) %in% c(1L, 5L)
  expect_identical(tested, expected)
})

test_that("swimmer: observed performance stays between 94 and 106", {
  swimmer <- swimmer_two_seasons
  expect_true(all(swimmer$performance >= 94 & swimmer$performance <= 106,
                  na.rm = TRUE))
  tested <- swimmer$performance[!is.na(swimmer$performance)]
  expect_equal(tested, round(tested, 2))
})

test_that("swimmer: the true parameters are those of the specification", {
  swimmer <- swimmer_two_seasons
  truth <- attr(swimmer, "truth")
  expect_equal(truth$parameters,
               c(p0 = 100, k1 = 0.0010, tau1 = 1 / 0.0605,
                 k2 = 0.0010 * 0.0666 / 0.0283, tau2 = 1 / 0.157))
  expect_equal(truth$noise_sd, 1.2)
})

test_that("swimmer: the true model has R2 between 0.3 and 0.5 (D-033)", {
  swimmer <- swimmer_two_seasons
  sim <- true_simulation(swimmer)
  r2 <- r_squared(sim$observed, sim$predicted)
  expect_gte(r2, 0.3)
  expect_lte(r2, 0.5)
})

test_that("swimmer: the residual SD is within 25% of the noise SD", {
  swimmer <- swimmer_two_seasons
  sim <- true_simulation(swimmer)
  residual_sd <- stats::sd(sim$observed - sim$predicted, na.rm = TRUE)
  expect_lte(abs(residual_sd / 1.2 - 1), 0.25)
})

# cyclist_few_tests ------------------------------------------------------------

cyclist_test_days <- c(8L, 29L, 43L, 64L, 85L, 106L, 127L, 148L, 162L)

test_that("cyclist: 166 consecutive days from Monday 2025-03-03", {
  cyclist <- cyclist_few_tests
  expect_identical(nrow(cyclist), 166L)
  expect_identical(cyclist$date, as.Date("2025-03-03") + 0:165)
  expect_identical(weekday(cyclist$date[1L]), 1L)
})

test_that("cyclist: sessions on Tue, Wed, Thu, Sat and Sun", {
  cyclist <- cyclist_few_tests
  wd <- weekday(cyclist$date)
  training <- wd %in% c(2L, 3L, 4L, 6L, 7L)
  expect_true(all(cyclist$load[training] > 0))
  expect_true(all(cyclist$load[!training] == 0))
})

test_that("cyclist: Mondays and Fridays are rest days", {
  cyclist <- cyclist_few_tests
  wd <- weekday(cyclist$date)
  expect_true(all(cyclist$load[wd %in% c(1L, 5L)] == 0))
  expect_true(all(cyclist$rpe[wd %in% c(1L, 5L)] == 0))
  expect_true(all(cyclist$duration[wd %in% c(1L, 5L)] == 0))
})

test_that("cyclist: 9 tests on the stated days", {
  cyclist <- cyclist_few_tests
  expect_identical(which(!is.na(cyclist$performance)), cyclist_test_days)
})

test_that("cyclist: observed performance stays between 240 and 310", {
  cyclist <- cyclist_few_tests
  expect_true(all(cyclist$performance >= 240 & cyclist$performance <= 310,
                  na.rm = TRUE))
  tested <- cyclist$performance[!is.na(cyclist$performance)]
  expect_equal(tested, round(tested, 1))
})

test_that("cyclist: the true parameters are those of the specification", {
  cyclist <- cyclist_few_tests
  truth <- attr(cyclist, "truth")
  expect_equal(truth$parameters,
               c(p0 = 262, k1 = 0.008, tau1 = 35.821,
                 k2 = 0.008 * 0.23016 / 0.18258, tau2 = 21.340))
  expect_equal(truth$noise_sd, 1.5)
})

test_that("cyclist: the true model has R2 above 0.95 (D-033)", {
  cyclist <- cyclist_few_tests
  sim <- true_simulation(cyclist)
  expect_gt(r_squared(sim$observed, sim$predicted), 0.95)
})

# Reproducibility --------------------------------------------------------------

# Runs a script of data-raw/ without its final usethis::use_data() call and
# returns the object it builds.
rebuild <- function(script, name) {
  exprs <- parse(script, keep.source = FALSE)
  saves <- vapply(exprs, function(e) {
    is.call(e) && identical(deparse(e[[1L]]), "usethis::use_data")
  }, logical(1))
  env <- new.env(parent = globalenv())
  for (e in exprs[!saves]) eval(e, env)
  get(name, envir = env)
}

test_that("re-running the data-raw scripts reproduces the stored objects", {
  data_raw <- test_path("..", "..", "data-raw")
  skip_if_not(dir.exists(data_raw), "data-raw/ is not available")
  for (name in c("swimmer_two_seasons", "cyclist_few_tests")) {
    script <- file.path(data_raw, paste0(name, ".R"))
    expect_true(file.exists(script))
    expect_identical(rebuild(script, name), get(name), label = name)
  }
})
