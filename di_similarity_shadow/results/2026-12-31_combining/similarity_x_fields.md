# Similarity check + per-field checks, compared with today's DI (31 Dec 2026)

> **Note (31 Dec, later):** this first run mixed single-field (layer 2) and cross-field (layer 3) rules. See `layers_value_add.md` for the run that separates the steps.

## The question

Every session gets three opinions. If we combine the two new ones, do we pick out fraud better than today's DI does?

1. **Today's DI: the dictionary number.** 63 means the device fully matched a known device. 31, 15, 7, 3 and 1 mean it matched less and less. Today, anything below 63 counts as "not a full match".
2. **Similarity check (`ja4_sim_v1`, current trigger T0).** The session is scored against the account's known devices and gets a band: A (looks like a known device), B, C or D (looks unlike any known device, or failed a consistency check).
3. **Per-field checks (D-33 verdict).** These are the Bad / Strong / Medium rules for the six fields, added up per session:
   - **Bad:** any Bad rule; or Strong in 2+ groups; or Strong + Medium in 2+ other groups; or, on desktop only, Strong + 1 Medium.
   - **Strong:** Strong in 1 group, or Medium in 3+ groups.
   - **Medium:** Medium in 2 groups.
   - **Good:** no label, or a single Medium.

**Combining them** follows spec §2:
- a **Bad** verdict sends the session to Band D;
- a **Strong** verdict caps it at Band C (an A or B becomes C);
- a **Medium** verdict leaves the band unchanged.

I also tried "Medium moves it one band down" as a second version.

## Data

- **Figma Registration K2:** 6 Nov and 13 Nov.
- **Blizzard ROW Registration K2:** 9 Nov.
- Every session of the day is included, with no sampling.
- These are the same key-days as the similarity retest (`../2026-12-30_similarity-retest/`). The numbers match it: 91,613 / 91,193 / 73,502 sessions, and Band D is 3,875 on 6 Nov, as in the retest.
- **Labels** come from the customer's truth data:
  - **Genuine** = the customer marked it Legit.
  - **Fraud** = the customer marked it Nonlegit.
- Blizzard sends fraud labels only, so it has no genuine column.
- Every fraud label here was a session Arkose let through (verified). So "fraud flagged" is also the uplift as defined in CLAUDE.md.

## How to read the tables

Each row is one way to decide "this session is suspicious".

| Column | Meaning |
|---|---|
| Sessions flagged | How many sessions that row's rule marks as suspicious |
| Share of all | Sessions flagged ÷ all sessions that day |
| High-risk rate | Of the flagged sessions, the share that Arkose's risk model scored High |
| Genuine flagged | How many genuine-labelled sessions the rule flags. **Lower is better** (these are false positives) |
| Fraud flagged | How many fraud-labelled sessions the rule flags. **Higher is better** (this is the catch) |
| Times better than chance | Fraud flagged % ÷ genuine flagged %. 1.0 means the rule flags fraud no more often than genuine users, i.e. it does not tell them apart. 3.0 means a fraud label is three times as likely to be flagged as a genuine one |

**Worked example.** On Figma 6 Nov, "Similarity alone: Band D":
- It flags 44 of 1,187 genuine sessions, which is 3.7%.
- It flags 51 of 638 fraud sessions, which is 8.0%.
- 8.0 ÷ 3.7 = 2.2 times better than chance.

## Results

### Figma Registration K2, 6 Nov

- 91,613 sessions in total; 6.2% were High risk.
- Labels: 1,187 genuine and 638 fraud.

| Rule | Sessions flagged | Share of all | High-risk rate | Genuine flagged | Genuine % | Fraud flagged | Fraud % | Times better than chance |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Today's DI: below 63 | 40,722 | 44.5% | 8.6% | 624 | 52.6% | 400 | 62.7% | 1.2 |
| Today's DI: dict 3 or lower | 4,664 | 5.1% | 8.7% | 136 | 11.5% | 54 | 8.5% | 0.7 |
| Similarity alone: Band D | 3,875 | 4.2% | 10.9% | 44 | 3.7% | 51 | 8.0% | 2.2 |
| Similarity alone: Band C or D | 7,632 | 8.3% | 12.2% | 85 | 7.2% | 127 | 19.9% | 2.8 |
| Field checks alone: Bad | 1,369 | 1.5% | 10.7% | 9 | 0.8% | 16 | 2.5% | 3.3 |
| Field checks alone: Bad or Strong | 1,625 | 1.8% | 13.0% | 20 | 1.7% | 17 | 2.7% | 1.6 |
| **Combined: Band D** | 4,903 | 5.4% | 10.2% | 49 | 4.1% | 61 | 9.6% | 2.3 |
| **Combined: Band C or D** | 8,488 | 9.3% | 11.9% | 97 | 8.2% | 133 | 20.8% | 2.5 |
| Combined, Medium = one band down: C or D | 9,340 | 10.2% | 11.5% | 130 | 11.0% | 144 | 22.6% | 2.1 |

