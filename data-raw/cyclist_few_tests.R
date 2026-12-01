# Generates the simulated example dataset cyclist_few_tests (DECISIONS.md,
# D-030, D-032 to D-035; MODELS.md, "Simulated example datasets").
#
# Modelled on the example of Clarke & Skiba (2013, Fig. 8). The data are
# simulated from a known two-component model; they are not data from that
# study. Only base R and trainingmodels are used to build the data; usethis
# saves them. Run from the package root with the development version loaded:
#
#   devtools::load_all()
#   source("data-raw/cyclist_few_tests.R")

make_cyclist_few_tests <- function(seed) {
  set.seed(seed, kind = "Mersenne-Twister", normal.kind = "Inversion",
           sample.kind = "Rejection")

  # 166 consecutive days from Monday 2025-03-03.
  n <- 166L
  date <- as.Date("2025-03-03") + seq_len(n) - 1L
  week <- (seq_len(n) - 1L) %/% 7L + 1L
  weekday <- (seq_len(n) - 1L) %% 7L + 1L  # 1 = Monday ... 7 = Sunday

  # Sessions on Tuesday, Wednesday, Thursday, Saturday and Sunday; rest on
  # Monday and Friday.
  training <- weekday %in% c(2L, 3L, 4L, 6L, 7L)
  session <- match(weekday, c(2L, 3L, 4L, 6L, 7L))
  base_duration <- c(90, 60, 120, 150, 180)
  base_rpe <- c(6, 7, 5, 6, 4)
  duration <- rpe <- numeric(n)
  duration[training] <- base_duration[session[training]]
  rpe[training] <- pmin(pmax(base_rpe[session[training]] +
                               sample(c(-1, 0, 0, 1), sum(training),
                                      replace = TRUE), 1), 10)

  # Every fourth week is easy (duration x 0.6); from week 23 on, duration
  # x 0.5 instead. Rounded to 5 min.
  factor <- ifelse(week >= 23L, 0.5, ifelse(week %% 4L == 0L, 0.6, 1))
  duration[training] <- round(duration[training] * factor[training] / 5) * 5

  load <- trainingmodels::srpe_load(rpe, duration)

  # True model (two-component, "exclude", zero initial state).
  k1 <- 0.008
  parameters <- c(p0 = 262, k1 = k1, tau1 = 35.821,
                  k2 = k1 * 0.23016 / 0.18258, tau2 = 21.340)
  noise_sd <- 1.5
  x <- trainingmodels::as_daily_load(data.frame(date = date, load = load),
                                     date = "date", load = "load")
  sim <- trainingmodels::simulate_banister(
    x, k1 = parameters[["k1"]], tau1 = parameters[["tau1"]],
    k2 = parameters[["k2"]], tau2 = parameters[["tau2"]],
    p0 = parameters[["p0"]], model = "two_component",
    same_day_load = "exclude"
  )

  # Time-trial power (W) on 9 days.
  test <- c(8L, 29L, 43L, 64L, 85L, 106L, 127L, 148L, 162L)
  performance <- rep(NA_real_, n)
  performance[test] <- round(sim$predicted[test] +
                               stats::rnorm(length(test), 0, noise_sd), 1)

  structure(
    data.frame(date = date, rpe = rpe, duration = duration, load = load,
               performance = performance),
    truth = list(model = "two_component", same_day_load = "exclude",
                 parameters = parameters, noise_sd = noise_sd, seed = seed)
  )
}

# The seed was fixed before looking at any result.
cyclist_few_tests <- make_cyclist_few_tests(seed = 20250303)

usethis::use_data(cyclist_few_tests, overwrite = TRUE)
