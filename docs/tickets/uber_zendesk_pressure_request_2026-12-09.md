# Zendesk draft: pressure request for Uber SMS Key 1 flags (Dec 9)

Paste into a new ticket, or as an internal note on 147572.

---

**Subject:** Uber SMS Key 1 (30000F36): add pressure to 2 suspicion flags + create 1 telltale (Firefox-on-Chrome-JA4 wave and no-accept-language wave)

**Body:**

Hi SOC,

Please add pressure to two suspicion flags on Uber SMS Key 1 (`30000F36-CADF-490C-929A-C6A7DD8B33C4`), and create one more telltale. Ticket reference: DETCORE-4466. Related: Zendesk 147572, Slack #internal-uber- (Sebastian's Dec 7 thread).

**1. Pressure: `uber3000-h-gs-null-cache-control-ff-chromium-ja4` (ID 15753931, game setup)**
- Definition: Key 1 + `#INCLUDE null-cache-control-gs` + browser Firefox + JA4 cipher `8daaf6152771`.
- Dec 8 (04:15–22:40 UTC): 2.23M sessions flagged; it covers 168,050 of 170,610 verified attack sessions (98.5%).
- It is the flag that catches the hours when the attacker's IP timezone matches (09–14h UTC on Dec 8), which the existing telltales let through.

**2. Pressure: `uber3000-h-ff-old-chromium-ja4-tz-mismatch` (ID 15753540, session setup)**
- Definition: Key 1 + browser Firefox + version 138/157/158 + JA4 cipher `8daaf6152771` + `#INCLUDE country-match-timezone-mismatch-no-vpn`.
- Dec 8: 7.22M sessions flagged, 134,826 of them verified.
- It catches the hours with timezone mismatch even when Cache-Control is sent.

**Why pressure is needed:** the attack still got through existing pressure on Dec 8. Verified attack sessions per hour (UTC): 04h 59,937 · 12h 5,520 · 13h 12,959 · 14h 24,120 · 15h 88,927. Flag 2 caught 99%+ of the verified sessions in each of these hours.

**FP check (both flags):**
- 0 hits outside Firefox + JA4 `8daaf6152771`.
- Real Firefox 159+ users on the same JA4: 2 sessions hit on Dec 8, out of about 6.5k.
- FP proxy (`arkoselabs.risk_band_assessments`, is_fp = 1; truth tables not reachable, ESM-7238): 0 of 16,209 FP sessions matched (Nov 15, Dec 6, Dec 7 sample hours).
- Before Dec 4, Firefox + this JA4 never carried null-cache-control-gs.

**3. Create with pressure: `uber3000-h-no-acclang-sus-header-order-ct-before-cl` (session setup)**
- Definition: Key 1 + `#INCLUDE g-cdn-missing-expected-header-accept-language` + `#INCLUDE uberinc3000-h-sus-cdn-header-order-values` + `#INCLUDE susp-rfc-violation-cdn-header-order-content-type-before-content-length` + browser NOT Firefox.
- Covers the no-accept-language waves (Oct 17–22, Nov 25, Nov 28, Nov 30–Dec 1, Dec 5–7). It does not depend on UA or timezone, which the Nov 28/30 blocking telltales and the WAF rule did.
- Nov 30 (12:00 UTC hour, 1% sample scaled): 12.3M sessions, 548.6k verified. Nov 28: 490.6k sessions, 33k verified. Normal days: 0–300/hr, 0 verified.
- FP check Oct 15 – Dec 7: 20 of 305,974 legit truth labels (0.007%), all claimed Firefox, which is why Firefox is excluded.
- Please run a full-day FP check before adding pressure.
- Validated definition is in `spike_scan/telltales/uber3000-h-no-acclang-sus-header-order-ct-before-cl.json`.

**Current status (Dec 9 00:50 UTC):** both waves are quiet. Firefox + 8daaf is at about 1.5k sessions/hr (from 2.7M/hr at the Dec 8 16:00 peak), and the no-accept-language combo is at 3–19 sessions/hr with 0 verified. The Firefox wave has come back in bursts since Dec 4, so the pressure is meant to be in place for the next burst.

Thanks,
Patricia
