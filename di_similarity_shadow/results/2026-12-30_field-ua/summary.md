# Field 5: UA (user agent), checked on its own

- **What the UA is:** the text a browser sends to describe itself, e.g. `Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36`. It names the OS and version, the engine (AppleWebKit 537.36 = Chrome's, 605.1.15 = Apple's) and the browser and version.
- **Where it sits in DI:** part 5 of the signature (Dict 31). It is exactly the browser's full UA: 2,751,946 of 2,751,947 sampled sessions match `ua_at_session_created` (q1a). 3.8% of sessions have no DI signature and are left out.
- **Method (D-25):** Bad is decided by logic (a real browser cannot produce this text), and the all-keys proxy only sanity-checks it. Suspicious is graded Strong or Medium by the proxy: are sessions with the trait rated High / challenged more than their own key's normal, on two dates (12 Nov and 3 Dec 2026), on how many keys. Pass ratio is the bonus.
- **Data:** all keys except the QA key, sessions with a DI signature, **1/32 sample**, one day per date. Counts are sampled sessions; ×32 ≈ daily volume.
- **Queries:** `q1a` (signature UA = full UA), `q1b` (typo scan), `q1c` (version profile), `q2` (19 rules, first pass), `q3` (refined: real apps split out). Raw results in `raw/`.

## What the profile showed (q1, 3 Dec)

| Part of the UA | Real values | Made-up or odd values found |
|---|---|---|
| Chrome version | 158 stable (986k sampled), 159 beta, 160 dev, 161 canary | 164, 300, 623, 777, 25198, 1725595 |
| Chrome build number (fixed per version: 158 → 8127, 157 → 8103 …) | one build per version | "Chrome 152" with builds 1234, 9876, 4567, 7312 (~1,400 each); 158 with 4370 |
| Windows NT | 10.0 (Windows 10 and 11 both say 10.0), 6.x, 5.x | `10.0.0` (3,082), `11.0` (31) |
| Android | 4 … 17 | 20–33 and 999 (these are Android *API levels*, not versions) |
| iOS | 12 … 18, 26, 27 (Apple skipped 19–25) | `19_0` (30) |
| macOS | frozen `10_15_7` (Chrome / Safari), `10.15` (Firefox) | `10_15_8`, `10_15_9` (never released), `77_7_8` |
| Engine | 537.36 for Chrome-based, 605.1.15 for Apple | iPhone UAs with 537.36; Windows with 605.1.15 |
| Typos in fixed words | — | `ADROID` (50), `Bulid` (10), `AppleWebkit`, `Built`, lowercase `chrome` / `windows` / `iphone`: 1–16 each |
| Automation / bots | — | `HeadlessChrome` (13,160), crawler tokens (Googlebot, bingbot, meta-externalads …) |

## The main lesson: "impossible for a browser" is not always "impossible for a real user"

Several strings that no browser writes turned out to come from **real apps** that write their own UA. The proxy caught them because their sessions are rated High *less* than their key's normal:

| String | Who writes it | High % (Nov / Dec) | Verdict |
|---|---|---:|---|
| `Windows NT 10.0.0` + `CreativeCloud/` | Adobe Creative Cloud desktop app | 0.5 / 0.5 | **Good** (protect) |
| `Android 29`, `Android 31`, `Android 26` | UC Browser, Samsung Browser, a Firefox build, all on one key | 0.7 / 17 (lift 0.5) | Neutral |
| `iPhone OS 19_0` + `Version/26.0` | real iPhones on 11–15 keys (probably an early iOS 26 beta string) | 12.5 / 3.3 | Neutral |
| `Mac OS X 10_15_8` | real Macs on 26–29 keys | 7.7 / 4.5 | Neutral |
| UA not starting `Mozilla/5.0 (` | partly the Roblox app (`Mozilla/5.0 AppleWebKit/605.1.15 … ROBLOX Android App`) | — | Roblox split out (see U2b) |
| Safari engine 605 on Android | an OPPO / Huawei OEM browser | 38 (13 hits) | Android part Medium |

