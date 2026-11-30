# Analysis panel and DiD variables

Companion notes for `R/05_build_analysis_panel.R`.

## Analysis panel before and after `mutate()`

Each row represents one county on one date (a county-day observation). The merged panel retains all ten counties for subsequent sensitivity analyses.

| Stage                                                   |   Rows | Columns |
|---------------------------------------------------------|-------:|--------:|
| After joining the five input tables (before `mutate()`) | 14,300 |      65 |
| After constructing the main DiD variables               | 14,300 |      67 |

### Before `mutate()`

The following are all 65 columns, grouped by their source table. Join keys are listed only once.

| Source | Columns |
|------------------------------------|------------------------------------|
| Crash panel (15) | `county`, `date`, `n_moto`, `n_moto_rush`, `n_moto_a1a2`, `n_moto_rush_a1a2`, `year`, `pop`, `group`, `post`, `treat`, `moto_crash_rate`, `moto_crash_rate_rush`, `moto_crash_rate_a1a2`, `moto_crash_rate_rush_a1a2` |
| Weather (19 additional) | `station_id`, `temp_c`, `temp_max_c`, `temp_min_c`, `rain_mm`, `rain_trace`, `wind_ms`, `temp_missing_hours`, `rain_missing_hours`, `station_id_alt`, `temp_c_alt`, `rain_mm_alt`, `temp_c_filled`, `rain_mm_filled`, `temp_filled_from_alt`, `rain_filled_from_alt`, `rain_any`, `rain_heavy`, `source.x` |
| Calendar (12 additional) | `wday`, `weekend`, `workday`, `makeup_workday`, `weekday_holiday`, `holiday_name`, `holiday_type`, `rush_day_workday`, `rush_day_monfri`, `dgpa_is_off`, `dgpa_note`, `source.y` |
| Closures (12 additional) | `work_closure`, `school_closure`, `closure_fullday`, `closure_timing`, `std_reached`, `partial_work_closure`, `partial_school_closure`, `partial_area`, `notice_source`, `dgpa_page_exists`, `source_url`, `notice_text` |
| Analysis groups (7 additional) | `main_group`, `early_launch_sensitivity_group`, `original_sample_group`, `first_tpass_date`, `regional_tpass_date`, `prior_integrated_pass_status`, `reason` |

`source.x` and `source.y` are the names assigned by `left_join()` to the weather and calendar columns that both started as `source`.

### After `mutate()`

All 65 existing columns remain, with two new columns appended:

| New column | Definition |
|------------------------------------|------------------------------------|
| `treatment_group` | 1 for the main treatment counties; 0 otherwise. |
| `did_main` | `treatment_group * post`; 1 only for treatment counties on or after July 1, 2023. |

The original `group` and `treat` columns describe the original ten-county design and remain available for diagnostics. Excluded counties also have `treatment_group = 0` in the merged panel, but are **not** comparison counties; filter to `main_group` equal to `treatment` or `comparison` before estimating the main model.

## Analysis datasets and their purposes

| Dataset | Counties | Rows | Columns | Purpose |
| --- | ---: | ---: | ---: | --- |
| `analysis_panel` | 10 | 14,300 | 67 | Complete merged dataset; retain for robustness checks and alternative sample specifications. (完整資料、Robustness checks)|
| `main_panel` | 7 | 10,010 | 67 | Main analysis sample for parallel-trends diagnostics and the headline DiD regressions. (Parallel trends、Main DiD regression)|

`main_panel` is a subset of `analysis_panel`, retaining the five treatment counties and two comparison counties. Both datasets cover 1,430 days per county. Tainan, Pingtung, and Kaohsiung remain in `analysis_panel` for alternative specifications but are excluded from `main_panel`. See [POLICY_GROUPS.md](POLICY_GROUPS.md) for the grouping rules and robustness checks. Alternative specifications must use their corresponding group definitions and timing rules rather than reusing `did_main` unchanged.

## How `did_main` relates to the DiD estimate

Illustrative example only (not observed crash rates):

| Group | Before (`post = 0`) | After (`post = 1`) | Difference |
|-----------------|-----------------|-----------------|--------------------:|
| Comparison (`treatment_group = 0`) | Crash rate = 8; `did_main = 0` | Crash rate = 6; `did_main = 0` | −2 |
| Treatment (`treatment_group = 1`) | Crash rate = 10; `did_main = 0` | Crash rate = 7; **`did_main = 1`** | −3 |
| Difference | +2 | +1 | **−1 (DiD estimate)** |

The comparison group's rate falls by 2. Under the parallel-trends assumption, the treatment group's expected rate without the differential policy change would be 10 − 2 = 8. Its observed rate is 7; the additional change is 7 − 8 = −1.

In the basic two-group, two-period regression:

``` r
lm(moto_crash_rate_a1a2 ~ treatment_group + post + did_main,
   data = main_panel)
```

**The DiD estimate is the regression coefficient of `did_main`.** The model uses all four cells, not only observations with `did_main = 1`. In the planned fixed-effects model, county and date fixed effects absorb the separate group and post indicators; `did_main` remains the coefficient of interest. Its causal interpretation depends on the identifying assumptions in `POLICY_GROUPS.md`.
