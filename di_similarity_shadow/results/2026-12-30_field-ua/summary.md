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

## Round 3 (30 Dec): mobile vs desktop, and where each key stands (q7, q8, q9)

User: "take into account mobile and desktop for any quirkiness; run some of this on keys to see where we stand."

### Mobile vs desktop (q7)

Each rule was re-graded separately on mobile and desktop UAs, comparing each key's mobile sessions with that key's normal mobile traffic (and the same for desktop). Four rule fixes were applied first:
- V9m now flags Firefox claiming macOS 11 or later.
- O1 matches the `X11;` word, not "X11" inside a model name.
- O2 is split into O2w (Windows/Linux + mobile word) and O2m (Mac + mobile word).
- A2 only flags a UA that *starts* with a library name.

| Rule | Desktop: lift Nov / Dec | Mobile: lift Nov / Dec | What it means |
|---|---|---|---|
| W2 bracket glitches | 2.00 / 1.96 (46 hits, 90% / 29% High) | 3.07 / 1.14 (5,863 hits, 8% / 40% High) | Rare on desktop and raised both days; common on mobile and mostly in-app browsers. Both stay Medium |
| W3 broken `(KHTML, like Gecko)` | 2.16 / 4.98 (59 hits) | 1.66 / 0.89 | Desktop: Medium, close to Strong (too few keys). Mobile: one date only |
| W4 missing / double spaces | 4.31 / 1.01 | 1.30 / 0.31 | Desktop: Medium. Mobile: Neutral |
| V4 Chrome patch > 400 | 1.20 / 5.36 | 1.80 / 2.73 | Mobile raised on both dates, but only 1–2 keys, so Medium |
| K3 Edge ≠ Chrome major | 1.26 / 0.68 | 2.10 / 1.06 | Mobile in-app browsers; Medium |
| V9m (fixed) Firefox claiming macOS 11+ | 1.98 / 4.79, 97% / 79% High | — | The logic holds once fixed: **Bad** |
| O2w Windows / Linux + mobile word | — | 40 / 59, 100% / 98% High | **Bad** |
| O2m Mac + mobile word | — | 0.88 / 0.14, 4% / 1% High | **Good** (iPad in-app browser) |
| O1 (fixed) two OS families | 4 hits | 46 hits, 0.96 on Dec | Too rare after the fix to grade |
| V8 unfrozen Chrome platform | 3.91 / 4.14, keys up 13/19 both days | — | Desktop only; **Strong** |
| K5, K6, T1 | — | 22 / 6.0, 8.3 / 14.6, 7.8 / 6.8 | Mobile only; Bad |

**What the split shows:** the same glitch means different things on each platform. On **mobile**, spacing and bracket oddities are mostly real in-app browsers. On **desktop** the same oddities are rare and more often fakes. So the glitch rules should be graded separately per platform, never pooled. None reaches Strong yet on either platform, because too few keys have 30 or more hits.

### Where each key stands (q8, 3 Dec)

These counts use the round-2 tiers: Bad = T1 T2 A1 A2 V2 V3 V5 V9 V9m K1 K2 K5 K6 O2w O3; Strong = V8; Medium = V1 V4 V6 K3 K4 W2 W3. All numbers are sampled (×32 for the real daily count). The full per-key table is in `raw/q8_ua_tiers_by_key_result.txt`.

- **Across all keys:** 21,062 of 2,751,947 sampled sessions (0.8%) are UA-Bad, split 11,556 desktop and 9,296 mobile. **95% of them are already rated High**, so today's scoring mostly agrees. But **7,809 (37%) were verified anyway**, so the risk rating alone didn't stop them. Strong (V8): 6,657, 66% High. Medium: 4,101, 38% High.
- **Where the UA verdict adds most** (Bad, rated High, but still verified):
  - DoorDash ATM PoV K4: 2,136 verified, mostly the `Nexus 5X / Android 6` + new Chrome string (K5) and Storebot-Google.
  - DoorDash Website K1: 1,930, mostly HeadlessChrome; Googlebot is a known real crawler here.
  - Adobe Sign-in Dev K5 (1,072) and Prod K5 (840): HeadlessChrome and Catchpoint.
  - HPID Dev (260).
  - Pinterest Registration K2 (247) and Login K1 (125).