So the Bad list below only keeps strings where **no real app was found** and the proxy agrees.

## Proposed grading (D-25 cut-offs, applied strictly)

Lift = High rate ÷ the key's normal High rate. "Keys up" = keys (≥ 30 sampled hits) where the rule's High rate is ≥ 1.5× the key's normal.

### Bad by logic (proxy agrees)

| Rule | Why it's impossible | Sampled hits Nov / Dec | High % | High lift | Pass ratio |
|---|---|---:|---:|---:|---:|
| **U4** headless / automation token (`HeadlessChrome`, PhantomJS, Puppeteer, Playwright, Selenium) | the browser says it is automated, not a person's browser | 10,507 / 13,160 | 98 / 99 | 2.12 / 1.67 | 0.22 / 0.32 |
| **U5** declared crawler / bot (Googlebot, bingbot, Amazonbot, meta-externalads, "compatible; …bot" …) | says it is a bot | 13,729 / 22,729 | 91 / 96 | 5.98 / 5.87 | 0.03 / 0.04 |
| **U6** Chrome version never shipped (> stable + 3, or 0) | the version did not exist on that date | 513 / 32 | 25 / 13 | 1.29 / 1.42 | **0.04** / 1.76 |
| **U7a** Chrome build number doesn't match its version (plain Chrome / WebView UA) | Chrome's build number is fixed per version; a mismatch only comes from hand-editing | 2,959 / 1,298 | 75 / 45 | 2.44 / 2.96 | 0.14 / 0.36 |
| **U9b** Windows NT version that doesn't exist (`11.0` …, Creative Cloud excluded) | Windows only reports 5.x, 6.x, 10.0 | 38 / 32 | 63 / 75 | 2.23 / 1.79 | 0.41 / 0.00 |
| **U13** iPhone / iPad UA with Chrome's engine (537.36) | every iOS browser must use Apple's engine (605) | 265 / 25 | 98 / 52 | 2.05 / 3.80 | 0.00 / 0.00 |
| **U14w** Windows UA with Apple's engine (605) | Safari for Windows died in 2012 (engine 534) | 68 in Dec | 94 | 1.96 | 0.55 |

Notes:
- U6 Dec and U9b / U13 / U14w are small; they rest on the logic, not the proxy.
- U4 fails "keys up ≥ half" in Dec on the strict count (13 / 27) only because many of those keys already rate most traffic High, so 1.5× is impossible (see the ceiling note below). 98.5% of its sessions are High.
- U5 includes good bots (Googlebot). As agreed (D-25), Bad is DI's verdict ("not a person's device"); allowing good bots is a mitigation decision.

### Strong Suspicious

| Rule | Hits Nov / Dec | High lift | Keys up | Pass ratio | Why not Bad |
|---|---:|---:|---|---:|---|
| **U2b** browser UA not starting `Mozilla/5.0 (` (no bot token, not Roblox) | 862 / 424 | 3.32 / 1.97 | 4/6; 3/4 | 0.20 / 0.30 | some real apps put their name first (`Autoplius.lt/5.0.1 Mozilla/5.0 …`) |

### Medium Suspicious

