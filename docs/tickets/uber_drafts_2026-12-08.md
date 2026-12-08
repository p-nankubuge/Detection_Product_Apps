# Drafts to paste (Dec 8)

## Slack: #internal-uber- escalation thread (Sebastian, Dec 7)
https://arkoselabs.slack.com/archives/C052DFBU5M0/p1796422079940339

Update on Key 1: a new wave started Dec 4 that the wave-1 signals don't catch (it sends Accept-Language).
• Signature: Firefox UA on a Chrome TLS stack (JA4 cipher `8daaf6152771`), mostly Firefox 158. ~1.7M/day Dec 4–6, ~10M on Dec 7. Home ISPs in BR/TR/AR/MX/MA/VN, ~100 sessions per IP, 91–93% timezone mismatch.
• Leak: Firefox 158 is solving its way through, ~22.6k verified sessions an hour (Dec 7 12:00 UTC). On Dec 6–7, a Firefox 138 cohort got ~258k verified with no challenge.
• New telltales:
  – `uber3000-h-ff-old-chromium-ja4-tz-mismatch`: session setup, Firefox 138/157/158 + JA4 `8daaf6152771` + timezone mismatch
  – `uber3000-h-gs-null-cache-control-ff-chromium-ja4`: game setup, no Cache-Control header + Firefox + JA4 `8daaf6152771`
• FP check (truth tables are still blocked by ESM-7238, so I used `risk_band_assessments` is_fp as a proxy): 0 of 16,209 FP-proxy sessions matched across 4 sample hours (Nov 15, Dec 6, Dec 7 ×2). Genuine Firefox 159/160/161 users on the same JA4 never carry the Cache-Control signal (0 of 981), and TT1 excludes them by version.
• Complements SOC's Chrome-cohort telltales on Zendesk 147572 (dcad5/bv-147, bv-155, bv-138-142).
Details: docs/tickets/uber_firefox_chromium_ja4_wave_2026-12-08.md

## Zendesk 147572 (public reply to Uber)

Hi Uber Inc,

As part of our ongoing monitoring of this activity on SMS Key 1, we identified a second attack pattern running alongside the one addressed earlier. Since December 4, this traffic has presented a Firefox browser while its connection fingerprint belongs to a different browser engine. Most of it uses Firefox 158 and comes from residential networks in Brazil, Turkey, Argentina, Mexico, Morocco and Vietnam, at roughly 100 sessions per IP address. The volume rose from about 1.7M sessions per day (December 4–6) to about 10M on December 7.

We have added two telltales targeting this pattern:
uber3000-h-ff-old-chromium-ja4-tz-mismatch
uber3000-h-gs-null-cache-control-ff-chromium-ja4

Before deploying them, we confirmed they do not match legitimate Firefox users on your key. Current Firefox versions (159–161) are not affected.

We will continue to monitor this traffic and update you on the mitigation results.

Best regards,
[name]
