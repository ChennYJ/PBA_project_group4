# Did TPASS Reduce Motorcycle Crashes?

Group 4 (Fiona, Austine, Yoona) · ISS5066 PBA

## Research question

Did motorcycle casualty crash rates change more after the July 2023 TPASS rollout in counties without an identified prior integrated commuter pass than in Taipei and New Taipei, which have had the 1280 pass since 2018?

We use a difference-in-differences design on a county × day panel:

| Item | Detail |
| --- | --- |
| Period | 2021-01-01 to 2024-11-30 (911 days before TPASS, 519 after) |
| TPASS launch | 2023-07-01 |
| Main treatment (5) | Keelung, Taoyuan, Miaoli, Changhua, Nantou |
| Comparison (2) | Taipei, New Taipei (also received TPASS; not untreated) |
| Main exclusions | Tainan and Pingtung (early local TPASS); Kaohsiung (prior integrated pass and early TPASS); Taichung (unresolved January 2023 crash-data discontinuity and missing auxiliary data) |
| Main analysis size | 7 counties × 1,430 days = 10,010 rows before any additional exclusions |
| Existing source panel | 10 counties × 1,430 days = 14,300 rows; retain for sensitivity analyses |
| Main outcome | A1+A2 motorcycle-involved casualty crashes per 100,000 residents per day |

The analysis grouping is recorded in `data/reference/analysis_groups.csv`; the existing panel's `group` and `treat` columns still encode the original ten-county design. The analysis script should join the new groups and construct the DiD interaction for each specification. See [policy classification and sample rules](data/reference/POLICY_GROUPS.md).

## Repository structure

```
PBA_project_group4/
├── PBA_project_group4.Rproj   # Open this to start working in RStudio
├── README.md
├── .gitignore                 # Files Git should not upload
├── R/                         # R scripts, numbered in run order
├── data/
│   ├── raw/                   # Original A2 crash files (NOT on GitHub)
│   ├── intermediate/          # Temporary files made by scripts (NOT on GitHub)
│   ├── reference/             # Small lookup tables: population, holidays
│   └── clean/                 # Final analysis-ready panel
└── figures/                   # Plots exported by scripts
```

Team copy of raw data: [Google Drive link](https://drive.google.com/file/d/1C5hewHyO8lMKJNJ5IlIouVZTYwkZiucy/view?usp=sharing)
