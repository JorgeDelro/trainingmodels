#' Run the teaching app
#'
#' Opens the teaching app of the package in a browser: one screen, "Response
#' to a single session", with sliders for the parameters of the Banister
#' model and the curve, `time_to_recover` and `time_to_peak` given by
#' [session_response()]. The same app is published as a static site that runs
#' in the browser without R, at
#' <https://jorgedelro.github.io/trainingmodels/app/> (DECISIONS.md, D-031).
#'
#' The app needs the shiny package, which is suggested but not required by
#' trainingmodels.
#'
#' @param ... Arguments passed to [shiny::runApp()], such as `port` or
#'   `launch.browser`.
#'
#' @return Called for its side effect; returns when the app is stopped.
#'
#' @seealso [session_response()] and the article "The Banister model".
#'
#' @examples
#' if (interactive() && requireNamespace("shiny", quietly = TRUE)) {
#'   run_app()
#' }
#'
#' @export
run_app <- function(...) {
  if (!shiny_available()) {
    stop("run_app() needs the shiny package. Install it with install.packages(\"shiny\").",
         call. = FALSE)
  }
  app_dir <- system.file("app", package = "trainingmodels")
  if (!nzchar(app_dir)) {
    stop("The app directory was not found. Reinstall trainingmodels.",
         call. = FALSE)
  }
  shiny::runApp(app_dir, ...)
}

# Separate function so that tests can mock it.
shiny_available <- function() requireNamespace("shiny", quietly = TRUE)
