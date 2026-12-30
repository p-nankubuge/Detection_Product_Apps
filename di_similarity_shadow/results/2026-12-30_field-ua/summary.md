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

## What was not done

- **Sampling:** 1/32, one day per date. Rare rules (U6 in Dec, U9b, U13 in Dec, U14) have < 70 sampled hits; they rest on logic.
- **No truth-data check** yet for the UA rules (D-25: TD only confirms; can be added for the Bad and Strong list).
- **Not examined:** of the 5,720 sessions parsed as iOS with engine 537.36 (q1c), only 25 matched U13's stricter pattern; the rest were not looked at.
- **The app allow-list is from what showed up** (Adobe Creative Cloud, UC Browser, Samsung Browser, Roblox app, old Edge / Electron hosts). Other apps may write odd UAs on other days.
- **The proxy is not independent:** the High rating partly comes from DI itself.
- **UA vs other fields** (UA × JA4, UA × device_params, UA OS vs platform) is left for the combination step; UA OS vs hardware was already covered in `2026-12-30_combo-os-device`.
- The Chrome build-number check only covers versions where one build holds ≥ 50% of that version's full-version UAs, with ≥ 50 sampled hits (learned from the same sample).