- **Where the UA verdict and today's risk rating disagree** (Bad or Strong, but rarely High). Nearly all of it is **the customer's own monitoring or test traffic**:
  - EG Taap K3: Catchpoint, 0% High.
  - EG EPC UPL K13: Catchpoint, 17% High.
  - BEXG Login K4: Catchpoint and Cypress, a test framework.
  - CTMUK Start Quote K1: HeadlessChrome, 0% High, 85% verified.
  
  This is the "Bad doesn't mean block" case: DI should still call these Bad, and the customer decides to let their own monitors through.
- **Payoneer Login K2** (a known proxy key): 146 Bad sessions on mobile, 2% High, all verified, spread over many different UA strings. Its V8 hits are `Windows NT 10.0; WOW64` with Chrome 132 / 148. **Traced in round 4 below: the mobile Bad cluster is a bug in our typo rule (T1), not fakes.**
- **Uber SMS K1:** 3,761 Bad (almost all mobile), 100% High, only 11 verified. Today's scoring already handles these.
- **Bank of America Beacon ATM keys:** V8 Strong hits are 99–100% High. Agrees.

## Round 4 (30 Dec): tracing the Payoneer mobile cluster (q10, q11, q12)

**Question:** Payoneer Login Prod K2 (`EE844FC3`) had a cluster of mobile sessions that our UA rules called Bad. Almost none of them were rated High, and nearly all were verified. Is DI missing fakes here, or is our rule wrong?

**What we did:** looked at every session on that key created on 3 Dec (no sampling), 531,179 sessions.

**What we found (q10):**
- 4,309 mobile sessions were UA-Bad. 48 were challenged and 4,279 were verified.
- Almost all were flagged by one rule, **T1 (typo)**, with 4,291 hits. The rest were V2 (11) and K6 (7).
- DI itself names the browser: **TikTok on Android** (4,238), Mobile Safari on iOS (43, really the SUGO app), MOMO (17) and Chrome WebView (11).
- The UAs are the normal TikTok in-app browser string. It is a real Android WebView UA, followed by TikTok's own words: `musical_ly_… JsSdk/1.0 NetType/WIFI … app_version/48.0.15 ByteLocale/en … Spark/1.7.2`. The phones are ordinary: Infinix, TECNO, Samsung A-series, OPPO, Honor.
- All 4,309 share one JA4 (`t13d1311h1_a44d0ee8b3cc_485d6013ba69`). That JA4 also covers 529,278 of the key's 531,179 sessions, so it is the customer's proxy and tells us nothing about these sessions.

**Why T1 fired (q11):** T1 compares every `word/` in the UA with the list of correct browser words.
- TikTok writes `app_version/48.0.15`, and our rule read the `version` part as a lower-case misspelling of `Version`. This explains 4,274 sessions.
- SUGO writes `version/vc-…`, which hit the same check.
- The Soul app writes `android/4362(...)`, which the rule read as a misspelt `Android` (17 sessions).

These words are added by the app **after** the browser's own part of the UA. They are not browser typos.

**Answer:** the Payoneer cluster is **real TikTok, SUGO and Soul in-app browsers**. It is not fake devices and not proxy rewriting. DI rating them low was right. Our T1 rule was wrong.

**Fix and re-run (q12, all keys, both dates, 1/32 sample):** a word is now checked only if it starts the UA or follows a space or `(`. That skips `app_version/`. The word must also be followed by `/` and a digit, which skips `version/vc-`.

| | Before fix (q7) | After fix (q12) |
|---|---|---|
| T1 mobile hits, 12 Nov / 3 Dec | 395 / 376 | 17 / 25 |
| High lift vs the key's normal | 7.75 / 6.77 | 2.87 / 0.64 |
| Payoneer K2 hits | ~135 (sampled) | 0 |

So about 95% of T1's mobile volume was app-added words. The earlier "lift 7.8" mostly came from TikTok traffic on other keys, not from real typos.

**What is left after the fix:**
- **Real misspellings**, for example `AppleWebkit` (6 hits, 4 keys), `ApplewebKit … CHROME … SAFARI` with `Andriod`, `applewebkit` inside a Nexus 5X string, and a whole UA in lower case (T2, 100% High). These stay **Bad by logic**. There are too few to grade with the proxy (no key reaches 30 hits).
- **More app words written in lower case:** `version/<n>` (17 hits, 1 key, 6% High), `android/…` (15 hits, 2 keys, 0% High; the Soul app) and `mobile/17` (4 hits; the Salesforce Mobile SDK app). These are look-alikes too.

