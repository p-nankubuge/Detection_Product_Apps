# Design decisions (and the options not taken)

Choices made while building the shadow evaluator, with the alternatives considered, so they can be revisited when evidence changes. Newest first. Each entry: what was decided, the options, why, and what would make us revisit it.

## 31 Dec 2026 (latest): combining step (one verdict per session)

### D-33. Which mixes of labels add up to Bad (PROPOSED)

- **What:** all decided rules (88: 33 Bad, 15 Strong, 40 Medium) run on each session. Labels are counted per group (UA, BOT, DP, SCR, GL, PLAT, JA4, HW), and each session falls into one cell. Each cell is graded with the D-25 cut-offs on 12 Nov and 3 Dec (sample 1/32).
- **Result:**
  - Strong in 2+ groups: desktop 6.08 / 3.68, keys up 4/5 both dates; mobile 1.91 / 2.40, 4/6 and 3/6.
  - Strong + Medium in 2+ groups: desktop 2.29 / 3.87, keys up 18/28 and 14/24; mobile 1.69 / 3.18, but only 3 keys have 30+ sessions.
  - Strong + 1 Medium: desktop 2.25 / 2.29, keys up 20/37 and 19/37. Mobile fails: 2.04 / 1.14, and on 3 Dec one or two keys hold 13% of mobile.
  - Strong alone: desktop 3.94 / 4.12, but keys up 11/24 on 12 Nov. Mobile 1.27 / 1.61.
  - Medium only: never passes on both dates. A single Medium is at or below normal (0.75–1.07).
- **Proposed:**
  - **Bad** = any Bad rule; or Strong in 2+ groups; or Strong + Medium in 2+ other groups; or, on desktop only, Strong + 1 Medium.
  - **Strong suspicious** = Strong in 1 group (on mobile, with or without 1 Medium), or Medium in 3+ groups.
  - **Medium suspicious** = Medium in 2 groups.
  - **Good** = no label, or a single Medium.
- **Volume:** Bad would be 8.9% / 7.9% of desktop and 3.5% / 6.5% of mobile sessions. Of these, sessions that verified and were not High are about 440k / 280k a day on desktop and 150k / 200k a day on mobile. That is both the possible new catch and the false-positive risk.
- **Options not taken:**
  - Strong + 1 Medium as Bad on mobile: it fails on 12 Nov and rests on one or two keys.
  - Strong alone as Bad: keys up is under half on 12 Nov, and one Strong signal needs other weight first.
  - Counting rules instead of groups.
  - Per-key exceptions.
- **Revisit if:**
  - truth data shows a high false-positive rate in a Bad cell;
  - the 3 Dec mobile Strong + Medium cluster turns out to be one attack, which would make mobile S1+M1 worth retesting.
- **User (31 Dec):** agreed that Medium in 3+ groups counts as Strong suspicious. The rest is still proposed.
- **Tested with similarity (31 Dec):** on Figma 6 / 13 Nov and Blizzard 9 Nov, the verdict was combined with the similarity band (Bad → Band D, Strong → no better than Band C). Band D then catches 10 / 18 more fraud labels on Figma for 5 / 4 more genuine ones, and 34 more fraud labels on Blizzard. Lowering the band for a Medium verdict adds more genuine than fraud labels on Figma, so it is not proposed. See `results/2026-12-31_combining/similarity_x_fields.md`.
- **Results:** `results/2026-12-31_combining/`.

## 31 Dec 2026: combination check 6 (old Chromium in Android WebView / Chrome)

### D-32. Version age on Android is not a signal on its own (DECIDED for now, user 31 Dec)

- **What:** lag = the day's current Chromium (p90 of non-High Android sessions: 157 / 158) minus the claimed version, capped by the Android version cut-off (D-31). Graded in lag buckets, WebView and Chrome separately.
- **Result:** no bucket is raised on both dates. Lift is 0.3-1.6 and jumps around between dates; lags of 4-24 are often cleaner than normal.
- **Why:** the biggest old-version groups are real people on many keys. Example: Chrome 131 on the frozen `Android 10; K`, 56 keys, 2% High, 86% verified. The High part comes from single fleets. Example: one key with 1,927 sessions on one Android 13 / Chromium 119 WebView UA, 100% High.
- **Proposed:** Neutral. The spec's N7 example (an app fleet on a fixed old WebView) is a repeated-exact-UA pattern. It belongs to velocity and the dictionary.
- **Side finding (not graded):** the Android emulator model `sdk_gphone64_x86_64` appears in UAs on 3 keys. This is a candidate "emulator model in UA" check.
- **Decided (user, 31 Dec):** Neutral, as proposed, for now. The emulator-model check is open for later.
- **Results:** `results/2026-12-31_combo-webview-age/`.

## 31 Dec 2026: combination check 5 (browser version vs OS version)

### D-31. Browser version impossible for the OS version (DECIDED, user 31 Dec)

- **What:** read the browser version and OS version from the UA, and flag a browser version newer than the last one released for that OS. Frozen UA parts are not checked: `NT 10.0`, `10_15_7`, `Android 10; K`, and iOS 26's `18_x`.
- **Proposed Bad:**
  - V2: Chromium too new for macOS. 90 / 93 sessions (1/32), 83 / 81% High, lift 10.3 / 7.0.
  - V4a: iOS Safari `Version/` newer than iOS, allowing Safari 26+ on iOS 18 / 19. 237 / 270 sessions, 78 / 86% High, lift 14.8 / 10.4.
- **Proposed Medium:**
  - V1 (Chromium on Windows XP-8.1): 0.63 / 1.97. The biggest group, `Chrome/158` on NT 6.1 / 6.3, is 0% High and ~92% verified.
  - V3 (Firefox on old OS): no key with 30+ sessions.
  - V5 (Chromium on old Android, bots removed): 1.10 / 1.73.
  - Forks such as r3dfox and Supermium keep new versions running on Windows 7, so V1 and V3 aren't logic-impossible.
- **Proposed Neutral:** V4b (Safari older than iOS: in-app UAs with made-up `Safari/` builds).
- **Proposed Strong, as its own label:** B0, a declared bot in a browser-style UA (Googlebot smartphone, GoogleOther, CloudVertexBot, DatadogSynthetics). 86-92% High; keys up 8/15, 6/12 desktop and 5/6, 4/5 mobile. This is honest automation, not a fake device. Letting it through is the customer's choice.
- **Options not taken:** making V1 / V3 Bad (forks exist); a "future version" check (needs a dated release list).
- **Revisit if:** a browser drops another OS (add a cut-off row), or truth data shows V1 is cleaner or dirtier than the proxy suggests.
- **Decided (user, 31 Dec):** as proposed. V2 and V4a are Bad; V1, V3 and V5 are Medium; V4b is Neutral; B0 is Strong, as its own label.
- **Results:** `results/2026-12-31_combo-browser-os-version/`.

