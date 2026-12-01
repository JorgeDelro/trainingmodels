#' Fit the Banister impulse-response model
#'
#' Estimates the parameters of the two-component or the fitness-only Banister
#' model from a daily training-load series with performance tests, by
#' two-level least squares (MODELS.md, M-13; Busso & Chalencon 2023). Every
#' fit also reports simpler models as comparators (DECISIONS.md, D-027).
#'
#' @section Method:
#' Fitness \eqn{g} and fatigue \eqn{h} are the exponential filters of the
#' daily load used by [simulate_banister()], with zero initial state (D-025).
#' With direction \eqn{s = +1} when higher performance is better and
#' \eqn{s = -1} when lower is better, the model is
#' \deqn{p(t) = p_0 + s\,(k_1\,g(t) - k_2\,h(t)),}{p(t) = p0 + s (k1 g(t) - k2 h(t)),}
#' fitted in the original units of performance, so that positive gains mean
#' a positive effect that improves performance and a negative effect that
#' worsens it, whichever the direction (D-039).
#'
#' * **Level 1.** For fixed time constants, \eqn{p_0}, \eqn{k_1} and
#'   \eqn{k_2} are the ordinary least-squares coefficients of the observed
#'   performance on \eqn{[1, g, h]} at the test days (with the sign rule
#'   \eqn{k_1 = s \times}{k1 = s x} coefficient of \eqn{g},
#'   \eqn{k_2 = -s \times}{k2 = -s x} coefficient of \eqn{h}).
#' * **Level 2.** The time constants minimise the residual sum of squares
#'   (RSS) of level 1. They are searched on a grid of whole days within
#'   `tau1_range` and `tau2_range`, keeping only pairs with
#'   \eqn{\tau_2 + 1 \le \tau_1}{tau2 + 1 <= tau1} (fatigue at least one day
#'   shorter than fitness; D-036) and discarding pairs whose regression is
#'   rank-deficient. The best grid point is then refined (A-014): for the
#'   two-component model by Nelder-Mead ([stats::optim()], relative
#'   tolerance \eqn{10^{-12}}{1e-12}, restarted once from its result) over the
#'   whole search region, with an objective that is infinite outside it; for
#'   the fitness-only model by [stats::optimize()] within one day of the best
#'   grid value, inside the range. The better of the grid and refined
#'   solutions is kept. There are no random starts: two runs give the same
#'   result.
#'
#' The fitness-only model regresses on \eqn{[1, g]} and searches
#' \eqn{\tau_1}{tau1} only.
#'
#' Fit quality is computed on the \eqn{n} test days:
#' \eqn{R^2 = 1 - \mathrm{RSS}/\mathrm{TSS}}{R2 = 1 - RSS / TSS} and
#' \eqn{\mathrm{RMSE} = \sqrt{\mathrm{RSS}/n}}{RMSE = sqrt(RSS / n)}.
#'
#' @section Choices that differ from the source:
#' Busso & Chalencon (2023) search the rate constants from one starting
#' point. This function differs in these ways:
#' * a full grid followed by a local refinement, instead of one starting
#'   point (A-014);
#' * default ranges \eqn{\tau_1}{tau1} in \[10, 100\] and \eqn{\tau_2}{tau2}
#'   in \[1, 30\] days (D-036); the source bounded the rate constants to
#'   \[0.01, 0.07\] and \[0.06, 1\], that is \eqn{\tau_1}{tau1} from 14.3 to
#'   100 days and \eqn{\tau_2}{tau2} from 1 to 16.7 days;
#' * the direction of performance is declared by the user (D-029), and the
#'   model is fitted in the original units;
#' * zero initial state (D-025).
#'
#' @section Comparators:
#' Every fit also reports, in `quality`, the other Banister model
#' (fitness-only when the two-component model is requested, and the reverse),
#' a straight line on the day number (1 on the first day of the series) and
#' the mean of the observed performance (D-027). The other Banister model is
#' fitted with the same ranges, and only when it has enough tests (see
#' below); otherwise its row is `NA`. A model that fits no better than these
#' comparators explains nothing beyond a trend or the mean.
#'
#' @section Notes:
#' Notes are stored in `notes` and printed; they are not R warnings (A-014).
#' A note is given when:
#' * a time constant lies on a bound of its range (within 0.01 day), or the
#'   pair lies on the limit \eqn{\tau_2 + 1 = \tau_1}{tau2 + 1 = tau1}: the
#'   best fit may lie outside the region searched (D-036);
#' * a gain is negative: it is reported as estimated, but the result cannot
#'   be read as fitness or fatigue (D-037);
#' * there are fewer than 15 tests (D-038). The value 15, three tests per
#'   parameter of the two-component model, is a practical rule of this
#'   package, not a published threshold.
#'
#' A fit is refused when there are fewer tests than the number of parameters
#' plus one: 6 for the two-component model, 4 for the fitness-only model
#' (D-038).
#' It is also refused when all tests have the same performance: the tests show
#' no variation, so there is nothing to fit.
#'
#' @section How well determined is the fit:
#' Several parameter sets can fit almost equally well (MODELS.md, M-02), so
#' single parameters may be poorly determined even when the fit is good.
#' [error_map()] shows the time constants that the data cannot distinguish
#' from the best fit, and [compare_models()] gives AICc and Akaike weights
#' of the models of the quality table.
#'
#' @section Not done in this version:
#' * There are no standard errors or profile intervals for the gains.
#' * There is no validation on data not used for fitting: a good fit does not
#'   show that the model predicts well.
#' * The initial state is fixed at 0 (D-025): training before the first day of
#'   the series is ignored, which affects the first weeks.
#'
#' The fit describes an observed sequence of training and tests; see the
#' author's note in the article "Fitting the Banister model" before using
#' fitted parameters to compare training plans.
#'
#' @param x A `daily_load` object with a performance column, from
#'   [as_daily_load()]. It is checked first. Tests are the days with a
#'   non-missing performance.
#' @param higher_is_better `TRUE` if a higher performance value is better
#'   (for example power or speed), `FALSE` if a lower value is better (for
#'   example a time). There is no default (D-029).
#' @param model `"two_component"` (the default; fitness and fatigue) or
#'   `"fitness_only"`.
#' @param same_day_load Timing convention: `"exclude"` (the default) or
#'   `"include"`; see [simulate_banister()]. Gains fitted under one
#'   convention are not comparable with the other (D-012).
#' @param tau1_range,tau2_range Search ranges of the time constants of
#'   fitness and fatigue, in days: two finite numbers, the first `> 0` and
#'   smaller than the second. Defaults \[10, 100\] and \[1, 30\] (D-036).
#'   They must contain at least one pair of whole days with
#'   \eqn{\tau_2 + 1 \le \tau_1}{tau2 + 1 <= tau1}.
#' @param athlete The athlete to fit, required when `x` has more than one.
#' @param missing_load What to do with missing loads: `"error"` (the
#'   default) or `"zero"` to count them as load 0, as in
#'   [simulate_banister()].
#'
#' @return A list of class `"banister_fit"` with the elements
#'   * `model`: the model fitted;
#'   * `parameters`: named numeric vector `p0`, `k1`, `tau1` and, for the
#'     two-component model, `k2`, `tau2`, in the order of
#'     [simulate_banister()];
#'   * `response`: the [session_response()] of the estimates, with
#'     `time_to_recover` and `time_to_peak` (`NA` when they do not exist,
#'     D-026, and when `k1` is negative);
#'   * `quality`: a data frame with the columns `model`, `n_parameters`,
#'     `rss`, `r_squared` and `rmse`, one row for each of `two_component`,
#'     `fitness_only`, `line` and `mean`, the model fitted first;
#'   * `fitted`: a data frame with the columns `athlete`, `date`, `load`,
#'     `fitness`, `fatigue` (`NA` for the fitness-only model), `predicted`
#'     and `observed`, one row per day of the athlete;
#'   * `notes`: a character vector, possibly empty;
#'   * `settings`: a list with `higher_is_better`, `same_day_load`,
#'     `tau1_range`, `tau2_range`, `n_tests`, `n_days`, `athlete` and
#'     `missing_load`. With `fitted`, it holds what [error_map()] and
#'     [compare_models()] need (A-015).
#'
#' @references
#' Busso T, Chalencon S (2023). Validity and accuracy of impulse-response
#' models for modeling and predicting training effects on performance of
#' swimmers. *Medicine & Science in Sports & Exercise*, 55(7), 1274-1285.
#'
#' Vermeire K, Ghijs M, Bourgois JG, Boone J (2022). The fitness-fatigue
#' model: what's in the numbers? *International Journal of Sports Physiology
#' and Performance*, 17, 810-813.
#'
#' @seealso [fitted.banister_fit()] and [residuals.banister_fit()] for the
#'   values on the test days; [error_map()] and [compare_models()];
#'   [simulate_banister()], [session_response()].
#'   The article "Fitting the Banister model" on the package website.
#'
#' @examples
#' x <- as_daily_load(cyclist_few_tests, date = "date", load = "load",
#'                    performance = "performance")
#' fit <- fit_banister(x, higher_is_better = TRUE)
#' fit
#' fit$quality
#'
#' # True parameters of the simulated data
#' attr(cyclist_few_tests, "truth")$parameters
#'
#' @export
fit_banister <- function(x, higher_is_better,
                         model = c("two_component", "fitness_only"),
                         same_day_load = c("exclude", "include"),
                         tau1_range = c(10, 100), tau2_range = c(1, 30),
                         athlete = NULL, missing_load = c("error", "zero")) {
  validate_daily_load(x)
  if (missing(higher_is_better)) {
    stop("`higher_is_better` is needed: TRUE if a higher performance value ",
         "is better (for example power or speed), FALSE if a lower value is ",
         "better (for example a time). There is no default.", call. = FALSE)
  }
  if (!is.logical(higher_is_better) || length(higher_is_better) != 1L ||
      is.na(higher_is_better)) {
    stop("`higher_is_better` must be TRUE or FALSE.", call. = FALSE)
  }
  model <- check_choice(model, c("two_component", "fitness_only"), "model")
  same_day_load <- check_choice(same_day_load, c("exclude", "include"),
                                "same_day_load")
  missing_load <- check_choice(missing_load, c("error", "zero"),
                               "missing_load")
  tau1_range <- check_range(tau1_range, "tau1_range")
  tau2_range <- check_range(tau2_range, "tau2_range")
  grid <- tau_grid(tau1_range, tau2_range)
  if (!"performance" %in% names(x)) {
    stop("`x` has no performance column. Build it with as_daily_load(..., ",
         "performance = ) to fit a model.", call. = FALSE)
  }
  x <- select_athlete(x, athlete)
  load <- filled_load(x, missing_load)

  tested <- !is.na(x$performance)
  n_tests <- sum(tested)
  needed <- n_parameters[[model]] + 1L
  if (n_tests < needed) {
    stop(sprintf(
      "The %s has %d parameters and needs at least %d tests; athlete %s has %d.",
      model_label(model), n_parameters[[model]], needed, x$athlete[1L], n_tests
    ), call. = FALSE)
  }
  y <- x$performance[tested]
  if (all(y == y[1L])) {
    stop(sprintf(
      "All %d tests of athlete %s have the same performance (%s): the tests show no variation, so there is nothing to fit.",
      n_tests, x$athlete[1L], format(y[1L])
    ), call. = FALSE)
  }
  direction <- if (higher_is_better) 1 else -1
  data <- list(load = load, tested = tested, y = x$performance[tested],
               direction = direction, same_day_load = same_day_load)

  fits <- list()
  for (m in c("two_component", "fitness_only")) {
    if (m == model || n_tests >= n_parameters[[m]] + 1L) {
      fits[[m]] <- search_banister(m, data, grid, tau1_range)
    }
  }
  fit <- fits[[model]]
  parameters <- fit$parameters

  fitness <- exp_filter(load, parameters[["tau1"]], same_day_load)
  fatigue <- rep(NA_real_, nrow(x))
  effect <- parameters[["k1"]] * fitness
  if (model == "two_component") {
    fatigue <- exp_filter(load, parameters[["tau2"]], same_day_load)
    effect <- effect - parameters[["k2"]] * fatigue
  }
  fitted <- data.frame(athlete = x$athlete, date = x$date, load = x$load,
                       fitness = fitness, fatigue = fatigue,
                       predicted = parameters[["p0"]] + direction * effect,
                       observed = x$performance, stringsAsFactors = FALSE)

  structure(list(
    model = model,
    parameters = parameters,
    response = new_session_response(
      model, parameters[setdiff(names(parameters), "p0")], 60, same_day_load
    ),
    quality = quality_table(model, fits, data, which(tested)),
    fitted = fitted,
    notes = fit_notes(model, parameters, tau1_range, tau2_range, n_tests),
    settings = list(higher_is_better = higher_is_better,
                    same_day_load = same_day_load, tau1_range = tau1_range,
                    tau2_range = tau2_range, n_tests = n_tests,
                    n_days = nrow(x), athlete = x$athlete[1L],
                    missing_load = missing_load)
  ), class = "banister_fit")
}

