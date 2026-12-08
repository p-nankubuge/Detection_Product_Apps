# Slack draft: reply in Sebastian's thread (#internal-uber-, Dec 7)
https://arkoselabs.slack.com/archives/C052DFBU5M0/p1796422079940339
Post after creating the two suspicion flags. No Zendesk update needed.

---
Update on Uber SMS Key 1 (Zendesk 147572): a second wave started on Dec 4 that the wave-1 signals miss, because this traffic sends Accept-Language.

*Signature:* Firefox UA (mostly v158) on a Chrome TLS fingerprint (JA4 cipher `8daaf6152771`). ~100 sessions per IP from home ISPs in BR/TR/AR/MX/MA/VN, with 91–93% timezone mismatch.

*Volume and leak (Dec 7, UTC):* ~1.1–1.5M sessions/hr, 99% challenged. Most of it was blocked, but solved challenges got through:
• 14:00 → 29k verified
• 19:00 → 21k verified
• 20:00 → 135k verified
• 21:00 onward → under 1.5k/hr; 0 so far on Dec 8 (after SOC's 147572 changes)

*Suspicion flags created (no pressure yet):*
1. `uber3000-h-ff-old-chromium-ja4-tz-mismatch` (session setup): Firefox 138/157/158 + JA4 `8daaf6152771` + `country-match-timezone-mismatch-no-vpn`
2. `uber3000-h-gs-null-cache-control-ff-chromium-ja4` (game setup): `null-cache-control-gs` + Firefox + JA4 `8daaf6152771`

*Tested on live data:*
• Flag 1 covers ~93% of the wave: 1.27M of 1.37M sessions at 23:00 Dec 7, and 594k–614k/hr on Dec 8 00:00–01:00. It caught 124k of the 135k verified at 20:00.
• Flag 2 caught 133k of the 135k at 20:00, but it went quiet from 21:00. The attacker now sends a Cache-Control header, so flag 1 is the one that holds.
• Real Firefox users on the same JA4 (v159+, ~400–500/hr): 0 hit by either flag.
• FP proxy (`risk_band_assessments` is_fp; truth tables are still down, ESM-7238): 0 of 16,209 FP sessions matched, across Nov 15, Dec 6 and Dec 7 sample hours.

*Next:* if verified climbs again on flag 1, attach pressure to it. Flag 1 is pinned to Firefox 138/157/158, so if the attacker moves to another version, the version list needs updating.
---