## 31 Dec 2026: combination check 4 (JA4 shape vs browser family)

### D-30. Per-browser-family JA4 reference (DECIDED, user 31 Dec)

- **What:** For each browser family in the UA, the reference is the set of JA4 shapes (JA4 chars 1-4 + ALPN + cipher hash) that are >= 0.1% of that family's non-High sessions and appear on >= 5 keys. A session whose shape is not in its family's reference is flagged. Graded both ways: reference 12 Nov tested on 3 Dec, and reference 3 Dec tested on 12 Nov.
- **No Bad:** the reference is learned from data, not from logic (D-25). The logic contradictions are already Bad in D-28 (K3).
- **Proposed Strong:** out of reference for iOS Safari / WebKit (lift 1.57 / 1.84, keys up 8/11, 12/14), Android Chrome (1.63 / 1.93, 4/7, 4/8) and Mac Safari (5.05 / 2.76, 7/8, 7/11). All mobile together is also Strong (1.58 / 1.83, 11/15, 15/20).
- **Proposed Medium:** desktop Chrome (2.43 / 3.36, but only 17/44 and 21/49 keys), desktop Firefox, desktop Opera, Android WebView, Samsung Internet, Android Edge / Opera, iOS Chrome / Edge / Firefox.
- **Proposed Neutral:** desktop Edge (0.22 / 0.54: many clean background-connection shapes) and Android Firefox (too few sessions).
- **Always skipped:** TCP JA4s with the QUIC cipher hash `55b375c5d22e` (Pinterest and Adobe ARP K8 proxies relay QUIC over TCP: 0-3% High, 95-99% verified), non-browser UAs, and the proxy keys.
- **Options not taken:** a fixed hand-written map (goes stale with each browser release); including the extension hash (it changes every release); building the reference from verified sessions only (too little data on keys that rarely challenge).
- **Revisit if:** a browser release makes a family's flag rate jump (rebuild the reference on a rolling 7 days), or truth data shows the desktop Chrome flag is cleaner than the proxy suggests.
- **Decided (user, 31 Dec):** as proposed. The skip rule follows the pass-through proxy definition in `CLAUDE.md` (added by another session the same day): skip TCP JA4s (`t13…`) carrying the QUIC cipher hash `55b375c5d22e` **or** ALPN `h3`. The graded runs skipped only the cipher-hash case; the `h3` part was not re-run.
- **Results:** `results/2026-12-31_combo-ja4-family/`.

## 31 Dec 2026: combination check 3 (hardware consistency)

### D-29. GPU vs browser / cores / mobile flag / touch / screen (DECIDED, user 31 Dec)

