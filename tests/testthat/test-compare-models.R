# Tests for compare_models() and its print method (MODELS.md, M-15;
# DECISIONS.md, D-042, A-015). Reference values were computed in chat with a
# separate program (default fits of the example datasets, "exclude"); other
# expected values come from the formulas of Busso & Chalencon (2023,
# Eqs. 20-22), written out here.

as_daily <- function(data, ...) {
  as_daily_load(data, date = "date", load = "load",
                performance = "performance", ...)
}

swimmer <- as_daily(swimmer_two_seasons)
cyclist <- as_daily(cyclist_few_tests)

# AICc of M-15, written here independently of the package.
aicc_m15 <- function(rss, n, p) {
  log_lik <- -0.5 * n * (log(2 * pi) + 1 - log(n) + log(rss))
  ifelse(n - p - 1 > 0, 2 * p - 2 * log_lik + 2 * p * (p + 1) / (n - p - 1),
         NA_real_)
}

value_of <- function(table, model, column) table[[column]][table$model == model]

fit_swimmer <- fit_banister(swimmer, higher_is_better = TRUE)
fit_cyclist <- fit_banister(cyclist, higher_is_better = TRUE)
cm_swimmer <- compare_models(fit_swimmer)
cm_cyclist <- compare_models(fit_cyclist)

models <- c("two_component", "fitness_only", "line", "mean")

test_that("swimmer_two_seasons reproduces the reference values", {
  expected <- c(two_component = 353.4574, fitness_only = 390.0698,
                line = 401.5846, mean = 401.0218)
  for (m in models) {
    expect_equal(value_of(cm_swimmer, m, "aicc"), expected[[m]],
                 tolerance = 1e-3 / expected[[m]], info = m)
  }
  expect_gt(value_of(cm_swimmer, "two_component", "weight"), 0.9999)
  expect_identical(cm_swimmer$model,
                   c("two_component", "fitness_only", "mean", "line"))
})

test_that("cyclist_few_tests reproduces the reference values", {
  aicc <- c(two_component = 48.7323, fitness_only = 44.7785, line = 47.1777,
            mean = 72.9301)
  weight <- c(two_component = 0.0962, fitness_only = 0.6945, line = 0.2093,
              mean = 0.0000)
  for (m in models) {
    expect_equal(value_of(cm_cyclist, m, "aicc"), aicc[[m]],
                 tolerance = 1e-3 / aicc[[m]], info = m)
    expect_lt(abs(value_of(cm_cyclist, m, "weight") - weight[[m]]), 1e-3)
  }
  expect_identical(cm_cyclist$model,
                   c("fitness_only", "line", "two_component", "mean"))
})

test_that("AICc, delta and weights follow the formulas of M-15", {
  for (pair in list(list(fit_swimmer, cm_swimmer),
                    list(fit_cyclist, cm_cyclist))) {
    fit <- pair[[1]]
    cm <- pair[[2]]
    n <- fit$settings$n_tests
    q <- fit$quality
    for (m in models) {
      p <- c(two_component = 5, fitness_only = 3, line = 2, mean = 1)[[m]]
      rss <- q$rss[q$model == m]
      expect_identical(value_of(cm, m, "n_parameters"), as.integer(p))
      expect_equal(value_of(cm, m, "rss"), rss)
      expect_equal(value_of(cm, m, "aicc"), aicc_m15(rss, n, p),
                   tolerance = 1e-12)
    }
    delta <- cm$aicc - min(cm$aicc)
    expect_equal(cm$delta, delta, tolerance = 1e-12)
    expect_equal(cm$weight, exp(-delta / 2) / sum(exp(-delta / 2)),
                 tolerance = 1e-12)
    expect_equal(sum(cm$weight), 1, tolerance = 1e-12)
    expect_identical(cm$delta[1L], 0)
    expect_false(is.unsorted(cm$aicc))
  }
})

test_that("AICc is NA when n - p - 1 <= 0, and weights use the others", {
  data <- cyclist_few_tests
  tested <- which(!is.na(data$performance))
  data$performance[tested[7:9]] <- NA
  fit <- fit_banister(as_daily(data), higher_is_better = TRUE)
  expect_identical(fit$settings$n_tests, 6L)
  cm <- compare_models(fit)
  expect_false(is.na(value_of(cm, "two_component", "rss")))
  expect_true(is.na(value_of(cm, "two_component", "aicc")))
  expect_true(is.na(value_of(cm, "two_component", "delta")))
  expect_true(is.na(value_of(cm, "two_component", "weight")))
  expect_identical(cm$model[4L], "two_component")
  defined <- !is.na(cm$aicc)
  expect_identical(sum(defined), 3L)
  expect_equal(sum(cm$weight[defined]), 1, tolerance = 1e-12)
  q <- fit$quality
  for (m in c("fitness_only", "line", "mean")) {
    p <- c(fitness_only = 3, line = 2, mean = 1)[[m]]
    expect_equal(value_of(cm, m, "aicc"), aicc_m15(q$rss[q$model == m], 6, p),
                 tolerance = 1e-12)
  }
})

test_that("a model that was not fitted has NA", {
  data <- cyclist_few_tests
  tested <- which(!is.na(data$performance))
  data$performance[tested[6:9]] <- NA
  fit <- fit_banister(as_daily(data), higher_is_better = TRUE,
                      model = "fitness_only")
  cm <- compare_models(fit)
  expect_identical(nrow(cm), 4L)
  for (column in c("rss", "aicc", "delta", "weight")) {
    expect_true(is.na(value_of(cm, "two_component", column)))
  }
  expect_equal(sum(cm$weight, na.rm = TRUE), 1, tolerance = 1e-12)
})

test_that("a fitness-only fit compares the same four models", {
  fit <- fit_banister(cyclist, higher_is_better = TRUE, model = "fitness_only")
  cm <- compare_models(fit)
  expect_setequal(cm$model, models)
  for (m in models) {
    expect_equal(value_of(cm, m, "aicc"), value_of(cm_cyclist, m, "aicc"),
                 tolerance = 1e-8)
  }
})

test_that("the result has the stated structure and print", {
  cm <- cm_cyclist
  expect_s3_class(cm, "banister_comparison")
  expect_s3_class(cm, "data.frame")
  expect_identical(names(cm), c("model", "n_parameters", "rss", "aicc",
                                "delta", "weight"))
  expect_identical(nrow(cm), 4L)
  expect_identical(rownames(cm), as.character(1:4))
  out <- capture.output(print(cm))
  text <- paste(out, collapse = "\n")
  expect_match(text, "AICc")
  expect_match(text, "Busso & Chalencon")
  expect_match(text, "error variance")
  expect_match(text, "relative to")
  for (m in models) expect_match(text, m)
  capture.output(expect_invisible(print(cm)))
})

test_that("invalid arguments are errors", {
  expect_error(compare_models(swimmer), "banister_fit")
  expect_error(compare_models(fit_swimmer$quality), "banister_fit")
})

test_that("the printed fit points to error_map() and compare_models()", {
  out <- capture.output(print(fit_swimmer))
  text <- paste(out, collapse = " ")
  expect_match(text, "how well determined")
  expect_match(text, "error_map\\(\\)")
  expect_match(text, "compare_models\\(\\)")
  expect_false(any(grepl("does not quantify", out)))
})
