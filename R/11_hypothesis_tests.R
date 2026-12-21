# 11. Hypothesis tests: bootstrap p-values for the main estimates
#
# Promised in the First Analysis ("For the final report, we will add
# hypothesis tests"). Run from the project root.
#
#   H1 : DiD estimate, Models (3) and (4), full sample
#        -> same month draws as 08_bootstrap_ci.R (seed 2026), so the Model (3)
#           interval reproduces table5_bootstrap_ci.csv exactly
#   H2 : differential pre-policy trend, Treat x month, pre-period only,
#        county + date FE (a fixed-effects version of the 06 gap regression)
#   H1a: workday vs non-workday DiD (adds p-values to table7_workday.csv;
#        same draws as 10_workday.R, seed 2023)
#
# p-values are two-sided and come from the bootstrap distribution
# (see boot_p() in did_helpers.R).
#
# Output: figures/table8_hypothesis_tests.csv

source("R/did_helpers.R")
d <- read_panel()
B <- 999

# ---- H1: full-sample DiD, Models (3) and (4) ----
bl   <- did_blocks(d, d$moto_crash_rate_a1a2, d$did_main)
Wfs  <- draws_like_08(length(bl$months), B, seed = 2026)
pt   <- did_fit(rowSums(bl$A), bl)
bt   <- apply(bl$A %*% Wfs, 2, did_fit, bl = bl)      # 2 x B

# checks against earlier outputs
ref4 <- read.csv("figures/table4_did_point_estimates.csv")
stopifnot(max(abs(pt - ref4$did[3:4])) < 1e-8)
ref5 <- read.csv("figures/table5_bootstrap_ci.csv")
stopifnot(abs(quantile(bt["M3", ], .025) - ref5$ci_low)  < 1e-8,
          abs(quantile(bt["M3", ], .975) - ref5$ci_high) < 1e-8)

h1 <- rbind(
  cbind(hypothesis = "H1", test = "DiD, full sample", model = "M3",
        summarise_boot(pt["M3"], bt["M3", ])),
  cbind(hypothesis = "H1", test = "DiD, full sample", model = "M4",
        summarise_boot(pt["M4"], bt["M4", ])))

# ---- H2: differential pre-trend (pre-period only) ----
# Treat x months since Jan 2021. With county and date FE, the coefficient is
# the extra monthly change in the treatment counties' crash rate before TPASS.
# (Model 4 is not possible here: county trends would absorb this term.)
pre <- d[d$date < as.Date("2023-07-01"), ]
pre_trend <- pre$treatment_group *
  as.numeric(pre$date - as.Date("2021-01-01")) / (365.25 / 12)
bl2 <- did_blocks(pre, pre$moto_crash_rate_a1a2, pre_trend)
W2  <- draws_like_08(length(bl2$months), B, seed = 2026)
pt2 <- did_fit(rowSums(bl2$A), bl2, "M3")
bt2 <- apply(bl2$A %*% W2, 2, did_fit, bl = bl2, models = "M3")
h2 <- cbind(hypothesis = "H2",
            test = "Treat x month trend, pre-period (per month)",
            model = "M3", summarise_boot(pt2, bt2))

# ---- H1a: workday vs non-workday (same draws as 10_workday.R) ----
split_test <- function(flag, labels, definition) {
  a <- did_blocks(d[flag == 1, ], d$moto_crash_rate_a1a2[flag == 1],
                  d$did_main[flag == 1])
  b <- did_blocks(d[flag == 0, ], d$moto_crash_rate_a1a2[flag == 0],
                  d$did_main[flag == 0])
  stopifnot(identical(a$months, b$months))
  W  <- draws_like_10(length(a$months), B, seed = 2023)
  pa <- did_fit(rowSums(a$A), a); pb <- did_fit(rowSums(b$A), b)
  xa <- apply(a$A %*% W, 2, did_fit, bl = a)
  xb <- apply(b$A %*% W, 2, did_fit, bl = b)
  out <- NULL
  for (m in c("M3", "M4")) {
    out <- rbind(out,
      cbind(hypothesis = "H1a", test = paste(definition, labels[1]), model = m,
            summarise_boot(pa[m], xa[m, ])),
      cbind(hypothesis = "H1a", test = paste(definition, labels[2]), model = m,
            summarise_boot(pb[m], xb[m, ])),
      cbind(hypothesis = "H1a", test = paste(definition, "difference"), model = m,
            summarise_boot(pa[m] - pb[m], xa[m, ] - xb[m, ])))
  }
  out
}
h1a <- rbind(split_test(d$workday, c("workdays", "non-workdays"), "Calendar:"),
             split_test(1 - d$weekend, c("Mon-Fri", "Sat-Sun"), "Week:"))

# check: intervals match table7_workday.csv
ref7 <- read.csv("figures/table7_workday.csv")
stopifnot(max(abs(sort(ref7$low) - sort(h1a$ci_low))) < 1e-8,
          max(abs(sort(ref7$high) - sort(h1a$ci_high))) < 1e-8)

# ---- Save ----
out <- rbind(h1, h2, h1a)
rownames(out) <- NULL
print(transform(out, estimate = round(estimate, 4), boot_se = round(boot_se, 4),
                ci_low = round(ci_low, 4), ci_high = round(ci_high, 4),
                p_value = round(p_value, 3)))
write.csv(out, "figures/table8_hypothesis_tests.csv", row.names = FALSE)
