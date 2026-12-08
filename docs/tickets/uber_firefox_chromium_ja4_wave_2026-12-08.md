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