**Next fix (proposed, not run):** an all-lower-case form of `Version`, `Android` or `Mobile` counts only when the whole UA is lower case, which is T2. Mixed-case errors such as `AppleWebkit` or `Andriod` still count. The three lower-case app words were added to `ua_word_list.csv` as look-alikes.

**Effect on the per-key view (q8):** the "UA adds most" and "disagreements" lists do not change, because they are driven by K1, K4, K5, A1 and V8, not T1. Payoneer K2 drops out of the T1 Bad list. Its remaining mobile Bad is V2 (11) and K6 (7), out of 337,806 mobile sessions.

## Round 5 (30 Dec): lower-case fix applied, q7–q9 re-run

**What changed in T1 (typo rule):**
1. Round 4 fix: a word is checked only if it stands on its own (it starts the UA, or comes after a space or `(`) and is followed by `/` and a number.
2. New fix: a lower-case `version`, `android` or `mobile` counts as a typo only when the whole UA is lower case. Mixed-case errors such as `AppleWebkit` and `Andriod` still count.

Nothing else changed. q7, q8 and q9 were re-run with the new T1. The old results are kept as `raw/q7…q9_*_result_prefix.txt`.

**T1 before and after (q7, both dates, 1/32 sample):**

| T1 | Round 3 (no fix) | Round 4 (fix 1 only, q12) | Round 5 (both fixes) |
|---|---|---|---|
| Mobile hits, 12 Nov / 3 Dec | 395 / 376 | 17 / 25 | **5 / 2** |
| % High, 12 Nov / 3 Dec | 22 / 22 | 12 / 8 | 40 / 50 |
| Other-platform hits | 4 / 0 | 4 / 0 | 3 / 0 |

T1 is now a small rule. It catches only real misspellings of browser words (for example `AppleWebkit`, `Andriod`, `CHROME`). It is too rare to grade with the proxy, so it stays **Bad by logic**, as decided. The round-2 and round-3 T1 numbers in this file (for example "lift 7.8 / 6.8") are superseded: they were mostly TikTok and other in-app browsers.

**Every other rule gives the same numbers as before.** The q7 rows for all rules except T1 match round 3.

**Per key (q8, 3 Dec, 1/32):**

| | Round 3 | Round 5 |
|---|---|---|
| Bad sessions | 21,062 (desktop 11,556, mobile 9,296) | **20,761** (desktop 11,556, mobile 8,995) |
| Bad that are already High | 95% | **96%** |
| Bad not High today | 1,054 | **762** |
| Bad but verified anyway | 7,809 | **7,561** |
| Strong | 6,657, 66% High | 6,657, 66% High (unchanged) |
| Medium | 4,101, 38% High | 4,120, 38% High |

- The 301 sessions that left Bad were all on mobile, and nearly all were in-app browsers that DI already rated low. Now 96% of UA-Bad sessions are already High, and only 762 aren't.
- 19 sessions moved from Bad to Medium. These were sessions that had a Medium rule as well as the old T1 hit.
- **Payoneer Login K2 has left the top-25 list.** Its 146 sampled Bad sessions (143 on mobile) are gone. What's left on that key is V8 Strong on desktop (`Windows NT 10.0; WOW64`, Chrome 132 / 148, 0% High; q9), which has not been traced.
- The other keys barely moved: DoorDash ATM PoV 2,933 → 2,923, Uber SMS 3,761 → 3,759, Adobe ARP FF Prod 408 → 402, Adobe Commerce Prod 164 → 156. The findings from round 3 still stand: customer monitors and tests (Catchpoint, Cypress, HeadlessChrome) are the main disagreements, and K5 (Nexus 5X), A1 (HeadlessChrome) and V8 (Storebot, Catchpoint) drive the volume.

**Examples (q9):** the same top UAs as round 3 for every key except Payoneer, where only the V8 desktop UAs remain.

## Round 6 (30 Dec): tracing the Payoneer desktop V8 cluster (q13, q14, q15)

**Question:** after round 5, the only UA flag left on Payoneer Login Prod K2 (`EE844FC3`) is **V8 (Strong)** on desktop. V8 means desktop Chrome 110 or newer whose platform text is not one of the frozen values real Chrome writes. On this key almost none of these sessions are rated High. Are they fakes, or is V8 wrong here?

