# Generates the simulated example dataset swimmer_two_seasons (DECISIONS.md,
# D-030, D-032 to D-035; MODELS.md, "Simulated example datasets").
#
# Modelled on the design of Busso & Chalencon (2023). The data are simulated
# from a known two-component model; they are not data from that study.
# Only base R and trainingmodels are used to build the data; usethis saves
# them. Run from the package root with the development version loaded:
#
#   devtools::load_all()
#   source("data-raw/swimmer_two_seasons.R")

# Builds the dataset from a seed. data-raw/swimmer_seed_check.R calls it with
# other seeds.
make_swimmer_two_seasons <- function(seed) {
  set.seed(seed, kind = "Mersenne-Twister", normal.kind = "Inversion",
           sample.kind = "Rejection")

  # 61 weeks, 427 consecutive days from Monday 2025-01-06.
  n <- 427L
  date <- as.Date("2025-01-06") + seq_len(n) - 1L
  week <- (seq_len(n) - 1L) %/% 7L + 1L
  weekday <- (seq_len(n) - 1L) %% 7L + 1L  # 1 = Monday ... 7 = Sunday

  # Training cycles (weeks); weeks 29-33 and 49-51 are breaks.
  cycles <- list(1:9, 10:19, 20:28, 34:48, 52:61)
  training <- week %in% unlist(cycles) & weekday <= 5L

  # Weeks before the end of the cycle: 0 in its last week, NA outside the
  # last three weeks of a cycle.
  cycle_end <- vapply(cycles, max, integer(1))
  weeks_to_end <- vapply(week, function(w) {
    d <- cycle_end - w
    d <- d[d >= 0L & d <= 2L]
    if (length(d) == 0L) NA_integer_ else min(d)
  }, integer(1))

  # Base sessions, Monday to Friday.
  base_duration <- c(90, 120, 75, 120, 90)
  base_rpe <- c(6, 7, 5, 8, 6)
  duration <- rpe <- numeric(n)
  duration[training] <- base_duration[weekday[training]]
  rpe[training] <- base_rpe[weekday[training]] +
    sample(c(-1, 0, 0, 1), sum(training), replace = TRUE)

  # Last three weeks of each cycle: duration x 0.80, 0.60, 0.40 (rounded to
  # 5 min); RPE lowered by 1 in the last two.
  taper <- training & !is.na(weeks_to_end)
  factor <- c(0.40, 0.60, 0.80)[weeks_to_end[taper] + 1L]
  duration[taper] <- round(duration[taper] * factor / 5) * 5
  lowered <- taper & weeks_to_end <= 1L
  rpe[lowered] <- rpe[lowered] - 1
  rpe[training] <- pmin(pmax(rpe[training], 1), 10)

  load <- trainingmodels::srpe_load(rpe, duration)

  # True model (two-component, "exclude", zero initial state).
  k1 <- 0.0010
  parameters <- c(p0 = 100, k1 = k1, tau1 = 1 / 0.0605,
                  k2 = k1 * 0.0666 / 0.0283, tau2 = 1 / 0.157)
  noise_sd <- 1.2
  x <- trainingmodels::as_daily_load(data.frame(date = date, load = load),
                                     date = "date", load = "load")
  sim <- trainingmodels::simulate_banister(
    x, k1 = parameters[["k1"]], tau1 = parameters[["tau1"]],
    k2 = parameters[["k2"]], tau2 = parameters[["tau2"]],
    p0 = parameters[["p0"]], model = "two_component",
    same_day_load = "exclude"
  )

  # 50-m time trial on Monday and Friday of every training week.
  test <- training & weekday %in% c(1L, 5L)
  performance <- rep(NA_real_, n)
  performance[test] <- round(sim$predicted[test] +
                               stats::rnorm(sum(test), 0, noise_sd), 2)

  structure(
    data.frame(date = date, rpe = rpe, duration = duration, load = load,
               performance = performance),
    truth = list(model = "two_component", same_day_load = "exclude",
                 parameters = parameters, noise_sd = noise_sd, seed = seed)
  )
}

# The seed was fixed before looking at any result.
swimmer_two_seasons <- make_swimmer_two_seasons(seed = 20250106)

usethis::use_data(swimmer_two_seasons, overwrite = TRUE)
