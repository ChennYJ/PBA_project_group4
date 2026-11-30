# Pre-policy trend diagnostics

**Date:** 2026-11-30\
**Script:** [`R/06_pretrend_check.R`](../R/06_pretrend_check.R)\
**Status:** Preliminary diagnostic, before estimating the main DiD model.

## 1. Purpose and sample

Assess whether the treatment and comparison counties had similar pre-policy crash-rate trajectories. Parallel trends concerns the changes that would have occurred without the differential policy exposure, not equality of baseline crash rates.

- Input: `data/clean/main_panel.csv` (10,010 county-day observations; five treatment and two comparison counties).
- Outcome: A1+A2 motorcycle-involved casualty crashes per 100,000 residents per day.
- Period: January 2021–November 2024 (47 months); common policy cutoff July 1, 2023.
- Monthly aggregation: unweighted mean of daily county-level rates within each group and month. The pre-policy diagnostic uses 30 monthly gaps (January 2021–June 2023).

## 2. Visual findings

### Figure 3. Monthly group-level trends

![Monthly crash rates by group](fig3_main_group_trends.png)

Both groups exhibit broadly similar short-term fluctuations, including a pronounced decline in mid-2021 and a subsequent recovery. The treatment group consistently has a higher crash rate. The gap is not constant, however, particularly toward late 2022 and early 2023.

### Figure 4. Monthly crash-rate gap

![Monthly crash-rate gap](fig4_monthly_gap.png)

The gap is calculated as the treatment group's monthly mean rate minus the comparison group's monthly mean rate. It fluctuates considerably and appears to increase during the pre-policy period.

| Pre-policy period | Months | Mean gap |
|-------------------|-------:|---------:|
| 2021              |     12 |     1.20 |
| 2022              |     12 |     1.30 |
| January–June 2023 |      6 |     1.32 |

### Figure 5. Pre-policy gap and fitted linear trend

![Pre-policy gap diagnostic](fig5_pretrend_diagnostic.png)

The fitted line slopes upward. The estimated gap rises from approximately 1.145 in January 2021 to 1.389 in June 2023, a difference of about 0.244 (roughly 21% of the fitted January 2021 gap).

## 3. Descriptive pretrend regression

The regression uses only pre-policy monthly gaps:

``` r
lm(gap ~ month_index, data = pre_gap)
```

`month_index` equals 1 for January 2021 and 30 for June 2023.

| Statistic                            |             Estimate |
|--------------------------------------|---------------------:|
| Intercept                            |             1.136265 |
| Monthly trend coefficient            |             0.008414 |
| Conventional OLS standard error      |             0.003743 |
| Conventional 95% confidence interval | [0.000747, 0.016081] |
| t statistic                          |                2.248 |
| Conventional p-value                 |               0.0326 |
| R-squared                            |               0.1529 |
| Monthly observations                 |                   30 |

The slope indicates an average fitted increase of 0.0084 daily crashes per 100,000 residents in the treatment–comparison gap per month. Although the monthly magnitude is small, the fitted change over 29 months is approximately 0.244. Its practical relevance should be assessed relative to the subsequent policy-effect estimate.

## 4. Interpretation and limitations

The rising pre-policy gap raises a concern about the parallel-trends assumption. The conventional OLS p-value is below 0.05, but it assumes independent residuals and does not account for possible serial correlation in monthly gaps. Moreover, this is a descriptive trend diagnostic rather than a definitive test of the counterfactual assumption. It does not establish causality or conclusively prove that parallel trends fail.

The comparison counties also received TPASS; consequently, any subsequent DiD estimate represents a differential change relative to these counties rather than a policy-versus-no-policy effect.

## 5. Next steps

- Retain the prespecified main sample and report the baseline and weather/closure-adjusted DiD estimates, with cautious causal interpretation. The initial OLS models are documented in [DID_RESULTS.md](DID_RESULTS.md); fixed effects remain a potential extension.
- Compare the magnitude of the estimated policy coefficient with the observed pre-policy trend.
- Further investigate county-level trends and a pre-policy event study; consider prespecified alternative windows or differential-trend sensitivity analyses without selecting specifications for significance.
- Account for within-county dependence and the small number of county clusters when evaluating uncertainty.

Related documentation: [study grouping rules](../data/reference/POLICY_GROUPS.md), [research limitations](../data/reference/RESEARCH_LIMITATIONS.md).
