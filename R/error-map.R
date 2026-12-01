#' Error map of a Banister model fit, with a confidence region
#'
#' Computes, for every pair of time constants of the grid searched by
#' [fit_banister()], the smallest residual sum of squares (RSS) attainable
#' with those time constants (Vermeire et al. 2022, Fig. 1), and marks the
#' region of time constants that the data cannot distinguish from the best
#' fit by Beale's criterion (Baty et al. 2015, Section 3.5, Eq. 3; MODELS.md,
#' M-14; DECISIONS.md, D-041).
#'
#' @section Map:
#' For each pair \eqn{(\tau_1, \tau_2)}{(tau1, tau2)} of the grid of the fit
#' (whole days within `tau1_range` and `tau2_range`, with
#' \eqn{\tau_2 + 1 \le \tau_1}{tau2 + 1 <= tau1}), the baseline and gains are
#' those of the level-1 regression of [fit_banister()] (M-13), so the RSS is
#' the smallest attainable with those time constants. The map also gives
#' \eqn{R^2 = 1 - \mathrm{RSS}/\mathrm{TSS}}{R2 = 1 - RSS / TSS} and the
#' response to a single session (M-05) at the baseline and gains of the pair.
#' Pairs whose regression is rank-deficient have `NA`.
#'
#' @section Region:
#' With \eqn{n} tests and \eqn{p} model parameters (5 for the two-component
#' model, 3 for the fitness-only model), a pair is inside the region when
#' \deqn{\mathrm{RSS}(\theta) < \mathrm{RSS}_{\min}\left(1 + \frac{p}{n - p}
#' F_{1-\alpha}(p, n - p)\right),}{RSS(theta) < RSS_min (1 + p / (n - p)
#' F_{1-alpha}(p, n - p)),}
#' where \eqn{\mathrm{RSS}_{\min}}{RSS_min} is the RSS of the fit and
#' \eqn{1 - \alpha}{1 - alpha} is `level` (Beale's criterion, as given by Baty
#' et al. 2015, Eq. 3).
#'
#' Package reasoning, not taken from the source: because the map already
#' minimises over baseline and gains, the pairs that satisfy the criterion
#' with \eqn{p} equal to all model parameters form the projection of the
#' joint region on the plane of the time constants. Baty et al. note that
#' contours that fix the other parameters understate the region.
#'
#' The estimates of the fit always count as inside: the refinement of
#' [fit_banister()] can give an RSS slightly below that of the best grid
#' pair.
#'
#' @section Ranges:
#' For \eqn{\tau_1}{tau1} and \eqn{\tau_2}{tau2}, the ranges are the smallest
#' and largest values over the pairs inside the region and the estimate. A
#' range that reaches a bound of the grid (the first or last whole day of the
#' search range) is reported as open on that side (D-041): the data are
#' compatible with values beyond it, and the range is a lower limit of the
#' uncertainty.
#'
#' The ranges of `time_to_recover` and `time_to_peak` are computed with the
#' best-fitting baseline and gains of each pair of time constants inside the
#' region. Other gains that also lie inside the joint region for the same
#' pair are not explored, so these ranges show the variation due to the time
#' constants only. They are indicative and are not confidence intervals for
#' the response times. Pairs inside the region where a time does not exist
#' (D-026) are counted in `n_undefined`.
#'
#' For the fitness-only model the map and the region run along
#' \eqn{\tau_1}{tau1} only.
#'
#' @section Assumptions and limitations:
#' * Beale's criterion assumes independent, normally distributed errors with
#'   constant variance (Baty et al. 2015). Performance tests of one athlete
#'   over time may not satisfy this, and the region is then only indicative.
#' * The region is evaluated on a grid of whole days inside the search
#'   ranges.
#' * The map uses the same data as the fit; it says nothing about how well
#'   the model predicts data it has not seen.
#'
#' @param fit A `banister_fit` object, from [fit_banister()]. It stores the
#'   loads, the tests and the settings used (A-015).
#' @param level Confidence level of the region, a number strictly between 0
#'   and 1. Default 0.95.
#'
#' @return A list of class `"banister_error_map"` with the elements
#'   * `model`: the model of the fit;
#'   * `map`: a data frame with one row per pair of the grid and the columns
#'     `tau1`, `tau2`, `rss`, `r_squared`, `p0`, `k1`, `k2`,
#'     `time_to_recover`, `time_to_peak` and `inside`; for the fitness-only
#'     model `tau1`, `rss`, `r_squared`, `p0`, `k1` and `inside`;
#'   * `threshold`: the RSS below which a pair is inside the region;
#'   * `level`, `f_quantile` (\eqn{F_{1-\alpha}(p, n - p)}{F_{1-alpha}(p, n -
#'     p)}), `rss_min` (the RSS of the fit), `tss` (total sum of squares of
#'     the tests), `n_tests` and `n_parameters`;
#'   * `estimates`: the parameters of the fit;
#'   * `ranges`: a data frame with the columns `quantity` (`tau1`, `tau2`,
#'     `time_to_recover`, `time_to_peak`; only `tau1` for the fitness-only
#'     model), `estimate`, `lower`, `upper`, `lower_open` and `upper_open`
#'     (`NA` for the response times) and `n_undefined`;
#'   * `notes`: a character vector, possibly empty;
#'   * `settings`: the settings of the fit.
#'
#' @references
#' Baty F, Ritz C, Charles S, Brutsche M, Flandrois J-P, Delignette-Muller
#' M-L (2015). A Toolbox for Nonlinear Regression in R: The Package nlstools.
#' *Journal of Statistical Software*, 66(5), 1-21.
#' \doi{10.18637/jss.v066.i05}
#'
#' Vermeire K, Ghijs M, Bourgois JG, Boone J (2022). The fitness-fatigue
#' model: what's in the numbers? *International Journal of Sports Physiology
#' and Performance*, 17, 810-813.
#'
#' Beale (1960) and Bates & Watts (1988) are cited by Baty et al. for the
#' criterion and have not been read.
#'
#' @seealso [plot.banister_error_map()]; [fit_banister()],
#'   [compare_models()]. The article "How well determined is a fit?" on the
#'   package website.
#'
#' @examples
#' x <- as_daily_load(cyclist_few_tests, date = "date", load = "load",
#'                    performance = "performance")
#' fit <- fit_banister(x, higher_is_better = TRUE)
#' em <- error_map(fit)
#' em
#' em$ranges
#' plot(em)
#'
#' @export
error_map <- function(fit, level = 0.95) {
  check_banister_fit(fit)
  if (!is.numeric(level) || length(level) != 1L || is.na(level) ||
      level <= 0 || level >= 1) {
    stop("`level` must be a single number strictly between 0 and 1.",
         call. = FALSE)
  }
  s <- fit$settings
  data <- fit_data(fit)
  grid <- tau_grid(s$tau1_range, s$tau2_range)
  y <- data$y
  n <- length(y)
  tss <- sum((y - mean(y))^2)
  p <- n_parameters[[fit$model]]
  rss_min <- fit$quality$rss[fit$quality$model == fit$model]
  f_quantile <- stats::qf(level, p, n - p)
  threshold <- rss_min * (1 + p / (n - p) * f_quantile)

  filter_at_tests <- function(tau) {
    exp_filter(data$load, tau, data$same_day_load)[data$tested]
  }

  if (fit$model == "fitness_only") {
    rows <- lapply(grid$tau1, function(tau1) {
      out <- banister_level1(y, filter_at_tests(tau1), NULL, data$direction)
      if (is.null(out)) return(c(rss = NA_real_, p0 = NA_real_, k1 = NA_real_))
      c(rss = out$rss, out$coefficients)
    })
    rows <- do.call(rbind, rows)
    map <- data.frame(tau1 = as.numeric(grid$tau1), rss = rows[, "rss"],
                      r_squared = 1 - rows[, "rss"] / tss,
                      p0 = rows[, "p0"], k1 = rows[, "k1"])
  } else {
    pairs <- grid$pairs
    taus <- sort(unique(c(pairs$tau1, pairs$tau2)))
    filters <- vapply(taus, filter_at_tests, numeric(n))
    rows <- lapply(seq_len(nrow(pairs)), function(i) {
      tau1 <- pairs$tau1[i]
      tau2 <- pairs$tau2[i]
      out <- banister_level1(y, filters[, match(tau1, taus)],
                             filters[, match(tau2, taus)], data$direction)
      if (is.null(out)) {
        return(c(rss = NA_real_, p0 = NA_real_, k1 = NA_real_, k2 = NA_real_,
                 time_to_recover = NA_real_, time_to_peak = NA_real_))
      }
      k <- out$coefficients
      times <- session_times("two_component", c(k1 = k[["k1"]], tau1 = tau1,
                                                k2 = k[["k2"]], tau2 = tau2))
      c(rss = out$rss, k, times[c("time_to_recover", "time_to_peak")])
    })
    rows <- do.call(rbind, rows)
    map <- data.frame(tau1 = as.numeric(pairs$tau1),
                      tau2 = as.numeric(pairs$tau2), rss = rows[, "rss"],
                      r_squared = 1 - rows[, "rss"] / tss,
                      p0 = rows[, "p0"], k1 = rows[, "k1"], k2 = rows[, "k2"],
                      time_to_recover = rows[, "time_to_recover"],
                      time_to_peak = rows[, "time_to_peak"])
  }
  map$inside <- !is.na(map$rss) & map$rss < threshold
  rownames(map) <- NULL

  ranges <- region_ranges(fit, map, grid)
  structure(list(
    model = fit$model,
    map = map,
    threshold = threshold,
    level = level,
    f_quantile = f_quantile,
    rss_min = rss_min,
    tss = tss,
    n_tests = n,
    n_parameters = p,
    estimates = fit$parameters,
    ranges = ranges,
    notes = error_map_notes(ranges, s),
    settings = s
  ), class = "banister_error_map")
}

