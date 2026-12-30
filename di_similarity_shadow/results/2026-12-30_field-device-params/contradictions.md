# device_params: internal contradictions (30 Dec 2026)

The user's list of seven checks, plus three found while decoding the field. Each check looks for values **inside one device_params string** that cannot all be true on a real device.

## Step 1: what the 0/1 positions are (decoded)

Method: on `vw_events` (29 Dec 08:00–11:00 UTC, 1/64 sample, QA key excluded), line up each device_params position with the raw browser fields collected in the same event (`q8a`–`q8e`).

| Pos | Meaning | Evidence | Confidence |
|---|---|---|---|
| 1 | `navigator.platform` | equals `FP_NAVIGATOR_PLATFORM` | confirmed |
| 2 | **mobile flag**, from the user agent | 1 on iOS / Android / Fire OS / HarmonyOS; follows "Mobi" / Android in the UA, with a few hundred exceptions | strong |
| 3 | **cookies enabled** | every 0 lines up with `NAVIGATOR_COOKIE_ENABLED = 0` | confirmed |
| 4 | colour depth | equals `FP_COLOR_DEPTH` | confirmed |
| 5 | CPU cores | equals `FP_HARDWARE_CONCURRENCY` | confirmed |
| 6 | **IndexedDB available** | every 0 lines up with `FP_INDEXED_DB = 0` | confirmed |
| 7 | **localStorage available** | every 0 lines up with `FP_LOCAL_STORAGE = 0` | confirmed |
| 8 | **probably WebSQL (`openDatabase`)** | 1 on 17% of Chrome < 119 (1,028 / 5,930) vs 0.5% of Chrome ≥ 119 (330 / 72,212); also 1 on Samsung / Huawei browsers. Not Do Not Track, webdriver, plugins, Bluetooth, battery or HDR | likely, not confirmed |
| 9 | probably sessionStorage | always 1, as is `FP_SESSION_STORAGE` | likely |
| 10 | max touch points | `FP_TOUCH[0]` | confirmed |
| 11 | touch events supported | `FP_TOUCH[1]` | confirmed |
| 12 | touch start supported | `FP_TOUCH[2]` | confirmed |
| 13 | font hash | 5 upper-case hex | confirmed |

**Answer to check 7:** device_params holds **no automation flag**. Sessions with `NAVIGATOR_WEBDRIVER = 1` (Selenium) have device_params identical to normal Linux Chrome. Webdriver, plugins, languages and the headless scores (`HEADLESS_BROWSER_*`) live in other `vw_events` columns, outside the DI signature. The storage and cookie flags (positions 3, 6, 7) *are* in device_params and were tested (C7).

## Step 2: what real devices report (`q9a`, `q9b`; 13 Nov, 1/64 sample, all keys)

- **iPhone reports 4 cores** in every browser (249,028 Safari sessions, 0.7% High). 8 / 12 / 14 / 20 / 24 / 28 / 36 cores on an "iPhone" = 62–73% High; 6 = 97% High.
- **Mac Safari reports 4 or 8. iPad reports 4 or 8.**
- **Brave deliberately randomises cores** on every platform (e.g. Mac 2–10, Windows 2–31, iPhone 2–4) and is mostly Low → Brave is excluded from core rules.
- **Android:** 4–10 normal; 12+ = 86–94% High; 1 = 97.5%; values like 49, 79, 128, 238 on `Linux armv8l` = 100% High.
- **Mac + touch:** 5 touch points on an iPad- or iPhone-sized screen = a real iPad or iPhone in "desktop site" mode (9,401 sessions, 1.2% High). 10 touch points on a MacBook-sized screen (1710×1112, 1440×900 …) is odd: Macs have no touchscreen.

## Step 3: checks vs truth data (all labelled keys, 26 keys, sessions created 11–13 Nov 2026, no sample) — `q10`, per key `q11`

"exp" = expected if the rule picked verified sessions at random within each key. Lift = fraud ÷ expected.

