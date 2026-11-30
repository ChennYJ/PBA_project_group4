# ---- 1. Load and verify the main analysis dataset ----

library(tidyverse)

main_panel <- read_csv("data/clean/main_panel.csv")

dim(main_panel)
main_panel |>
  count(main_group, post, did_main)

# ---- 2. Estimate the baseline DiD model ----

model_baseline <- lm(
  moto_crash_rate_a1a2 ~ treatment_group + post + did_main,
  data = main_panel
)

summary(model_baseline)


# ---- 3. Verify the baseline DiD using group means ----

main_panel |>
  group_by(main_group, post) |>
  summarise(
    avg_rate = mean(moto_crash_rate_a1a2),
    .groups = "drop"
  ) |>
  pivot_wider(
    names_from = post,
    values_from = avg_rate,
    names_prefix = "post_"
  ) |>
  mutate(change = post_1 - post_0) |>
  select(main_group, change) |>
  pivot_wider(
    names_from = main_group,
    values_from = change
  ) |>
  mutate(DID = treatment - comparison)

# ---- 4. Estimate the covariate-adjusted DiD model ----

model_adjusted <- lm(
  moto_crash_rate_a1a2 ~ treatment_group + post + did_main +
    temp_c_filled + rain_mm_filled + work_closure,
  data = main_panel
)

summary(model_adjusted)