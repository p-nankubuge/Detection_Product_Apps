# Bad by logic, Suspicious graded across all keys (30 Dec 2026)

## The framework (user, 30 Dec)

- **Bad = impossible.** No real device or browser can produce it, so it is Bad whatever the edge cases. It is decided by **logic**. Data only checks that the logic isn't wrong (no real device family produces the value). Truth data (TD) is not needed.
- **Suspicious = graded Strong or Medium on all keys, not just TD keys.** The proxy is whether sessions with the trait are **rated High / challenged more than their own key's normal**. The pass rate when challenged is the cherry on top. TD only confirms, and a key whose real users have the trait gets a softer penalty **on that key only**.
- **Why "already challenged" still counts:** DI should be able to carry these signals itself instead of relying on exact linear matching, even where another layer already catches the session.

## Measurement (`q1`)

All keys except the Arkose QA key; sessions created **12 Nov** and **3 Dec** 2026 (one day each); **1/32 sample**.
- **High lift** = sessions with the trait rated High ÷ what their keys' normal High rates would give. 1.0 = no different from normal.
- **Keys up** = of the keys with ≥ 30 sampled hits, how many have a High rate ≥ 1.5× their own normal.
- **Pass ratio** = pass rate when challenged ÷ the key's normal pass rate. Below 1 = fails more than normal.

**Proposed Strong / Medium cut-offs:**

| Class | Rule |
|---|---|
| **Strong** | High lift **≥ 1.5 on both dates**, and raised on **at least half** of the keys it hits (at least 3 keys) on both dates |
| **Medium** | Raised on one date only, **or** on fewer than half of its keys, **or** on 1–2 keys only. A rule too rare for the proxy can still be Strong if TD confirms it on both windows |
| **Neutral** | High lift **< 1.2** on both dates, or below 1.5 on both |

## Results

| Rule | High lift 12 Nov / 3 Dec | Keys up / keys (Nov; Dec) | Pass ratio Nov / Dec | Proxy class | Note |
|---|---|---|---|---|---|
| **C1c** mobile flag, 0 touch | 2.39 / 1.79 | 13/15; 11/12 | 0.33 / 0.93 | (Bad) | Proxy agrees |
| **C2b** phone touch, events off | 1.39 / 2.37 | 5/8; 4/5 | 1.43 / 0.13 | (Bad) | Proxy agrees (Dec) |
| **S6** iOS + monitor screen | 2.42 / 2.05 | 7/7; 5/5 | 0.84 / 1.14 | (Bad) | Proxy agrees |
| **C2a** 0 touch points, touch events on | **6.11 / 4.65** | 9/14; 7/12 | 0.30 / 0.82 | **Strong** | TD said "no signal": most are already High and never verify, so TD can't see them |
| **C2c** touch flags disagree | **4.32 / 4.28** | 6/8; 4/5 | 1.38 / **0.04** | **Strong** | |
| **C4a** colour depth not 24/30/32 | 1.78 / 5.58 | 8/10; 6/8 | 0.26 / 0.53 | **Strong** | |
| **C5b** Linux desktop, no panel | 2.14 / 1.87 | 23/39; 30/46 | 0.71 / 0.93 | **Strong** | Uber gets a per-key exception (real users) |
| **C6e** cores > 64 | **6.03 / 4.93** | 10/14; 7/10 | 0.13 / 0.13 | **Strong** | |
| **D1** values missing "--" (web keys) | 4.69 / 2.60 | 9/16; 12/21 | 0.13 / 0.03 | **Strong** | SDK keys excepted |
| **C9** exotic platform | 1.49 / 4.25 | too rare (no key ≥ 30) | | **Strong** | Proxy too thin; TD (DigitalOcean) confirms both windows |
| **C5a** Linux + software GPU | 3.26 / 1.95 | 35/57; **22/49** | 0.17 / 0.58 | **Medium** (borderline) | Just under half the keys in Dec; Uber per-key exception |
| **C6a** iPhone cores ≠ 4 | 1.83 / 1.50 | 4/8; 2/6 | 0.12 / 0.35 | Medium | 91–95% on one key. **See Bad-by-logic split below** |
| **C6d** Android cores > 12 or ≤ 2 | 1.65 / 1.21 | 11/19; 8/14 | 0.08 / 0.34 | Medium | Dec below 1.5 |
| **D4b** cores = 1 | 1.73 / 1.60 | 3/4; 2/5 | 0.14 / 0.51 | Medium | |
| **D5b** 1 touch point | 2.78 / 2.11 | 11/26; 12/27 | 0.37 / 0.44 | Medium | Just under half the keys |
| **C7c** WebSQL on Chrome ≥ 119 | 1.47 / 1.90 | 9/23; 6/24 | 0.78 / 0.55 | Medium | |
| **C8a** mobile flag, desktop OS | 2.40 / 1.23 | 2/3; 0/2 | | Medium | Few keys |
| **C1a** iPhone/iPad, 0 touch points | 1.88 / 1.70 | 1 key | 1.14 / 0.29 | Medium | One key. **See Bad-by-logic list** |
| **D2b** random-string platform | 6.93 / 8.69 | 1/1; 2/2 | 0.43 / 0.12 | Medium | Few keys; Uber per-key exception (privacy tools) |
| **D2w** platform `Win64` | 4.93 / 0.63 | 1 key | | Medium | Flips |
| **C6c** Mac Safari cores ∉ {4, 8} | 1.32 / 1.93 | 1–2 keys | | Medium | Few keys |
| **S7** iOS size not on list | 1.63 / 1.34 | 3/6; 2/5 | | Medium | |
| **S9** desktop, available = screen | 2.10 / 1.08 | 70/132; 57/129 | | Medium | Dec ≈ normal |
| **C4b** iPhone colour depth ≠ 24 | 0.34 / 1.18 | 2/27; 1/25 | | Medium | TD: Bumble campaign in Dec only |
| **C3a** Mac, touch points not 0/5 | 0.74 / 1.17 | 0/2; 1/2 | | Medium | TD says fraud, proxy doesn't; few keys |
| **C1b** Android ARM, 0 touch points | 0.86 / 1.62 | 1 key | | Medium | TD campaign in Dec |
| **C7b** storage off | 1.56 / 1.07 | 3/24; 4/26 | | Neutral | |
| **D3a** colour depth 32 | 1.41 / 1.24 | 14/49; 10/43 | | Neutral | |
| **D4c** odd cores | 1.27 / 0.96 | | | Neutral | |
| **C7a** cookies disabled | **0.09 / 0.08** | | 1.63 / 1.39 | **Neutral (Good)** | Almost never High (1%); real users in apps / web views. The TD Roblox signal was a one-key effect |

