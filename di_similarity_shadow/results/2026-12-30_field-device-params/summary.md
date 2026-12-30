# Field check: device_params (30 Dec 2026)

Fourth field in the DI chain (Dict 15 adds it). Checked in isolation first (D-21), with format and typo checks (D-22), against all truth-data keys.

## What the field is

`device_params` is the 4th `||` part of `DI_HIGHEST_SIGNATURE_AT_SESSION_CREATED`. It holds 13 values separated by `::`:

| Position | Meaning | Normal values |
|---|---|---|
| 1 | platform (`navigator.platform`) | Win32, MacIntel, iPhone, iPad, Linux x86_64, Linux aarch64, Linux armv8l … |
| 4 | colour depth | 24, 30 |
| 5 | CPU cores | even numbers 2–32 |
| 10 | max touch points | 0 (desktop), 5 / 10 (phones, tablets, touch laptops) |
| 11, 12 | touch flags | 1 when there are touch points, 0 when not |
| 13 | font hash | 5 upper-case hex characters |
| 2, 3, 6–9 | 0/1 flags | **decoded 30 Dec, see `contradictions.md`:** 2 mobile flag, 3 cookies, 6 IndexedDB, 7 localStorage, 8 probably WebSQL, 9 probably sessionStorage |

A missing value appears as `--`.

## Data and windows

| Step | Query | Window | Sample |
|---|---|---|---|
| Format, platform vocabulary, cores, colour depth, touch (all keys except QA key) | `q1a`, `q1b`, `q1c` | sessions created 13 Nov 2026 | 1/256 (`q1a`), 1/64 (`q1b`, `q1c`; `q1c` is a re-run of `q1b` with a narrower output) |
| Rules vs truth data, all labelled keys (≥ 30 labels, 26 keys) | `q3` | created 11–13 Nov 2026 | none |
| Same, per key | `q4` | 11–13 Nov | none (keys with ≥ 5 labels on a rule) |
| Odd platform values per key, with OS | `q5` | 11–13 Nov | none |
| Uber random-string platforms | `q6`, `q7` | 11–13 Nov | none |

Labels: latest label per session from `ARK_PROD.STARFLEET.TRUTH_DATA_HISTORY`. The window ended 6+ weeks ago, so labels should be about complete. Uber sends only genuine labels, so on Uber "no label" says nothing.
"exp" = the number of labels expected if the rule picked verified sessions at random within each key. Lift = actual ÷ expected.

## Format and typo checks (D-22)

- **Structure is clean:** every value has 13 parts; the font hash is always 5 upper-case hex. Malformed = 0 sessions.
- **Typos and odd variants in platform:** `Linux armv8l4` (Roblox Login, 0% High: a real device quirk, not fraud); `Linux 2020` / `Linux 2021` … `Linux 2024` (Uber Android, 0% High); `Linux localhost <kernel> aarch64` (old Android web views, 0% High).
- **Names no browser sends:** `Windows`, `Android`, `Win64`. A real browser says `Win32` on Windows, even 64-bit, and `Linux …` on Android.
- **Random strings** such as `z6gd4oki2h`, together with a random user agent such as `9ryryp1xn4j`. See below: these are partly real people.

## Rules vs truth data (all labelled keys, 11–13 Nov)

| Rule | Keys | Sessions | High % | Genuine (exp) | Fraud verified (exp) | Fraud lift |
|---|---:|---:|---:|---|---|---:|
| D0 malformed | – | 0 | – | – | – | – |
| D1 all values `--` | 17 | 23,605,024 | 100 | 0 (0.2) | 1 (0.8) | 1.3 |
| D2a platform `Windows` / `Android` / `Win64` | 11 | 2,101 | 91.1 | 2 (0.0) | 17 (19.0) | 0.9 |
| D2b platform unknown / random / exotic | 13 | 3,424 | 30.8 | 25 (0.2) | 85 (81.4) | 1.0 |
| D3a colour depth 32 | 24 | 1,302,602 | 27.6 | 65 (93.8) | 20,540 (10,437) | 2.0 |
| D3b colour depth 16 / 8 / other | 14 | 14,988 | 48.6 | 6 (0.9) | 10 (6.1) | 1.6 |
| D4a CPU cores > 64 | 9 | 283,145 | 100 | 0 (1.4) | 30 (10.8) | 2.8 |
| D4b CPU cores = 1 | 23 | 13,633 | 47.7 | 1 (1.1) | 16 (86.6) | 0.2 |
| D4c odd CPU cores 3–63 | 25 | 1,300,374 | 24.0 | 138 (232.8) | 3,309 (1,505) | 2.2 |
| D5a 0 touch points but touch flag on | 23 | 31,051 | 34.4 | 1 (0.6) | 90 (370.5) | 0.2 |
| D5b exactly 1 touch point | 21 | 982,030 | 28.9 | 60 (48.0) | 1,989 (659) | 3.0 |
| D5c exactly 3 touch points | 9 | 3,529 | 87.1 | 1 (0.0) | 1 (1.5) | 0.7 |
| D5d 1/2/5 touch points but touch flag off | 18 | 1,313,549 | 59.0 | 143 (185.8) | 4,933 (1,374) | 3.6 |

The totals hide big differences between keys. The per-key split (`q4`, `q5`) changes the reading of several rules.

### Platform names (D2a, D2b): split by value

