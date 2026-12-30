# Caveats (retest, 30 Dec 2026)

- **Scope.** One key per day, full day, no sampling: Figma Registration K2 on 6 and 13 Nov, and Blizzard ROW Registration K2 on 9 Nov.
  Standalone mode, as in v4: the whitelist is uncleaned and List A/B/C and the N-rules are not applied. All v4 rules are unchanged: weights,
  partial credit, bands, Basic Render, platform groups, physical screen, null fix, OS version rules, device_params never seen as a desktop
  warning, two-level pairs, and the D-18 mobile rare cut-off. The seen-before rules of the similarity-scorer agent file were used
  throughout.
- **Whitelists (D-12, account dictionaries).**
  - Figma: Dict 63 sessions on Registration K2 plus Login Production (`955D26AF-…`), for 30 Oct to 6 Nov (78,100 signatures) and for 6 to 13 Nov.
  - Blizzard: account `21280` keys `E8A75615-…` (ROW Registration K2), `CF5C61EE-…` and `9C3260E3-…`, 2 to 9 Nov, about 1.46M Dict 63
    sessions. `72C54F0A-…` was left out because it is matched against `gaming_and_media` (56 Dict 63 sessions).
  - Names of the other two Blizzard keys were not looked up.
- **Truth data came from Snowflake, not Athena.** The Athena view `starfleet_production.truth_data_history` failed on 30 Dec (a missing
  underlying table, see `q0_td_and_scope_checks.sql`). The Snowflake copy `ARK_PROD.STARFLEET.TRUTH_DATA_HISTORY` has the same columns.
  - Every label in the windows matched a session on the full session ID (Figma 1,823 and 1,585, Blizzard 3,716).
  - Label partitions used: from the day to the end of December (more than 14 days later).
  - Figma 6 Nov now has 1,823 labels, against 1,427 in the 26 Nov run, so that run's Legit / Nonlegit rates (3.3% / 7.6% under T0) differ
    from this one's (3.7% / 8.0%).
  - Labels cover about 2% of verified Figma sessions and are a selected sample. Blizzard labels are Nonlegit only, so there is no
    false-positive rate for Blizzard.
  - No per-session label lists were written anywhere: labels were joined inside Snowflake.
- **Regression check passed.** On 6 Nov, T0 and T1 reproduce the 26 Nov run exactly: 3,875 and 6,626 sessions in Band D, G1 70.2% / 67.9%,
  G5 95.3% / 95.2%, and the same / up / down shares. This holds even though the closest-device search was rewritten (next point).
- **Closest-device search rewritten (speed only).** The pair join timed out on 6- and 12-hour windows.
  - It was replaced by an exact lookup: each whitelist signature emits a key for every subset of matching fields, and each session takes
    the best key it finds.
  - The sanity test gives identical output before and after the change, and the 6 Nov regression above matches.
  - One assumption: the JA4 "QUIC/TCP variant" credit looks up only transport letters t, q, d and empty. A whitelist JA4 starting with
    any other character would not give variant credit. No effect was seen in the regression.
- **Executed SQL is a trimmed copy of the readable `.sql` files.** Comments and whitespace were removed, unused intermediate columns
  dropped, unused lookup keys replaced by 0 with their array positions kept, and the v4 `res` CTE removed (`_scripts/gen.py`:
  `execmin` / `trim`). Logic is unchanged. The readable files were not executed as written.
- **Output was cut to fit the response cap.** Per-session label lists, the WF section (High risk by failed checks × warnings) and the
  failed-check detail of added sessions were dropped from the final query. Part attribution (a / a' / a'r / b) is kept.
- **G3 on Blizzard is not meaningful.** A large Dict 7 attack (about 18,500 sessions, 91% High) lands in Band D on score, not by a check.
  That puts it in the comparison group, so desktop G3 is below 1 under every trigger.
- **The rollout-safe variant T2r was not requested.** Its 5% share threshold was chosen without tuning. It also replaces part (a) in the
  failed-check count, so it can remove sessions from Band D: 118 on 6 Nov (2 Legit, 1 Nonlegit), 22 on 13 Nov, and 42 on Blizzard.
- **Not done.**
  - The full disagreement report: 20 examples per moved cell and the top keys and reasons per cell. Only the crosstabs for T0, T2 and T3
    are in `analysis_output.md`.
  - Example sessions for part (a) on 13 Nov.
  - G2 (known bad cases) and G4 (new mobile screens).
  - An Athena cross-check of the labels.
- **Causes are not proven.** Saying that part (a) on 13 Nov is mostly not release drift rests only on counts: the rollout variant applies to
  723 sessions, against 1,417 that part (a) adds. The device profiles behind part (a) were not inspected.
