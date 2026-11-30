# Tests for the teaching app in inst/app and run_app() (DECISIONS.md, D-031;
# A-013). The reference times are those of MODELS.md, M-05, for the
# parameters of Morton et al. (1990), which are the app's defaults.

app_dir <- function() system.file("app", package = "trainingmodels")

test_that("the app directory and app.R are installed with the package", {
  expect_true(nzchar(app_dir()))
  expect_true(dir.exists(app_dir()))
  expect_true(file.exists(file.path(app_dir(), "app.R")))
})

test_that("app.R parses", {
  expect_no_error(parse(file.path(app_dir(), "app.R")))
})

test_that("app.R loads only shiny and trainingmodels", {
  code <- parse(file.path(app_dir(), "app.R"))
  calls <- all.names(code)
  expect_false(any(c("source", "require", "requireNamespace") %in% calls))
  attached <- unlist(lapply(code, function(e) {
    if (is.call(e) && identical(e[[1]], as.name("library"))) {
      as.character(e[[2]])
    }
  }))
  expect_setequal(attached, c("shiny", "trainingmodels"))
})

test_that("run_app() gives a clear error when shiny is not installed", {
  local_mocked_bindings(shiny_available = function() FALSE)
  expect_error(run_app(), "needs the shiny package")
  expect_error(run_app(), "install.packages(\"shiny\")", fixed = TRUE)
})

test_that("the default inputs give the times of Morton et al. (1990)", {
  skip_if_not_installed("shiny")
  shiny::testServer(app_dir(), {
    session$setInputs(k1 = 1, k2 = 2, tau1 = 45, tau2 = 15, days = 100,
                      same_day_load = "exclude", model = "two_component")
    r <- response()
    expect_s3_class(r, "session_response")
    expect_lte(abs(r$time_to_recover - 15.5958), 1e-4)
    expect_lte(abs(r$time_to_peak - 40.3146), 1e-4)
    expect_identical(nrow(r$curve), 101L)
    expect_match(output$summary, "Time to recover: 15.6 days", fixed = TRUE)
    expect_match(output$summary, "Time to peak: 40.31 days", fixed = TRUE)
  })
})

test_that("the fitness-only model ignores k2 and tau2 and has no times", {
  skip_if_not_installed("shiny")
  shiny::testServer(app_dir(), {
    session$setInputs(k1 = 1, k2 = 2, tau1 = 45, tau2 = 15, days = 100,
                      same_day_load = "exclude", model = "fitness_only")
    r <- response()
    expect_identical(r$model, "fitness_only")
    expect_identical(names(r$parameters), c("k1", "tau1"))
    expect_true(is.na(r$time_to_recover))
    expect_true(is.na(r$time_to_peak))
    expect_match(output$summary, "no fatigue component", fixed = TRUE)
  })
})

test_that("the timing convention only changes day 0 of the curve", {
  skip_if_not_installed("shiny")
  shiny::testServer(app_dir(), {
    session$setInputs(k1 = 1, k2 = 2, tau1 = 45, tau2 = 15, days = 100,
                      same_day_load = "include", model = "two_component")
    r <- response()
    expect_identical(r$same_day_load, "include")
    expect_identical(r$curve$effect[1], -1)
    expect_lte(abs(r$time_to_recover - 15.5958), 1e-4)
  })
})
