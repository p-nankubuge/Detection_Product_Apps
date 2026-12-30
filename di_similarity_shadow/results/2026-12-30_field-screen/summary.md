# Field 3: screen size on its own (30 Dec)

Written by the main session.

**Method change:** this is the first field checked against **all truth-data keys** (26 keys with at least 30 labels, 11–13 Nov). Earlier checks used only Figma and Blizzard. Full list: `raw/q0_td_keys_november.txt`.

## In short

- **The format is clean.**
  - The screen field is "available width,height :: screen width,height", written by Arkose's own collector.
  - Of ~296k sampled sessions, **0** have letters, decimals, minus signs or extra parts.
  - So no typos are possible here. The typo checks matter for the text fields (UA, device_params, WebGL), which come next.
- **One strong rule: an iOS session reporting a standard PC monitor size** (1920×1080, 2560×1440, 1366×768 and so on).
  - 99.7% High.
  - **13× the fraud labels expected** for those keys (222 vs 17).
  - It hits 2 Uber genuine labels, which is no fewer than random (2.9 expected).
- **A trap avoided:** iPads, and iPhone apps running on Apple Silicon Macs, report "iOS" with tablet- or Mac-sized screens.
  - iOS with an **iPad size** is genuine: 7.9% High, 5 fraud labels vs 38 expected.
  - A rule of "iOS + large screen" would have hit these.
- **Weaker signals (Suspicious):**
  - 800×600, the default window of headless browsers;
  - zero sizes;
  - an empty "::";
  - other odd large iOS sizes.
- **Not useful on their own (Neutral):**
  - no taskbar (available size = screen size);
  - available area bigger than the screen;
  - unusual aspect ratios;
  - very small or very large sizes.

## How to read the numbers

- Keys differ a lot: Roblox Signup's verified sessions are 8.7% fraud-labelled, Airbnb's 0.02%. So each rule is compared with **what it would get at random on the same keys**.
- **Expected** = for every verified session the rule hits, add that key's normal fraud-label rate.
- **Lift** = actual ÷ expected. 1 means no signal; 13 means 13 times more fraud than chance.
- Genuine labels come from only 9 keys: Roblox Signup K2, Uber SMS K1, Payoneer CLM K3, Figma K2, Grab K1, GitLab K1, Roblox Login K1, FlashGap K11 and Docusign K2. So false alarms are measured only there.

## Results (26 truth-data keys, 11–13 Nov 2026, no sampling)

| Rule | Sessions | High % | Genuine labels | Fraud labels (expected) | Lift | Proposed |
|---|---:|---:|---:|---:|---:|---|
| Malformed value (format / typo) | 0 | – | – | – | – | **Bad** on logic (never seen) |
| **iOS + standard PC monitor size** | 26,650 | 99.7 | 2 (2.9 expected) | **222 (16.6)** | **13.4** | **Strong Suspicious** (user, 30 Dec) |
| iOS + other large size | 3,724 | 74.8 | 4 (0.4 expected) | 24 (1.7) | 14 | Suspicious (both fraud and genuine are above chance) |
| iOS + iPad size | 1,079 | 7.9 | 0 | 5 (38.1) | 0.13 | **Good** (iPads and iOS apps on Macs) |
| iOS phone size not on Apple's list | 1,030 | 44.9 | 19 | 1 (0.3) | – | Neutral (mostly genuine on Uber) |
| 800×600 (headless default) | 130,886 | 74.1 | 0 | 218 (100) | 2.2 | Suspicious |
| Zero size (0 width or height) | 7,679 | 92.3 | 8 | 9 (1.9) | 4.7 | Suspicious (8 genuine, so not Bad) |
| Empty "::" | 23.6M (almost all Uber) | 100 | 0 | 1 (0.8) | – | Suspicious on web keys. It is normal on some mobile-app keys (Badoo, Bumble, Friends SDK: 0% High) |
| Field missing (no fingerprint) | 3.27M | 1.6 | 2 | 929 (479) | 1.9 | Key-level, like the JA4 check: normal on keys that never send it (WBD Bolt 3.2M, 1.2% High). Suspicious when the key normally sends it (Roblox Signup: 562 of 1,422 verified are fraud vs 8.7% normal) |
| No taskbar (available = screen, desktop) | 4.98M | 38.7 | 450 | 25,620 (9,803) | 2.6 | Neutral. Signal is mostly Roblox Signup; on Figma it is iPads in desktop mode (1180×820) |
| Desktop: available bigger than screen | 3,075 | 14.5 | 0 | 1 (0.9) | 1.2 | Neutral |
| Very small (<240) or very large (>7680) | 5,356 | 18.4 | 0 | 1 (2.9) | 0.3 | Neutral |
| Mobile: available size is the screen turned sideways | 78,776 | 0 | 0 | 0 | – | Good (a genuine rotation quirk) |

- Mobile screens are stored long side first, so "landscape phone" is just the format, not a signal. That rule was dropped.

## Decided (user, 30 Dec)

- **iOS + PC monitor size is a strong Suspicious penalty, not Bad,** because it hits 2 Uber genuine labels (D-21 rule).

## Background to that decision

- **iOS + PC monitor size** is 13× fraud.
- But it hits 2 Uber genuine labels, which is no fewer than chance would give.
- Our rule (D-21) says a Bad rule that hits genuine users moves to Suspicious.
- **Options:**
  - keep it Bad, judging Uber's labels unreliable for these 99.7%-High sessions;
  - make it a strong Suspicious penalty.

## Moves to the combination step

- Screen × OS for Android and desktop (known phone and tablet sizes per brand).
- Screen × device_params (touch, platform).
- Screen × WebGL.

## Not done / caveats

- 3 days of labels (11–13 Nov). Uber dominates session counts; its 8M sessions a day are mostly an attack that is already rated High.
- Blizzard, Badoo, Bumble and others send fraud labels only.
- Most rules have fewer than 30 labels, except iOS + monitor size, 800×600, field missing and no taskbar.
- The step-1 format and plausibility counts are sampled (1-in-256; iOS sizes 1-in-64).
- The lists of Apple phone and iPad sizes are from the data plus known Apple sizes. New models will need adding (as with new OS versions).


## Update (30 Dec, later): Uber like-for-like

The "2 Uber genuine labels" behind keeping iOS + PC-monitor screen at strong Suspicious do not hold up once Uber is compared like with like (`../2026-12-30_uber-like-for-like/summary.md`). Of the challenged sessions, 57% **solve** the challenge, and 0 of 17,489 December passers are genuine (about 4,600 expected at Uber's mobile rate). It is now a **Bad candidate**; the user decides.

**Decided (user, 30 Dec, final):** iOS + PC-monitor screen (S6) is **Bad** (D-24). Edge-case rate 0.02% (6 genuine of 33,490 passers across both windows).