| Rule | Hits Nov / Dec | High lift | Keys up (ceiling-aware) | Chal lift | Pass ratio | Why Medium |
|---|---:|---:|---|---:|---:|---|
| **U16** plain desktop Chrome showing its full version (real Chrome shows `X.0.0.0` since v113) | 8,990 / 63,001 | 1.96 / **0.64** | 17/27 (21); 10/26 (15) | 2.51 / 1.54 | 0.38 / 0.37 | High lift fails in Dec: 67% of Dec hits are on one key that already rates most traffic High. Challenged lift and pass ratio are strong on both dates. **Strong-leaning** |
| **U17** plain Android Chrome with a real phone model (real Chrome shows `Android 10; K` since v110) | 12,696 / 22,517 | 2.69 / 1.52 | 6/10; **4/11** | 1.11 / 1.35 | 0.17 / 0.29 | under half the keys in Dec |
| **U19b** desktop Chrome ≥ 2 years old (app hosts like old Edge / Electron excluded) | 38,718 / 50,405 | 1.56 / 1.70 | 28/58 (37); 25/59 (35) | 1.31 / 1.31 | 0.48 / 0.70 | just under half the keys (48%, 42%); **Strong with the ceiling fix** |
| **U7b** build mismatch, UA with extra tokens (OEM browsers, apps) | 1,114 / 431 | 1.56 / 1.14 | 1/4; 1/4 | | 0.88 / 1.21 | raised in Nov only; OEM browsers write odd builds |
| **U15b** Chrome UA with an old engine (534.30 / 533.1: old Samsung / OEM stock browsers) | 406 / 165 | 1.51 / 1.12 | 2/6; 0/3 | | 0.44 / 1.06 | raised in Nov only |
| **U14a** Android UA with Apple's engine (605) | 13 in Nov | 3.46 | — | | | an OEM browser does it; tiny |
| **U1** typo in a fixed UA word (`ADROID`, `Bulid`, `AppleWebkit` …) | 64 / 62 | 1.80 / 0.68 | 0/0; 0/1 | | | mostly in cheap phones' ROM build names (`A17 Pro Max Build/ADROID15.0`); raised in Nov only |

### Neutral / Good

| Rule | High lift Nov / Dec | Note |
|---|---|---|
| U9a `NT 10.0.0` Adobe Creative Cloud | 0.04 / 0.01 | **Good**: protect |
| U10 Android > 17 (API level in place of version) | 0.54 / 0.48 | UC / Samsung browsers, one key |
| U11 iOS 19 | 0.73 / 0.13 | real iPhones |
| U12 macOS 10_15_8+ | 1.08 / 0.82 | real Macs |
| U3 broken spacing (double spaces, trailing space) | 0.58 / 1.06 | apps (Roblox, iOS Storefront) add extra spaces |
| U18 reduced `Android 10; K` but full Chrome version | 1.17 / 0.61 | tiny |
| U8 Firefox version never shipped | — | no hits |

## Ceiling note (proposal, not applied)

"Keys up" needs the rule's High rate to be ≥ 1.5× the key's normal. On a key where 70% of traffic is already High, that would need 105%, which is impossible. The ceiling-aware count also counts a key as up when its normal High rate is ≥ 60% and the rule's sessions there are ≥ 95% High. It changes U19b (Medium → Strong) and confirms U4. It could also change device_params rules graded on 30 Dec; those were not re-run.

## Daily volume (sampled × 32, 3 Dec)

U5 bots ≈ 727k · U4 headless ≈ 421k · U7a ≈ 42k · U16 ≈ 2.0M · U19b ≈ 1.6M · U17 ≈ 720k · U2b ≈ 14k.

## Round 2 (30 Dec): the six check families the user asked for (q4, q5, q6)

The user asked for six more kinds of UA check: **typos** against a maintained word list, **delimiter / whitespace glitches**, **version syntax and frozen-token violations**, **version skew inside one UA**, **internal OS contradictions** and **known automation library signatures**. Same windows, sample and baselines as q2–q3. q5 grades each rule; q6 shows the top 3 UAs per rule, so we can see whether a real app writes the string.

Reading the numbers: **lift** = High rate vs the keys' normal (Nov / Dec). **Keys up** = keys where the rule's High rate is ≥ 1.5× normal, out of keys with ≥ 30 hits. Cut-offs are the strict D-25 ones (user, 30 Dec: "cut-offs work"; the ceiling fix is not used).

### The maintained word list (`ua_word_list.csv`)