#' Print an error map
#'
#' Prints the criterion and its threshold, the share of the grid inside the
#' region, the ranges of the time constants over the region (open sides
#' marked), the indicative ranges of the response times, and the notes.
#'
#' @param x A `banister_error_map` object, from [error_map()].
#' @param ... Not used.
#'
#' @return `x`, invisibly.
#'
#' @examples
#' x <- as_daily_load(cyclist_few_tests, date = "date", load = "load",
#'                    performance = "performance")
#' print(error_map(fit_banister(x, higher_is_better = TRUE)))
#'
#' @export
print.banister_error_map <- function(x, ...) {
  s <- x$settings
  percent <- format_percent(x$level)
  cat(sprintf("<banister_error_map> Error map of the %s fit\n",
              model_label(x$model)))
  cat(sprintf("Data: athlete %s, %d tests; timing convention same_day_load = \"%s\"\n",
              s$athlete, x$n_tests, s$same_day_load))
  if (x$model == "two_component") {
    cat(sprintf(
      "Grid: whole days with tau1 in [%s, %s], tau2 in [%s, %s] and tau2 + 1 <= tau1\n",
      format(s$tau1_range[1L]), format(s$tau1_range[2L]),
      format(s$tau2_range[1L]), format(s$tau2_range[2L])
    ))
  } else {
    cat(sprintf("Grid: whole days with tau1 in [%s, %s]\n",
                format(s$tau1_range[1L]), format(s$tau1_range[2L])))
  }
  cat(sprintf(
    "\n%s region by Beale's criterion: RSS < %s = %s x (1 + %d / %d x F), F = %s (quantile %s of F(%d, %d))\n",
    percent, format_number(x$threshold), format_number(x$rss_min),
    x$n_parameters, x$n_tests - x$n_parameters, format_number(x$f_quantile),
    format(x$level), x$n_parameters, x$n_tests - x$n_parameters
  ))
  inside <- sum(x$map$inside)
  unit <- if (x$model == "two_component") "pairs" else "values of tau1"
  cat(sprintf("Grid %s inside: %d of %d (%s)\n", unit, inside, nrow(x$map),
              format_percent(inside / nrow(x$map))))

  r <- x$ranges
  cat(sprintf("\nTime constants over the %s region (days):\n", percent))
  for (q in intersect(c("tau1", "tau2"), r$quantity)) {
    row <- r[r$quantity == q, ]
    cat(sprintf("  %s: %s; estimate %s\n", q, range_words(row),
                format_number(row$estimate)))
  }
  if (x$model == "two_component") {
    cat("\nResponse to a single session, indicative ranges (days; best-fitting",
        "gains of each pair inside, see ?error_map):\n")
    for (q in c("time_to_recover", "time_to_peak")) {
      row <- r[r$quantity == q, ]
      line <- sprintf("  %s, indicative: %s; estimate %s", q,
                      range_words(row),
                      if (is.na(row$estimate)) "NA" else
                        format_number(row$estimate))
      if (row$n_undefined > 0L) {
        line <- sprintf("%s; not defined for %d %s inside", line,
                        row$n_undefined,
                        if (row$n_undefined == 1L) "pair" else "pairs")
      }
      cat(line, "\n", sep = "")
    }
  }

  if (length(x$notes) == 0L) {
    cat("\nNotes: none.\n")
  } else {
    cat("\nNotes:\n")
    cat(paste0("  * ", x$notes), sep = "\n")
  }
  cat("\nThe criterion assumes independent, normally distributed errors with",
      "constant variance; tests of one athlete over time may not satisfy",
      "this, and the region is then only indicative.\n")
  invisible(x)
}

