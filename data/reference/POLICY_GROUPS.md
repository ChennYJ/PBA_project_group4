# Policy classification and sample rules

Fixed for Milestone 4 before estimating any new regression results (2026-11-29).

## Policy history

`policy_history.csv` is an event-level reference table, not a county-day analysis table. The `county` and `scheme` values retain Chinese names; other fields are English.

| Field | Meaning |
| --- | --- |
| `is_tpass` | `yes` for a scheme or expansion under the 2023 TPASS program; `no` for an older policy. |
| `scheme_type` | `integrated_pass` for a fixed-price pass that includes multiple primary public transport services; `single_mode_pass` for one primary mode (bus or rail), even if it includes a bike discount; `fare_discount` for a pay-per-ride discount rather than a pass. |
| `coverage` | `local` for a city/county or local service area; `regional` for cross-county coverage or a cross-county transport corridor. |
| `event_action` | `launch` for a new scheme or distinct option; `expansion` for enlargement of an existing scheme. |
| `verified` | Evidence for the listed event; does not establish the absence of other earlier policies. |

An existing fare discount or single-mode pass alone is not a reason to exclude a county. `not_located` in the grouping file means no prior integrated pass has been identified in the available evidence, not proven absence.

## Prespecified comparisons

All use A1+A2 motorcycle-involved casualty crashes per 100,000 residents per day. The main window is 2021-01-01 through 2024-11-30 and the common regional rollout date is 2023-07-01.

| Specification | Treatment | Comparison | Timing |
| --- | --- | --- | --- |
| Main | Keelung, Taoyuan, Miaoli, Changhua, Nantou | Taipei, New Taipei | Full window; common July 1 cutoff |
| Early-launch sensitivity | Main plus Tainan and Pingtung | Same | Exclude May 31 through June 30, 2023 for all counties to avoid the early local launch transition |
| Legacy diagnostic | Original eight treatment counties, including Kaohsiung | Same | Exclude April 27 through June 30, 2023 for all counties; Kaohsiung already had an integrated pass, so this changes the policy contrast |
| Taichung extension | Conditional addition to a prespecified sample | Same | Only after verifying the crash-data discontinuity and extending population, weather, and closure tables |

Use the groups in `analysis_groups.csv`. Keep the source panel intact. The original ten-county full-window result may be shown separately as a diagnostic of the original proposal, but must not be described as a clean first-adoption contrast.

The comparison group also received TPASS. The estimate is a differential post-rollout change, not TPASS versus no policy. Parallel trends, spillovers, policy anticipation, later expansions and the limited number of county clusters remain important limitations. Do not select counties or windows based on their estimated effects or significance.
