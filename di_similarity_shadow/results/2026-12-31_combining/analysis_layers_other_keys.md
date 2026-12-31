# Layered run on keys without full truth data (AT&T, Adobe, Air Canada, GitLab), 1 Dec 2026

Output of `python3 _scripts/analyse_layers2.py`. Queries: `q8a_layers_att_adobe.sql` (stored result 01c96ecd-0104-9f42-0011-84cf33e33d56, 361,756 sessions), `q8b_layers_aircanada_gitlab.sql` (01c96ecf-0104-9f42-0011-84cf33e38b5a, 292,797), `q9_sim_x_layers_<name>.sql`. Raw: `raw/q9_<name>_result.txt`.

False-positive sample: sessions with `is_fp = 1` in Athena `arkoselabs.risk_band_assessments` on 1 Dec (challenged although the risk model scored them below its threshold), sampled by a session-id digit (AT&T 2/1000, Adobe 1/100, Air Canada 2/10, GitLab 1/10) and carried into Snowflake as a stored list (query 01c96ecb-0104-9f42-0011-84cf33e32852, 827 ids). The id list itself is not committed. AT&T and Adobe sessions are a 1/10 sample by the same digit; the AT&T whitelist is sampled 1/16, Adobe 1/4.

### AT&T Consumer Login Web K3, 1 Dec (1/10 sample)
Sessions: 273,191. High risk: 17.7%. Challenged: 90,548 (33.1%). In the false-positive sample: 190. TD genuine labels: 0. TD fraud labels: 0.

Narrow net: flagged = Band D (field verdict Bad)

| Step | Share of sessions flagged | High-risk rate of flagged | Challenged rate of flagged | Verified rate of flagged | False-positive sample flagged (of 100) |
|---|---:|---:|---:|---:|---:|
| Today DI: below 63 | 29.5% | 43.7% | 57.4% | 40.5% | 20.0 (38 of 190) |
| Today DI: dict 3 or lower | 2.2% | 35.4% | 48.3% | 58.6% | 1.6 (3 of 190) |
| 1 Similarity | 3.2% | 27.9% | 42.1% | 53.7% | 3.7 (7 of 190) |
| 2 + single-field | 3.2% | 28.0% | 42.1% | 53.6% | 3.7 (7 of 190) |
| 3 + cross-field so far | 3.8% | 31.5% | 44.5% | 51.1% | 3.7 (7 of 190) |

What each step adds:

| Step | Extra sessions | High-risk rate of the extra | Challenged rate of the extra | Extra false-positive-sample sessions |
|---|---:|---:|---:|---:|
| 2 + single-field | 17 | 70.6% | 70.6% | 0 |
| 3 + cross-field so far | 1,496 | 51.6% | 58.6% | 0 |

Wider net: flagged = Band C or D (field verdict Bad or Strong)

| Step | Share of sessions flagged | High-risk rate of flagged | Challenged rate of flagged | Verified rate of flagged | False-positive sample flagged (of 100) |
|---|---:|---:|---:|---:|---:|
| 1 Similarity | 5.5% | 38.4% | 51.2% | 45.7% | 5.3 (10 of 190) |
| 2 + single-field | 5.5% | 38.4% | 51.1% | 45.8% | 5.3 (10 of 190) |
| 3 + cross-field so far | 5.8% | 37.9% | 50.4% | 46.2% | 5.3 (10 of 190) |

What each step adds:

| Step | Extra sessions | High-risk rate of the extra | Challenged rate of the extra | Extra false-positive-sample sessions |
|---|---:|---:|---:|---:|
| 2 + single-field | 40 | 30.0% | 32.5% | 0 |
| 3 + cross-field so far | 683 | 26.8% | 33.2% | 0 |

### Adobe Sign Up K2, 1 Dec (1/10 sample)
Sessions: 88,565. High risk: 42.8%. Challenged: 46,737 (52.8%). In the false-positive sample: 209. TD genuine labels: 0. TD fraud labels: 0.

Narrow net: flagged = Band D (field verdict Bad)

| Step | Share of sessions flagged | High-risk rate of flagged | Challenged rate of flagged | Verified rate of flagged | False-positive sample flagged (of 100) |
|---|---:|---:|---:|---:|---:|
| Today DI: below 63 | 60.8% | 63.9% | 72.0% | 34.5% | 40.2 (84 of 209) |
| Today DI: dict 3 or lower | 11.6% | 80.6% | 85.3% | 19.5% | 3.8 (8 of 209) |
| 1 Similarity | 16.0% | 84.0% | 86.7% | 16.2% | 9.6 (20 of 209) |
| 2 + single-field | 16.5% | 83.3% | 86.1% | 16.8% | 9.6 (20 of 209) |
| 3 + cross-field so far | 17.3% | 83.5% | 86.2% | 16.7% | 10.5 (22 of 209) |

What each step adds:

| Step | Extra sessions | High-risk rate of the extra | Challenged rate of the extra | Extra false-positive-sample sessions |
|---|---:|---:|---:|---:|
| 2 + single-field | 368 | 58.7% | 61.7% | 0 |
| 3 + cross-field so far | 761 | 86.6% | 88.6% | 2 |

Wider net: flagged = Band C or D (field verdict Bad or Strong)

| Step | Share of sessions flagged | High-risk rate of flagged | Challenged rate of flagged | Verified rate of flagged | False-positive sample flagged (of 100) |
|---|---:|---:|---:|---:|---:|
| 1 Similarity | 23.8% | 79.4% | 83.7% | 23.5% | 17.2 (36 of 209) |
| 2 + single-field | 24.0% | 78.8% | 83.2% | 24.0% | 17.7 (37 of 209) |
| 3 + cross-field so far | 26.6% | 78.1% | 83.9% | 22.7% | 17.7 (37 of 209) |

