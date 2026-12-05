# 06b. County-level trends and fixed-effects event study
#
# Follows the professor's 12/03 feedback:
#   - plot each county separately instead of the group average
#   - check pre-trends with fixed effects (event study, estimated with lm())
#
# Input : data/clean/main_panel.csv (7 counties x 1,430 days)
# Output: figures/fig6_county_trends.png
#         figures/fig7_county_gap.png
#         figures/fig8_event_study.png
#         figures/table3_event_study.csv

library(tidyverse)

main_panel  <- read_csv("data/clean/main_panel.csv")
tpass_start <- ymd("2023-07-01")

# English county names for the figures (avoids missing Chinese fonts)
county_en <- c("基隆市" = "Keelung",  "桃園市" = "Taoyuan", "苗栗縣" = "Miaoli",
               "彰化縣" = "Changhua", "南投縣" = "Nantou",
               "臺北市" = "Taipei",   "新北市" = "New Taipei")

# Order panels: 5 treatment counties first, then 2 comparison counties
county_order <- c("Keelung", "Taoyuan", "Miaoli", "Changhua", "Nantou",
                  "Taipei", "New Taipei")

# ---- 1. Monthly rate for every county ----

county_monthly <- main_panel |>
  mutate(month = floor_date(date, "month")) |>
  group_by(county, main_group, month) |>
  summarise(rate = mean(moto_crash_rate_a1a2), .groups = "drop") |>
  mutate(county = factor(county_en[county], levels = county_order))

# verify: no county should be NA after renaming
count(county_monthly, county)

# comparison-group average, repeated in every panel as a grey reference line
comparison_avg <- county_monthly |>
  filter(main_group == "comparison") |>
  group_by(month) |>
  summarise(rate = mean(rate), .groups = "drop")

# verify: 7 counties x 47 months = 329 rows
dim(county_monthly)

# ---- 2. Figure 6: one panel per county ----

p_county <- ggplot(county_monthly, aes(month, rate)) +
  geom_line(data = comparison_avg, colour = "grey65", linewidth = 0.5) +
  geom_line(aes(colour = main_group), linewidth = 0.7) +
  geom_vline(xintercept = tpass_start, linetype = "dashed") +
  facet_wrap(~ county, ncol = 4) +
  scale_colour_manual(values = c(treatment = "#C2410C", comparison = "#1D4ED8")) +
  labs(
    title = "Monthly motorcycle casualty crash rate, by county",
    subtitle = "Grey line = comparison-group average (Taipei, New Taipei). Dashed line = TPASS (2023-07-01).",
    x = NULL, y = "Daily A1+A2 crashes per 100,000", colour = NULL
  ) +
  theme_minimal() +
  theme(legend.position = "bottom")

# ---- 3. Figure 7: gap = each treatment county minus comparison average ----

county_gap <- county_monthly |>
  filter(main_group == "treatment") |>
  left_join(rename(comparison_avg, comp_rate = rate), by = "month") |>
  mutate(gap = rate - comp_rate,
         period = if_else(month < tpass_start, "pre", "post"))

p_gap <- ggplot(county_gap, aes(month, gap)) +
  geom_hline(yintercept = 0, colour = "grey70") +
  geom_line(colour = "grey40", linewidth = 0.5) +
  geom_smooth(aes(group = period), method = "lm", se = FALSE,
              colour = "#C2410C", linewidth = 0.8) +
  geom_vline(xintercept = tpass_start, linetype = "dashed") +
  facet_wrap(~ county, ncol = 5) +
  labs(
    title = "Gap to comparison average, by treatment county",
    subtitle = "Orange = linear fit before and after TPASS",
    x = NULL, y = "Treatment county - comparison average"
  ) +
  theme_minimal()

# ---- 4. Event study with county and date fixed effects ----
# rel_q = quarters relative to 2023 Q3 (TPASS quarter = 0).
# Reference quarter = -1 (2023 Q2, the last quarter before TPASS).
# county FE absorb fixed differences between counties;
# date FE absorb anything common to all counties on a given day
# (season, holidays, COVID waves, the overall downward trend).

main_panel <- main_panel |>
  mutate(rel_q = (year(date) - 2023) * 4 + (quarter(date) - 3))

# es_q = one dummy per quarter, switched on only for treatment counties.
# Comparison counties and the reference quarter (-1) share the "ref" level,
# so each coefficient is the treatment-comparison difference in that quarter
# relative to 2023 Q2.
main_panel <- main_panel |>
  mutate(
    es_q = if_else(treatment_group == 1 & rel_q != -1,
                   paste0("q", rel_q), "ref"),
    es_q = relevel(factor(es_q), ref = "ref"),
    county_f = factor(county),
    date_f   = factor(date)
  )

model_es <- lm(
  moto_crash_rate_a1a2 ~ es_q +
    temp_c_filled + rain_mm_filled + work_closure + county_f + date_f,
  data = main_panel
)

ci <- confint(model_es)

es_table <- tibble(
  term     = names(coef(model_es)),
  estimate = coef(model_es),
  ci_low   = ci[, 1],
  ci_high  = ci[, 2]
) |>
  filter(str_detect(term, "^es_q")) |>
  mutate(rel_q = as.integer(str_remove(term, "es_qq"))) |>
  select(rel_q, estimate, ci_low, ci_high) |>
  add_row(rel_q = -1L, estimate = 0, ci_low = 0, ci_high = 0) |>
  arrange(rel_q)

es_table   # should have 16 rows (quarters -10 to 5)

# Note: confint() assumes independent days, so these intervals are too narrow
# (crashes on nearby days in the same county are correlated). Use the plot
# to judge the pattern of the coefficients, not their exact intervals.

# ---- 5. Figure 8: event-study plot ----

p_es <- ggplot(es_table, aes(rel_q, estimate)) +
  geom_hline(yintercept = 0, colour = "grey60") +
  geom_vline(xintercept = -0.5, linetype = "dashed") +
  geom_errorbar(aes(ymin = ci_low, ymax = ci_high), width = 0.2, colour = "grey45") +
  geom_point(size = 2.2, colour = "#C2410C") +
  scale_x_continuous(breaks = -10:5) +
  labs(
    title = "Event study: treatment - comparison, by quarter",
    subtitle = "County + date fixed effects, weather and closure controls. Ref. = 2023 Q2. Conventional 95% CI (too narrow).",
    x = "Quarters relative to TPASS (0 = 2023 Q3)",
    y = "Difference in daily crashes per 100,000"
  ) +
  theme_minimal()

# ---- 6. Export ----

ggsave("figures/fig6_county_trends.png", p_county, width = 11, height = 6, dpi = 300, bg = "white")
ggsave("figures/fig7_county_gap.png",   p_gap,    width = 12, height = 3.8, dpi = 300, bg = "white")
ggsave("figures/fig8_event_study.png",  p_es,     width = 9,  height = 5, dpi = 300, bg = "white")
write_csv(es_table, "figures/table3_event_study.csv")