## Bad by logic: proposed additions (user to confirm)

| Rule | Why it is impossible | Data check |
|---|---|---|
| **iPhone reports more than 6 CPU cores (not Brave)** | No iPhone has more than 6 cores, and iOS Safari reports 4 | 249,028 iPhone Safari sessions report 4 (0.7% High). 6, 8, 12–36 cores are 62–97% High (`../2026-12-30_field-device-params/raw/q9b`). The 9 Uber "genuine" ones report 12–32 cores. Keep "≠ 4 but ≤ 6" as Medium. |
| **Platform `Windows` or `Android`** | Browsers send `Win32` on every Windows PC and `Linux armv…` on Android; no browser sends these strings | 99–100% High on every key, both dates |
| **C1a iPhone/iPad platform with 0 touch points** | Every iPhone and iPad has a touchscreen and reports 5 touch points | 16% High but one key (1–74% of hits on it); **less certain**. Chrome DevTools device mode can produce it. Suggest Strong, not Bad |

## Caveats
- High risk is partly set by DI itself (a low dictionary match feeds the risk). So a rule that tracks "low dictionary match" will look raised on this proxy. That is acceptable for "can DI carry this signal", but it is not independent proof.
- 1/32 sample on one day per date. Rare rules (C9, C1a, C3a, C6c) have few sampled hits.
- "Keys up" uses a 1.5× High-rate threshold per key with ≥ 30 sampled hits.

## Decisions (user, 30 Dec, final)

- **Bad:** 2b, 1c, S6 iOS + monitor screen, **iPhone > 6 cores (not Brave)**, **platform `Windows` / `Android`**.
- **Cut-offs accepted** as above.
- **No per-key exceptions** (Uber included): the "Uber per-key exception" notes in the table no longer apply.
- **Bad is a verdict, not a block.** Mitigation is decided outside DI.