| # | Check | Sessions | High % | Genuine (exp) | Fraud verified (exp) | Lift | Per key (`q11`) |
|---|---|---:|---:|---|---|---:|---|
| 1a | iPhone/iPad platform, 0 touch points | 2,574 | 52.7 | 0 (0.0) | 18 (43.5) | 0.4 | Mostly already High; few get through |
| 1b | Android (ARM), 0 touch points | 8,101 | 13.5 | 0 (0.2) | 12 (176) | 0.1 | Below expected: real no-touch Android (TV boxes, tablets with keyboards) |
| **1c** | **Mobile flag on, 0 touch points, non-standard platform** | 62,159 | 70.9 | **0 (7.5)** | **371 (86)** | **4.3** | **Blizzard 275 of 288 verified are fraud (exp 20); Bumble SMS Mobile 72 vs 13 at only 8% High** |
| 2a | 0 touch points but touch events on | 31,056 | 34.4 | 1 (0.6) | 90 (371) | 0.2 | Neutral |
| **2b** | **Mobile OS, touch points > 0, touch events off** | 95,550 | 31.6 | **1 (3.0)** | **1,890 (195)** | **9.7** | **Roblox Signup 1,541 vs 146; Blizzard 301 vs 35; Badoo Web 28 vs 3.7; ChatAndDate 7 vs 0.9; Bumble 5 vs 1.2** |
| 2c | Touch-event and touch-start flags disagree | 68,960 | 30.1 | 0 (2.6) | 2 (7.1) | 0.3 | Neutral |
| 2d | (reference) desktop, touch points, touch events off | 2,611,629 | 47.9 | 922 (603) | 9,201 (7,659) | 1.2 | Normal on Windows Chrome touch laptops; **not a contradiction** |
| 3a | Mac platform, touch points ≠ 5 (e.g. 10) | 1,166 | 21.9 | 2 (0.2) | 8 (0.5) | 16.9 | Small; Badoo Web / Badoo Social Web |
| 3b | Mac platform, 5 touch points, Mac-sized screen | 1,303 | 5.9 | 0 (0.3) | 1 (2.5) | 0.4 | Neutral (large iPads, Sidecar) |
| 3c | (reference) Mac platform, 5 touch points, iPad/iPhone screen | 234,073 | 13.7 | 10 (40.7) | 1,807 (663) | 2.7 | Real iPads, **but Roblox Signup attackers copy it** (1,634 vs 455, 79% High); normal elsewhere |
| 4a | Colour depth not 24/30/32 | 14,988 | 48.6 | 6 (0.9) | 10 (6.1) | 1.6 | Genuine over-represented → Neutral |
| 4b | iPhone/iPad colour depth not 24 | 339,288 | 5.6 | 16 (30.0) | 6,015 (5,057) | 1.2 | Neutral |
| 5a | Linux x86_64 desktop + software GPU | 589,316 | 45.4 | **176 (48.8)** | 74 (415) | 0.2 | **Uber: 173 genuine vs 44 expected**; Roblox fraud far below expected |
| **5b** | **Linux x86_64 desktop, no panel (available = full screen), hardware GPU** | 606,931 | 50.2 | 60 (73.1) | **3,544 (1,026)** | **3.5** | Roblox Signup 3,344 vs 797; Figma 61 vs 26 (genuine 14 vs 44.5); Uber genuine 46 vs 26 |
| **6a** | **iPhone cores ≠ 4 (non-Brave)** | 71,915 | 86.7 | **9 (0.4)** | 54 (14.2) | 3.8 | Bumble SMS Mobile 34 vs 10.6 (96% High); **Badoo SMS Mobile 11 of 31 verified fraud at 0% High**; **9 genuine all on Uber** |
| 6b | iPad cores ∉ {4, 8} | 194 | 1.0 | 0 | 1 (6.4) | 0.2 | Neutral |
| 6c | Mac Safari cores ∉ {4, 8} | 340 | 70.9 | 2 (0.0) | 3 (0.6) | 5.0 | Small |
| 6d | Android cores > 12 or ≤ 2 | 753,994 | 17.1 | 2 (28.7) | 762 (2,244) | 0.3 | Too broad as written → Neutral |
| **6e** | **Any cores > 64** | 283,145 | 100 | **0 (1.4)** | 30 (10.8) | 2.8 | Already all High |
| 7a | Cookies disabled | 980 | 27.2 | 0 (0.1) | 27 (6.4) | 4.3 | Roblox Signup only |
| 7b | localStorage or IndexedDB unavailable | 414,361 | 7.1 | 28 (45.4) | 436 (1,087) | 0.4 | Neutral (in-app web views, private mode) |
| 7c | WebSQL present on Chrome ≥ 119 | 67,483 | 41.8 | 18 (35.6) | 625 (569) | 1.1 | Neutral: the "version lie" idea does not hold (16 Uber genuine) |
| 8a | Mobile flag on, desktop OS | 9,071 | 77.6 | 4 (0.6) | 28 (31.4) | 0.9 | Already mostly High; genuine over-represented |
| 8b | Mobile flag off, iOS/Android | 4,031 | 1.7 | 0 (0.3) | 0 (85.8) | 0 | Good (apps / SDK web views) |

