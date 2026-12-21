# 13. Additional robustness checks (Section 4.5 of the outline)
#
# Run from the project root. Each check re-estimates Models (3) and (4) and
# adds a calendar-month block bootstrap interval and p-value (999 draws,
# seed 2026, as in 08). 09_robustness.R covers leave-one-county-out and
# alternative time windows; this script adds:
#
#   (a) Population-weighted: each county-day weighted by population, so the
#       estimate reflects the average resident rather than the average county
#   (b) A2 only: outcome = A2 motorcycle crashes per 100,000 (drops A1)
#   (c) County-specific dates: TPASS launched on 2023-07-01 everywhere, but
#       treatment counties got further local or regional passes later
#       (data/reference/policy_history.csv). Here each treatment county's post
#       period starts at its LAST 2023 pass launch or expansion:
#         Changhua, Nantou 2023-08-21 (railway added to the 699 local pass)
#         Taoyuan, Miaoli  2023-10-02 (Taoyuan-Hsinchu-Miaoli regional passes)
#         Keelung          2023-10-16 (Keelung local 288 pass)
#       Dates differ by at most 3.5 months, so the usual concern with
#       staggered two-way FE designs (Roth et al., 2023) should be small.
#   (d) Drop the transition: remove July-October 2023 for all counties, so
#       the post period starts after every 2023 pass was in place.
#
# Output: figures/table10_robustness_extra.csv, figures/fig14_robustness_extra.png

library(ggplot2)
source("R/did_helpers.R")
d <- read_panel()
B <- 999

run_check <- function(label, rows, y, D, w = NULL) {
  dd <- d[rows, ]
  if (is.null(w)) w <- rep(1, nrow(d))
  bl <- did_blocks(dd, y[rows], D[rows], w[rows])
  W  <- draws_like_08(length(bl$months), B, seed = 2026)
  pt <- did_fit(rowSums(bl$A), bl)
  bt <- apply(bl$A %*% W, 2, did_fit, bl = bl)
  rbind(cbind(check = label, model = "M3", summarise_boot(pt["M3"], bt["M3", ])),
        cbind(check = label, model = "M4", summarise_boot(pt["M4"], bt["M4", ])),
        make.row.names = FALSE) |>
    cbind(n_months = length(bl$months), n_obs = nrow(dd))
}

all_rows <- rep(TRUE, nrow(d))
y_main   <- d$moto_crash_rate_a1a2

# (c) county-specific post dates for the treatment counties
local_date <- c("彰化縣" = "2023-08-21", "南投縣" = "2023-08-21",
                "桃園市" = "2023-10-02", "苗栗縣" = "2023-10-02",
                "基隆市" = "2023-10-16")
stopifnot(setequal(names(local_date), unique(d$county[d$treatment_group == 1])))
d$post_local <- 0
tr <- d$treatment_group == 1
d$post_local[tr] <- as.numeric(d$date[tr] >= as.Date(local_date[d$county[tr]]))
did_local <- d$treatment_group * d$post_local

# (d) drop July-October 2023
keep_d <- !(d$date >= as.Date("2023-07-01") & d$date <= as.Date("2023-10-31"))

out <- rbind(
  run_check("Reference (full sample)",          all_rows, y_main, d$did_main),
  run_check("(a) Population-weighted",          all_rows, y_main, d$did_main, w = d$pop),
  run_check("(b) A2 crashes only",              all_rows, d$moto_crash_rate, d$did_main),
  run_check("(c) County-specific pass dates",   all_rows, y_main, did_local),
  run_check("(d) Drop Jul-Oct 2023 transition", keep_d,   y_main, d$did_main))

# checks: reference matches table4; weighted Model (3) matches lm()
ref4 <- read.csv("figures/table4_did_point_estimates.csv")
stopifnot(max(abs(out$estimate[1:2] - ref4$did[3:4])) < 1e-8)
lm_w <- lm(moto_crash_rate_a1a2 ~ did_main + temp_c_filled + rain_mm_filled +
             work_closure + factor(county) + factor(date), data = d, weights = pop)
stopifnot(abs(coef(lm_w)[["did_main"]] - out$estimate[3]) < 1e-8)

print(transform(out, estimate = round(estimate, 4), boot_se = round(boot_se, 4),
                ci_low = round(ci_low, 4), ci_high = round(ci_high, 4),
                p_value = round(p_value, 3)))
write.csv(out, "figures/table10_robustness_extra.csv", row.names = FALSE)

# ---- Figure ----
g <- out
g$check <- factor(g$check, levels = rev(unique(g$check)))
p <- ggplot(g, aes(estimate, check, colour = model)) +
  geom_vline(xintercept = 0, linetype = 2, colour = "grey50") +
  geom_pointrange(aes(xmin = ci_low, xmax = ci_high),
                  position = position_dodge(.5), orientation = "y") +
  scale_colour_manual(values = c("#006B78", "#AB461B"),
                      labels = c("M3: County and date FE", "M4: FE + county trends")) +
  labs(title = "Additional robustness checks",
       x = "DiD estimate (casualty crashes per 100,000 residents per day)",
       y = NULL, colour = NULL,
       caption = "95% percentile intervals from 999 calendar-month bootstrap draws.") +
  theme_minimal(base_size = 13) +
  theme(legend.position = "top", plot.title = element_text(face = "bold"))
ggsave("figures/fig14_robustness_extra.png", p, width = 10, height = 5.5, dpi = 300, bg = "white")
