#' Compare the models of a Banister fit by AICc
#'
#' Computes the corrected Akaike information criterion (AICc) and Akaike
#' weights of the two-component model, the fitness-only model, a straight
#' line on the day number and the mean, from the quality table of a
#' [fit_banister()] result (Busso & Chalencon 2023, Eqs. 20-22; MODELS.md,
#' M-15; DECISIONS.md, D-042).
#'
#' @section Formulas:
#' With \eqn{n} tests, the residual sum of squares RSS of a model and
#' \eqn{p} its number of parameters,
#' \deqn{\ln L = -\frac{n}{2}\left[\ln(2\pi) + 1 - \ln n + \ln
#' \mathrm{RSS}\right],}{ln L = -0.5 n [ln(2 pi) + 1 - ln n + ln RSS],}
#' \deqn{\mathrm{AICc} = 2p - 2\ln L + \frac{2p(p + 1)}{n - p - 1},}{AICc =
#' 2p - 2 ln L + 2p(p + 1) / (n - p - 1),}
#' \deqn{w_i = \frac{e^{-\Delta_i/2}}{\sum_k e^{-\Delta_k/2}}, \qquad
#' \Delta_i = \mathrm{AICc}_i - \min_k \mathrm{AICc}_k.}{w_i = exp(-0.5
#' Delta_i) / sum_k exp(-0.5 Delta_k), Delta_i = AICc_i - min AICc.}
#'
#' @section Parameter count:
#' \eqn{p} counts the parameters of the model only, as in Busso & Chalencon
#' (2023): 5 for the two-component model, 3 for the fitness-only model, 2 for
#' the line and 1 for the mean (D-042). The more common convention also
#' counts the error variance, giving \eqn{p + 1}; this changes the AICc
#' values and, through the small-sample correction, the weights (MODELS.md,
#' discrepancy log, #18).
#'
#' @section Missing values:
#' AICc is `NA` when \eqn{n - p - 1 \le 0}{n - p - 1 <= 0} (for example a
#' two-component model fitted to 6 tests) and when a model was not fitted
#' (see [fit_banister()]). Such models have no `delta` or `weight`, and the
#' weights are computed over the other models.
#'
#' @section Limitations:
#' Akaike weights compare only the models listed and say nothing about
#' models that were not fitted. AICc uses the same data as the fit; it does
#' not show how well a model predicts data it has not seen. The likelihood
#' assumes independent, normally distributed errors with constant variance.
#'
#' @param fit A `banister_fit` object, from [fit_banister()] (A-015).
#'
#' @return A data frame of class `"banister_comparison"` with the columns
#'   `model`, `n_parameters`, `rss`, `aicc`, `delta` and `weight`, one row per
#'   model, the lowest AICc first and models without AICc last.
#'
#' @references
#' Busso T, Chalencon S (2023). Validity and accuracy of impulse-response
#' models for modeling and predicting training effects on performance of
#' swimmers. *Medicine & Science in Sports & Exercise*, 55(7), 1274-1285.
#'
#' @seealso [fit_banister()], [error_map()]. The article "How well
#'   determined is a fit?" on the package website.
#'
#' @examples
#' x <- as_daily_load(cyclist_few_tests, date = "date", load = "load",
#'                    performance = "performance")
#' compare_models(fit_banister(x, higher_is_better = TRUE))
#'
#' @export
compare_models <- function(fit) {
  check_banister_fit(fit)
  q <- fit$quality
  n <- fit$settings$n_tests
  p <- q$n_parameters
  log_lik <- -0.5 * n * (log(2 * pi) + 1 - log(n) + log(q$rss))
  defined <- !is.na(q$rss) & n - p - 1 > 0
  aicc <- rep(NA_real_, nrow(q))
  aicc[defined] <- 2 * p[defined] - 2 * log_lik[defined] +
    2 * p[defined] * (p[defined] + 1) / (n - p[defined] - 1)
  delta <- aicc - min(aicc, na.rm = TRUE)
  weight <- exp(-delta / 2) / sum(exp(-delta / 2), na.rm = TRUE)
  out <- data.frame(model = q$model, n_parameters = p, rss = q$rss,
                    aicc = aicc, delta = delta, weight = weight,
                    stringsAsFactors = FALSE)
  out <- out[order(out$aicc, na.last = TRUE), , drop = FALSE]
  rownames(out) <- NULL
  attr(out, "n_tests") <- n
  class(out) <- c("banister_comparison", "data.frame")
  out
}

#' Print a model comparison
#'
#' Prints the AICc table of [compare_models()] with the parameter-count
#' convention and a reminder that the weights are relative to the models
#' compared.
#'
#' @param x A `banister_comparison` object, from [compare_models()].
#' @param ... Not used.
#'
#' @return `x`, invisibly.
#'
#' @examples
#' x <- as_daily_load(cyclist_few_tests, date = "date", load = "load",
#'                    performance = "performance")
#' print(compare_models(fit_banister(x, higher_is_better = TRUE)))
#'
#' @export
print.banister_comparison <- function(x, ...) {
  cat(sprintf("<banister_comparison> AICc and Akaike weights on %d tests\n",
              attr(x, "n_tests")))
  shown <- data.frame(
    model = x$model, n_parameters = x$n_parameters,
    rss = ifelse(is.na(x$rss), "not fitted", format_number(x$rss)),
    aicc = ifelse(is.na(x$aicc), "NA", sprintf("%.3f", x$aicc)),
    delta = ifelse(is.na(x$delta), "", sprintf("%.3f", x$delta)),
    weight = ifelse(is.na(x$weight), "", sprintf("%.4f", x$weight))
  )
  print(shown, row.names = FALSE, right = FALSE)
  undefined <- !is.na(x$rss) & is.na(x$aicc)
  if (any(undefined)) {
    cat(sprintf("  (%s: AICc not defined, as n - p - 1 <= 0)\n",
                x$model[undefined]))
  }
  cat("\nParameters counted as in Busso & Chalencon (2023): those of the model",
      "only, not the error variance, which the more common convention also",
      "counts.\nWeights are relative to this set of models only and say",
      "nothing about models that were not fitted.\n")
  invisible(x)
}
