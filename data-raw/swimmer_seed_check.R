# R2 of the true model of swimmer_two_seasons with other seeds.
#
# The stored dataset uses seed 20250106, fixed before looking at any result.
# Its R2 is one realisation: this script rebuilds the dataset with the same
# true model and noise and eight other seeds (1 to 8), and prints the R2 and
# the residual SD of the true model for each. Run from the package root with
# the development version loaded:
#
#   devtools::load_all()
#   source("data-raw/swimmer_seed_check.R")

# make_swimmer_two_seasons() from the generating script, without saving.
exprs <- parse("data-raw/swimmer_two_seasons.R", keep.source = FALSE)
saves <- vapply(exprs, function(e) {
  is.call(e) && identical(deparse(e[[1L]]), "usethis::use_data")
}, logical(1))
script <- new.env()
for (e in exprs[!saves]) eval(e, script)

seed_check <- do.call(rbind, lapply(c(20250106, 1:8), function(seed) {
  data <- script$make_swimmer_two_seasons(seed)
  p <- attr(data, "truth")$parameters
  x <- trainingmodels::as_daily_load(data, date = "date", load = "load",
                                     performance = "performance")
  sim <- trainingmodels::simulate_banister(
    x, k1 = p[["k1"]], tau1 = p[["tau1"]], k2 = p[["k2"]],
    tau2 = p[["tau2"]], p0 = p[["p0"]]
  )
  tested <- !is.na(sim$observed)
  residual <- sim$observed[tested] - sim$predicted[tested]
  observed <- sim$observed[tested]
  data.frame(
    seed = seed,
    r_squared = 1 - sum(residual^2) / sum((observed - mean(observed))^2),
    residual_sd = stats::sd(residual)
  )
}))

print(seed_check, digits = 3, row.names = FALSE)
cat(sprintf("R2 from %.3f to %.3f across %d seeds.\n",
            min(seed_check$r_squared), max(seed_check$r_squared),
            nrow(seed_check)))