### Figma Registration K2, 13 Nov

- 91,193 sessions in total; 6.0% were High risk.
- Labels: 921 genuine and 667 fraud.

| Rule | Sessions flagged | Share of all | High-risk rate | Genuine flagged | Genuine % | Fraud flagged | Fraud % | Times better than chance |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Today's DI: below 63 | 42,832 | 47.0% | 8.7% | 530 | 57.5% | 442 | 66.3% | 1.2 |
| Today's DI: dict 3 or lower | 5,448 | 6.0% | 7.4% | 82 | 8.9% | 81 | 12.1% | 1.4 |
| Similarity alone: Band D | 4,065 | 4.5% | 9.7% | 32 | 3.5% | 62 | 9.3% | 2.7 |
| Similarity alone: Band C or D | 8,069 | 8.8% | 13.0% | 60 | 6.5% | 126 | 18.9% | 2.9 |
| Field checks alone: Bad | 1,307 | 1.4% | 10.4% | 4 | 0.4% | 25 | 3.7% | 8.6 (small counts) |
| Field checks alone: Bad or Strong | 1,509 | 1.7% | 10.7% | 13 | 1.4% | 27 | 4.0% | 2.9 |
| **Combined: Band D** | 5,045 | 5.5% | 9.3% | 36 | 3.9% | 80 | 12.0% | 3.1 |
| **Combined: Band C or D** | 8,792 | 9.6% | 12.4% | 71 | 7.7% | 134 | 20.1% | 2.6 |
| Combined, Medium = one band down: C or D | 9,776 | 10.7% | 11.6% | 87 | 9.4% | 142 | 21.3% | 2.3 |

### Blizzard ROW Registration K2, 9 Nov

- 73,502 sessions in total; 40.3% were High risk. This was an attack day: about 16,600 Dict 7 sessions, 93% of them High.
- Labels: 3,716 fraud and no genuine (Blizzard does not send genuine labels).

| Rule | Sessions flagged | Share of all | High-risk rate | Fraud flagged | Fraud % |
|---|---:|---:|---:|---:|---:|
| Today's DI: below 63 | 50,114 | 68.2% | 55.3% | 3,413 | 91.8% |
| Today's DI: dict 3 or lower | 7,597 | 10.3% | 66.3% | 300 | 8.1% |
| Similarity alone: Band D | 25,054 | 34.1% | 84.2% | 406 | 10.9% |
| Similarity alone: Band C or D | 29,786 | 40.5% | 77.7% | 585 | 15.7% |
| Field checks alone: Bad | 5,880 | 8.0% | 74.3% | 135 | 3.6% |
| **Combined: Band D** | 26,341 | 35.8% | 81.7% | 440 | 11.8% |
| **Combined: Band C or D** | 30,281 | 41.2% | 76.5% | 599 | 16.1% |

The "below 63" fraud catch of 91.8% does not mean much on its own. The rule also flags 68% of all Blizzard traffic, and with no genuine labels we cannot see its false-positive rate.

## What it means

1. **Today's DI barely tells fraud from genuine users on Figma.**
   - "Below 63" flags about half of genuine users and about two thirds of fraud (1.2 times better than chance).
   - "Dict 3 or lower" is about the same as chance: 0.7 on 6 Nov and 1.4 on 13 Nov.
2. **Similarity alone is about twice as good as today's DI.** Band D is 2.2 to 2.7 times better than chance and flags under 5% of sessions.
3. **The field checks are the most precise, but they flag few sessions.**
   - Bad flags under 1% of genuine users and 2.5–3.7% of fraud.
   - The genuine counts are small (9 and 4 sessions), so the 3.3 and 8.6 figures are rough.
