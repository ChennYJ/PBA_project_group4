# Pre-policy county background data

Source audit and normalization of the four files added in commit `8363e28` (2026-11-30).

## Source inventory and renamed files

Original source documents remain byte-for-byte unchanged. Only their filenames were changed; normalized, English-schema tables are stored together in `data/reference/county_background/`. Raw source files are grouped separately in `data/raw/county_background/`. Official Chinese geographic names are retained for joins with the crash panel. The raw background directory is explicitly allowed by `.gitignore`.

| Topic | Original filename | Renamed source | Scope / status |
| --- | --- | --- | --- |
| Population and age | `縣市人口數按性別及年齡-111年.xls` | `data/raw/county_background/population_by_age_sex_2022.xls` | 12 monthly sheets in 2022; December selected for the baseline. |
| Land area and density | `鄉鎮土地面積及人口密度(97).xls` | `data/raw/county_background/land_area_population_density_annual.xls` | Workbook contains multiple years, including ROC 111 (2022); county summary selected, not an average of township densities. |
| Vehicle ownership | `1110007_2109395077.xlsx` | `data/raw/county_background/registered_motor_vehicles_2022_end.xlsx` | December 2022 registered vehicles by administrative area; ten study counties plus national totals in the source. |
| Transport mode use | `AG100010r.pdf` | `data/raw/county_background/national_travel_survey_2022_report.pdf` | Ministry of Transportation and Communications, 2022 National Travel Survey summary and statistical appendix, April 2023. |

## Why use 2022 as the baseline?

2022 is the latest complete calendar year before the 2023 TPASS rollout. End-of-year population, vehicle stocks and the 2022 travel survey describe pre-policy differences between counties without incorporating post-policy behavior. The baseline is a fixed contextual snapshot, not a replacement for annual population denominators or time-varying daily controls. Time-invariant baseline characteristics are absorbed by county fixed effects; they may support descriptive comparisons or prespecified exploratory effect-modification analyses.

## Normalized datasets

| File (in `data/reference/county_background/`) | Observation unit | Rows | English fields |
| --- | --- | ---: | --- |
| `population_by_age_sex_2022_end.csv` | County × sex category × single age | 6,666 | `county`, `date`, `sex`, `age`, `population` |
| `land_area_population_density_2022_end.csv` | County | 22 | `county`, `pop_2022_end`, `area_km2`, `density_pre` |
| `registered_motor_vehicles_2022_end.csv` | County | 10 | `county`, `total_motor_vehicles`, `passenger_cars`, `motorcycles` |
| `transport_mode_shares_2022.csv` | County | 22 | `county`, `year`, `public_transport_share_pct`, `motorcycle_share_pct`, `definition` |

### Processing decisions

- Population: use sheet `12`; remove formatting spaces from county names; exclude national and provincial aggregates; retain single-year ages 0–99 and 100+, and distinguish `all`, `male`, and `female`. Do not add the `all` category to the sex-specific counts. The original 12 monthly sheets are still available in the raw workbook.
- Land area: use sheet `111` and its county summary rows only. Later sections repeat the county labels above township details. Units are square kilometres and residents per square kilometre. County totals reconcile with the December age data, and density reconciles with population divided by area.
- Vehicles: use `Sheet1`, the December-end row. The annual-end and December-end figures are identical; do not double count. Reshape the repeated county columns under total vehicles, passenger cars and motorcycles to one row per county. National totals and blank sheets are not included in the county-level output. The source does not provide Taichung or the remaining non-study counties.
- Transport mode use: manually transcribe the 22 county rows from Appendix Table 4, PDF pages 38 and 40 (printed appendix pages 13 and 15), using the public transport total and motorcycle column respectively. Both measures use the same transport-stage denominator, not the main-mode denominator. Values are percentage points on a 0–100 scale (e.g. 28.7 means 28.7%). The survey covers weekday trips by people aged 15+ who went out; trips below 500 metres are excluded. These are survey estimates, not vehicle registrations or service supply. Source: <https://srda.sinica.edu.tw/search/metadata/detail/AG100010>.

The three spreadsheet-derived tables can be rebuilt with `Rscript R/04d_prepare_background.R` from the project root (requires `tidyverse` and `readxl`). The transport-mode CSV is a manually transcribed reference table.

## Data coverage and next steps

| Task | Current coverage |
| --- | --- |
| Population, age, density | Source data prepared; age-group shares can be calculated from the single-age table. |
| Motorcycle ownership | Source data prepared for the ten original study counties; motorcycle ownership per thousand residents can be calculated using December population. |
| Transport mode use | Comparable 2022 public transport and motorcycle shares extracted for all 22 counties. |
| Public transport supply | Not covered by these four files. Operating frequency or vehicle-kilometres still require separate data. |
| Cross-county commuting | Not covered by these four files. The 2020 Population and Housing Census provides counts and rates by county of residence; see the [census tables](https://www.stat.gov.tw/News_Content.aspx?n=2755&s=230160) and [official census report](https://ws.dgbas.gov.tw/001/Upload/463/relfile/11064/230649/0b703c3e-23af-471f-a1f6-555315ca0ce2.pdf). This measures baseline commuting potential, not whether a particular crash involved a cross-county trip. |

These are pre-policy contextual data, not inputs required for the current Milestone 4 main regression. No changes were made to `analysis_panel.csv` or `main_panel.csv`, and the existing annual population denominators were not replaced.
