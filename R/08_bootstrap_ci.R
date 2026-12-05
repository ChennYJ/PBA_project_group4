# 08. Bootstrap 95% confidence interval for the main DiD estimate
#
# Main model = model (3) in 07b:
#   crash rate ~ did_main + weather + closure + county FE + date FE
#
# Why resample whole months instead of single rows?
#   Crash rates on nearby days, and in different counties on the same day,
#   move together (weather, holidays, COVID waves). Resampling single rows
#   would treat them as independent and make the interval too narrow.
#   We therefore resample calendar MONTHS (47 blocks): each draw keeps all
#   7 counties and all days of that month together.
#   (Resampling counties is not an option: there are only 7.)
#
# Speed trick (same estimate as lm() with factor(county) + factor(date)):
#   every resampled panel is balanced (each date has all 7 counties), so the
#   county and date fixed effects can be removed by "two-way demeaning":
#   x - county mean - date mean + overall mean. Running lm() on the demeaned
#   variables gives exactly the same did_main coefficient, but much faster.
#
# Input : data/clean/main_panel.csv
# Output: figures/table5_bootstrap_ci.csv, figures/fig9_bootstrap_dist.png

library(tidyverse)

main_panel <- read_csv("data/clean/main_panel.csv") |>
  mutate(month = floor_date(date, "month"))

vars <- c("moto_crash_rate_a1a2", "did_main",
          "temp_c_filled", "rain_mm_filled", "work_closure")

# ---- 1. Function: DiD estimate with county + date FE ----

did_fe <- function(df) {
  demeaned <- df |>
    group_by(county) |>
    mutate(across(all_of(vars), \(x) x - mean(x))) |>   # remove county means
    group_by(date_id) |>
    mutate(across(all_of(vars), \(x) x - mean(x))) |>   # remove date means
    ungroup()

  fit <- lm(moto_crash_rate_a1a2 ~ 0 + did_main +
              temp_c_filled + rain_mm_filled + work_closure,
            data = demeaned)
  coef(fit)[["did_main"]]
}

# ---- 2. Check: on the original data this must equal model (3) in 07b ----

did_hat <- did_fe(main_panel |> mutate(date_id = as.character(date)))
did_hat

# ---- 3. Block bootstrap by calendar month ----

months <- unique(main_panel$month)
length(months)   # 47

one_draw <- function() {
  drawn <- sample(months, size = length(months), replace = TRUE)

  boot_df <- map2(drawn, seq_along(drawn), \(m, k)
    main_panel |>
      filter(month == m) |>
      mutate(date_id = paste(k, date))   # a month drawn twice counts as two different months
  ) |>
    list_rbind()

  did_fe(boot_df)
}

set.seed(2026)
B <- 999                                # takes a few minutes
boot_did <- map_dbl(1:B, \(b) one_draw(), .progress = TRUE)

# ---- 4. Percentile 95% CI ----

ci <- quantile(boot_did, c(0.025, 0.975), na.rm = TRUE)

boot_result <- tibble(
  model    = "(3) County & date FE [main]",
  did      = did_hat,
  boot_se  = sd(boot_did, na.rm = TRUE),
  ci_low   = ci[[1]],
  ci_high  = ci[[2]],
  B        = sum(!is.na(boot_did)),
  block    = "calendar month (47 blocks)"
)

boot_result

write_csv(boot_result, "figures/table5_bootstrap_ci.csv")

# ---- 5. Plot the bootstrap distribution ----

p_boot <- ggplot(tibble(did = boot_did), aes(did)) +
  geom_histogram(bins = 40, fill = "grey70", colour = "white") +
  geom_vline(xintercept = did_hat, colour = "#C2410C", linewidth = 0.8) +
  geom_vline(xintercept = ci, linetype = "dashed") +
  geom_vline(xintercept = 0, colour = "grey30") +
  labs(
    title = "Bootstrap distribution of the DiD estimate",
    subtitle = "999 resamples of calendar months. Orange = estimate; dashed = 95% percentile interval.",
    x = "DiD estimate (daily crashes per 100,000)", y = "Count"
  ) +
  theme_minimal()

ggsave("figures/fig9_bootstrap_dist.png", p_boot,
       width = 8, height = 4.5, dpi = 300, bg = "white")