**Background (why V8 exists):** since version 110, Chrome writes a fixed ("frozen") platform text. On Windows it is always `Windows NT 10.0; Win64; x64`, whatever the real Windows version or 32/64-bit, and the version always ends in `.0.0.0`. So a UA with Chrome `132.0.0.0` (new format) next to `Windows NT 10.0; WOW64` (old platform text) can't come from Chrome itself. Something wrote that string.

**What we found (3 Dec, all sessions, unsampled):**
- **Size:** 1,509 of 191,505 desktop sessions (0.8%). On 12 Nov there were 1,152, so this is steady traffic, not a one-day burst.
- **How DI and the customer saw them:**

  | | V8 sessions | Other desktop |
  |---|---|---|
  | Rated High | 0.1% | 0.2% |
  | Challenged | **1.9%** | 0.9% |
  | Verified | 98.3% | 99.3% |

  On this proxy key DI rates almost nothing High, so the High comparison says little. The challenge rate is about **2× normal**.
- **The strings (q13):** 1,064 (70%) have `WOW64`. The top UA alone, `Windows NT 10.0; WOW64 … Chrome/132.0.0.0`, accounts for 702. 352 claim Windows 7 / 8 with Chrome 110+, which real Chrome stopped supporting after version 109 (these also hit K4). Mac versions that real Chrome no longer writes, such as `10_13_3` and `10_16_0`, make up a small tail. 15 sessions carry a bug-bounty researcher's tag in the platform text, and none of them were verified (the handle is redacted in the result file).
- **The version is stuck (q15):** normal Payoneer Windows Chrome is at major version 157 (Nov) and 158 (Dec). Only about 6% is at 132 or older. The WOW64 strings say Chrome **132 on both dates** (552 in Nov, 704 in Dec), with 148 as the second most common. Real Chrome updates itself, so a version that doesn't move over three weeks means the string is **hard-coded** by some tool.
- **Many machines, not one (q15):** the 702 sessions with the top UA come from 139 different device_params + screen combinations, with 4 to 16 CPU cores and about 50 screen sizes. Device_params is coarse, so this is a lower bound. It is not a single bot box. 50% use a 1920×1040 screen, compared with 12% for normal traffic, which is a hint that one common setup is behind many of them.
- **No help from JA4 or WebGL:** all of them use the customer's proxy JA4, like everyone else on this key. The WebGL part of the signature only holds the shading-language text, which is the same for nearly all traffic.
- **Other keys (q14):** the same three UA strings appear on 24 other keys, 70 sampled sessions on 3 Dec (about 2,200 a day). 19% of those are High, and Amazon IDS sees them at 88% High. So the string is not Payoneer-only, and elsewhere it leans risky.

**Answer:** this is a **hard-coded UA string used by a tool**: a UA switcher, an anti-detect / multi-account browser, or a desktop app that embeds Chromium and sets its own UA. Many different people use it, most pass Payoneer's checks, and they are challenged about twice as often as normal. We can't tell from this data which tool it is.

**What this means for the grades:**
- **V8 stays Strong, not Bad.** The string is impossible for real Chrome, but the browser underneath may be a real Chromium fork (for example one that still runs on Windows 7), and the people behind it mostly pass. This is exactly the "Strong needs other weights before Bad" case from D-25.
- On other keys the same string is 19% High overall. So V8 is worth more when combined with a second signal (for example never-seen device, high velocity, or a datacenter IP). That belongs in the combinations step.
- The Windows 7/8 part (352 sessions) is already covered by K4 (Medium). V8 takes priority because it is the stronger tier.
- **Nothing to fix in the rule.** Unlike T1 in round 4, V8 fired correctly: the strings really are not what Chrome writes.

## Round 7 (30 Dec): tracing the DoorDash `X11; Ubuntu` V8 cluster (q16, q17)

**Question:** on DoorDash ATM PoV Prod K4 (`9FB8A1A8`), V8 (Strong) fired on a large group of `X11; Ubuntu; Linux x86_64` Chrome UAs. DI rates none of them High, and 88% are verified. Is this a real Linux group, or something DI is missing?

