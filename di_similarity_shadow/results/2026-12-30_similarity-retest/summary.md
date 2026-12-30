# Similarity retest (30 Dec 2026): does a version-safe Band D trigger beat today's rule on labelled days?

## In short

- **The requested version fix almost never applies, so T2 is the same as T1.** It only covers browser versions *newer than any on the whitelist*: 332 sessions on Figma 6 Nov, 154 on 13 Nov, 234 on Blizzard 9 Nov. On 6 Nov, Chrome 158 was already on the whitelist, so Chrome 157 (the release that drove part (a) last time) was not "newer". Where the fix does apply it can only add Band D: it turns on a check that used to be skipped. T2 adds 38 sessions to T1 on 6 Nov (0 Legit, 2 Nonlegit).
- **Part (a), "browser doesn't fit the hardware", still flags more genuine users than fraudsters on Figma**, on both days: 28 Legit vs 15 Nonlegit (6 Nov) and 22 vs 14 (13 Nov). On 13 Nov, few part-(a) sessions involve a new browser release, so release drift does not explain most of it.
- **T3 (2+ warnings, and screen × WebGL as a warning) helped on 6 Nov only.** On 6 Nov it added 15 fraud labels to Band D against 6 genuine users. On 13 Nov it added 8 fraud vs 13 genuine. On Blizzard it caught 7 more of 3,716 fraud labels (+0.2 points).
- **Neither T2 nor T3 clearly beats T0 (today's rule) on truth data, and the result does not hold across days.** T0 is still the best balance. Its own Band D is fraud-heavy: 113 Nonlegit vs 76 Legit over the two Figma days. Everything the new triggers add is less fraud-heavy than that.
- **An exploratory rollout-safe version (T2r) is better than T2 but still not better than T0.** It treats a thinly seen newest version as a new release. On 6 Nov it cut the genuine users part (a) adds by about a third (28 to 18; desktop G3 2.32×), but on 13 Nov it was no better than T1.

## Terms

- **Band D:** the new scoring's "not a known real device" result, like today's Dict 1/3.
- **Failed check / warning sign:** a failed check means two fields were never seen together on whitelisted devices, e.g. this browser version with this hardware profile. A warning sign is a weaker hint: a never-seen desktop screen or device profile, or the exact pair never seen when the coarse pair was.
- **T0:** the current rule. Desktop Band D needs 2 failed checks, or 1 failed check plus 1 warning sign.
- **T1:** T0 plus (a) "coarse browser × device profile never seen" on its own, plus (b) 2+ warning signs, plus (c) screen × WebGL counted as a warning sign. This is the 26 Nov proposal (D-20).
- **T2:** T1 with part (a) made version-safe. A browser major version newer than the newest one on the whitelist is compared as that newest version.
- **T3:** T0 plus (b) and (c) only.
- **T2r (exploratory, not requested):** like T2, but "newest" means the newest version with at least 5% of that browser's whitelist sessions. A thin new release is treated the same as one not seen at all.
- **Legit in D:** share of Figma's genuine-user labels put in Band D (false positives). **Nonlegit in D:** share of fraud labels put in Band D (catch).
- **G3:** High-risk rate of sessions put in Band D by a check, divided by the rate for the others. **G1:** share of today's Dict 1/3 sessions scored A/B. **G5:** share of Dict 63 scored A.
- Mobile is unchanged in every trigger.

## Results

**Figma Registration K2, 6 Nov 2026.** 91,613 sessions; 1,823 labels (1,185 Legit, 638 Nonlegit), all matched.

| Trigger | Sessions in D | G3 desktop | Legit in D | Nonlegit in D | G1 |
|---|---:|---:|---:|---:|---:|
| T0 | 3,875 | 1.81× | 3.7% (44) | 8.0% (51) | 70.2% |
| T1 | 6,626 | 2.02× | 6.6% (78) | 12.4% (79) | 67.9% |
| T2 | 6,664 | 2.01× | 6.6% (78) | 12.7% (81) | 67.8% |
| T3 | 4,669 | 1.77× | 4.2% (50) | 10.3% (66) | 69.2% |
| T2r | 5,646 | 2.32× | 5.6% (66) | 11.4% (73) | 68.3% |

**Figma Registration K2, 13 Nov 2026.** 91,193 sessions; 1,585 labels (918 Legit, 667 Nonlegit), all matched.

| Trigger | Sessions in D | G3 desktop | Legit in D | Nonlegit in D | G1 |
|---|---:|---:|---:|---:|---:|
| T0 | 4,065 | 1.73× | 3.5% (32) | 9.3% (62) | 68.0% |
| T1 | 6,541 | 2.16× | 7.3% (67) | 12.6% (84) | 65.8% |
| T2 | 6,567 | 2.16× | 7.3% (67) | 12.6% (84) | 65.8% |
| T3 | 5,124 | 1.67× | 4.9% (45) | 10.5% (70) | 67.0% |
| T2r | 6,436 | 2.19× | 7.2% (66) | 12.0% (80) | 65.8% |

**Blizzard ROW Registration K2, 9 Nov 2026.** 73,502 sessions; 3,716 Nonlegit labels, all matched. Blizzard sends no Legit labels, so there is no false-positive rate here, only catch.

| Trigger | Sessions in D | G3 desktop | G3 mobile | Nonlegit in D | G1 |
|---|---:|---:|---:|---:|---:|
| T0 | 25,054 | 0.82× | 7.54× | 10.9% (406) | 22.8% |
| T1 | 26,122 | 0.76× | 7.54× | 11.7% (434) | 22.6% |
| T2 | 26,127 | 0.76× | 7.54× | 11.7% (434) | 22.6% |
| T3 | 25,402 | 0.81× | 7.54× | 11.1% (413) | 22.8% |
| T2r | 25,873 | 0.79× | 7.54× | 11.6% (432) | 22.7% |

Blizzard desktop G3 is below 1 on every trigger, because 9 Nov has a large attack: about 18,500 Dict 7 sessions, 91% High risk. The attack lands in Band D on score, not by a check, so it counts as "not D by check" and inflates the comparison group. G3 is not meaningful on this day.

**Change in labelled sessions in Band D vs T0** (Legit / Nonlegit):

| Trigger | Figma 6 Nov | Figma 13 Nov | Blizzard 9 Nov (Nonlegit) |
|---|---|---|---|
| T1 | +34 / +28 | +35 / +22 | +28 |
| T2 | +34 / +30 | +35 / +22 | +28 |
| T3 | +6 / +15 | +13 / +8 | +7 |
| T2r | +22 / +22 | +34 / +18 | +26 |

**What the triggers add, by part** (desktop sessions that become Band D by check, not counting those already in Band D by check under T0):

| Day | Part | Sessions | High% | Legit | Nonlegit |
|---|---|---:|---:|---:|---:|
| 6 Nov | (a) as in T1 | 1,958 | 14.2% | 28 | 13 |
| 6 Nov | (a') version-safe, T2 | 1,996 | 14.0% | 28 | 15 |
| 6 Nov | (a'r) rollout-safe, T2r | 1,095 | 22.6% | 18 | 8 |
| 6 Nov | (b) 2+ warnings | 927 | 10.1% | 10 | 19 |
| 13 Nov | (a) as in T1 | 1,417 | 19.5% | 22 | 14 |
| 13 Nov | (a') version-safe | 1,443 | 19.5% | 22 | 14 |
| 13 Nov | (a'r) rollout-safe | 1,334 | 20.6% | 21 | 11 |
| 13 Nov | (b) 2+ warnings | 1,204 | 9.3% | 15 | 9 |
| Blizzard 9 Nov | (a') version-safe | 845 | 28.6% | n/a | 24 |
| Blizzard 9 Nov | (b) 2+ warnings | 598 | 36.3% | n/a | 13 |

**Where the version fix applies** (scored sessions whose browser major is newer than the newest on the whitelist, same platform group):

| Day | Sessions | Main family / major (sessions) | Of which part (a') now fires |
|---|---:|---|---:|
| Figma 6 Nov | 332 | Linux Chrome 157 (206), Desktop Chrome 159 (32), Desktop Edge 158 (28), Win RD/VM Edge 157 (26) | 38 |
| Figma 13 Nov | 154 | Desktop Chrome 159 (23), Desktop Firefox 162 (7), Mobile/Linux/RD rows (rest) | 30 |
| Blizzard 9 Nov | 234 | Linux Chrome 157 (49), Mobile Chrome 158 (39), Mobile Firefox 160 (35), Other Safari 18 (34) | 13 |

Newest whitelisted Chrome major on desktop: 158 on 6 Nov and 13 Nov (Figma), 157 on 9 Nov (Blizzard). Newest with at least 5% share: 156, 157, 156. Full per-family tables are in `analysis_output.md`.

## What to do next (suggestions, not applied)

- Keep T0. Do not adopt part (a), in any version tested.
- Part (b) is not confirmed: it leaned fraud on 6 Nov (19 vs 10) and genuine on 13 Nov (9 vs 15). Re-test it only with a larger labelled sample, for example a week of Figma days pooled.
- If part (a) is revisited, look first at which device profiles it fires on when no new browser release is involved (13 Nov). The examples were not pulled in this run.

## Files

- `_core_template_v5.sql`: rules (v4 plus the version-safe and rollout-safe UA, T2, T3 and T2r). Built by `_scripts/make_v5.py`.
- `q0_sanity_test.sql` and `q0_sanity_test_result.md`: the 14 worked examples plus 3 version-fix cases. All pass.
- `q1_main_<day>_00-24.sql` and `_result.txt`: one full-day query per day and its raw aggregated output.
- `analysis_output.md`: all tables. These include crosstabs (today's dict × band) for T0, T2 and T3, labels per band, G1 by differing field, and version-fix detail. Made by `_scripts/analyse.py`.
- `q0_td_and_scope_checks.sql`: Blizzard account keys, whitelist sizes, truth-data counts, and the Athena attempt that failed.
- `q0_timing_diagnostics.sql`: why earlier attempts timed out.
- `caveats.md`.
