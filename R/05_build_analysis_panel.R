# ---- 1. Load packages and read input datasets ----

library(tidyverse)

panel <- read_csv("data/clean/panel_daily.csv")
weather <- read_csv("data/clean/weather_daily.csv")
calendar <- read_csv("data/reference/calendar_2021_2024.csv")
closures <- read_csv("data/reference/closures_daily.csv")
groups <- read_csv("data/reference/analysis_groups.csv")

# ---- 2. Check dataset dimensions ----

dim(panel)
dim(weather)
dim(calendar)
dim(closures)
dim(groups)

# ---- 3. Verify the uniqueness of join keys ----

weather |>
  count(county, date) |>
  filter(n > 1)

panel |>
  count(county, date) |>
  filter(n > 1)

calendar |>
  count(date) |>
  filter(n > 1)

closures |>
  count(county, date) |>
  filter(n > 1)

groups |>
  count(county) |>
  filter(n > 1)

# ---- 4. Merge crash, weather, calendar, closure and policy group data ----

analysis_panel <- panel |>
  left_join(weather, by = c("county", "date")) |>
  left_join(calendar, by = "date") |>
  left_join(closures, by = c("county", "date")) |>
  left_join(groups, by = "county")
    
print(dim(analysis_panel))
print(nrow(analysis_panel) == nrow(panel))

# ---- 5. Construct the main DiD variables ----

analysis_panel <- analysis_panel |>
  mutate(
    # whether is treatment group
    treatment_group = as.integer(main_group == "treatment"),
    #
    did_main = treatment_group * post
  )

# verify new variables
analysis_panel |>
  count(main_group, treatment_group, post, did_main)

# ---- 6. Check missing values in key analysis variables ----

analysis_panel |>
  summarise(
    across(
      c(main_group, post, treatment_group, did_main,
        moto_crash_rate_a1a2,
        temp_c_filled, rain_mm_filled, work_closure),
      ~ sum(is.na(.x))
    )
  )

# ---- 7. Define the main analysis sample ----

main_panel <- analysis_panel |>
  filter(main_group %in% c("treatment", "comparison"))

# verify main sample
dim(main_panel)
main_panel |>
  count(main_group, county)


# ---- 8. Export analysis-ready datasets ----

write_csv(analysis_panel, "data/clean/analysis_panel.csv")
write_csv(main_panel, "data/clean/main_panel.csv")

# verify exported files
file.exists("data/clean/analysis_panel.csv")
file.exists("data/clean/main_panel.csv")