**Background:** real Chrome on Linux writes `X11; Linux x86_64` and never mentions Ubuntu. The word `Ubuntu` in that position comes from **Firefox's** UA (`X11; Ubuntu; Linux x86_64; rv:…`). A Chrome UA with Firefox's platform text means someone built the string by hand.

**What we found (3 Dec, all sessions, unsampled; q16):**
- **Size:** 9,553 sessions, out of about 2.47 million desktop sessions on the key. Of these, 9,485 use one exact UA: `X11; Ubuntu; Linux x86_64 … Chrome/158.0.0.0`. 158 is the current version, so unlike Payoneer this string keeps up to date.
- **DI and the customer:** 0.1% High, compared with 19% for the key's other desktop traffic. 89.8% verified. Nobody was challenged.
- **The fingerprint is machine-made:**
  - Only **3 screen sizes**: 1280×720, 1440×730 and 1920×1080, with 3,189, 3,160 and 3,135 sessions, an almost exactly even split. On each, the "available" area equals the full screen, so there is no taskbar or top bar. That is typical of a virtual display, not a real Ubuntu desktop.
  - Only **4 CPU-core counts**: 4, 6, 8 and 10, with about 2,400 each, again an even split.
  - Altogether there are just **52 device_params + screen combinations for 9,553 sessions**. The key's other desktop traffic has about 80,600 combinations.
  - A small list of values picked at random in equal shares is what a script does, not what a population of real people looks like.
- **JA4:** 27 different JA4s. 44% use the key's most common Chrome-over-QUIC JA4, and the rest are Chrome-like TCP ones (`t13d1517h2_8daaf6152771_…`). So the network layer looks like real Chrome, which suggests a real Chrome engine driven by automation.
- **Timing:** active every hour of the day, from 143 to 816 sessions an hour, peaking at 17:00–18:00 UTC.
- **12 Nov:** the key had very little traffic then (about 9,000 desktop sessions; a proof-of-value key that ramped up later) and **none** of this cluster. So we can't say whether it's new or just newly visible.

**Other keys (q17, 1/32 sample):**
- The same `X11; Ubuntu` Chrome UA appears on about 21–23 keys. On 3 Dec, 272 of the 364 sampled sessions are this DoorDash fleet, and the fleet's fingerprint appears on **no other key**.
- Without the fleet, the UA leans risky. Uber SMS rates it 92–98% High, and all keys together were 58% High on 12 Nov, when the fleet wasn't there.

**Answer:** this is **an automated fleet**: one tool runs Chrome with a hand-made UA and picks screen and CPU values from short lists in equal shares. DI doesn't catch it today: 0% High, and 90% verified by the customer. We can't tell from this data whether it is DoorDash's own testing for the proof of value or an outside attacker. Either way, DI should be calling it Bad.

**What this means for the grades:**
- **V8 fired correctly here too.** It stays Strong as a single rule, to stay consistent with round 6 (Payoneer), where similar impossible strings come from tools that real people use.
- **The fleet is caught by the combination, not by UA alone:**
  1. a V8 string (impossible for real Chrome), **plus**
  2. a desktop screen whose available area equals the full size (no taskbar), **plus**
  3. very few fingerprints for the volume (here 52 combinations for 9,553 sessions).

  This is the "Strong + other weights → Bad" path from D-25. It is proposed for the combinations step and has not been measured on all keys yet.
- One thing to check first: how common "available = full screen" is on real desktops (kiosk mode, full-screen browsers, some Linux setups).

## Round 8 (30 Dec): measuring V8 × full-screen across all keys (q18)

**Question:** round 7 proposed that V8 (an impossible desktop Chrome platform text) **plus** a full-size available screen (FS: the usable area equals the whole screen, so no taskbar or top bar) **plus** low fingerprint variety (LOWVAR) could be Bad. How does each piece, and each combination, behave across all keys?

**Method:**
- Desktop UAs only, 1/32 sample, 12 Nov and 3 Dec.
- **FS** = the two halves of the signature's screen value are equal (for example `1920,1080::1920,1080`).
- **LOWVAR** = the session's exact UA, on that key and day, has at least 30 sampled sessions, and the number of distinct device_params + screen values is at most a quarter of the session count. Both thresholds are my choice and have not been tuned.
- Grading uses the usual cut-offs (D-25). Lift = High rate compared with the key's desktop High rate.

