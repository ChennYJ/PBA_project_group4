# 07b. DiD with fixed effects -> Milestone 4 headline table
#
# Same outcome and sample as 07_did_regression.R. Fixed effects are added
# with factor() inside lm(), so no extra package is needed.
#   (1) Baseline DiD                          = 07 chunk 2
#   (2) + weather and closure controls        = 07 chunk 4
#   (3) + county FE and date FE               <- main (headline) estimate
#   (4) + county-specific linear time trends  <- robustness for the pre-trend

library(tidyverse)

main_panel <- read_csv("data/clean/main_panel.csv") |>
  mutate(
    county_f = factor(county),
    date_f   = factor(date),
    years_since_start = as.numeric(date - min(date)) / 365.25
  )

# verify: 10,010 county-days, 7 counties, 1,430 dates
dim(main_panel)
n_distinct(main_panel$county)
n_distinct(main_panel$date)

# ---- 1. Four specifications ----

m1 <- lm(moto_crash_rate_a1a2 ~ treatment_group + post + did_main,
         data = main_panel)

m2 <- lm(moto_crash_rate_a1a2 ~ treatment_group + post + did_main +
           temp_c_filled + rain_mm_filled + work_closure,
         data = main_panel)

# county_f absorbs treatment_group; date_f absorbs post
# (and also season, holidays, COVID waves and the common downward trend)
m3 <- lm(moto_crash_rate_a1a2 ~ did_main +
           temp_c_filled + rain_mm_filled + work_closure +
           county_f + date_f,
         data = main_panel)

# county_f:years_since_start = a separate linear trend for each county.
# One trend is collinear with the date FE, so lm() reports it as NA; that is expected.
m4 <- lm(moto_crash_rate_a1a2 ~ did_main +
           temp_c_filled + rain_mm_filled + work_closure +
           county_f + date_f + county_f:years_since_start,
         data = main_panel)

# ---- 2. Point estimates ----

pre_mean_treat <- main_panel |>
  filter(treatment_group == 1, post == 0) |>
  summarise(m = mean(moto_crash_rate_a1a2)) |>
  pull(m)

pre_mean_treat   # 3.891: treatment-county mean before TPASS, for scale

point_estimates <- tibble(
  model = c("(1) Baseline",
            "(2) + Weather & closure",
            "(3) + County & date FE [main]",
            "(4) + County linear trends"),
  did   = c(coef(m1)[["did_main"]], coef(m2)[["did_main"]],
            coef(m3)[["did_main"]], coef(m4)[["did_main"]]),
  n_obs = c(nobs(m1), nobs(m2), nobs(m3), nobs(m4))
) |>
  mutate(pct_of_pre_mean = 100 * did / pre_mean_treat)

point_estimates

write_csv(point_estimates, "figures/table4_did_point_estimates.csv")