#' Print a Banister model fit
#'
#' Prints, in this order (DECISIONS.md, D-039): a data summary (tests, days,
#' timing convention, direction); the response to a single session; the fit
#' quality next to the comparators; the parameters with their half-lives and
#' the search ranges; the notes; and a statement that the fit alone does not
#' show how well determined the estimates are, pointing to [error_map()] and
#' [compare_models()] (D-039 as amended).
#'
#' @param x A `banister_fit` object, from [fit_banister()].
#' @param ... Not used.
#'
#' @return `x`, invisibly.
#'
#' @examples
#' x <- as_daily_load(cyclist_few_tests, date = "date", load = "load",
#'                    performance = "performance")
#' print(fit_banister(x, higher_is_better = TRUE))
#'
#' @export
print.banister_fit <- function(x, ...) {
  s <- x$settings
  p <- x$parameters
  first <- x$fitted$date[1L]
  last <- x$fitted$date[nrow(x$fitted)]
  cat(sprintf("<banister_fit> Banister model fit: %s\n",
              model_label(x$model)))
  cat(sprintf("Data: athlete %s, %d tests over %d days (%s to %s)\n",
              s$athlete, s$n_tests, s$n_days, iso_date(first),
              iso_date(last)))
  cat(banister_header(p, s$same_day_load)[1L], "\n", sep = "")
  cat(sprintf("Direction: %s performance values are better\n",
              if (s$higher_is_better) "higher" else "lower"))

  r <- x$response
  cat("\nResponse to a single session (from the estimates; effect per unit",
      "of load, positive = improving performance, negative = worsening):\n")
  cat(sprintf("  Time to recover: %s\n",
              format_time(r$time_to_recover, recover_reason(r))))
  peak <- format_time(r$time_to_peak, peak_reason(r))
  if (!is.na(r$peak_effect)) {
    peak <- sprintf("%s (effect %s per unit of load)", peak,
                    format_number(r$peak_effect))
  }
  cat(sprintf("  Time to peak: %s\n", peak))

  cat(sprintf("\nFit quality on the %d test days, next to the comparators:\n",
              s$n_tests))
  q <- x$quality
  shown <- data.frame(
    model = q$model, n_parameters = q$n_parameters,
    rss = ifelse(is.na(q$rss), "not fitted", format_number(q$rss)),
    r_squared = ifelse(is.na(q$r_squared), "", sprintf("%.4f", q$r_squared)),
    rmse = ifelse(is.na(q$rmse), "", format_number(q$rmse))
  )
  print(shown, row.names = FALSE, right = FALSE)
  if (anyNA(q$rss)) {
    cat(sprintf("  (%s not fitted: needs at least %d tests)\n",
                q$model[is.na(q$rss)],
                n_parameters[q$model[is.na(q$rss)]] + 1L))
  }

  cat(sprintf(
    "\nParameters (search ranges: tau1 in [%s, %s] days, tau2 in [%s, %s] days, tau2 + 1 <= tau1):\n",
    format(s$tau1_range[1L]), format(s$tau1_range[2L]),
    format(s$tau2_range[1L]), format(s$tau2_range[2L])
  ))
  lines <- banister_header(p, s$same_day_load)[-1L]
  cat(paste0("  ", sub("^Parameters: ", "Baseline and gains: ", lines)),
      sep = "\n")

  if (length(x$notes) == 0L) {
    cat("\nNotes: none.\n")
  } else {
    cat("\nNotes:\n")
    cat(paste0("  * ", x$notes), sep = "\n")
  }
  cat("\nThe fit alone does not show how well determined the estimates are:",
      "other parameter sets may fit almost equally well. See error_map()",
      "for the time constants compatible with the data, and",
      "compare_models() for AICc next to simpler models.\n")
  invisible(x)
}

