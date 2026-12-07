# Uber SMS Key 1: should we have flagged the Nov 28 / Nov 30 waves?

Sources: #internal-uber- escalation thread (Sebastian Vargas, Dec 7), the Kevin and Aldo threads (Dec 1-2), and Zendesk tickets 145745, 146327, 146591 and 146598.
Data is a 1% sample of the 12:00-13:00 UTC hour each day, Nov 16 - Dec 4, scaled ×100.

## Answer: yes, a key-level combo was on 100% of both waves and ~0 at baseline

Combo: `g-cdn-missing-expected-header-accept-language` + `uberinc3000-h-sus-cdn-header-order-values` + `susp-rfc-violation-cdn-header-order-content-type-before-content-length`

| Day (12:00 UTC hour) | Key sessions/hr | Combo/hr | Combo verified/hr | Combo transparent/hr |
|---|---|---|---|---|
| Nov 16-27 (baseline) | 0.4-3.1M | 0-300 | 0 | 0 |
| **Nov 28** | 1.05M | **490,600** (UA not Chrome/150) | **33,000** | 40,800 |
| Nov 29 | 0.73M | 0 | 0 | 0 |
| **Nov 30** | 13.0M | **12,281,500** (all Chrome/150 UA) | **548,600** | 678,400 |
| Dec 1-4 | 0.86-1.03M | 0-100 | 0 | 0-100 |

- The **Nov 28 wave** was the same tool as Nov 30 with a different UA. On that day Winfred opened Zendesk 146327 ("16M+ low risk sessions… are attackers bypassing Arkose?"). SOC replied that it was being mitigated by `uberinc3000-h-bn-bv-156-158-…-tz-mismatch-no-vpn`, but in this hour ~8% of the wave was transparent and ~33k sessions verified.
- **Nov 30** (12:00 hour, 1% sample): 6,783 transparent sessions (81% verified) and 116,626 challenged (0 verified).
  - Every challenged session carried a timezone-mismatch telltale (`uberinc3000-h-cdn-ends-cl-rfc-ct-before-cl-tz-mismatch-grease`, `…pagebio-null…tz-mismatch-no-vpn…`). That's 95-96% of challenged sessions and 0% of transparent ones.
  - The transparent slice had the **same fingerprint**: same header order, no accept-language, CT before CL, pagebio null, same JA4 and UA. The only difference was that the IP timezone matched (54% of the transparent slice instead had `g-ip-timezone-same-country-wrong-zone`, which carries no pressure).
- So every blocking telltale depended on two things the attacker can change: **the UA version and a timezone mismatch.** The invariant (no accept-language, the header order, CT before CL) was already present as suspicion flags with no pressure.
- The WAF rule from ESM-7212 / CHNGE-7123 also matches on the UA, so a UA rotation will get past it.

## Why our scan didn't raise it
- The last daily spike run was D=2026-11-25. Nothing ran Nov 26 - Dec 7, so both the Nov 28 and Nov 30 waves happened outside any run.
- The Nov 25 run's Uber ticket (Zendesk 145745) was acted on: SOC created both telltales. However, `uber3000-h-webgl-direct3d-non-windows-os` was created **without pressure** ("not safe to pressure directly… signal is not clean"). That telltale covers a different operation; the Nov 30 wave had a Windows UA, so it wouldn't have fired either way.
- Sebastian's point that the leak was "only tagged by global Low-risk TTs (e.g. missing accept-language header)" is exactly this combo. Our combo-spike step would flag it: a new combination, near-zero baseline, going to ~47% of the key in one hour on Nov 28.

## Proposed key-level telltale (validated, NOT created)
`uber3000-h-no-acclang-sus-header-order-ct-before-cl`: Key 1 public_key, session_setup, plus the 3 suspicion flags above. It doesn't depend on UA or timezone.
- Baseline FP check: 0 verified sessions in the 12 baseline hours sampled. Before adding pressure, SOC should run a full-day check (all hours, not one per day).
- Pressure: same as the pagebio/tz telltales currently blocking the challenged 95%.