**Results (12 Nov / 3 Dec):**

| Combination | Sampled sessions | Keys | High lift | Keys up / keys ≥ 30 | % High | Grade |
|---|---|---|---|---|---|---|
| All desktop | 1,155,053 / 1,308,266 | 310 / 319 | 1.00 | – | 17 / 15 | – |
| FS (any UA) | 218,148 / 269,544 | 262 / 279 | 1.91 / 1.70 | 72/141, 65/139 | 46 / 43 | **Medium**: keys up is below half on 3 Dec (65 of 139) |
| FS without V8 | 214,395 / 263,530 | 261 / 279 | 1.88 / 1.66 | 70/140, 63/139 | 45 / 42 | Medium |
| V8 without FS | 843 / 633 | 37 / 43 | 1.77 / 1.62 | 4/5, 3/5 | 36 / 46 | Strong, just over the cut-offs |
| **V8 + FS** | 3,753 / 6,014 | 42 / 44 | **4.57 / 4.65** | **11/16, 13/17** | 67 / 68 | **Strong**, clearly |
| V8 + FS + LOWVAR | 2,971 / 5,460 | 13 / 14 | **7.10 / 4.89** | 9/12, 11/14 | 66 / 68 | Strong, the most raised |
| V8 + FS without LOWVAR | 782 / 554 | 36 / 37 | 2.08 / 3.13 | 4/6, 3/4 | 74 / 69 | Strong |

