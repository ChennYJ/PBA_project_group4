# 12. Heterogeneity by time of day: rush hour vs other hours
#
# If TPASS worked by moving commuters off motorcycles, the effect should show
# up mainly in commuting hours. Run from the project root.
#
# Sample  : Monday-Friday workdays only (workday == 1 & weekend == 0), because
#           02_build_panel.R defines rush hour only for Mon-Fri. Weekday
#           holidays and make-up Saturdays are dropped.
# Rush    : hours 7, 8, 17, 18 (07:00-08:59 and 17:00-18:59), 4 hours
# Other   : the remaining 20 hours of the same day
# Outcome : A1+A2 motorcycle crashes per 100,000 residents PER HOUR, so the two
#           outcomes are on the same scale (rush rate / 4, other rate / 20).
#           Crashes with a missing hour are counted in "other hours".
#
# Each outcome gets its own Model (3) and Model (4). The difference between the
# two DiD estimates equals the triple-difference (DiD x rush hour) coefficient
# of a fully interacted stacked model. Bootstrap: calendar months, the SAME
# draws for both outcomes, so the difference has a valid interval.
#
# Output: figures/table9_rush_hour.csv, figures/fig13_rush_hour.png

library(ggplot2)
source("R/did_helpers.R")
d <- read_panel()
B <- 999

s <- d[d$workday == 1 & d$weekend == 0, ]
stopifnot(all(table(s$date, s$county) == 1))
rush  <- s$moto_crash_rate_rush_a1a2 / 4
other <- (s$moto_crash_rate_a1a2 - s$moto_crash_rate_rush_a1a2) / 20
stopifnot(all(other >= -1e-12))

a <- did_blocks(s, rush,  s$did_main)
b <- did_blocks(s, other, s$did_main)
W  <- draws_like_10(length(a$months), B, seed = 2023)
pa <- did_fit(rowSums(a$A), a);  pb <- did_fit(rowSums(b$A), b)
xa <- apply(a$A %*% W, 2, did_fit, bl = a)
xb <- apply(b$A %*% W, 2, did_fit, bl = b)

# pre-TPASS treatment-county means, to express estimates as % change
pre_t <- s$treatment_group == 1 & s$post == 0
pre_mean <- c(rush = mean(rush[pre_t]), other = mean(other[pre_t]))

out <- NULL
for (m in c("M3", "M4")) {
  out <- rbind(out,
    cbind(group = "Rush hours", model = m, summarise_boot(pa[m], xa[m, ]),
          pre_mean = pre_mean[["rush"]]),
    cbind(group = "Other hours", model = m, summarise_boot(pb[m], xb[m, ]),
          pre_mean = pre_mean[["other"]]),
    cbind(group = "Difference", model = m,
          summarise_boot(pa[m] - pb[m], xa[m, ] - xb[m, ]), pre_mean = NA))
}
out$pct_of_pre_mean <- 100 * out$estimate / out$pre_mean
out$n_days <- nrow(s) / 7
rownames(out) <- NULL
print(transform(out, estimate = round(estimate, 4), ci_low = round(ci_low, 4),
                ci_high = round(ci_high, 4), p_value = round(p_value, 3),
                pre_mean = round(pre_mean, 4), pct_of_pre_mean = round(pct_of_pre_mean, 1)))
write.csv(out, "figures/table9_rush_hour.csv", row.names = FALSE)

# ---- Figure ----
g <- out
g$group <- factor(g$group, levels = c("Difference", "Other hours", "Rush hours"))
p <- ggplot(g, aes(estimate, group, colour = model)) +
  geom_vline(xintercept = 0, linetype = 2, colour = "grey50") +
  geom_pointrange(aes(xmin = ci_low, xmax = ci_high),
                  position = position_dodge(.45), orientation = "y") +
  scale_colour_manual(values = c("#006B78", "#AB461B"),
                      labels = c("M3: County and date FE", "M4: FE + county trends")) +
  labs(title = "Motorcycle crash rates in rush hours and other hours",
       subtitle = "Mon-Fri workdays. Difference = rush-hour DiD minus other-hour DiD",
       x = "DiD estimate (casualty crashes per 100,000 residents per hour)",
       y = NULL, colour = NULL,
       caption = "Rush hours = 07:00-08:59 and 17:00-18:59. 95% percentile intervals from 999 paired calendar-month bootstrap draws.") +
  theme_minimal(base_size = 13) +
  theme(legend.position = "top", plot.title = element_text(face = "bold"))
ggsave("figures/fig13_rush_hour.png", p, width = 10, height = 5, dpi = 300, bg = "white")