#' Plot an error map
#'
#' Draws the map of a [error_map()] result in base graphics. For the
#' two-component model: the map of \eqn{R^2}{R2} or RSS over the grid of time
#' constants (darker cells are higher values), the contour of the region and
#' the estimate. For the fitness-only model: the curve of \eqn{R^2}{R2} or
#' RSS along \eqn{\tau_1}{tau1}, with the threshold of the region as a
#' horizontal line and the estimate as a vertical line.
#'
#' @param x A `banister_error_map` object, from [error_map()].
#' @param what `"r_squared"` (the default) or `"rss"`.
#' @param ... Not used.
#'
#' @return `x`, invisibly.
#'
#' @examples
#' x <- as_daily_load(cyclist_few_tests, date = "date", load = "load",
#'                    performance = "performance")
#' em <- error_map(fit_banister(x, higher_is_better = TRUE))
#' plot(em)
#' plot(em, what = "rss")
#'
#' @export
plot.banister_error_map <- function(x, what = c("r_squared", "rss"), ...) {
  what <- check_choice(what, c("r_squared", "rss"), "what")
  map <- x$map
  value <- map[[what]]
  label <- if (what == "rss") "RSS" else "R2"
  level <- if (what == "rss") x$threshold else 1 - x$threshold / x$tss
  title <- sprintf("%s of the %s\n%s region by Beale's criterion",
                   label, model_label(x$model), format_percent(x$level))
  est <- x$estimates

  if (x$model == "fitness_only") {
    graphics::plot(map$tau1, value, type = "l", xlab = "tau1 (days)",
                   ylab = label, main = title)
    graphics::points(map$tau1[map$inside], value[map$inside], pch = 19,
                     cex = 0.6)
    graphics::abline(h = level, lty = 2)
    graphics::abline(v = est[["tau1"]], lty = 3)
    graphics::legend("bottomright", bty = "n",
                     legend = c("inside the region", "threshold", "estimate"),
                     pch = c(19, NA, NA), lty = c(NA, 2, 3))
    return(invisible(x))
  }

  tau1 <- sort(unique(map$tau1))
  tau2 <- sort(unique(map$tau2))
  z <- matrix(NA_real_, length(tau1), length(tau2))
  z[cbind(match(map$tau1, tau1), match(map$tau2, tau2))] <- value
  graphics::image(tau1, tau2, z, xlab = "tau1 (days)", ylab = "tau2 (days)",
                  main = title, sub = "Darker cells are higher values")
  graphics::contour(tau1, tau2, z, levels = level, drawlabels = FALSE,
                    add = TRUE, lwd = 2)
  graphics::points(est[["tau1"]], est[["tau2"]], pch = 4, cex = 1.5, lwd = 2)
  graphics::legend("topleft", bg = "white", box.col = "grey60", cex = 0.85,
                   legend = c("boundary of the region", "estimate"),
                   lty = c(1, NA), lwd = 2, pch = c(NA, 4))
  invisible(x)
}