#' Fitted values and residuals of a Banister model fit
#'
#' Predicted performance and residuals (observed minus predicted) on the
#' test days, in date order.
#'
#' @param object A `banister_fit` object, from [fit_banister()].
#' @param ... Not used.
#'
#' @return A numeric vector with one value per test day.
#'
#' @importFrom stats fitted residuals
#'
#' @examples
#' x <- as_daily_load(cyclist_few_tests, date = "date", load = "load",
#'                    performance = "performance")
#' fit <- fit_banister(x, higher_is_better = TRUE)
#' cbind(fitted = fitted(fit), residual = residuals(fit))
#'
#' @export
fitted.banister_fit <- function(object, ...) {
  f <- object$fitted
  f$predicted[!is.na(f$observed)]
}

#' @rdname fitted.banister_fit
#' @export
residuals.banister_fit <- function(object, ...) {
  f <- object$fitted
  tested <- !is.na(f$observed)
  f$observed[tested] - f$predicted[tested]
}

# Internal helpers --------------------------------------------------------------

n_parameters <- c(two_component = 5L, fitness_only = 3L, line = 2L, mean = 1L)

# Level 1 of M-13: least-squares baseline and gains for fixed filters at the
# test days, with the sign rule of the direction. NULL if rank-deficient.
banister_level1 <- function(y, g, h = NULL, direction) {
  design <- cbind(1, g, h)
  qx <- qr(design)
  if (qx$rank < ncol(design)) return(NULL)
  b <- qr.coef(qx, y)
  coefficients <- c(p0 = b[[1L]], k1 = direction * b[[2L]])
  if (!is.null(h)) coefficients <- c(coefficients, k2 = -direction * b[[3L]])
  list(coefficients = coefficients, rss = sum(qr.resid(qx, y)^2))
}