4. **Combining them catches more fraud than similarity alone, and the extra flags hit fraud more often than genuine users.**

   | Day | Extra fraud flagged | Extra genuine flagged | Extra sessions flagged |
   |---|---:|---:|---:|
   | Figma 6 Nov | 10 | 5 | ~1,000 |
   | Figma 13 Nov | 18 | 4 | ~1,000 |
   | Blizzard 9 Nov | 34 | n/a | 1,300 |

5. **Medium should not move the band.** "Medium = one band down" adds more genuine than fraud labels:

   | Day | Extra genuine flagged | Extra fraud flagged |
   |---|---:|---:|
   | Figma 6 Nov | 33 | 11 |
   | Figma 13 Nov | 16 | 8 |

   This fits D-33: Medium alone is not a signal.

## Where the three disagree

| Group | Figma 6 Nov: sessions | High-risk | Genuine | Fraud | Figma 13 Nov: sessions | High-risk | Genuine | Fraud | Blizzard 9 Nov: sessions | High-risk | Fraud |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| All three say fine (Dict 63, Band A, fields Good) | 48,183 | 4.1% | 527 | 221 | 45,985 | 3.4% | 377 | 205 | 22,334 | 8.1% | 265 |
| DI says fine (Dict 63) but fields say Bad | 307 | 8.1% | 2 | 1 | 252 | 5.6% | 1 | 6 | 194 | 0.5% | 0 |
| DI says fine (Dict 63) but similarity says Band D | 159 | 7.5% | 0 | 0 | 128 | 3.1% | 1 | 1 | 38 | 21.1% | 0 |
| DI says dict 3 or lower, but Band A and fields Good | 1,987 | 6.7% | 59 | 24 | 2,142 | 4.6% | 33 | 17 | 779 | 13.0% | 32 |
| Fields Bad but similarity Band A or B | 690 | 6.7% | 3 | 5 | 595 | 4.5% | 3 | 8 | 484 | 9.1% | 14 |
| Similarity Band D but fields Good | 3,480 | 9.8% | 40 | 45 | 3,712 | 8.8% | 32 | 53 | 20,454 | 83.8% | 305 |

- **"Fields Bad but Band A/B"** is what the field checks add on top of similarity. On Figma it is 3 genuine vs 5 and 8 fraud.
- **On Blizzard, "Dict 63 but fields Bad"** is 194 sessions at 0.5% High, below the key's normal 8%. Before rollout, it is worth checking which rule fires there.
- **The Blizzard attack** (Dict 7, 93% High) lands in "Band D but fields Good". The similarity score catches it; the field checks do not, because the devices look internally consistent.
- **The largest group of missed fraud** is "all three say fine": 221 / 205 / 265 fraud labels. None of the three device checks sees these. They need other signals (velocity, behaviour, IP).

## Caveats and what I did not do

- **Scope:**
  - Only three key-days, on two registration keys.
  - Figma has few genuine labels in some rows (single digits).
  - Labels are a sample the customer chose, not all traffic. Unlabelled is not genuine.
- **Similarity setup:**
  - Similarity uses each account's own whitelist (prior 7 days of Dict 63) and the current trigger T0.
  - The JA4 reference for the field checks is 3 Dec (later than the test days).
- **The combination is an approximation of spec §2.** Bad → D and Strong → cap at C are applied to the final band. I did not take away the culprit field's weight from the score itself.
- **How the query was run:**
  - The field verdicts were computed in one query.
  - A second query read them back by Snowflake's stored-result id (`RESULT_SCAN`), because both checks together are too long for one Superset query.
  - Stored results last 24 hours. To re-run, run `q3_field_verdict_per_session.sql` first and put its query id into `_scripts/gen_sim.py`.
- No per-session lists are saved, only counts.

## Files

- `q3_field_verdict_per_session.sql`: per-session field verdict, for all three key-days.
- `q4_sim_x_fields_<day>.sql`: similarity score × field verdict × label, as counts.
- `raw/q4_<day>_result.txt`: raw counts. Each item is `KEY sessions high verified`. KEY is 4 characters: dict (6 = 63, 5 = 31, 4 = 15, 3 = 7, 2 = 3, 1 = 1, 0 = -1), T0 band, verdict (B / S / M / O = good / - = none) and label (L / N / -).
- `_scripts/gen_sim.py` (builds q4) and `_scripts/analyse_sim_x_fields.py` (builds the tables). Its output is in `analysis_sim_x_fields_output.md`.