| Value | Where | Sessions | High % | Genuine | Fraud verified | Reading |
|---|---|---:|---:|---:|---:|---|
| `Windows` | Uber, Roblox Login/Signup, Blizzard | ~1,040 | 100 | 0 | 0 of ~1 verified | Fake; already caught |
| `Android` | Uber, Roblox Signup, Badoo | ~470 | 99 | 1 (Uber) | 6 of 9 verified | Fake; already caught |
| `Win64` | Roblox Signup 97% High; Blizzard 100% (8 of 19 verified are fraud); **Uber 0% High (162)** | ~550 | mixed | 1 (Payoneer) | 11 | Mixed: some real app or browser sends it |
| `Linux sparc64` + OS NetBSD, `Linux sparc` + Solaris, `GNU`, `Linux amd64` + Debian, `Linux ia32` | **DigitalOcean** | ~300 | 16–85 | 0 | **70 vs 11.9 expected (5.9×)** | Spoofing tool; today's scoring misses most of it (NetBSD group only 16% High, 54 of 85 verified are fraud) |
| Random string + random UA | Uber (all OSes), Roblox Signup | ~120 | 80 on Uber Mac/Windows | **24 (Uber)** | 2 | Anti-fingerprinting privacy tool, used by real people too |
| `unknown` + Nintendo | Blizzard 0% High (644); Roblox Signup 62% High | 1,664 | mixed | 0 | 4 | Real Nintendo Switch browser; not a signal by itself |
| `unknown` + KaiOS | Uber, Badoo, Bumble group | ~45 | 0 | 0 | 4 | Real feature phones |
| `Linux localhost …`, `Linux 20xx`, `Linux armv8l4` | Uber, Roblox | ~3,800 | 0 | 1 | 3 (Bumble) | Real old / odd Android devices → Good |

**Lesson:** "random-looking platform" is not the same as "bot". On Uber, 24 genuine users had a random platform and a random user agent, and 20 of them were still rated High. A Bad rule here would block real privacy-conscious users.

### The high-volume rules (D3a, D4c, D5b, D5d) are key-specific

| Rule | Where the fraud lift comes from | Where it hits genuine users |
|---|---|---|
| D3a colour depth 32 | Roblox Signup 15,018 vs 9,244; **Bumble SMS Mobile K4 4,478 vs 292 (15×)**; Badoo SMS Mobile K8 101 vs 21; FlashGap 84 vs 4 | Figma 24 vs 21 (normal); Payoneer 11 vs 6.4 |
| D4c odd cores | Roblox Signup 2,427 vs 767; **Badoo SMS Web K7 323 vs 45 (7×)** | **Figma 96 vs 66** (more genuine than expected) |
| D5b exactly 1 touch point | Roblox Signup 1,919 vs 583 | **Figma 41 vs 11.8 (3.5× more genuine than expected)** |
| D5d touch flag off with touch points | Roblox Signup 4,365 vs 1,071; Blizzard 374 vs 134 | **Figma 59 vs 36** |

These values are normal for some real devices: odd core counts on Intel hybrid CPUs (e.g. 6P + 8E = 14 threads, or VMs) and a single touch point on pen or touch laptops. So they are **attack fingerprints on certain keys, not impossible values**. As global penalties they would hit Figma's genuine users. They are better left to the per-signature thresholds (D-19) and to combination checks (e.g. touch points × OS × screen), which see the attack because the same signature repeats.

## Proposed classification (D-21: Bad overrides similarity; any genuine hit → not Bad)

| Class | Values | Evidence |
|---|---|---|
| **Bad** (on logic) | Malformed: not 13 parts, or font hash not 5 upper hex | 0 sessions today; kept as a guard |
| **Strong Suspicious** | Platform `Windows` or `Android` | 99–100% High and almost never verified; Android: 6 of 9 verified are fraud; 1 Uber genuine label, so not Bad |
| **Strong Suspicious** | Exotic desktop platform: `Linux sparc*`, NetBSD / Solaris claims, `GNU`, `Linux amd64`, `Linux ia32` | DigitalOcean 70 fraud vs 11.9 exp, 0 genuine; **today misses most** |
| **Strong Suspicious** | CPU cores > 64 | 100% High, 30 fraud vs 10.8 exp, 0 genuine vs 1.4 exp |
| **Suspicious** | Random-string platform | Uber 24 genuine (privacy tools); Roblox fraud |
| **Suspicious** | `Win64` | Mixed: Uber 0% High vs Roblox / Blizzard 97–100% High |
| **Suspicious** (web keys) | All values `--` | 23.6M sessions, almost all Uber (same traffic as the empty screen value), 100% High. Normal on some SDK keys |
| **Neutral** (key-specific; leave to thresholds and combos) | Colour depth 32; odd cores; 1 touch point; touch flag off with 1/2/5 touch points | Strong on Roblox / Bumble / Badoo, but Figma genuine users over-represented |
| **Neutral** | Colour depth 16 / 8; cores = 1; 0 touch points with flag on; 3 touch points | Low lift, or more genuine than expected (colour depth 16/8: 6 vs 0.9) |
| **Good** (whitelist) | Standard platform names; `Linux localhost <kernel>`; `Linux 20xx`; `unknown` + Nintendo / KaiOS | 0% High, real devices |

## Not done / caveats

- Positions 2, 3, 6–9 were decoded afterwards; internal-contradiction checks using them are in `contradictions.md`, tested on two windows (11–13 Nov and 2–4 Dec).
- The step-1 profile uses one day (13 Nov) at 1/256 and 1/64 samples. The truth-data rules use 11–13 Nov with no sample.
- Exotic-platform evidence is mostly from one key (DigitalOcean); check another window before making it a rule.
- Expected counts assume random selection among verified sessions within each key; they don't adjust for OS or platform mix.
- Per-key rows with fewer than 5 labels are hidden in `q4`, so the 2 genuine hits for D2a (1 Uber `Android`, 1 Payoneer `Win64`) come from `q5`.


## Update (30 Dec, final)

Current classes (Bad / Strong / Medium / Neutral) for every device_params rule are in `../2026-12-30_edge-case-rates/summary.md` (D-24), which supersedes the classification table above.