# Level 2 of M-13 with the search of A-014. Returns the parameters in the
# order of simulate_banister() and the RSS.
search_banister <- function(model, data, grid, tau1_range) {
  filter_at_tests <- function(tau) {
    exp_filter(data$load, tau, data$same_day_load)[data$tested]
  }
  level1 <- function(tau1, tau2 = NULL) {
    banister_level1(data$y, filter_at_tests(tau1),
                    if (is.null(tau2)) NULL else filter_at_tests(tau2),
                    data$direction)
  }

  if (model == "fitness_only") {
    rss_at_tau1 <- function(tau1) {
      out <- level1(tau1)
      if (is.null(out)) Inf else out$rss
    }
    grid_rss <- vapply(grid$tau1, rss_at_tau1, numeric(1))
    if (all(is.infinite(grid_rss))) no_full_rank()
    best <- grid$tau1[which.min(grid_rss)]
    refined <- stats::optimize(rss_at_tau1,
                               lower = max(tau1_range[1L], best - 1),
                               upper = min(tau1_range[2L], best + 1),
                               tol = 1e-10)$minimum
    tau <- if (rss_at_tau1(refined) < min(grid_rss)) refined else best
    out <- level1(tau)
    k <- out$coefficients
    return(list(parameters = c(p0 = k[["p0"]], k1 = k[["k1"]], tau1 = tau),
                rss = out$rss))
  }

  # Two-component model: every filter of the grid is computed once.
  taus <- sort(unique(c(grid$pairs$tau1, grid$pairs$tau2)))
  filters <- vapply(taus, filter_at_tests, numeric(sum(data$tested)))
  column <- function(tau) match(tau, taus)
  grid_rss <- vapply(seq_len(nrow(grid$pairs)), function(i) {
    out <- banister_level1(data$y, filters[, column(grid$pairs$tau1[i])],
                           filters[, column(grid$pairs$tau2[i])],
                           data$direction)
    if (is.null(out)) Inf else out$rss
  }, numeric(1))
  if (all(is.infinite(grid_rss))) no_full_rank()
  best <- grid$pairs[which.min(grid_rss), ]
  best <- c(best$tau1, best$tau2)

  inside <- function(tau) {
    tau[1L] >= grid$tau1_range[1L] && tau[1L] <= grid$tau1_range[2L] &&
      tau[2L] >= grid$tau2_range[1L] && tau[2L] <= grid$tau2_range[2L] &&
      tau[2L] + 1 <= tau[1L]
  }
  rss_at_pair <- function(tau) {
    if (!inside(tau)) return(Inf)
    out <- level1(tau[1L], tau[2L])
    if (is.null(out)) Inf else out$rss
  }
  refined <- best
  for (run in 1:2) {
    refined <- stats::optim(refined, rss_at_pair, method = "Nelder-Mead",
                            control = list(reltol = 1e-12))$par
  }
  tau <- if (rss_at_pair(refined) < min(grid_rss)) refined else best
  out <- level1(tau[1L], tau[2L])
  k <- out$coefficients
  list(parameters = c(p0 = k[["p0"]], k1 = k[["k1"]], tau1 = tau[1L],
                      k2 = k[["k2"]], tau2 = tau[2L]),
       rss = out$rss)
}