# Internal helpers --------------------------------------------------------------

check_banister_fit <- function(fit) {
  if (!inherits(fit, "banister_fit")) {
    stop("`fit` must be a banister_fit object, from fit_banister().",
         call. = FALSE)
  }
}

# The loads, tests and settings of a fit, in the form used by
# search_banister() (A-015). Missing loads were counted as 0 by the fit when
# it ran with missing_load = "zero".
fit_data <- function(fit) {
  f <- fit$fitted
  s <- fit$settings
  load <- f$load
  load[is.na(load)] <- 0
  tested <- !is.na(f$observed)
  list(load = load, tested = tested, y = f$observed[tested],
       direction = if (s$higher_is_better) 1 else -1,
       same_day_load = s$same_day_load)
}

# Ranges of M-14 over the pairs inside and the estimate.
region_ranges <- function(fit, map, grid) {
  inside <- map[map$inside, , drop = FALSE]
  est <- fit$parameters
  tau_row <- function(q, grid_values, range) {
    values <- c(inside[[q]], est[[q]])
    lower <- min(values)
    upper <- max(values)
    data.frame(quantity = q, estimate = est[[q]], lower = lower,
               upper = upper,
               lower_open = lower <= min(grid_values) ||
                 abs(lower - range[1L]) < 0.01,
               upper_open = upper >= max(grid_values) ||
                 abs(upper - range[2L]) < 0.01,
               n_undefined = 0L, stringsAsFactors = FALSE)
  }
  if (fit$model == "fitness_only") {
    return(tau_row("tau1", grid$tau1, grid$tau1_range))
  }
  time_row <- function(q) {
    values <- c(inside[[q]], fit$response[[q]])
    values <- values[!is.na(values)]
    data.frame(quantity = q, estimate = fit$response[[q]],
               lower = if (length(values)) min(values) else NA_real_,
               upper = if (length(values)) max(values) else NA_real_,
               lower_open = NA, upper_open = NA,
               n_undefined = sum(is.na(inside[[q]])),
               stringsAsFactors = FALSE)
  }
  rbind(tau_row("tau1", grid$pairs$tau1, grid$tau1_range),
        tau_row("tau2", grid$pairs$tau2, grid$tau2_range),
        time_row("time_to_recover"), time_row("time_to_peak"))
}

