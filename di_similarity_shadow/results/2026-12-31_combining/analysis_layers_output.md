# Layered run: similarity, then + single-field rules, then + cross-field rules so far

Output of `python3 _scripts/analyse_layers.py` (31 Dec). Queries: `q5a_layers_figma_blizzard.sql`, `q5b_layers_bumble_uber.sql`, `q6_sim_x_layers_<name>.sql`. Raw results: `raw/q6_<name>_result.txt`. Uber is labelled sessions plus a 1/256 sample; Uber shares and High rates use the sample only.


### Figma 4 Nov

Sessions: 108,660. Genuine labels: 1,526. Fraud labels: 585.


Narrow net: flagged = Band D

| Step | Share of sessions flagged | High-risk rate of flagged | Genuine flagged (of 100) | Fraud flagged (of 100) |
|---|---:|---:|---:|---:|
| Today DI: below 63 | 41.5% | 7.5% | 52.4 | 53.7 |
| Today DI: dict 3 or lower | 5.0% | 11.3% | 8.7 | 6.5 |
| 1 Similarity | 3.5% | 9.9% | 2.7 | 5.0 |
| 2 + single-field | 3.5% | 10.5% | 2.7 | 5.0 |
| 3 + cross-field so far | 4.5% | 10.3% | 3.3 | 6.3 |

What each step adds (sessions flagged by this step that the step before did not flag):

| Step | Extra sessions | High-risk rate of the extra | Extra genuine | Extra fraud |
|---|---:|---:|---:|---:|
| 2 + single-field | 35 | 77.1% | 0 | 0 |
| 3 + cross-field so far | 1,140 | 9.4% | 9 | 8 |

Wider net: flagged = Band C or D

| Step | Share of sessions flagged | High-risk rate of flagged | Genuine flagged (of 100) | Fraud flagged (of 100) |
|---|---:|---:|---:|---:|
| 1 Similarity | 6.6% | 10.9% | 5.7 | 10.3 |
| 2 + single-field | 6.7% | 11.5% | 5.8 | 10.3 |
| 3 + cross-field so far | 7.6% | 10.9% | 7.7 | 12.0 |

What each step adds (sessions flagged by this step that the step before did not flag):

| Step | Extra sessions | High-risk rate of the extra | Extra genuine | Extra fraud |
|---|---:|---:|---:|---:|
| 2 + single-field | 85 | 57.6% | 1 | 0 |
| 3 + cross-field so far | 995 | 7.1% | 29 | 10 |

### Figma 6 Nov

Sessions: 91,613. Genuine labels: 1,187. Fraud labels: 638.


Narrow net: flagged = Band D

| Step | Share of sessions flagged | High-risk rate of flagged | Genuine flagged (of 100) | Fraud flagged (of 100) |
|---|---:|---:|---:|---:|
| Today DI: below 63 | 44.5% | 8.6% | 52.6 | 62.7 |
| Today DI: dict 3 or lower | 5.1% | 8.7% | 11.5 | 8.5 |
| 1 Similarity | 4.2% | 10.9% | 3.7 | 8.0 |
| 2 + single-field | 4.2% | 11.0% | 3.7 | 8.0 |
| 3 + cross-field so far | 5.4% | 10.2% | 4.1 | 9.6 |

What each step adds (sessions flagged by this step that the step before did not flag):

| Step | Extra sessions | High-risk rate of the extra | Extra genuine | Extra fraud |
|---|---:|---:|---:|---:|
| 2 + single-field | 7 | 71.4% | 0 | 0 |
| 3 + cross-field so far | 1,021 | 7.2% | 5 | 10 |

Wider net: flagged = Band C or D

| Step | Share of sessions flagged | High-risk rate of flagged | Genuine flagged (of 100) | Fraud flagged (of 100) |
|---|---:|---:|---:|---:|
| 1 Similarity | 8.3% | 12.2% | 7.2 | 19.9 |
| 2 + single-field | 8.4% | 12.6% | 7.2 | 20.1 |
| 3 + cross-field so far | 9.3% | 11.9% | 8.2 | 20.8 |

What each step adds (sessions flagged by this step that the step before did not flag):

| Step | Extra sessions | High-risk rate of the extra | Extra genuine | Extra fraud |
|---|---:|---:|---:|---:|
| 2 + single-field | 48 | 70.8% | 0 | 1 |
| 3 + cross-field so far | 808 | 5.9% | 12 | 5 |