no_full_rank <- function() {
  stop("No time constant in the search ranges gives a regression of full ",
       "rank: the filtered loads cannot be told apart from a constant or ",
       "from each other at the test days.", call. = FALSE)
}

# Whole days of the ranges and the pairs with tau2 + 1 <= tau1 (D-036).
tau_grid <- function(tau1_range, tau2_range) {
  whole <- function(range) {
    days <- ceiling(range[1L]):floor(range[2L])
    days[days >= range[1L] & days <= range[2L]]
  }
  tau1 <- whole(tau1_range)
  tau2 <- whole(tau2_range)
  pairs <- expand.grid(tau2 = tau2, tau1 = tau1)[, c("tau1", "tau2")]
  pairs <- pairs[pairs$tau2 + 1 <= pairs$tau1, , drop = FALSE]
  if (length(tau1) == 0L || nrow(pairs) == 0L) {
    stop(sprintf(
      "The ranges tau1_range = [%s, %s] and tau2_range = [%s, %s] leave no pair of whole days with tau2 + 1 <= tau1 to search.",
      format(tau1_range[1L]), format(tau1_range[2L]),
      format(tau2_range[1L]), format(tau2_range[2L])
    ), call. = FALSE)
  }
  list(tau1 = tau1, pairs = pairs, tau1_range = tau1_range,
       tau2_range = tau2_range)
}