- **No new Bad.** The clear hardware contradictions are already Bad in D-27 (WebGL) and D-28 (platform).
- **Proposed Strong:** H2 mobile, a Safari UA with an `ANGLE (` renderer (97% / 94% High, keys up 6/7 and 3/5). This is a candidate for Bad if the user is sure Safari never reports ANGLE strings.
- **Proposed Medium:**
  - H2 desktop (few keys);
  - H1, desktop Chromium UA with the WebKit-masked `Apple GPU`;
  - H4, desktop GPU + mobile flag;
  - H7, desktop GPU + mobile UA + touch;
  - H3, Apple M-chip Chrome with < 8 cores (premise doesn't hold: real Macs do it);
  - H8, Android with 1 core (one key).
- **Proposed Neutral:** H5 (Android phone GPU + wide screen: tablets, DeX), H6 (phone GPU without touch: TV boxes).
- **Decided (user, 31 Dec):** **H2 is Bad** on mobile and desktop: a Safari UA with an `ANGLE (` renderer; Safari never reports ANGLE strings. The rest is as proposed.
- **Results:** `results/2026-12-31_combo-hardware/`.

## 31 Dec 2026: combination check 2 (UA × JA4 / platform / DI OS)

### D-28. UA × platform, UA × JA4, UA × DI OS (DECIDED, user 31 Dec)

- **Context:** all six fields are graded (D-21 to D-27). The user said "move on", so the next step is checking pairs of fields against each other.
- **Method change:** the claimed OS is taken from the UA string, not from `os_at_session_created`. That column disagrees with the UA in 0.37% of sessions (40% High), so the disagreement is its own check (N1).
- **Proposed Bad (logic, data agrees):**
  - P1w: Windows UA with a non-`Win` platform.
  - P1i: iPhone / iPad UA with a non-Apple platform.
  - P1a: Android UA with platform `Win32` / `MacIntel` / `iPhone` / `iPad`.
  - P1l: Linux / ChromeOS UA with the same.
  - P1m′: Mac UA with a non-`MacIntel` platform, **except** platform `iPhone` + Apple GPU. That exception is iPhone "Request Desktop Website": 14% High, 48% verified, kept as real.
  - K3 = C1: Apple TLS with a non-Apple UA.
- **Proposed Strong:** N1 desktop (UA OS ≠ DI OS, naming pairs excluded); K1 mobile (Chromium + `h1` / no ALPN); K4s (iPhone non-CriOS UA + Chrome cipher hash).
- **Proposed Medium:** K1 desktop, K2 (TLS ≤ 1.2), K4c (CriOS + Chrome cipher hash), K5 mobile.
- **Proposed Neutral:** K5 desktop, N1 mobile, P1im.
- **Caution:** Firefox UAs carry the "Chrome" cipher hash `8daaf6152771` at normal risk, so cipher hash alone doesn't identify a browser. A per-browser JA4 family map (C4 / N10) is needed first.
- **Decided (user, 31 Dec):** Bad, Strong, Medium and Neutral exactly as proposed above.
- **Results:** `results/2026-12-31_combo-ua-ja4-platform/`.

## 30 Dec 2026: WebGL field

### D-27. WebGL field: Bad / Medium (DECIDED, user 31 Dec)

- **Proposed Bad (logic):**
  - WB1: software GPU (SwiftShader / llvmpipe) on iOS / iPadOS / Android / macOS. Already List B.
  - WB2: Direct3D renderer on a non-Windows OS.
  - WB3: Apple GPU / Apple M-chip / `ANGLE (Apple,` on Windows / Android / Linux / ChromeOS.
  - WB4: mobile GPU (Adreno / Mali / PowerVR / Xclipse / Immortalis / Maleoon) on iOS / iPadOS / macOS, or on Windows without ANGLE. Windows-on-ARM through ANGLE stays allowed.
  - WB5: Chromium-only WebGL version text under a Firefox or Safari UA.
- **Data check (12 Nov / 3 Dec, 1/32):** most rows are 70–98% already High. The low rows are DI misses:
  - Uber SMS K1 Firefox-UA cluster: 4% High, 100% challenged, 0% verified.
  - Uber SMS K1 "Android" + RTX 4060 Ti: 59 UAs on 2 device_params.
  - DoorDash ATM PoV K4: Linux + Direct3D. This is a single Windows-laptop profile (Arc 140T) claiming Linux, 27,750 sessions on 3 Dec, also on DoorDash Website K1. It is **not** the round-7 Ubuntu fleet: that one is on SwiftShader, with no shared dp + screen.
- **Proposed Medium (proxy, D-25 cut-offs; none reached Strong on both dates):**
  - software GPU on Windows / Linux (List A);
  - WebGL missing (desktop, mobile);
  - partly empty block (desktop);
  - desktop Chromium without ANGLE;
  - bits `16,16,1024,16` (mobile, one key, watch).
- **Dropped:**
  - vendor-vs-renderer mismatch: Neutral, mostly a parsing artifact;
  - Chromium UA with non-Chromium WebGL text: mixes legacy Edge;
  - odd max texture: too small to grade.
- **Why WebGL missing is not Bad:** WebGL can really be off (driver blocklist, privacy settings, app WebViews).
- **Decided (user, 31 Dec):** WB1–WB5 are **Bad**; the five proposed checks above are **Medium**; the dropped ones stay dropped.
- **Results:** `results/2026-12-30_field-webgl/`.
- **Revisit when:** a Bad check is seen firing on a real-device population, starting with Windows-on-ARM and DevTools mobile emulation by developers.

## 30 Dec 2026: UA field

### D-26. UA field: Bad / Strong / Medium (PROPOSED, awaiting user)

- **Proposed Bad by logic (proxy agrees):** U4 headless / automation token; U5 declared crawler / bot; U6 Chrome version never shipped (> stable + 3); U7a Chrome build number doesn't match its version (plain Chrome / WebView UA); U9b Windows NT version that doesn't exist (excluding Adobe Creative Cloud); U13 iPhone / iPad UA with Chrome's engine 537.36; U14w Windows UA with Apple's engine 605.
- **Proposed Strong:** U2b browser UA not starting `Mozilla/5.0 (` (no bot token, not Roblox app).
- **Proposed Medium:** U16 plain desktop Chrome showing its full version (Strong-leaning: fails only Dec High lift, driven by one key); U17 plain Android Chrome with a real model; U19b desktop Chrome >= 2 years old; U7b; U15b; U14a. (U1 typos moved to Bad, see below.)
- **Neutral / Good (real apps):** Adobe Creative Cloud `NT 10.0.0` (Good); Android > 17 (UC / Samsung browsers); iOS 19_0; macOS 10_15_8+; broken spacing.
- **Lesson:** "impossible for a browser" is not always "impossible for a real user": apps write their own UAs. Bad keeps only strings where no real app was found and the proxy agrees. This corrects the spec's N2 example (iOS 19 is seen on real iPhones).
- **Ceiling fix (not adopted, user 30 Dec):** count a key as "up" also when its normal High rate is >= 60% and the rule's sessions there are >= 95% High (1.5x is impossible otherwise). Changes U19b to Strong; device_params rules not re-run.
- **Decided (user, 30 Dec):** a **typo in a word the browser writes itself** (e.g. `Mzoilla`, `Androd`, `Chrom`, `Safri`) is **Bad**, checked against a **maintained word list** (`results/2026-12-30_field-ua/ua_word_list.csv`): correct words, deliberate variants to protect (`Andr0id` Sony TV, `Chr0me` LG TV), typos seen, and look-alikes that are not typos. This replaces U1 typos in the Medium list.
- **Clarified (user):** "make both Bad" referred to the device_params pair (iPhone > 6 cores, platform `Windows` / `Android`), already recorded in D-25. The strict D-25 cut-offs stay; the ceiling fix is **not** adopted.
- **Round 2 proposals (user's six check families, q5/q6):**
  - **Bad by logic (proxy agrees):** typos (T1); HTTP-library UA when the UA starts with the library name (A2); Chrome version not 4 numbers (V2); Chrome minor ≠ 0 (V3); leading zero in a version (V5); desktop Firefox `Gecko/` ≠ 20100101 (V9); Firefox `rv:` ≠ version (K1); Firefox `Gecko/` version ≠ version (K2); Chrome ≥ 120 on Android ≤ 7 (K5); iOS Safari `Version/` ≠ iOS version (K6); Win64 + WOW64 (O3). Automation tools (A1) = U4.
  - **Strong:** desktop Chrome ≥ 110 with an unfrozen platform text (V8). Not Bad yet because one `X11; Ubuntu` cluster is 0% High.
  - **Medium:** Mozilla/4.0 compatible (V1), Chrome patch > 400 (V4), Safari token ≠ 537.36 on Chrome (V6), desktop platform + mobile token (O2; the Windows part looks Bad, the Mac part is the iPad in-app browser), Edge ≠ Chrome major (K3), browser too new for Windows 7/8 (K4), platform-bracket glitches (W2), malformed `(KHTML, like Gecko)` (W3).
  - **Neutral / Good:** other whitespace glitches (W1, W4, W5), iOS frozen-token breaks (V7, Good: in-app browsers), iPad/iPhone wording (O4). V9m and O1 need fixing before they can be graded.
- **Round 3 (user: grade mobile and desktop separately; run on keys):** UA quirk rules are graded per platform, never pooled. Fixes: V9m = Firefox claiming macOS 11+ (now **Bad**, 97% / 79% High); O2 split: Windows/Linux + mobile word **Bad**, Mac + mobile word **Good** (iPad in-app browser); A2 anchored to the start of the UA; O1 matches the `X11;` word. Per key: 0.8% of sampled sessions are UA-Bad, 95% already High but 37% verified anyway. Main disagreements are customers' own monitors and tests (Catchpoint, Cypress, HeadlessChrome on EG, BEXG, CTMUK); Payoneer K2 (proxy key) is open.
- **Round 4 (user: trace the Payoneer mobile cluster):** the cluster is real TikTok, SUGO and Soul in-app browsers. Our typo rule T1 misread app-added words (`app_version/`, `version/vc-`, `android/4362`) as misspellings. DI was right and the rule was wrong. Fix: check a word only when it starts the UA or follows a space or `(`, and is followed by `/` and a digit. T1 mobile drops from 395 / 376 to 17 / 25 sampled hits, and Payoneer drops to 0. The real misspellings that remain (`AppleWebkit`, `Andriod`, a whole UA in lower case) stay Bad. Proposed next: a lower-case `version`, `android` or `mobile` counts only when the whole UA is lower case.
- **Round 5 (user: apply the lower-case fix, re-run q7–q9):** applied. T1 mobile hits are now 5 / 2 sampled (from 395 / 376 before any fix). It catches real misspellings only and stays Bad by logic. Per key on 3 Dec, UA-Bad falls from 21,062 to 20,761 sampled sessions, and 96% of them are already High. Payoneer K2 leaves the list. Strong is unchanged, and Medium gains 19 sessions.
- **Round 6 (user: trace the Payoneer V8 desktop cluster):** 1,509 desktop sessions on 3 Dec (1,152 on 12 Nov), mostly `Windows NT 10.0; WOW64` with Chrome stuck at 132.0.0.0 on both dates, while normal traffic is at 157–158. They come from many machines and 98% are verified, but are challenged about twice as often as normal. This is a hard-coded UA from a tool (UA switcher, anti-detect browser or Chromium-based app). The same strings are 19% High on other keys. V8 fired correctly and **stays Strong**; it is a candidate for combinations with a second signal. No rule change.
- **Round 7 (user: trace the DoorDash X11 Ubuntu cluster):** 9,553 sessions on DoorDash ATM PoV K4 (3 Dec) with a Chrome UA carrying Firefox's `Ubuntu` platform text. The fingerprint is machine-made: 3 screens with available = full size, 4 core counts, both split evenly, and 52 fingerprints for 9,553 sessions. 0% High, 90% verified: **an automated fleet DI misses today**, seen on this key only. V8 stays Strong alone. **Proposed** for the combinations step: V8 + desktop screen with available = full size + few fingerprints for the volume → Bad. Not yet measured on all keys.
- **Round 8 (user: measure the V8 full-screen combination across all keys):**
  - **FS alone is common.** About 20% of desktop sessions have it, with lift 1.9 / 1.7 and keys up 72/141 and 65/139, so it is **Medium**. ATM and kiosk keys have FS at 0% High.
  - **90% of V8 is also FS.**
  - **V8 + FS is the strongest Strong measured so far:** lift 4.57 / 4.65 and keys up 11/16 and 13/17.
  - **V8 + FS + LOWVAR:** lift 7.10 / 4.89, keys up 9/12 and 11/14.
  - **User clarified (settled):** combining signals into Bad is the job of the final combining step, which brings all the agents' outputs together. There, enough Strong (or even Medium) signals together result in Bad. This field phase only grades each check on its own. So **V8 stays Strong**, **FS (desktop) is Medium**, and LOWVAR is a variety signal. Their joint lift in q18 is evidence for the final combining step, not a grade set here. Bad in this phase stays logic-only (D-25).
- **Full table:** `results/2026-12-30_field-ua/summary.md`.

## 30 Dec 2026: Bad by logic; Suspicious graded on all keys

### D-25. Bad is decided by logic; Strong / Medium by an all-keys proxy (supersedes the edge-case thresholds in D-24)

- **Decided (user, 30 Dec):** **Bad is bad**: impossible on any real device or browser, so it is Bad whatever the edge cases. It is decided by logic, not by truth data. Data only checks that the logic isn't wrong.
- **Decided (user):** Suspicious is graded **Strong or Medium on all keys by volume**, not only TD keys. The proxy is whether sessions with the trait are already **challenged / rated High** more than their key's normal. The pass rate when challenged is a bonus. TD confirms where it exists, and a key whose real users have the trait gets a softer penalty on that key only.
- **Why:** DI improvement is not only new uplift; it also means DI carrying signals itself rather than being limited by exact linear matching.
- **Proposed cut-offs (main session):** Strong = High lift ≥ 1.5× the key's normal on both dates and raised on at least half of its keys (≥ 3 keys); Medium = one date only, fewer than half of its keys, or 1–2 keys; Neutral = lift < 1.2 or below 1.5 on both. Full table: `results/2026-12-30_suspicious-all-keys-proxy/summary.md`.
- **Proposed Bad by logic (awaiting user):** iPhone reporting > 6 cores; platform `Windows` / `Android`. C1a (iPhone/iPad with 0 touch points) suggested Strong only, because DevTools emulation can produce it.
- **D-24 edge-case rule:** kept as information, no longer a gate for Bad.
- **Confirmed (user, 30 Dec):** **iPhone reporting more than 6 CPU cores** (not Brave) and **platform `Windows` / `Android`** are **Bad**. The Strong / Medium cut-offs above are accepted.
- **Decided (user):** **no per-key exception for Uber** (or any key). A Strong rule stays Strong on every key; other weights decide whether a session ends up Bad overall.
- **Decided (user):** **Bad is DI's verdict, not an action.** It means "this product says the device is bad". How a customer or the platform mitigates (challenge, block, harder puzzle) is a separate decision outside DI.

## 30 Dec 2026 (final): Bad promotions, Strong / Medium split, edge-case rule

### D-24. Strong and Medium Suspicious; 0.5% edge-case rule

- **Decided (user, 30 Dec):** **2b** (phone with touch points but touch events off), **1c** (mobile flag with 0 touch points) and **S6** (iOS with a PC-monitor screen) are **Bad**.
- **Decided (user):** Suspicious is split into **Strong** and **Medium**, so mixed signals don't pull down the weight of clear ones when the total is added up. Proposed weights: Strong = subtract the culprit field's full weight and cap at Band C; Medium = subtract half the weight. Spec updated.
- **Decided (user):** a rule may be Bad or Strong if real users are **< 0.5%** of its hits that got through (edge-case rate), counted on genuine-label keys (Uber: challenged-and-passed only).
- **Added (main session, to make the 0.5% rule safe):** the rule must also catch fraud above random (both windows for Strong), have ≥ 1,000 passers (or 0 genuine passers if fewer), and not be over-represented among real users on any single genuine-label key. Without these, pure noise like "desktop, available = screen" (0.17%) would qualify, only because Uber labels so few desktop users.
- **Full table:** `results/2026-12-30_edge-case-rates/summary.md`.
- **Open:** C6a (iPhone cores ≠ 4) fails the edge-case rule (12 of 129 passers genuine, 9.3%, mostly Uber). It stays Strong until the user confirms or overrides the downgrade to Medium.
- **Revisit when:** a third window or new genuine-label keys disagree.

## 30 Dec 2026 (latest): device_params contradiction checks, tested on two windows

### D-23. device_params internal-contradiction classes

- **Decided (user, 30 Dec):** C6a "iPhone reports cores other than 4 (not Brave)" = **strong Suspicious**. The user leans towards Bad and thinks Uber SMS K1 is an anomaly, since Uber is the only key that keeps going against the norm (9 genuine labels in Nov, all Chrome on iOS with an Apple GPU and 12–32 cores; 3 genuine vs 3.1 expected in Dec). Kept at strong Suspicious, not Bad, because of those labels (D-21). Becomes Bad if the Uber sessions turn out to be a tool or wrapper, or if Uber is excluded from the genuine-label test.
- **Tested on two windows** (sessions created 11–13 Nov and 2–4 Dec 2026; `results/2026-12-30_field-device-params/contradictions.md`, "Second window"). A check is kept as strong only if it beats random on **both** windows and on more than one key. Checks that were strong in only one window are Suspicious ("campaign-dependent").
- **Options considered:** classify from the Nov window alone (the first proposal). Not taken: Roblox, the largest Nov key, has no Dec labels yet, and three Nov results turned out to depend on Roblox alone.
- **Uber like-for-like (30 Dec, user asked):** Uber labels only challenged sessions, so Uber genuine labels are compared within challenged-and-passed sessions of the same device class (`results/2026-12-30_uber-like-for-like`). Result: 2b, 1c and screen S6 are **Bad candidates** (the challenge is being solved and the passers are not genuine). 5a, 5b, 7c, 8a, 4b and random-string platforms are **never Bad** (real Uber users pass with them). Promotion to Bad is left to the user.
- **Revisit when:** Roblox labels for Dec arrive (labels still landing on 30 Dec), or a third window disagrees.

## 30 Dec 2026 (later): format / typo checks, all truth-data keys

### D-22. Every field check includes format and typo checks; truth data uses all labelled keys

- **Decided (user, 30 Dec):** each field check starts with the **expected format** (shape, allowed characters, known vocabulary) and **typos** that real software never produces, e.g. "Bulid/" for "Build/" in a UA. A typo in a value a browser or OS writes itself is Bad on logic: real software doesn't misspell its own strings. Spoofing tools that hand-type them do.
- **Decided (user, 30 Dec):** truth data covers **40 keys** in November 2026 (Roblox, the Bumble group incl. Badoo / ChatAndDate / Friends, Uber SMS K1, Payoneer CLM K3, Figma, Blizzard, DigitalOcean, Airbnb, GitLab, Grab, Hornet, Agoda, Docusign, FlashGap, WBD Bolt and others), all in `ARK_PROD.STARFLEET.TRUTH_DATA_HISTORY`. Use **all labelled keys**, not just Figma and Blizzard.
- **How to compare across keys:** report each rule's fraud labels against the number **expected if it hit at random within each key** (sum of the key's fraud-label rate among verified sessions), and the same for genuine labels. Only 9 keys send genuine labels (Roblox Signup K2, Uber SMS K1, Payoneer CLM K3, Figma K2, Grab K1, GitLab K1, Roblox Login K1, FlashGap K11, Docusign K2); Uber sends genuine labels only.
- **Applied so far:** screen (`results/2026-12-30_field-screen`). iOS + standard PC monitor size = **strong Suspicious**, not Bad (user, 30 Dec): 13× the fraud expected, but it hits 2 Uber genuine labels. device_params (`results/2026-12-30_field-device-params`; contradiction checks in D-23): only malformed values are Bad; random-string platforms stay Suspicious because 24 Uber genuine users send them (privacy tools); colour depth 32, odd cores and 1 touch point are key-specific (Roblox / Bumble / Badoo fraud, but Figma genuine users over-represented), so they are Neutral as field rules. OS and JA4 were checked on Figma + Blizzard only; re-run them on all keys before deciding.
- **Revisit when:** a key's labels turn out to be a different kind of label (e.g. "completed an SMS" rather than "genuine person"); then report that key separately.

## 30 Dec 2026: three groups per field

### D-21. Good / Suspicious / Bad, field by field; Bad overrides similarity

- **Decided (user, 30 Dec):** every value (and later every combination) is sorted into **Good** (whitelist), **Suspicious** (possible but risky: a weighted penalty, as in spec §2 "Bad and suspicious lists") or **Bad** (impossible). A session with **any Bad value goes to the bad group even if the rest of its fields match a whitelisted device closely**: an impossible value is what a spoofed copy of a real device looks like.
- **Method:** go field by field, checking each field on its own first (does the value exist, is it well-formed, is it obsolete, is it not released yet, is it missing), then combinations.
- **Naming:** the middle group is called **Suspicious**, not "High risk", so it isn't confused with Arkose's own High-risk band.
- **Missing values:** every real session has an OS, so a missing OS is Bad; a missing version is Bad only for OSes whose UA always carries one (Windows, macOS, iOS, Android), and normal for Linux / Ubuntu / HarmonyOS.
- **First field:** OS + OS version, `results/2026-12-30_field-os/findings.md`.
- **Revisit when:** a Bad rule turns out to catch genuine users on truth data (move it to Suspicious).

## 26 Nov 2026 (later): align with the Device Outlier Intelligence design

Context: the runs so far built a **per-account** whitelist (Figma: effectively one key), **binary** pair checks, and **one threshold per dictionary × platform cell**. The design ([Device Outlier Intelligence - Design](https://arkoselabs.atlassian.net/wiki/spaces/FP/pages/895516676)) and the user describe something different. Superseded parts: D-5/D-9 (binary / two-level pairs, as the pair *grading*), D-12 (whitelist scope, now the vertical first), D-13 (per-cell p99 level). Kept: platform groups for seen-before lookups, physical screen size, null fix, per-key thresholds (D-11), Dict 63 exemption removed.

### D-17. Whitelist pooled across the vertical, with eligibility rules

- **Status: deferred to the dictionary clean-up phase** (user, 26 Nov): this phase improves matching (similarity vs strict exact match) and thresholds on the dictionary DI uses today for each key; the clean-up agents (whitelist-builder, impossible-combos, gate-reviewer) build and clean the trusted dictionaries next.
- **Decided (for that phase):** build the whitelist from all keys in the vertical dictionary (e.g. `general_internet`), keeping only signatures that meet the design's eligibility rules (§3.2.2; approximated over the available window and stated). The account dictionary is an optional stricter layer.
- **Options considered:** per key; per account (what layer 1 did); **pooled vertical + eligibility** (chosen); all keys.
- **Why:** pooling gives more diverse device signatures, so something new on one key isn't suspicious if it's normal on others. Figma's account has one live key, so an account-only whitelist judges Figma against its own thin traffic; that is a likely reason for the never-seen and pair-check over-firing.
- **Revisit when:** vertical membership is formally defined (today inferred from `di_dictionary_used`), or a vertical mixes very different clients (e.g. custom apps).

### D-18. Field combinations graded common / rare / never

- **Decided:** for each checked pair (UA × device_params, screen × device_params, screen × WebGL, screen × platform group), measure how often it appears among devices of the same platform group in the pooled whitelist, and grade **common / rare / never**. The cut-off is **measured first** (where High risk starts to rise), then fixed in the spec.
- **Options considered:** exact / coarse yes-or-no (D-9); fixed cut-off of 0.1%; fewer than 3 accounts; **measure first** (chosen by the user).
- **Revisit when:** the measured cut-off differs a lot between platform groups or verticals.
- **Measured (26 Nov, `results/2026-11-26_similarity-v4/frequency_bins.md`):** on desktop, rare-but-seen pairs are no riskier than common ones (every frequency bin 0.4–1.3× the 4.9% baseline), so **no frequency cut-off on desktop**; "rare" stays "coarse pair seen, exact pair never seen". Mobile: screen × device_params (coarse) and screen × platform group seen in fewer than ~1e-4 of whitelist sessions are rare (≈2.3×, but only 10 High sessions). Applying this changes no band on Figma (v4 = v3).

### D-20. Desktop Band D trigger (CLOSED 30 Dec: keep the current trigger T0)

- **Leading:** desktop Band D if (a) a **coarse UA × device_params pair was never seen** together, on its own; or (b) **2 or more warning signs**; or the existing 2 failed checks / 1 failed check + 1 warning; with (c) **screen × WebGL failure counted as a warning sign**, not a failed check. Mobile unchanged.
- **Evidence (Figma, 20 Nov 12:00–14:00):** never-seen pairs by risk on desktop: coarse UA × device_params 18.4% High (3.7×), exact UA × DP 10.3%, exact screen × DP 9.3%, screen × platform group 10.5%; screen × WebGL 2.1% and coarse screen × DP 1.4% (below the 4.9% baseline). With a + b + c: 732 sessions in D at 11.9% High vs 4.1% passing, **desktop G3 2.77×** (v3: 0.70×); all 16 High sessions of the v1 Dict 15 group reach D. Cost: demoted 176 → 339, G1 71.0% → 67.0%.
- **Options considered:** v3 trigger (G3 0.70×); each of a, b, c alone (2.24×, 1.61×, 0.89×); uniform frequency cut-offs 1e-4 / 1e-3 (1.12×, 1.51×); **a + b + c** (best).
- **Before deciding:** a second window or day, and truth data (Figma Legit / Nonlegit, or Blizzard Nonlegit) to confirm the extra Band D sessions are bad, not just High risk.
- **Confirmation (26 Nov, `results/2026-11-26_similarity-confirm/`): not confirmed.** Figma 6 Nov with labels: genuine users in Band D 3.3% → 7.3%, fraud in Band D 7.6% → 12.1%; added sessions 47% Nonlegit vs 43% overall (no enrichment). **Part (a)** is consistent with Chrome 157 release drift (coarse UA = browser + major version, so a new major version is "never seen" with any device_params) and leans Legit: **dropped until the coarse UA key treats a newer browser major as neutral**. **Part (b)** (2+ warnings) has label support on small counts (15 Nonlegit vs 6 Legit); warning signs carry signal (Nonlegit share 38% / 56% / 65% at 0 / 1 / 2 warnings). Next: re-test (b) + (c) and a version-safe (a) on another labelled day.
- **Re-test (30 Dec, `results/2026-12-30_similarity-retest/`), three labelled days, full days, no sampling: keep T0.**
  - The version-safe part (a') barely changes anything (it applies to 154–332 sessions a day, misses the Chrome 157 case because Chrome 158 was already on the whitelist, and can only add Band D).
  - T2 (a' + b + c): genuine users in Band D roughly double on both Figma days (6 Nov 3.7% → 6.6%; 13 Nov 3.5% → 7.3%) for +3–5 points of fraud caught; Blizzard +0.8 points.
  - T3 (b + c only): helps on 6 Nov (+15 fraud vs +6 genuine) but reverses on 13 Nov (+8 vs +13); Blizzard +0.2 points.
  - T0's own Band D is the most fraud-heavy over the two Figma days (113 Nonlegit vs 76 Legit); everything the new triggers add is less fraud-heavy.
  - Extra variant T2r (rollout-safe "newest" = newest major with ≥ 5% of the browser's whitelist sessions): better on 6 Nov (desktop G3 2.32×), no better on 13 Nov, still not better than T0.
- **Revisit when:** the dictionary clean-up phase (bad / suspicious lists) changes what Band D holds, or a larger labelled sample is available.

### D-19. Threshold per matched signature: expected × multiplier (DECIDED 30 Dec: m = 5, floor min(11, key's current threshold), short- and long-term)

- **Decided:** fire when a matched signature's rolling 40-minute count (current + previous 20-minute bucket, DI's own count) > max(floor, expected × multiplier). Expected = the signature's normal share of the key's sessions (7 days) × the key's sessions in the same two buckets. Multiplier by dictionary, small floor; both calibrated on Figma and Blizzard.
- **Options considered:** one p99 per dictionary × platform cell (D-13 runs); the signature's own p99; the design page's defaults literally (absolute 200 / percent 0.08); **expected × multiplier** (chosen by the user).
- **Why:** the design ties the threshold to how common *that* signature normally is; one limit per cell treats a hugely common signature the same as a rare one, which is a likely reason per-cell limits over-fired on Figma's common signatures.
- **Revisit when:** calibration can't find a multiplier that passes G7 and G8 together.
- **Calibration result (26 Nov, `results/2026-11-26_thresholds-per-signature/`, short-term only), not decided.** Leading option: **m = 5, floor 11** (in practice floor = min(11, key's current threshold)).
  - Figma (20 Nov): 335 fires (56.7% High) vs 381 recorded / 179 effective today; clean-traffic fires 96 vs 131; G7 0 failing cells.
  - Blizzard (9–11 Nov; labels 9 Nov only, 3,670 of 5,718): 141 Nonlegit caught vs 4 today; clean fires 173 vs 974; G8 pass; G7 fails 4 cells (Dict 31 Desktop 50 clean fires vs 0, not profiled).
  - The floor matters far more than the multiplier: floor 5 catches ~3.4× more Blizzard labels (477–490) but fails Figma G7 in 14–17 cells.
  - Open before deciding: score 10–11 Nov labels; profile Blizzard Dict 31 Desktop and the lost Figma fires; test floor 8; calibrate long-term; Figma Legit-label false-positive rate.
- **Confirmation (26 Nov, `results/2026-11-26_thresholds-confirm/`): m5 f11 remains the leading option.** Blizzard 9–11 Nov: 198 of 5,718 fraud labels caught vs 5 today, clean fires 173 vs 974. Figma 6 Nov: genuine-user labels fired on 2 of 807 (0.25%), the same 2 as today; no fraud label fired by any velocity rule. **Floor 8 not adopted** (Blizzard +156 caught, but Figma +185 fires, 6 more genuine users fired on, no Figma fraud caught). Long-term (two-day) check: never fires on Figma, +21 labels on Blizzard; proposed as short- or long-term breach, floor min(660, key's current LT). Weak spots look like short bursts (consistent with, not proven).

## 26 Nov 2026: threshold gates

### D-15. G8 tests Blizzard registration, not Payoneer; G7 compares the same cell

- **Decided:**
  - **G8:** on Blizzard ROW Registration K2, clean-traffic firing ≤ today and more TD Nonlegit sessions caught than today. Payoneer is dropped from the threshold gates.
  - **G7:** compare each cell's clean-traffic firing with **today's firing in the same cell**, not the dictionary average.
- **Options considered:** keep Payoneer (L1) as G8; replace it with another proxy key; **replace it with a second normal registration key that has labels** (chosen).
- **Why:**
  - Payoneer is a proxy key: every user shares the proxy's JA4, so DI sees huge repeat counts (477–746) at Dict 1. No threshold level fixes that; it's a fingerprint problem for the similarity side (proxy keys get JA4 weight 0). It says nothing about whether thresholds are well set. Not comparable with Figma (user, 26 Nov).
  - Blizzard ROW Registration K2 is a normal registration key with Nonlegit labels, so it measures uplift directly.
  - G7 per dictionary average made two cells "fail" in thresholds v3 that fired no more than today in the same cell (Dict 3 Desktop 27 vs 30; Dict 15 Win RD/VM 4 vs 4).
- **Revisit when:** Payoneer-type proxy keys show up in threshold firing again after the similarity side handles them.

### D-16. No "identical managed fleet" exception for thresholds (for now)

- **Decided:** don't exempt signatures that come from few IPs / one network (the Figma Dict 63 Linux group: one signature, 4 IPs in one /24, two bursts, mostly verified).
- **Options considered:** exempt low IP-diversity signatures; exempt known institutional networks (ISP / ASN allow-list); **no exception** (chosen).
- **Why:** "many identical devices from few IPs" is also what a bot farm on one IP looks like, the classic attack velocity is meant to catch. The fleet group was mostly verified, so a challenge costs them little.
- **Revisit when:** truth data shows real fleets being labelled Legit and losing sign-ups, or an ASN allow-list is available from another team.

## 25 Nov 2026 (night): threshold level (under test)

### D-13. How to stop per-key thresholds over-firing on clean traffic (G7)

- **Status:** superseded by D-19 (per-signature threshold, decided 30 Dec). Kept for the record.
- **Result (Figma K2, replay 20 Nov):** clean-traffic fires p99 301 → floor 5: 203 → p99.9: 83 (today 84 effective); total fires 698 / 500 / 218; High% of fires 44 / 48 / 47; G7 failing cells 14 / 11 / 4; K3 (Adobe) firing 91% / 91% / 85% (today 77%; p99.9 loses the Dict 63 Desktop part); G8 (Payoneer) fails in every variant (counts 477–746, a similarity problem, not a threshold one). p99.9 and p99.9 + floor 5 gave identical results on Figma; the floor only protects low-volume cells.
- **Trade-offs of p99.9 + floor 5:** almost no new detection on Figma beyond enforcing Dict 63 (91 fires, 53% High, hidden by today's exemption); loses 40 fires today's flat 11 catches (not profiled); noisier day to day than p99; doesn't remove the Dict 63 Linux fleet group (counts up to 24).
- **Before deciding:** profile the 40 lost fires; test a fleet / IP-diversity exception; re-check on a second key with truth data and a full (non-sampled) Adobe base.
- **Context:** thresholds v2 (`results/2026-11-25_thresholds-v2/`): Figma's own base p99 is 2–9 sessions per signature per 40 min, so thresholds after multipliers are 3–10 vs today's flat 11. Fires on clean traffic rise from 118 to 301 on 20 Nov; G7 fails in 15 cells.
- **Options being tested:**
  1. p99 as now (baseline).
  2. **Floor:** base never below 5 (before multipliers).
  3. **p99.9** instead of p99.
  4. **p99.9 + floor 5.**
- **Not tested yet:** floor at today's threshold (would remove any tightening); a larger minimum volume per cell; a per-signature IP-diversity exception for identical managed fleets (Dict 63 Linux case).
- **Judge by:** G7 (clean-traffic fires vs today), High risk among fires, K3 (Adobe) still firing, G8 (Payoneer), the Dict 63 Linux group.

## 25 Nov 2026 (evening): scope of thresholds and whitelists

Context: the thresholds run (`results/2026-11-25_thresholds/`) fell back to all-keys cells for 15 of 35 Figma cells, which made Dict 1 looser than today (35 vs 11). Clarified: thresholds are per key; the dictionary whitelist is shared across a group of keys (a vertical or an account) so known devices are learned faster.

### D-11. Threshold fallback stays within the key

- **Decided:** key × dict × platform group → key × dict across all platform groups → the key's current threshold. A fallback value never exceeds the key's current threshold. All-keys cells are a cross-check only.
- **Options considered:**
  1. Fall back to the all-keys cell (old spec wording): not per key, and loosened Dict 1.
  2. Key's current threshold for every thin cell: simplest, but throws away the key's own data where a pooled cell is big enough.
  3. Pool within the key, uncapped: per key, but a pooled cell could still exceed today.
  4. **Pool within the key, fallbacks capped at the key's current threshold** (chosen).
- **Why:** keeps every threshold per key, and no thin cell gets looser than today. Real (non-fallback) key cells may still exceed today's threshold where the key's own clean traffic supports it.
- **Revisit when:** a key has so little volume that most cells end at the current threshold (the design then adds nothing for that key), or a key's pooled cell is clearly too tight for one platform group.

### D-12. Whitelist scope = the keys that feed the key's DI dictionary

- **Decided:** find the dictionary a key is matched against (`di_dictionary_used`). Account dictionary (value = account ID) → whitelist from **all keys on the account** (`account_id`). Vertical dictionary (value = a name, e.g. `general_internet`) → all keys in the vertical; proxy = keys whose `di_dictionary_used` is that name, until vertical membership exists.
- **Options considered:** per key (layer 1 so far); keys sharing `di_dictionary_used` (first version of this decision: confuses what a key is *matched against* with what *feeds* the dictionary); all keys; **the dictionary's learning scope** (chosen).
- **Why:** an account dictionary learns from all the account's keys and a vertical groups more keys, so known devices are learned faster; the whitelist should match that. Figma has 2 production keys, Login and Registration. On 19 Nov the account (`23454`) showed Registration Production K2 (on the account dictionary) and two development keys matched against `general_internet` (Login Development 1, Registration Development K2; 315 sessions); the Login Production key (`955D26AF-…`) was live 1 Oct → 1 Nov 10:13 UTC (up to 1.39M sessions/week, more than Registration) and has had ~10 sessions since. So for November windows the account dictionary is effectively Registration only, and the layer-1 and thresholds runs (13–20 Nov) used the right scope. **Any October run must include Login.**
- **Open:** (1) why Figma Login Production stopped on 1 Nov (integration change, removal or outage; if it returns, Figma's account whitelist roughly triples); (2) whether development keys, which are matched against a vertical, also feed the account dictionary. Assumed: production keys feed it; development keys likely shouldn't.
- **Revisit when:** vertical membership is defined, or a dictionary mixes very different traffic (e.g. web and mobile-SDK keys in one account).

## 25 Nov 2026 (later): changes after layer 1 v2

Context: layer 1 v2 (`results/2026-11-25_layer-1-v2/`) halved Band D, but desktop checks still didn't separate risk (G3 1.05x), most remaining desktop Band D came from screen pairs on resized windows, and the v1 Dict 15 group (UA × DP + screen × DP failures, 16 of 51 High risk) left Band D under coarse pairs. Not yet re-run.

### D-8. Screen = physical size only

- **Decided:** compare screens on the physical size (`w,h`, the part after `::`) everywhere: scoring, never-seen values and pair checks. The available size (`avail_w,avail_h`) is ignored.
- **Options considered:** physical size in the checks only, keeping the full string in scoring; **physical size everywhere** (chosen).
- **Why:** the available size changes when a user resizes the browser window or the taskbar moves, so it describes the window, not the device. Using it anywhere makes ordinary resizes look like new screens.
- **Revisit when:** a re-run shows bots varying the available size while copying a common physical size (the available size could then be a signal worth a separate check).

### D-9. Two-level pair checks (supersedes D-5)

- **Decided:** coarse pair never seen together = failed check; coarse pair seen but exact pair never seen = one warning sign. Warning signs count toward the desktop Band D trigger (1 failed check + 1 warning sign = D); on mobile they are reported only.
- **Options considered:**
  1. Exact pairs as failed checks (v1): over-fired on low-risk sessions.
  2. Coarse pairs only (v2): lost the Dict 15 signal.
  3. **Two-level, exact-only mismatch = warning sign** (chosen).
  4. Two-level, and 2+ exact-only mismatches alone = Band D: likely to bring back v1's over-firing.
- **Why:** keeps exact-pair information without letting it demote on its own. Under this rule the Dict 15 group (no coarse failures in v2) still won't reach Band D on desktop unless it also has a failed check; the next run reports High risk by number of warning signs to show whether option 4 is needed.
- **Revisit when:** sessions with 2+ warning signs and no failed check have clearly higher High risk (or TD Nonlegit) than sessions with 0–1.

### D-10. Empty or unparsed values never match

- **Decided:** a field that can't be parsed gets no credit, full or partial, against any whitelist value.
- **Why:** Snowflake `HASH(NULL) = HASH(NULL)` gave 39 sessions ½ UA credit in both layer 1 runs.

## 25 Nov 2026: similarity-scorer "Seen-before rules"

Context: layer 1 on Figma K2 (`results/2026-11-25_layer-1/notes.md`) showed demotions driven by exact-value checks on mostly low-risk sessions, and "seen before" checked per exact OS family.

### D-1. Does an older, unseen OS version count toward Band D?

- **Decided:** no. It is reported as a warning in the output, but it doesn't count toward the Band D trigger and is not a failed check.
- **Options considered:**
  1. Failed check (the earlier standalone wording).
  2. Warning sign that counts toward Band D, like a never-seen desktop screen or device_params (so 1 failed check + old OS version = D).
  3. **Reported only, doesn't count toward Band D** (chosen).
- **Why:** OS version is the least reliable field: frozen for ~100% of Windows, ~92% of Android and ~75% of macOS sessions on Figma through 24 Nov, with a fix rolling out unevenly. iOS showed 73 versions in one week, so older versions are common on real phones. Layer 1's main problem was over-firing demotions; another weak trigger would add to it.
- **Revisit when:** truth data (or known cases) shows old-unseen-version sessions are clearly riskier than others in the same band, or the frozen-version fix is fully rolled out.

### D-2. How to handle frozen OS versions

- **Decided:** decide from the data in each run. If one version covers ≥ 90% of an OS line's whitelist sessions, treat that line as frozen and skip the check (also skip sessions reporting the frozen value).
- **Options considered:** hard-code which OS families are frozen; drop the OS version check entirely; **data-driven threshold** (chosen).
- **Why:** the freeze is being fixed for part of the population (expected some time in November), so a hard-coded list would go stale. On Figma, `os_version_at_session_created`, `LATEST_OS_VERSION` and the DI signature showed no change through 24 Nov; `LATEST_SEC_CH_UA` carries browser version only.
- **Revisit when:** the field carrying the fixed version is identified (the 90% threshold may need tuning), or a run shows a family flipping between frozen and not.

### D-3. OS lines for version comparison

- **Decided:** iOS and iPadOS compared together; Android, Windows, macOS, ChromeOS, Linux each on their own.
- **Why:** iOS and iPadOS share version numbers (26.6.1, 27.0.1, 27.2 lead both); versions aren't comparable across other OSes.

### D-4. Closest-device search anchor

- **Decided:** stays per exact OS family. Only the "seen before" lookups move to platform groups.
- **Options considered:** anchor on platform group too.
- **Why:** the request was about "seen before"; the scoring weights are per OS, and comparing a Windows session's fields with a Mac's for similarity would mix weights.
- **Revisit when:** sessions are seen failing to find any close device only because their OS family is rare on the key (e.g. iPadOS, Ubuntu).

### D-5. Coarse values for pair checks (superseded by D-9)

- **Decided:** pair checks ("never seen together") use UA = browser family + major version, and device_params = platform, CPU cores, colour depth, touch (font hash and storage/cookie flags dropped). Screen and WebGL renderer unchanged. Single-value never-seen checks stay exact.
- **Options considered:** keep exact pairs; coarse values everywhere; **coarse for pairs only** (chosen).
- **Why:** exact device_params and UA rarely repeat within 7 days even on real devices (layer 1: e.g. 31→D screen pairs, 49 sessions, 0 High risk). Keeping single-value checks exact is safe because they are now warning signs, not failed checks.
- **Revisit when:** a re-run shows pair checks no longer separate risk (they fire too rarely), or a known bad case passes because of the coarser match.

### D-6. device_params never seen

- **Decided:** desktop (Desktop, Linux, Windows RD/VM, Other) = one warning sign; mobile = failed check (unchanged).
- **Why:** on desktop it was the largest single cause of demotion (294 of 587 in 7→D) and, counting as both a failed check and the never-seen extra, forced Band D alone. Mobile was not asked about and mobile device_params are more uniform.
- **Revisit when:** mobile demotions from new device_params turn out to be mostly low-risk.

### D-7. Software renderers in standalone mode

- **Decided:** sessions with SwiftShader, llvmpipe, VirtualBox or VMware renderers go to platform group **Other** in standalone mode (where List A/B/C aren't applied). Other uses the desktop Band D rule.
- **Why:** spec §4 says List A/B/C sessions need no group because they're excluded; standalone doesn't exclude them, so they need somewhere to go.
