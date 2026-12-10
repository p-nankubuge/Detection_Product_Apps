Subject: Uber (30000F36) – pressure request for suspicion flag uberinc3000-h-ja4-a09f3c656075-non-safari-ua

Hi SOC,

Please review and attach pressure to this suspicion flag on the Uber SMS key.

Flag: uberinc3000-h-ja4-a09f3c656075-non-safari-ua
ID: 15795292 – https://dataswan.arkoselabs.com/telltale_manager/edit/15795292
Ticket: DETCORE-4062
Key: 30000F36-CADF-490C-929A-C6A7DD8B33C4 (Uber SMS)
Location: session_setup
Definition: cdn__ja4_hash matches _a09f3c656075_ (Safari/WebKit TLS cipher) AND os not iOS/iPadOS AND browser_name not Safari/Mobile Safari

Why:
- A Safari TLS stack is presenting a Chrome, Firefox or other non-Safari UA. Real non-Safari browsers on desktop don't use this cipher.
- The same actor has been active daily since Dec 2. Each burst changed the UA and country but kept the same cipher:

  Dec 2  Firefox        ~168k sessions   65% verified
  Dec 4  Firefox (IL)   ~289k            69% verified
  Dec 5  Chrome (SA)    ~246k            75% verified
  Dec 6  Firefox/Chrome ~290k (3 bursts) 58–86% verified
  Dec 8  Chrome/other (AU) ~76k+         86% verified
  Dec 9  Chrome (EG)    ~600k (05–10 UTC) ~78% verified, ~460k tokens

- Leak: most verified tokens come from sessions that were never challenged. When the burst sessions were challenged, almost none passed (IL/AU: 0 passes, EG: 1 of 1,346 sampled).
- Existing flags don't stop it. On the Dec 9 EG burst, g-dp-spoofing-user-agent, the cti-cjh country-timezone-mismatch flag and g-spoofing-math-fingerprint hit 27–44% of sessions, but 54–60% of those still verified. The sentinel flags were effective but matched only ~12%.

False-positive check (Dec 2 – Dec 10, outside burst hours):
- ~0.1% of key traffic (~26k sessions/day).
- 96% of those are already challenged today and only 27% pass.
- Safari and all iOS/iPadOS traffic are excluded, since Chrome on iOS uses the same cipher.

Ask:
1. Attach pressure: a harder challenge, not a block.
2. Please confirm whether browser_name TS_NOT_IN matches sessions with no browser_name. On Dec 8, ~150k Windows sessions on this cipher had no browser name.

Thanks