### Figma 10 Nov

Sessions: 109,724. Genuine labels: 1,557. Fraud labels: 816.


Narrow net: flagged = Band D

| Step | Share of sessions flagged | High-risk rate of flagged | Genuine flagged (of 100) | Fraud flagged (of 100) |
|---|---:|---:|---:|---:|
| Today DI: below 63 | 47.9% | 8.5% | 60.7 | 69.6 |
| Today DI: dict 3 or lower | 5.2% | 8.4% | 8.5 | 8.6 |
| 1 Similarity | 4.0% | 8.2% | 4.6 | 6.7 |
| 2 + single-field | 4.1% | 8.4% | 4.6 | 6.7 |
| 3 + cross-field so far | 5.2% | 8.0% | 5.0 | 9.6 |

What each step adds (sessions flagged by this step that the step before did not flag):

| Step | Extra sessions | High-risk rate of the extra | Extra genuine | Extra fraud |
|---|---:|---:|---:|---:|
| 2 + single-field | 10 | 90.0% | 1 | 0 |
| 3 + cross-field so far | 1,214 | 6.7% | 6 | 23 |

Wider net: flagged = Band C or D

| Step | Share of sessions flagged | High-risk rate of flagged | Genuine flagged (of 100) | Fraud flagged (of 100) |
|---|---:|---:|---:|---:|
| 1 Similarity | 8.5% | 10.8% | 9.2 | 14.1 |
| 2 + single-field | 8.6% | 11.5% | 9.2 | 14.1 |
| 3 + cross-field so far | 9.6% | 10.8% | 10.3 | 16.5 |

What each step adds (sessions flagged by this step that the step before did not flag):

| Step | Extra sessions | High-risk rate of the extra | Extra genuine | Extra fraud |
|---|---:|---:|---:|---:|
| 2 + single-field | 101 | 79.2% | 1 | 0 |
| 3 + cross-field so far | 1,084 | 4.8% | 17 | 20 |

### Figma 13 Nov

Sessions: 91,193. Genuine labels: 921. Fraud labels: 667.


Narrow net: flagged = Band D

| Step | Share of sessions flagged | High-risk rate of flagged | Genuine flagged (of 100) | Fraud flagged (of 100) |
|---|---:|---:|---:|---:|
| Today DI: below 63 | 47.0% | 8.7% | 57.5 | 66.3 |
| Today DI: dict 3 or lower | 6.0% | 7.4% | 8.9 | 12.1 |
| 1 Similarity | 4.5% | 9.7% | 3.5 | 9.3 |
| 2 + single-field | 4.5% | 10.1% | 3.5 | 9.7 |
| 3 + cross-field so far | 5.5% | 9.3% | 3.9 | 12.0 |

What each step adds (sessions flagged by this step that the step before did not flag):

| Step | Extra sessions | High-risk rate of the extra | Extra genuine | Extra fraud |
|---|---:|---:|---:|---:|
| 2 + single-field | 21 | 76.2% | 0 | 3 |
| 3 + cross-field so far | 961 | 6.1% | 4 | 15 |

Wider net: flagged = Band C or D

| Step | Share of sessions flagged | High-risk rate of flagged | Genuine flagged (of 100) | Fraud flagged (of 100) |
|---|---:|---:|---:|---:|
| 1 Similarity | 8.8% | 13.0% | 6.5 | 18.9 |
| 2 + single-field | 8.9% | 13.1% | 6.5 | 18.9 |
| 3 + cross-field so far | 9.6% | 12.4% | 7.7 | 20.1 |

What each step adds (sessions flagged by this step that the step before did not flag):

| Step | Extra sessions | High-risk rate of the extra | Extra genuine | Extra fraud |
|---|---:|---:|---:|---:|
| 2 + single-field | 25 | 24.0% | 0 | 0 |
| 3 + cross-field so far | 700 | 4.3% | 11 | 8 |

### Figma 17 Nov

Sessions: 115,628. Genuine labels: 1,573. Fraud labels: 621.


Narrow net: flagged = Band D