check_range <- function(range, arg) {
  ok <- is.numeric(range) && length(range) == 2L && all(is.finite(range)) &&
    range[1L] > 0 && range[1L] < range[2L]
  if (!ok) {
    stop(sprintf(
      "`%s` must be two finite numbers in days, the first > 0 and smaller than the second.",
      arg
    ), call. = FALSE)
  }
  as.double(range)
}

# The rows of one athlete, rebuilt as a daily_load with the same attributes.
select_athlete <- function(x, athlete) {
  ids <- unique(x$athlete)
  if (is.null(athlete)) {
    if (length(ids) > 1L) {
      stop(sprintf(
        "`x` has %d athletes (%s). Choose one with `athlete`.",
        length(ids), paste(ids, collapse = ", ")
      ), call. = FALSE)
    }
    return(x)
  }
  if (!is.character(athlete) && !is.numeric(athlete) ||
      length(athlete) != 1L || is.na(athlete)) {
    stop("`athlete` must be a single athlete identifier.", call. = FALSE)
  }
  athlete <- as.character(athlete)
  if (!athlete %in% ids) {
    stop(sprintf("Athlete %s is not in `x`; its athletes are %s.", athlete,
                 paste(ids, collapse = ", ")), call. = FALSE)
  }
  x[x$athlete == athlete, , drop = FALSE]
}