**What this tells us:**
1. **FS on its own is common.** About 1 in 5 desktop sessions has it (19% on 12 Nov, 21% on 3 Dec). Real causes include ATM and kiosk machines, full-screen browsers, and some privacy settings. For example, BofA AuthHub ATM has 8,351 sampled FS sessions at 0% High. So FS alone is only **Medium**. It answers round 7's open question: a full-size screen by itself is not a bot sign.
2. **Most V8 traffic is also FS.** On 3 Dec, 6,014 of the 6,647 sampled V8 sessions (90%) are FS. V8 without FS is small and only just Strong; Payoneer's tool users (round 6) mostly fall here, because they have a normal taskbar (1920×1040).
3. **V8 + FS is the strongest Strong we have measured:** lift about 4.6 on both dates and raised on most keys, at 13 of 17. Adding LOWVAR pushes the lift higher on 12 Nov (7.1). On 3 Dec it's 4.9, about the same as V8 + FS alone, because the DoorDash fleet (0% High) sits inside LOWVAR.
4. **Who is in V8 + FS on 3 Dec** (sampled; "key High" is the key's normal rate):

   | Key | Sessions | % High | Key High | % verified | What it is (rounds 3–7) |
   |---|---|---|---|---|---|
   | DoorDash ATM PoV K4 | 1,804 | 61% | 19% | 91% | Storebot (100% High) + the Ubuntu fleet (0% High) |
   | BofA AuthHub ATM K3 | 1,230 | 99% | 2% | 94% | already High |
   | EG EPC UPL K13 | 915 | 17% | 2% | 100% | Catchpoint monitor |
   | BofA CashPro ATM K5 | 404 | 100% | 5% | 86% | already High |
   | BofA Workforce ATM K4 | 362 | 100% | 45% | 0% | already High |
   | DoorDash Website K1 | 234 | 97% | 11% | 2% | Storebot |
   | Adobe Sign-in Prod K5 | 225 | 100% | 48% | 100% | Catchpoint |
   | EG Taap K3 | 139 | 0% | 4% | 100% | Catchpoint monitor |
   | Amazon IDS K2 | 96 | 89% | 55% | 13% | – |
   | Adobe Sign-in Dev K5 | 88 | 100% | 97% | 98% | – |

   Where DI disagrees, it is the same three groups as before: **customer monitors** (Catchpoint on EG), and the **DoorDash Ubuntu fleet**. Payoneer is not in the list.

**Proposed grade (for the user to decide):**
- **V8 + FS → Strong**, the top Strong. It is the best-separating UA signal so far, but it doesn't meet the Bad rule from D-25. D-25 says Bad = impossible by logic. A Chromium kiosk or monitor with its own UA and a full-screen window is unusual but possible: Catchpoint monitors are exactly that.
- **V8 + FS + LOWVAR:** the data supports it as well as anything we've called Bad (lift 4.9–7.1, raised on most keys on both dates). But it is a **weight-of-evidence** combination, not a logical impossibility. Making it Bad would mean adding a second route to Bad ("enough Strong signals together"), which D-25 doesn't have yet. **This is a framework decision for the user.**
- **FS alone → Medium.** This is a new screen-field signal. It should not be used on mobile, where a full-size screen is normal.

## What was not done

- **Sampling:** 1/32, one day per date. Rare rules (U6 in Dec, U9b, U13 in Dec, U14) have < 70 sampled hits; they rest on logic.
- **No truth-data check** yet for the UA rules (D-25: TD only confirms; can be added for the Bad and Strong list).
- **Not examined:** of the 5,720 sessions parsed as iOS with engine 537.36 (q1c), only 25 matched U13's stricter pattern; the rest were not looked at.
- **The app allow-list is from what showed up** (Adobe Creative Cloud, UC Browser, Samsung Browser, Roblox app, old Edge / Electron hosts). Other apps may write odd UAs on other days.
- **The proxy is not independent:** the High rating partly comes from DI itself.
- **UA vs other fields** (UA × JA4, UA × device_params, UA OS vs platform) is left for the combination step; UA OS vs hardware was already covered in `2026-12-30_combo-os-device`.
- The Chrome build-number check only covers versions where one build holds ≥ 50% of that version's full-version UAs, with ≥ 50 sampled hits (learned from the same sample).
- **Round 2 (q5/q6):** the V9m and O1 rules have known bugs (see the table); the corrected versions were not run. The O2 split (Windows/Linux vs Mac iPad in-app) and the A2 "starts with the library name" version were reasoned from the q6 examples, not measured. q6 shows only the top 3 UAs per rule (first 110 characters), so smaller clusters were not looked at. The q5 run dropped its example column because the response was too big for the tool.
- **K6 has a 0% High cluster** (iOS 14_4 + `Version/26.6`) that was not traced to an app or key. (The V8 `X11; Ubuntu` cluster is traced in round 7.)
- **Round 3 (q7–q9):** the per-key view uses 3 Dec only (q7 uses both dates) and only round-2 rules. Round-1 Bad rules (U4–U14) are not in the tiers, apart from A1 = U4. Mobile / desktop is decided from UA words alone (an iPad in desktop mode counts as desktop). The Payoneer mobile Bad cluster and the DoorDash `X11; Ubuntu` cluster were not traced. No truth-data check.
- **Round 4 (q10–q12):** the Payoneer trace covers one key and one day, 3 Dec, unsampled. q7–q9 were re-run with both T1 fixes in round 5. DoorDash `X11; Ubuntu`: see round 7. Payoneer V8: see round 6.
- **Round 5:** T1 now has too few hits to grade with the proxy, so it rests on logic alone. q4–q6 (round 2) and the round-2 grade table were not re-run, so their T1 rows still show the old rule. The lower-case exception covers only `version`, `android` and `mobile`. Other app words that copy a browser word in lower case (for example `chrome/`) would still count, but none showed up. No truth-data check.
- **Round 6 (q13–q15):** Payoneer V8 traced on one key, using 12 Nov and 3 Dec. We did not identify the tool that writes the string: the data has no GPU renderer, client hints or extension info. The JA4 is the customer's proxy, so it tells us nothing. The device count is a lower bound because device_params is coarse. The other-keys view is 1/32 sampled and covers only the top three strings. No truth-data check.
- **Round 7 (q16–q17):** the DoorDash fleet was traced on one key and one day. 12 Nov has no comparison because the key had little traffic then. We did not look at IPs, ASNs or velocity, which would help say who runs it. We did not ask whether it is DoorDash's own testing. The proposed combination (V8 + full-size available screen + few fingerprints for the volume) was not measured on all keys, and the false-positive rate of "available = full screen" on real desktops is unknown. No truth-data check.
- **Round 8 (q18):** 1/32 sample, desktop only. LOWVAR is measured inside the sample, so its value depends on sampling, and its thresholds (≥ 30 sessions, ≤ 0.25) were not tuned. FS is taken from the signature's screen value only and was not checked against browser type: Firefox privacy mode and macOS full-screen were not separated out. Customer monitors (Catchpoint) were not removed. V8 + FS + LOWVAR was not graded Bad, because that needs a user decision on the framework. No truth-data check.
