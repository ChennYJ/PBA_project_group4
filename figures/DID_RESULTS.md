# Preliminary DiD results

**Date:** 2026-11-30\
**Script:** [`R/07_did_regression.R`](../R/07_did_regression.R)

## 1. Baseline DiD (Chunks 2–3)

| Group      | Before | After |     Change |
|------------|-------:|------:|-----------:|
| Comparison |  2.625 | 2.460 |     −0.164 |
| Treatment  |  3.891 | 3.832 |     −0.059 |
| Gap        |  1.266 | 1.371 | **+0.105** |

DiD = Treatment change − Comparison change = +0.105. This matches the `did_main` coefficient from the baseline regression.

Both groups' crash rates declined, but the treatment group's rate declined less.

## 2. Adjusted DiD (Chunk 4)

|                                     | Baseline | Adjusted |
|-------------------------------------|---------:|---------:|
| DiD estimate                        |   +0.105 |   +0.091 |
| Temperature, rainfall, work closure |       No |      Yes |
| Observations                        |   10,010 |   10,010 |

One observation is one county-day. The outcome is A1+A2 motorcycle casualty crashes per 100,000 residents per day.

The estimate becomes slightly smaller after adding controls, but remains positive.

## 3. What should we keep in mind?

- The positive estimate does not mean crashes increased in the treatment group.
- The [pre-policy trend](PRETREND_RESULTS.md) shows that the gap was already increasing before TPASS. The DiD estimate may partly reflect this existing trend.
- The comparison counties also received TPASS, so this is a relative comparison, not TPASS versus no policy.

## 4. Next step

Learn and apply confidence intervals and bootstrap methods after the relevant class. For now, these numbers are preliminary point estimates, not causal conclusions.