A browser writes its own words, so it never misspells them. The check looks only at the slots a browser writes: a word right before `/version` (`Chrome/`, `Safari/` ...) and an OS word right before its version number (`Android 14`). A word there is a **typo** if it is a wrong-case copy of a correct word, or one letter off (two for words of 7+ letters) with the same first letter, and it is not on the list itself. The list has three parts:

- **Correct words** (Mozilla, AppleWebKit, Chrome, Safari, Firefox, Version, Gecko, Mobile, CriOS, FxiOS, EdgiOS, SamsungBrowser, Android, Windows, iPhone ...).
- **Deliberate variants to protect:** `Andr0id` (Sony BRAVIA TV) and `Chr0me` (LG TV). These TVs misspell on purpose; their traffic looks normal (lift 0.83).
- **Typos seen:** `Andriod`, `ApplewebKit`, `AppleWebkit`, `CHROME`, all-lower-case `mozilla`, `WindowsCE`. The user's examples (`Mzoilla`, `Androd`, `Chrom`, `Safri`) are on the list too; none appeared in this sample.
- **Look-alikes that are not typos** (`CrOS`, Ecosia `android@`, model names like `iPhone9,4`, `Vision 7`, `itel`) sit outside the browser-written slots or are real names. They are listed so nobody adds them by mistake.

Anything new that the check flags and is not on the list gets reviewed once and added to one of the parts.

### Results and grades