| Step | Share of sessions flagged | High-risk rate of flagged | Genuine flagged (of 100) | Fraud flagged (of 100) |
|---|---:|---:|---:|---:|
| Today DI: below 63 | 43.8% | 8.9% | 53.7 | 55.4 |
| Today DI: dict 3 or lower | 5.8% | 8.2% | 10.0 | 6.6 |
| 1 Similarity | 4.3% | 11.6% | 3.8 | 7.4 |
| 2 + single-field | 4.3% | 11.7% | 3.8 | 7.4 |
| 3 + cross-field so far | 5.4% | 10.4% | 4.0 | 10.0 |

What each step adds (sessions flagged by this step that the step before did not flag):

| Step | Extra sessions | High-risk rate of the extra | Extra genuine | Extra fraud |
|---|---:|---:|---:|---:|
| 2 + single-field | 13 | 38.5% | 0 | 0 |
| 3 + cross-field so far | 1,166 | 4.7% | 4 | 16 |

Wider net: flagged = Band C or D

| Step | Share of sessions flagged | High-risk rate of flagged | Genuine flagged (of 100) | Fraud flagged (of 100) |
|---|---:|---:|---:|---:|
| 1 Similarity | 8.1% | 13.1% | 7.9 | 17.1 |
| 2 + single-field | 8.1% | 13.2% | 7.9 | 17.1 |
| 3 + cross-field so far | 9.0% | 12.4% | 9.4 | 19.3 |

What each step adds (sessions flagged by this step that the step before did not flag):

| Step | Extra sessions | High-risk rate of the extra | Extra genuine | Extra fraud |
|---|---:|---:|---:|---:|
| 2 + single-field | 46 | 41.3% | 0 | 0 |
| 3 + cross-field so far | 995 | 4.5% | 23 | 14 |

### Blizzard 9 Nov

Sessions: 73,502. Genuine labels: 0. Fraud labels: 3,716.


Narrow net: flagged = Band D

| Step | Share of sessions flagged | High-risk rate of flagged | Genuine flagged (of 100) | Fraud flagged (of 100) |
|---|---:|---:|---:|---:|
| Today DI: below 63 | 68.2% | 55.3% | n/a | 91.8 |
| Today DI: dict 3 or lower | 10.3% | 66.3% | n/a | 8.1 |
| 1 Similarity | 34.1% | 84.2% | n/a | 10.9 |
| 2 + single-field | 34.3% | 83.6% | n/a | 10.9 |
| 3 + cross-field so far | 35.8% | 81.7% | n/a | 11.8 |

What each step adds (sessions flagged by this step that the step before did not flag):

| Step | Extra sessions | High-risk rate of the extra | Extra genuine | Extra fraud |
|---|---:|---:|---:|---:|
| 2 + single-field | 188 | 3.2% | 0 | 0 |
| 3 + cross-field so far | 1,099 | 37.6% | 0 | 34 |

Wider net: flagged = Band C or D

| Step | Share of sessions flagged | High-risk rate of flagged | Genuine flagged (of 100) | Fraud flagged (of 100) |
|---|---:|---:|---:|---:|
| 1 Similarity | 40.5% | 77.7% | n/a | 15.7 |
| 2 + single-field | 41.1% | 76.6% | n/a | 16.1 |
| 3 + cross-field so far | 41.2% | 76.5% | n/a | 16.1 |

What each step adds (sessions flagged by this step that the step before did not flag):

| Step | Extra sessions | High-risk rate of the extra | Extra genuine | Extra fraud |
|---|---:|---:|---:|---:|
| 2 + single-field | 441 | 5.9% | 0 | 13 |
| 3 + cross-field so far | 54 | 37.0% | 0 | 1 |

### Bumble SMS Mobile 10 Nov

Sessions: 359,414. Genuine labels: 0. Fraud labels: 6,095.


Narrow net: flagged = Band D

| Step | Share of sessions flagged | High-risk rate of flagged | Genuine flagged (of 100) | Fraud flagged (of 100) |
|---|---:|---:|---:|---:|
| Today DI: below 63 | 6.9% | 36.3% | n/a | 16.8 |
| Today DI: dict 3 or lower | 1.3% | 57.6% | n/a | 4.1 |
| 1 Similarity | 1.7% | 55.2% | n/a | 7.3 |
| 2 + single-field | 1.7% | 55.2% | n/a | 7.3 |
| 3 + cross-field so far | 5.4% | 86.0% | n/a | 7.3 |

What each step adds (sessions flagged by this step that the step before did not flag):