What each step adds:

| Step | Extra sessions | High-risk rate of the extra | Challenged rate of the extra | Extra false-positive-sample sessions |
|---|---:|---:|---:|---:|
| 2 + single-field | 148 | 2.0% | 10.8% | 1 |
| 3 + cross-field so far | 2,321 | 71.2% | 90.6% | 0 |

### Air Canada Login K1, 1 Dec
Sessions: 264,670. High risk: 0.7%. Challenged: 3,233 (1.2%). In the false-positive sample: 199. TD genuine labels: 0. TD fraud labels: 0.

Narrow net: flagged = Band D (field verdict Bad)

| Step | Share of sessions flagged | High-risk rate of flagged | Challenged rate of flagged | Verified rate of flagged | False-positive sample flagged (of 100) |
|---|---:|---:|---:|---:|---:|
| Today DI: below 63 | 16.1% | 3.5% | 5.1% | 94.9% | 30.7 (61 of 199) |
| Today DI: dict 3 or lower | 2.8% | 15.9% | 20.7% | 79.1% | 7.0 (14 of 199) |
| 1 Similarity | 2.2% | 21.3% | 26.3% | 73.4% | 3.5 (7 of 199) |
| 2 + single-field | 2.2% | 21.3% | 26.3% | 73.4% | 3.5 (7 of 199) |
| 3 + cross-field so far | 2.4% | 21.5% | 26.2% | 73.6% | 5.0 (10 of 199) |

What each step adds:

| Step | Extra sessions | High-risk rate of the extra | Challenged rate of the extra | Extra false-positive-sample sessions |
|---|---:|---:|---:|---:|
| 2 + single-field | 6 | 50.0% | 33.3% | 0 |
| 3 + cross-field so far | 475 | 23.8% | 25.1% | 3 |

Wider net: flagged = Band C or D (field verdict Bad or Strong)

| Step | Share of sessions flagged | High-risk rate of flagged | Challenged rate of flagged | Verified rate of flagged | False-positive sample flagged (of 100) |
|---|---:|---:|---:|---:|---:|
| 1 Similarity | 3.0% | 16.5% | 20.7% | 79.0% | 5.0 (10 of 199) |
| 2 + single-field | 3.0% | 17.2% | 21.3% | 78.4% | 7.0 (14 of 199) |
| 3 + cross-field so far | 3.2% | 16.6% | 20.6% | 79.2% | 7.0 (14 of 199) |

What each step adds:

| Step | Extra sessions | High-risk rate of the extra | Challenged rate of the extra | Extra false-positive-sample sessions |
|---|---:|---:|---:|---:|
| 2 + single-field | 72 | 86.1% | 88.9% | 4 |
| 3 + cross-field so far | 423 | 5.9% | 8.3% | 0 |

### GitLab Sign Up K1, 1 Dec
Sessions: 28,127. High risk: 11.8%. Challenged: 9,340 (33.2%). In the false-positive sample: 224. TD genuine labels: 2. TD fraud labels: 144.

Narrow net: flagged = Band D (field verdict Bad)

| Step | Share of sessions flagged | High-risk rate of flagged | Challenged rate of flagged | Verified rate of flagged | False-positive sample flagged (of 100) | TD genuine flagged (of 100) | TD fraud flagged (of 100) |
|---|---:|---:|---:|---:|---:|---:|---:|
| Today DI: below 63 | 43.5% | 20.9% | 41.3% | 46.4% | 36.6 (82 of 224) | 50.0 | 66.7 |
| Today DI: dict 3 or lower | 5.3% | 19.7% | 48.7% | 41.0% | 2.2 (5 of 224) | 0.0 | 4.9 |
| 1 Similarity | 10.7% | 34.1% | 49.2% | 40.5% | 8.9 (20 of 224) | 0.0 | 2.1 |
| 2 + single-field | 13.6% | 30.5% | 45.8% | 38.4% | 10.3 (23 of 224) | 0.0 | 2.1 |
| 3 + cross-field so far | 19.6% | 33.5% | 49.1% | 36.7% | 14.7 (33 of 224) | 0.0 | 3.5 |

What each step adds:

| Step | Extra sessions | High-risk rate of the extra | Challenged rate of the extra | Extra false-positive-sample sessions |
|---|---:|---:|---:|---:|
| 2 + single-field | 808 | 17.1% | 33.0% | 3 |
| 3 + cross-field so far | 1,698 | 40.3% | 56.5% | 10 |

Wider net: flagged = Band C or D (field verdict Bad or Strong)

| Step | Share of sessions flagged | High-risk rate of flagged | Challenged rate of flagged | Verified rate of flagged | False-positive sample flagged (of 100) | TD genuine flagged (of 100) | TD fraud flagged (of 100) |
|---|---:|---:|---:|---:|---:|---:|---:|
| 1 Similarity | 19.8% | 36.1% | 50.7% | 38.0% | 12.9 (29 of 224) | 0.0 | 6.2 |
| 2 + single-field | 22.7% | 33.1% | 48.2% | 37.1% | 14.3 (32 of 224) | 0.0 | 6.2 |
| 3 + cross-field so far | 25.5% | 30.8% | 47.3% | 38.4% | 17.4 (39 of 224) | 0.0 | 6.9 |

What each step adds:

| Step | Extra sessions | High-risk rate of the extra | Challenged rate of the extra | Extra false-positive-sample sessions |
|---|---:|---:|---:|---:|
| 2 + single-field | 812 | 12.6% | 30.9% | 3 |
| 3 + cross-field so far | 772 | 11.5% | 39.8% | 7 |

