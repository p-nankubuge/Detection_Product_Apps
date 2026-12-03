# ESM-7067: Adobe ARP FF Key 8, `g-rfc-ct-before-cl-device-param-spoofing-di-dict3-st-1x`

Draft reply for the ticket (data: Key 8 `BBCC314C-…`, 2026-12-01 12:00–18:00 UTC, full data, no sample).

---

Hi Karina,

Yes, mostly false positives. Please don't apply ML Defense to this flag as it stands.

**Why it misfires on Key 8**

1. **The header-order part doesn't hold for Safari and Firefox.** Safari and Firefox send content-type before content-length as normal behaviour. On Key 8 that covers about 265k of about 1.4M sessions in 6 hours, nearly all Safari and Firefox traffic. The header-order check is only unusual for Chromium browsers.
2. **The device-parameter-spoofing part adds nothing.** `g-device-parameter-spoofing` already contains `g-di-dict-3-match-short-term-threshold-exceeded-1x`, so any session with the dict-3 telltale also gets this part.
3. **So, for Safari and Firefox, the flag is just the dict-3 telltale firing alone.** That telltale fires when a common, known-legitimate device signature appears 2–4× more often than its short-term threshold. Every Safari Mac looks alike (one GPU, three font sets, the top font set on 91% of base Safari), so normal traffic can push it over the threshold.

**Flagged sessions compared with ordinary Safari/Firefox on the same key (6 hours)**

| | Flagged Safari | Base Safari | Flagged Firefox | Base Firefox |
|---|---|---|---|---|
| Sessions | 975 | 106,269 | 956 | 85,024 |
| Distinct IPs / devices | 368 / 336 | 26,933 / 23,942 | 155 / 131 | 14,994 / 12,141 |
| Max sessions from one IP | 38 | 732 | 47 | 332 |
| Hosting | 2% | 6% | 4% | 4% |
| Proxy/VPN | 10% | 11% | 5% | 5% |
| Timezone / language mismatch | 0 / 0 | ~0 / ~0 | 0 / 0.6% | ~0 / ~0 |
| Fake browser/OS/resolution | 0% | 2% | 5% | 0.1% |
| Verified (outcome only) | 18% | 18% | 6% | 10% |

- Flagged Safari matches ordinary Safari on every session-time check.
- Flagged Firefox is slightly tighter: 1 JA4, and 5% fake-fingerprint flags against 0.1% for base Firefox. That isn't enough to call it an attack.

**Composition of the flag**
- About 80% of flagged sessions are Safari or Firefox (on macOS, Windows and iOS). This explains the 61% macOS share in your sample.
- The other ~20% is Chrome 157/158 on Mac: 462 sessions on 461 IPs, HTTP/2 only (the rest of Chrome on Key 8 uses HTTP/3 77% of the time), and 54% verified.

**Recommendation**
- Don't apply ML Defense to the current flag.
- Replace it with a Chromium-only version and assess that before using it for anything. It drops the redundant device-parameter-spoofing part. I've drafted and validated `g-rfc-ct-before-cl-chromium-di-dict3-st-1x` (not created yet), with these conditions:
  - CT-before-CL, and
  - browser_name in Chrome / Edge / Opera / Chrome Mobile / Samsung Internet / Chrome Webview, and
  - `g-di-dict-3-match-short-term-threshold-exceeded-1x`.
- That would cover the Chrome Mac slice, about 1.8k sessions a day. It isn't clearly bad: one session per IP with a 54% verified rate looks like ordinary users. It is unusual for Chrome: no HTTP/3, and a header order real Chrome doesn't produce. About 28k Chrome Mac sessions in the same 6 hours have that header order without dict-3, 80% verified. That could be an Adobe desktop or embedded client, so it's worth asking Adobe before using it for enforcement.

Thanks,
Patricia