## Reading

- **The best new checks are 2b and 1c.** Both are clear contradictions (a phone saying "I have touch points" but "I don't support touch events"; a mobile flag with no touch at all). Both work across many keys, and both catch fraud **today's scoring lets through** on Blizzard, Bumble, Badoo and ChatAndDate.
- **6a (iPhone cores ≠ 4) is strong but hits 9 Uber genuine labels** (`q12`). All 9 are "Chrome Mobile iOS" with an Apple GPU, 5 touch points and older iPhone screen sizes (736×414, 812×375, 896×414), but report 12–32 cores; 8 of 9 were rated Medium. Not DevTools emulation (the renderer is the iOS "Apple GPU"); the cause is unknown. So: strong Suspicious, not Bad (D-21).
- **Check 5 (server Linux shape) is medium, as you expected,** and only the "no panel" variant (5b) carries fraud. The software-GPU variant (5a) has *more* genuine users than expected, all on Uber.
- **Check 3 (Apple touch):** the main finding is that "Mac + 5 touch points" is normal (iPads and iPhones in desktop mode). The real anomaly, "Mac + 10 touch points", is rare (1,166 sessions).
- **Check 4 (colour depth):** no evidence. Unusual depths hit genuine users more than expected.
- **Check 7:** automation flags are not in device_params; cookies disabled (7a) has a small Roblox-only signal.

## Proposed classification (adds to `summary.md`)

| Class | Check |
|---|---|
| **Strong Suspicious** | 2b mobile OS with touch points but touch events off; 1c mobile flag with 0 touch points (non-standard platform); 6a iPhone cores ≠ 4 (non-Brave); 6e cores > 64 |
| **Suspicious** | 5b Linux x86_64, no panel, hardware GPU (medium); 3a Mac + touch points ≠ 5; 6c Mac Safari cores ∉ {4, 8}; 7a cookies disabled |
| **Neutral** | 1a, 1b, 2a, 2c, 3b, 4a, 4b, 5a, 6b, 6d, 7b, 7c, 8a |
| **Good / reference** | 2d desktop touch laptops; 3c iPad/iPhone desktop mode (but watch Roblox); 8b |

None is Bad: every strong check either has a genuine label or too few labels to rule one out.

## Not done / caveats

- Decoding used a 3-hour, 1/64 sample (29 Dec). Positions 8 and 9 are "likely", not confirmed; confirming them needs the collector code or an engineer.
- Position 2 follows the UA's mobile reading but not perfectly; the exact rule is unknown.
- Per-key rows need ≥ 3 labels (`q11`), so small keys are hidden there.
- The `q11.sql` file filters the full q10 rule list by code; the run used the same rules with short labels, so the output is the same.
- Brave detection uses `latest_browser_detection_brave`; Brave users it misses would fall into the core-count rules.