quality_table <- function(model, fits, data, test_days) {
  y <- data$y
  n <- length(y)
  tss <- sum((y - mean(y))^2)
  line <- qr(cbind(1, test_days))
  rss <- c(
    two_component = if (is.null(fits$two_component)) NA_real_ else
      fits$two_component$rss,
    fitness_only = if (is.null(fits$fitness_only)) NA_real_ else
      fits$fitness_only$rss,
    line = sum(qr.resid(line, y)^2),
    mean = tss
  )
  models <- c(model, setdiff(names(rss), model))
  data.frame(model = models, n_parameters = unname(n_parameters[models]),
             rss = unname(rss[models]),
             r_squared = unname(1 - rss[models] / tss),
             rmse = unname(sqrt(rss[models] / n)),
             stringsAsFactors = FALSE)
}

fit_notes <- function(model, p, tau1_range, tau2_range, n_tests) {
  notes <- character()
  on <- function(value, bound) abs(value - bound) < 0.01
  bound_note <- function(name, value, range) {
    side <- if (on(value, range[1L])) "lower" else if (on(value, range[2L]))
      "upper" else return(NULL)
    sprintf(
      "%s = %s days lies on the %s bound of its search range [%s, %s]: the best fit may lie outside the range searched.",
      name, format_number(value), side, format(range[1L]), format(range[2L])
    )
  }
  notes <- c(notes, bound_note("tau1", p[["tau1"]], tau1_range))
  if (model == "two_component") {
    notes <- c(notes, bound_note("tau2", p[["tau2"]], tau2_range))
    if (on(p[["tau1"]] - p[["tau2"]], 1)) {
      notes <- c(notes, sprintf(
        "tau2 = %s days lies on the limit tau2 + 1 = tau1: the best fit may need a fatigue time constant closer to that of fitness than the search allows.",
        format_number(p[["tau2"]])
      ))
    }
  }
  meaning <- c(k1 = "fitness", k2 = "fatigue")
  for (gain in intersect(c("k1", "k2"), names(p))) {
    if (p[[gain]] < 0) {
      notes <- c(notes, sprintf(
        "%s = %s is negative. It is reported as estimated, but the result cannot be read as %s.",
        gain, format_number(p[[gain]]), meaning[[gain]]
      ))
    }
  }
  if (n_tests < 15L) {
    notes <- c(notes, sprintf(
      "Only %d tests: fewer than 15 tests (three per parameter of the two-component model), a practical rule of this package, not a published threshold. The estimates may change a lot with one test more or less.",
      n_tests
    ))
  }
  notes
}