| Step | Extra sessions | High-risk rate of the extra | Extra genuine | Extra fraud |
|---|---:|---:|---:|---:|
| 2 + single-field | 0 | n/a | 0 | 0 |
| 3 + cross-field so far | 13,325 | 99.7% | 0 | 2 |

Wider net: flagged = Band C or D

| Step | Share of sessions flagged | High-risk rate of flagged | Genuine flagged (of 100) | Fraud flagged (of 100) |
|---|---:|---:|---:|---:|
| 1 Similarity | 1.8% | 54.1% | n/a | 8.2 |
| 2 + single-field | 5.5% | 84.6% | n/a | 8.2 |
| 3 + cross-field so far | 5.6% | 84.1% | n/a | 8.8 |

What each step adds (sessions flagged by this step that the step before did not flag):

| Step | Extra sessions | High-risk rate of the extra | Extra genuine | Extra fraud |
|---|---:|---:|---:|---:|
| 2 + single-field | 13,317 | 99.7% | 0 | 0 |
| 3 + cross-field so far | 148 | 10.8% | 0 | 41 |

### Uber SMS 10 Nov

Scored sessions (unlabelled sample, 1/256): 55,567. Genuine labels: 1,199. Fraud labels: 0.


Narrow net: flagged = Band D

| Step | Share of sessions flagged | High-risk rate of flagged | Genuine flagged (of 100) | Fraud flagged (of 100) |
|---|---:|---:|---:|---:|
| Today DI: below 63 | 58.5% | 28.6% | 66.8 | n/a |
| Today DI: dict 3 or lower | 19.3% | 47.3% | 35.4 | n/a |
| 1 Similarity | 10.8% | 34.0% | 11.3 | n/a |
| 2 + single-field | 11.3% | 36.8% | 11.6 | n/a |
| 3 + cross-field so far | 17.2% | 44.1% | 12.8 | n/a |

What each step adds (sessions flagged by this step that the step before did not flag):

| Step | Extra sessions | High-risk rate of the extra | Extra genuine | Extra fraud |
|---|---:|---:|---:|---:|
| 2 + single-field | 308 | 90.3% | 4 | 0 |
| 3 + cross-field so far | 3,252 | 58.2% | 14 | 0 |

Wider net: flagged = Band C or D

| Step | Share of sessions flagged | High-risk rate of flagged | Genuine flagged (of 100) | Fraud flagged (of 100) |
|---|---:|---:|---:|---:|
| 1 Similarity | 28.6% | 29.8% | 17.5 | n/a |
| 2 + single-field | 29.3% | 31.2% | 17.5 | n/a |
| 3 + cross-field so far | 34.0% | 37.8% | 19.3 | n/a |

What each step adds (sessions flagged by this step that the step before did not flag):

| Step | Extra sessions | High-risk rate of the extra | Extra genuine | Extra fraud |
|---|---:|---:|---:|---:|
| 2 + single-field | 440 | 83.9% | 0 | 0 |
| 3 + cross-field so far | 2,572 | 79.4% | 22 | 0 |

### Figma, 5 days pooled


Narrow net (Band D)

| Step | Share flagged | High-risk rate | Genuine flagged (of 100) | Fraud flagged (of 100) | Fraud ÷ genuine |
|---|---:|---:|---:|---:|---:|
| Today DI: below 63 | 44.8% | 8.4% | 55.3 | 62.2 | 1.1 |
| Today DI: dict 3 or lower | 5.4% | 8.8% | 9.5 | 8.5 | 0.9 |
| 1 Similarity | 4.1% | 10.1% | 3.7 | 7.3 | 2.0 |
| 2 + single-field | 4.1% | 10.4% | 3.7 | 7.4 | 2.0 |
| 3 + cross-field so far | 5.2% | 9.6% | 4.1 | 9.6 | 2.3 |

Wider net (Band C or D)

| Step | Share flagged | High-risk rate | Genuine flagged (of 100) | Fraud flagged (of 100) | Fraud ÷ genuine |
|---|---:|---:|---:|---:|---:|
| 1 Similarity | 8.0% | 12.0% | 7.4 | 16.1 | 2.2 |
| 2 + single-field | 8.1% | 12.4% | 7.4 | 16.1 | 2.2 |
| 3 + cross-field so far | 9.0% | 11.7% | 8.8 | 17.8 | 2.0 |