error_map_notes <- function(ranges, settings) {
  notes <- character()
  bound <- list(tau1 = settings$tau1_range, tau2 = settings$tau2_range)
  for (q in intersect(c("tau1", "tau2"), ranges$quantity)) {
    row <- ranges[ranges$quantity == q, ]
    for (side in c("lower", "upper")) {
      if (isTRUE(row[[paste0(side, "_open")]])) {
        value <- bound[[q]][if (side == "lower") 1L else 2L]
        notes <- c(notes, sprintf(
          "The region reaches the %s bound of %s (%s): the data are compatible with values beyond it, and the range is a lower limit of the uncertainty.",
          side, q, days_words(value)
        ))
      }
    }
  }
  notes
}

# "a to b", with open sides marked.
range_words <- function(row) {
  if (is.na(row$lower)) return("not defined for any pair inside")
  lower <- format_number(row$lower)
  upper <- format_number(row$upper)
  text <- sprintf("%s to %s", lower, upper)
  open <- c(isTRUE(row$lower_open), isTRUE(row$upper_open))
  if (all(open)) {
    text <- paste(text, "[open on both sides: reaches both search bounds]")
  } else if (open[1L]) {
    text <- paste(text, "[open below: reaches the lower search bound]")
  } else if (open[2L]) {
    text <- paste(text, "[open above: reaches the upper search bound]")
  }
  text
}

days_words <- function(x) {
  paste(format(x), if (x == 1) "day" else "days")
}

format_percent <- function(x) {
  paste0(format(round(100 * x, 1), nsmall = 0), "%")
}