| Rule | What it checks | Sampled hits Nov / Dec | Lift Nov / Dec | Keys up Nov / Dec | Grade |
|---|---|---|---|---|---|
| T1 | typo in a browser-written word (incl. T2 whole UA lower-cased) | 399 / 376 | 3.45 / 4.61 | 2/5 · 1/3 | **Bad** (user: a misspelt browser word is Bad; proxy agrees) |
| T0 | known deliberate variant (Andr0id, Chr0me) | 11 / 4 | 1.19 / 0 | — | **Good** (protect) |
| A1 | browser-automation tool (HeadlessChrome, PhantomJS, Puppeteer, Playwright, Selenium ...) | 11,006 / 13,518 | 2.12 / 1.67 | 25/39 · 13/29 | **Bad** (same as U4) |
| A2 | HTTP library / script (node-fetch, python-requests, curl, okhttp, Java ...) | 205 / 237 | 1.69 / 1.37 | 0/1 · 0/2 | **Bad when the UA starts with the library name**. The "anywhere in the UA" version also caught an Android app (15 hits, 0% High), so it must be anchored to the start |
| V2 | Chrome version not 4 numbers (`Chrome/120`, `Chrome/ 110.0.0.0`) | 127 / 99 | 2.56 / 2.26 | 2/2 · 0/1 | **Bad** by logic (declared bots like Bravebot are already caught by U5) |
| V3 | Chrome minor version not 0 | 1,450 / 29 | 1.65 / 1.07 | 1/3 · 0/0 | **Bad** by logic. Includes the `Chrome/777.7.7.8` strings on `Mac OS X 77_7_8` (0% High, probably someone's test or monitor) |
| V5 | leading zero in a version | 1 / 0 | — | — | **Bad** by logic (too rare to measure) |
| V9 | desktop Firefox with `Gecko/` not `20100101` | 92 / 62 | 1.85 / 3.37 | 0/0 · 0/0 | **Bad** by logic |
| K1 | Firefox `rv:` differs from `Firefox/` (allowing the 109 freeze) | 48 / 38 | 3.68 / 3.19 | 0/0 · 0/0 | **Bad** by logic |
| K2 | Firefox `Gecko/` version differs from `Firefox/` | 685 / 79 | 1.70 / 3.03 | 2/2 · 1/1 | **Bad** by logic (e.g. `Gecko/17974150`, `rv:157.0esr Gecko/20211610`) |
| K5 | Chrome ≥ 120 on Android ≤ 7 | 7,068 / 6,622 | 7.77 / 5.36 | 5/6 · 5/7 | **Bad** by logic, and Strong by numbers too. Nearly all are `Nexus 5X Build/MMB29P` with a current Chrome: the phone string Google's crawlers and page-test tools use, 100% High |
| K6 | iOS Safari `Version/` differs from the iOS version | 213 / 226 | 4.55 / 7.62 | 2/2 · 2/2 | **Bad** by logic. One cluster to check: iOS 14_4 with `Version/26.6` (59 hits, 0% High) |
| O3 | `Win64` with `WOW64`, or `Win64` without `x64` | 21 / 5 | 1.73 / 1.61 | — | **Bad** by logic (rare) |
| V8 | plain desktop Chrome ≥ 110 whose platform text is not one of the frozen values | 4,605 / 6,657 | 4.45 / 4.45 | 14/19 · 13/19 | **Strong** (passes both dates). Not Bad yet: besides monitors and crawlers (Catchpoint 67% High, Storebot-Google 100%), 287 hits of `X11; Ubuntu; Linux x86_64` with Chrome 158 are 0% High, which suggests something real writes it |
| V1 | `Mozilla/` not `5.0` (Mozilla/4.0 MSIE 7.0 compatible) | 156 / 40 | 1.93 / 1.59 | 1/1 · 0/0 | **Medium** (1–2 keys). Not Bad: Windows apps that embed the old IE control really send this |
| V4 | Chrome patch number > 400 | 822 / 410 | 1.65 / 2.23 | 1/2 · 1/2 | **Medium** (1–2 keys) |
| V6 | Chrome UA with `Safari/` not 537.36 | 105 / 65 | 2.59 / 1.87 | 0/1 · 0/1 | **Medium** (1–2 keys). Many are cut off at `Safari/537.3`, so they may be truncated on the way in, not faked |
| O2 | desktop platform with a mobile token | 172 / 220 | 4.38 / 2.91 | 1/2 · 0/2 | **Medium** overall, but it is two things: Windows + `Mobile Safari` is 100% High (looks Bad by logic), while Mac + engine 605 + `Mobile/` is the iPad in-app browser (0% High, Good). Split not yet measured |
| K3 | Edge major differs from its Chrome major | 942 / 683 | 1.63 / 1.10 | 1/2 · 0/1 | **Medium** (one date). Android in-app browsers (`wv`) add an Edge token with their own number |
| K4 | browser too new for Windows 7 / 8 / XP | 327 / 636 | 2.59 / 0.73 | 3/4 · 2/3 | **Medium** (one date). Biggest clusters (Chrome 158 on NT 6.1 / 6.3) are 0% High: Chromium forks that still support Windows 7 exist |
| W2 | glitch inside the platform brackets (`; )`, double space, missing space) | 3,142 / 2,785 | 1.92 / 1.17 | 3/6 · 3/6 | **Medium** (one date). Top strings are a Samsung A13 in-app browser writing `; )` (16% High) |
| W3 | `(KHTML, like Gecko)` malformed | 251 / 102 | 1.71 / 1.19 | 1/2 · 0/1 | **Medium** (one date). Rigor monitor 100% High; a phone in-app browser writing `(KHTML,like Gecko)` 0–30% |
| W1 | unbalanced brackets | 14 / 18 | 2.34 / 0.53 | — | Neutral (too few, mixed) |
| W4 | missing or double space between core tokens | 808 / 963 | 1.48 / 0.58 | 2/5 · 0/3 | Neutral (ShapBot, Morpho, VivoBrowser write double spaces) |
| W5 | control character, tab, or space at the start or end | 21,385 / 185 | 0.56 / 0.65 | 0/6 · 0/1 | Neutral. One integration added a trailing space to normal Chrome UAs on 12 Nov |
| V7 | iOS frozen tokens broken (`Mobile/` not 15E148, `Safari/` not 604.1) | 7,964 / 11,047 | 1.05 / 0.30 | 4/25 · 1/23 | **Good**: iOS in-app browsers write the real build (`Mobile/24B15`, no `Safari/`); 1–2% High |
| V9m | Mac Firefox ≥ 87 not frozen at 10.15 | 335 / 379 | 1.29 / 1.18 | 1/3 · 1/3 | Neutral. **Rule was wrong**: the freeze only caps newer macOS at 10.15, so Firefox 115 ESR on macOS 10.12–10.14 shows the real version. The corrected rule (Firefox reporting macOS > 10.15) was not run |
| O1 | two OS families in the platform brackets | 173 / 166 | 0.86 / 0.58 | 0/1 · 0/1 | Neutral. **Rule bug**: Samsung tablet model `SM-X115` contains "X11". Needs a whole-token match; not re-run |
| O4 | iPhone / iPad wording swapped | 3,112 / 28 | 0.52 / 1.46 | 1/6 · 0/0 | Neutral / Good: an app writes `iPad; iPad15,7; CPU iPhone OS` (3–7% High) |
| V10 | Android WebView `Version/` not 4.0 | 1 / 1 | — | — | no evidence |

### What this round adds to the lists

- **Bad (new):** typos against the word list (T1); HTTP-library UAs anchored at the start (A2); Chrome version not 4 numbers (V2); Chrome minor ≠ 0 (V3); leading zeros (V5); desktop Firefox `Gecko/` ≠ 20100101 (V9); Firefox `rv:` ≠ version (K1); Firefox `Gecko/` version ≠ version (K2); Chrome ≥ 120 on Android ≤ 7 (K5); iOS Safari version ≠ iOS version (K6); Win64 + WOW64 (O3). A1 = U4, already Bad.
- **Strong (new):** unfrozen desktop Chrome platform (V8).
- **Medium (new):** V1, V4, V6, O2, K3, K4, W2, W3.
- **Neutral / Good:** W1, W4, W5, V7 (Good), V9m and O1 (rules need fixing), O4, T0 (Good, protected).
- **Same lesson as round 1:** whitespace glitches and "frozen token" breaks are mostly real in-app browsers, not fakes. Version skew inside one UA (the K rules) is where the clear Bad signals are.

## What was not done

- **Sampling:** 1/32, one day per date. Rare rules (U6 in Dec, U9b, U13 in Dec, U14) have < 70 sampled hits; they rest on logic.
- **No truth-data check** yet for the UA rules (D-25: TD only confirms; can be added for the Bad and Strong list).
- **Not examined:** of the 5,720 sessions parsed as iOS with engine 537.36 (q1c), only 25 matched U13's stricter pattern; the rest were not looked at.
- **The app allow-list is from what showed up** (Adobe Creative Cloud, UC Browser, Samsung Browser, Roblox app, old Edge / Electron hosts). Other apps may write odd UAs on other days.
- **The proxy is not independent:** the High rating partly comes from DI itself.
- **UA vs other fields** (UA × JA4, UA × device_params, UA OS vs platform) is left for the combination step; UA OS vs hardware was already covered in `2026-12-30_combo-os-device`.
- The Chrome build-number check only covers versions where one build holds ≥ 50% of that version's full-version UAs, with ≥ 50 sampled hits (learned from the same sample).
- **Round 2 (q5/q6):** the V9m and O1 rules have known bugs (see the table); the corrected versions were not run. The O2 split (Windows/Linux vs Mac iPad in-app) and the A2 "starts with the library name" version were reasoned from the q6 examples, not measured. q6 shows only the top 3 UAs per rule (first 110 characters), so smaller clusters were not looked at. The q5 run dropped its example column because the response was too big for the tool.
- **K6 and V8 each have a 0% High cluster** (iOS 14_4 + `Version/26.6`; `X11; Ubuntu` Chrome 158) that was not traced to an app or key.
