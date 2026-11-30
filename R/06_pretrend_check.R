# ---- 1. Load the main analysis dataset ----

library(tidyverse)

main_panel <- read_csv("data/clean/main_panel.csv")
tpass_start <- ymd("2023-07-01")

# verify main analysis sample
dim(main_panel)

main_panel |>
  count(main_group, county)

# ---- 2. Aggregate daily crash rates by group and month ----

monthly <- main_panel |>
  mutate(month = floor_date(date, "month")) |>
  group_by(main_group, month) |>
  summarise(
    rate = mean(moto_crash_rate_a1a2), # average daily motorcycle crashes per 100,000 population
    .groups = "drop"
  )

# verify
dim(monthly)
head(monthly)


# ---- 3. Plot monthly crash rate trends by group ----

p_trends <- ggplot(monthly, aes(x = month, y = rate, color = main_group)) +
  geom_line(linewidth = 0.8) +
  geom_vline(
    xintercept = tpass_start,
    linetype = "dashed"
  ) +
  labs(
    title = "Monthly Motorcycle Casualty Crash Rates",
    x = "Month",
    y = "Daily crashes per 100,000 residents",
    color = "Group"
  ) +
  theme_minimal()

# ---- 4. Calculate the monthly gap between groups ----

monthly_gap <- monthly |>
  pivot_wider(
    names_from = main_group,
    values_from = rate
  ) |>
  mutate(gap = treatment - comparison)

p_gap <- ggplot(monthly_gap, aes(x = month, y = gap)) +
  geom_line(linewidth = 0.8) +
  geom_vline(
    xintercept = tpass_start,
    linetype = "dashed"
  ) +
  labs(
    title = "Monthly Crash Rate Gap Between Groups",
    x = "Month",
    y = "Treatment − Comparison"
  ) +
  theme_minimal()

# ---- 5. Examine the pre-policy gap trend ----

pre_gap <- monthly_gap |>
  filter(month < tpass_start)

p_pretrend <- ggplot(pre_gap, aes(x = month, y = gap)) +
  geom_line(linewidth = 0.8) +
  geom_smooth(method = "lm", se = TRUE) +
  labs(
    title = "Pre-policy Crash Rate Gap",
    x = "Month",
    y = "Treatment − Comparison"
  ) +
  theme_minimal()

# ---- 6. Estimate the linear trend in the pre-policy gap ----

pre_gap <- pre_gap |>
  mutate(month_index = row_number())

pretrend_model <- lm(
  gap ~ month_index,
  data = pre_gap
)

summary(pretrend_model)

# ---- 7. Export pretrend diagnostic figures ----

ggsave("figures/fig3_main_group_trends.png",
       plot = p_trends, width = 9, height = 5, dpi = 300)

ggsave("figures/fig4_monthly_gap.png",
       plot = p_gap, width = 9, height = 5, dpi = 300)

ggsave("figures/fig5_pretrend_diagnostic.png",
       plot = p_pretrend, width = 9, height = 5, dpi = 300)