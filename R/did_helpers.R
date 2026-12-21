# Shared helpers for 11_hypothesis_tests.R, 12_rush_hour.R, 13_robustness_extra.R
# (sourced by those scripts; not meant to be run on its own).
#
# Model (3): y ~ D + weather/closure + county FE + date FE
# Model (4): Model (3) + a linear time trend for each county
#
# How the estimates are computed (same idea as 10_workday.R):
#   1. Date FE are removed by subtracting the (weighted) mean of every variable
#      within each date. This works because each date always has all counties.
#   2. County dummies and county trends stay in the model as explicit columns.
#   3. For each calendar month we store X'WX (one "block"). A regression on any
#      bootstrap sample of months is then just the sum of the drawn blocks,
#      solved once. This gives the same coefficient as lm() with factor(county)
#      + factor(date), but takes seconds instead of minutes.
#
# Bootstrap: resample whole calendar months with replacement (as in 08 and 10).

controls <- c("temp_c_filled", "rain_mm_filled", "work_closure")

read_panel <- function(path = "data/clean/main_panel.csv") {
  d <- read.csv(path, encoding = "UTF-8")
  d$date <- as.Date(d$date)
  d <- d[order(d$county, d$date), ]
  stopifnot(nrow(d) == 10010, all(table(d$date, d$county) == 1))
  d
}

# Build the per-month blocks.
#   d : panel rows to use (every date must contain all counties)
#   y : outcome vector; D : treatment variable (e.g. did_main); w : weights
did_blocks <- function(d, y, D, w = rep(1, nrow(d))) {
  stopifnot(length(y) == nrow(d), length(D) == nrow(d), length(w) == nrow(d),
            all(table(d$date, d$county) == 1))
  C  <- model.matrix(~ factor(county), d)[, -1, drop = FALSE]
  Tr <- C * as.numeric(d$date - as.Date("2023-07-01")) / 365.25
  colnames(Tr) <- paste0("trend_", seq_len(ncol(Tr)))
  Z <- cbind(D = D, as.matrix(d[, controls]), C, Tr, y = y)
  # weighted within-date demeaning = removing date fixed effects
  Z <- apply(Z, 2, function(z) z - ave(z * w, d$date) / ave(w, d$date))
  month <- format(d$date, "%Y-%m")
  rows  <- split(seq_len(nrow(d)), month)      # sorted = chronological
  A <- sapply(rows, function(i) as.vector(crossprod(Z[i, ] * w[i], Z[i, ])))
  list(A = A, p = ncol(Z), k3 = 1 + length(controls) + ncol(C),
       k4 = ncol(Z) - 1, months = names(rows))
}

# Solve for the coefficient on D from summed blocks v.
did_fit <- function(v, bl, models = c("M3", "M4")) {
  A <- matrix(v, bl$p)
  one <- function(k) {
    keep <- seq_len(k)
    # a control (e.g. closure) can have no variation in a resample: drop it
    j <- keep[diag(A)[keep] > 1e-10 * max(diag(A)[keep])]
    stopifnot(j[1] == 1)
    solve(A[j, j], A[j, bl$p])[1]
  }
  k <- c(M3 = bl$k3, M4 = bl$k4)[models]
  sapply(k, one)
}

# Month draws. Each column = how many times each month is drawn.
draws_like_08 <- function(n_months, B, seed = 2026) {
  # 08_bootstrap_ci.R calls sample(months, n, replace = TRUE) once per draw;
  # sample.int() with the same seed gives the identical sequence.
  set.seed(seed)
  sapply(seq_len(B), function(b)
    tabulate(sample.int(n_months, n_months, replace = TRUE), nbins = n_months))
}

draws_like_10 <- function(n_months, B, seed = 2023) {
  set.seed(seed)
  replicate(B, tabulate(sample.int(n_months, n_months, replace = TRUE),
                        nbins = n_months))
}

# Two-sided bootstrap p-value for H0: coefficient = 0.
# It is the smallest alpha at which the percentile CI excludes 0, so p < 0.05
# exactly when the 95% percentile interval does not contain 0.
boot_p <- function(b) {
  b <- b[!is.na(b)]
  B <- length(b)
  min(1, 2 * min((1 + sum(b <= 0)) / (B + 1), (1 + sum(b >= 0)) / (B + 1)))
}

summarise_boot <- function(point, draws) {
  data.frame(estimate = point,
             boot_se  = sd(draws),
             ci_low   = unname(quantile(draws, 0.025)),
             ci_high  = unname(quantile(draws, 0.975)),
             p_value  = boot_p(draws),
             B        = length(draws))
}
