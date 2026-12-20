# Run from the project root. Sensitivity of 07b point estimates, not CI bounds.
library(ggplot2)
panel <- read.csv("data/clean/main_panel.csv", encoding = "UTF-8")
panel$date <- as.Date(panel$date)
counties <- c("基隆市"="Keelung", "桃園市"="Taoyuan", "苗栗縣"="Miaoli",
              "彰化縣"="Changhua", "南投縣"="Nantou", "臺北市"="Taipei",
              "新北市"="New Taipei")
stopifnot(setequal(panel$county, names(counties)), nrow(panel) == 10010,
          all(panel$post == (panel$date >= as.Date("2023-07-01"))),
          all(panel$did_main == panel$treatment_group * panel$post))

estimate <- function(d, check, label) {
  # In a balanced panel, double demeaning projects out both fixed effects.
  stopifnot(all(table(d$county, d$date) == 1), length(unique(d$post)) == 2)
  within_fe <- function(z) z - ave(z, d$county) - ave(z, d$date) + mean(z)
  y <- within_fe(d$moto_crash_rate_a1a2)
  x <- with(d, cbind(did_main, temp_c_filled, rain_mm_filled, work_closure))
  x <- apply(x, 2, within_fe)
  # Drop one slope because the date effects absorb a common linear trend.
  years <- as.numeric(d$date - min(d$date)) / 365.25
  slopes <- model.matrix(~ 0 + factor(county), d)[, -1] * years
  x4 <- cbind(x, apply(slopes, 2, within_fe))
  did <- function(X) {
    fit <- lm.fit(X, y)
    stopifnot(fit$rank == ncol(X))
    unname(fit$coefficients[1])
  }
  data.frame(check, label, start = min(d$date), end = max(d$date),
             n_counties = length(unique(d$county)), n_obs = nrow(d),
             M3 = did(x), M4 = did(x4))
}

full <- estimate(panel, "reference", "Full sample")
ref <- read.csv("figures/table4_did_point_estimates.csv")
stopifnot(max(abs(c(full$M3, full$M4) - ref$did[3:4])) < 1e-8)
drops <- do.call(rbind, lapply(names(counties), function(i) {
  estimate(panel[panel$county != i, ], "leave_one_out", paste("Drop", counties[i]))
}))
window_fit <- function(start, label, end = "2024-11-30") {
  d <- panel[panel$date >= as.Date(start) & panel$date <= as.Date(end), ]
  stopifnot(nrow(d) == 7 * (as.numeric(as.Date(end) - as.Date(start)) + 1))
  estimate(d, "time_window", label)
}
windows <- rbind(window_fit("2022-01-01", "18 pre / 17 post"),
                 window_fit("2022-07-01", "12 pre / 17 post"),
                 window_fit("2022-07-01", "12 pre / 12 post", "2024-06-30"))
results <- rbind(full, drops, windows)
write.csv(results, "figures/table6_robustness.csv", row.names = FALSE)
print(results, row.names = FALSE)

plot_checks <- function(rows, title, subtitle, file) {
  long <- rbind(transform(rows, model = "M3: County and date FE", value = M3),
                transform(rows, model = "M4: FE + county trends", value = M4))
  long$y <- match(long$label, rev(rows$label)) +
    ifelse(startsWith(long$model, "M3"), 0.16, -0.16)
  p <- ggplot(long, aes(value, y, colour = model)) +
    geom_hline(yintercept = nrow(rows) - 0.5, colour = "grey75") +
    geom_vline(xintercept = 0, linetype = 2, colour = "grey40") +
    geom_point(size = 3) +
    geom_text(aes(label = sprintf("%+.3f", value)), nudge_x = ifelse(long$value < 0, -0.006, 0.006),
              hjust = ifelse(long$value < 0, 1, 0), size = 3.6, show.legend = FALSE) +
    scale_colour_manual(values = c("#006B78", "#AB461B")) +
    scale_y_continuous(breaks = seq_len(nrow(rows)), labels = rev(rows$label),
                       expand = expansion(add = 0.5)) +
    scale_x_continuous(expand = expansion(mult = c(.18, .18))) +
    labs(title = title, subtitle = subtitle, colour = NULL, y = NULL,
         x = "DiD estimate (motorcycle casualty crashes per 100,000 residents per day)",
         caption = "Point estimates only. Positive values indicate a smaller decline or larger increase relative to the comparison group.") +
    theme_minimal(base_size = 13) +
    theme(legend.position = "top", legend.justification = "left",
          panel.grid.minor = element_blank(), panel.grid.major.y = element_blank(),
          plot.title = element_text(face = "bold"), plot.caption = element_text(size = 9))
  ggsave(file, p, width = 10, height = 3 + 0.58 * nrow(rows), dpi = 300, bg = "white")
}
plot_checks(rbind(full, drops), "How much does each county influence the estimate?",
            "Each row below the full sample removes one county. Taipei and New Taipei are the comparison group.",
            "figures/fig10_leave_one_out.png")
full$label <- "30 pre / 17 post"
plot_checks(rbind(full, windows), "How much does the study period matter?",
            "Months before and after July 1, 2023. The first row uses the full sample.",
            "figures/fig11_time_windows.png")
