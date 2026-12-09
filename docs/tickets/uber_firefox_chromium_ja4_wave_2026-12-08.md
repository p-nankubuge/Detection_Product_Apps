# Uber SMS Key 1: Firefox UA on a Chromium TLS stack (Dec 4 – now)

## Telltales (validated, created by Patricia)

| Name | Location | Definition |
|---|---|---|
| `uber3000-h-ff-old-chromium-ja4-tz-mismatch` | session_setup | Key 1 + browser Firefox + version 138/157/158 + JA4 cipher `8daaf6152771` + `#INCLUDE country-match-timezone-mismatch-no-vpn` |
| `uber3000-h-gs-null-cache-control-ff-chromium-ja4` | game_setup | Key 1 + `#INCLUDE null-cache-control-gs` + browser Firefox + JA4 cipher `8daaf6152771` |

Both use ticket ESM-7212 and were saved inactive with no pressure. Files: `spike_scan/telltales/*_validated.json`.

## FP check (proxy: `arkoselabs.risk_band_assessments`, is_fp = 1)

The truth tables moved to Snowflake and Superset has no grants yet (ESM-7238), so I used this table as a proxy.
- It only holds **challenged LOW_RISK** sessions (Dec 6: all 170,054 rows have was_challenged = 1).
- It can't see good users who pass without a challenge, so I checked that group separately below.
- Method: join on `session` to `starfleet_production.prod_session_summary`, Key 1, one hour at a time (a full day times out).

| Hour (UTC) | Key 1 sessions | FP-proxy sessions | Firefox + 8daaf | TT1 hits | TT2 hits | FP-proxy in TT1 / TT2 |
|---|---|---|---|---|---|---|
| Nov 15 12h (pre-attack) | 562,918 | 3,283 | 9,996 | 10 | 0 | 0 / 0 |
| Dec 6 12h | 560,978 | 4,085 | 74,577 | 53,213 | 51,659 | 0 / 0 |
| Dec 7 12h | 1,062,390 | 3,867 | 510,088 | 462,001 | 493,774 | 0 / 0 |
| Dec 7 20h | 1,806,293 | 4,974 | 1,127,781 | 1,051,858 | 507,414 | 0 / 0 |

0 of 16,209 FP-proxy sessions matched either telltale. None of them were Firefox + 8daaf at all.

## Good Firefox users who pass without a challenge (Dec 7 12h, Firefox + 8daaf by version)

| Version | Sessions | Transparent | Verified | null-cache-control-gs | tz mismatch |
|---|---|---|---|---|---|
| 158 | 508,656 | 55 | 22,608 | 493,774 (97%), 22,593 verified | 462,001 (91%) |
| 161 | 770 | 693 | 582 | 0 | 18 (excluded by version in TT1) |
| 159 | 180 | 177 | 30 | 0 | 2 |
| 160 | 31 | 21 | 12 | 0 | 0 |
| 157 | 8 | 8 | 7 | 0 | 0 (no TT1 hit) |

- `null-cache-control-gs` fires only on the attack's Firefox 158 and never on the genuine 159/160/161 users.
- **Firefox 158 is getting ~22.6k verified sessions an hour, all carrying null-cache-control-gs.** That is the leak TT2 closes.

## Earlier evidence
- Pre-Dec 4, Firefox + 8daaf ran at 10k–1.15M/day and never carried null-cache-control-gs.
- Firefox + 8daaf alone matched 12 of 1,072 legit truth labels (1.1%; versions 153, 156, 158×2, 159×4, 160×4). Hence the version and timezone limits in TT1.

## Created (Dec 8, by Patricia, ticket DETCORE-4466)
- 15753540 `uber3000-h-ff-old-chromium-ja4-tz-mismatch-session-setup-the-main-one`: suspicion flag, session setup, created 03:54 UTC
- 15753931 `ber3000-h-gs-null-cache-control-ff-chromium-ja4`: suspicion flag, game setup, created 04:10 UTC
- Both definitions match the validated drafts. Renamed at 04:21–04:23 UTC to `uber3000-h-ff-old-chromium-ja4-tz-mismatch` and `uber3000-h-gs-null-cache-control-ff-chromium-ja4`.

Live check from `vw_mini_events`, Dec 8 04:10–04:14 UTC:
- Flag 1 hit 39,069 of 39,069 expected sessions.
- Flag 2 hit 16,935 of 41,575 expected, still ramping up after creation.
- No hits outside Firefox 138/157/158, and 0 on Firefox 159+.
- The event data shows null-cache-control-gs still present on this cohort. The drop seen in session summary from Dec 7 21:00 looks like a summary artefact, not the attacker adding the header.

The Slack reply is saved as a draft in Sebastian's thread.

## Flag hits, Dec 8 04:15 – 22:40 UTC (session summary, both old and new names)

**Totals** (Firefox + JA4 8daaf on Key 1):
- 10,400,229 sessions, 170,610 verified.
- Flag 1: 7,217,678 sessions, 134,826 verified.
- Flag 2: 2,226,682 sessions, 168,050 verified.
- Either flag: 8,739,748 sessions (84%), 168,100 verified (98.5%).
- Hits outside Firefox + 8daaf: 0.
- Firefox 159+ users hit: 2 sessions (08:00), out of ~6.5k.

**The attacker alternates two setups of the same Firefox 158 tool:**
- Mode A (04–09h, 15–18h): timezone mismatch about 89%, null-cache-control about 6%. Flag 1 catches it.
- Mode B (09–14h): timezone mismatch about 1%, null-cache-control about 96%. Flag 2 catches it.

**Leak hours (Firefox + 8daaf verified, and what each flag caught):**

| Hour | Verified | Flag 1 | Flag 2 |
|---|---|---|---|
| 04h | 59,937 | 57,731 | 40,616 |
| 12h | 5,520 | — | 5,376 |
| 13h | 12,959 | — | 12,850 |
| 14h | 24,120 | 15,913 | 23,973 |
| 15h | 88,927 | 83,427 | 88,719 |

From 18h, Firefox + 8daaf dropped to about 1.6k sessions an hour.

## Status check, Dec 9 00:50 UTC
Session summary, Key 1, per hour (FF8 = Firefox + JA4 8daaf; W1 = no-acclang + sus header order + CT before CL, not Firefox):

| Hour | FF8 | FF8 verified | Flag 1 | Flag 2 | W1 | W1 verified |
|---|---|---|---|---|---|---|
| Dec 8 16h | 2,744,192 | 627 | 2,435,823 | 2,800 | 5 | 0 |
| Dec 8 17h | 2,237,928 | 268 | 1,974,106 | 2,688 | 3 | 0 |
| Dec 8 18h–23h | 1.5–1.8k/hr | 154–195/hr | 619–778/hr | 707–862/hr | 7–19/hr | 0 |

- Both waves are quiet. Live events show Firefox + 8daaf at 151–466 sessions per 15 minutes through Dec 9 00:45.
- The 16–17h burst (Mode A) was blocked by existing pressure: under 0.03% verified.
- Zendesk pressure request text: `docs/tickets/uber_zendesk_pressure_request_2026-12-09.md`.
