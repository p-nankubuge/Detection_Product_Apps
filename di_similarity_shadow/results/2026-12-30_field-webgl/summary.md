# WebGL field: Good / Suspicious / Bad (30 Dec 2026)

Read-only. Data: `ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY`, 1/32 sample, QA key excluded, sessions with a DI signature only.
Dates: 12 Nov and 3 Dec 2026. Framework: D-25 (Bad by logic; Strong / Medium by the all-keys "High lift" proxy; strict cut-offs).

## What the WebGL field is (plain language)

WebGL is the browser's 3D graphics feature. When a page asks, the browser reports what graphics chip it draws with.
DI keeps that answer as the last part of the signature, in 7 pieces:

`hash :: version :: shading-language :: max texture size :: vendor :: renderer (the GPU) :: bit depths`

Example (Windows laptop): `… :: WebGL 1.0 (OpenGL ES 2.0 Chromium) :: … :: 32767,32767 :: Google Inc. (AMD) :: ANGLE (AMD, AMD Radeon(TM) Vega 8 Graphics … Direct3D11 …) :: 16,16,16,16`

Why it is useful: a GPU is hard to fake consistently. Each kind of device has its own GPU family:
- Windows Chrome draws through **Direct3D** (shown as `ANGLE (… Direct3D11 …)`);
- iPhones and Macs show **Apple GPU / Apple M-chips**;
- Android shows **Adreno / Mali / PowerVR / Xclipse**.

If the GPU belongs to a different kind of device than the one the UA claims, the device is lying about what it is.

## q0 format check

All 85,962 sessions (1/1024, 3 Dec) have exactly 7 parts. There is no format problem to grade.

## q1 profile (3 Dec, 1/32)

| Group | Sessions | % High | WebGL missing (`--`) |
|---|---|---|---|
| desktop | 1,280,939 | 14% | 70,742 |
| mobile | 1,423,189 | 17% | 195,572 |
| other | 47,819 | 70% | 13,773 |

The renderer family × OS table (in `raw/q1_profile_result.txt`) showed the "impossible-looking" groups that led to the checks below. Examples:
- Direct3D on iOS: 98% High;
- Apple GPU on Windows: 100% High;
- mobile GPU on Windows: 99% High.

## Bad: impossible on a real device (decided by logic)

| Check | What it means | 12 Nov: n / % High / lift | 3 Dec: n / % High / lift |
|---|---|---|---|
| **WB1** software GPU (SwiftShader / llvmpipe) on iOS, iPadOS, Android, macOS | Already List B. These devices always have a real GPU. | 41,714 / 76% / 1.62 | 13,436 / 78% / 2.08 |
| **WB2** Direct3D renderer on a non-Windows OS | Direct3D exists only on Windows. | 17,303 / 88% / 1.95 | 11,977 / 57% / 1.31 |
| **WB3** Apple GPU / Apple M-chip on Windows, Android, Linux, ChromeOS | Apple GPUs exist only in Apple devices. | 4,935 / 74% / 1.90 | 9,413 / 88% / 1.71 |
| **WB4** mobile GPU (Adreno / Mali / PowerVR / Xclipse…) on iOS / iPadOS / macOS, or on Windows **without** ANGLE | Apple devices never have these. Windows Chrome always draws through ANGLE. | 6,569 / 90% / 6.90 | 1,385 / 98% / 3.60 |
| **WB5** Chromium-only WebGL text (`… Chromium)`) under a Firefox or Safari UA | Only Chromium browsers print that text, so the UA is fake. | 1,384 / 69% / 2.65 | 6,099 / 10% / 0.28 |

Details:
- **WB2** is the same as the list in `q3`: it includes `Mobile Safari` on iPad with an NVIDIA RTX card.
- **WB4** keeps Windows-on-ARM laptops (Adreno through ANGLE) out on purpose, because those are real.

### The data check

On most rows, 70–98% of sessions are already High. That agrees with the logic.

Two rows are low on 3 Dec: WB2 at 57% and WB5 at 10%. Both come from clusters that DI is **missing**, not from real people:

- **Uber SMS K1, Firefox UA with Chromium WebGL** (q5): 4,386 sampled.
  - 4% High, but **100% challenged and 0% verified**.
  - Only 3 GPUs, 3 device_params, 4 screens.
  - This is a Chrome-based tool pretending to be Firefox. Every session is challenged and none pass, so it is a bot, and DI rates it Low.
- **Uber SMS K1, "Android" with a desktop RTX 4060 Ti on Direct3D** (q5): 2,781 sampled.
  - 0% High, 50% challenged, 41% verified.
  - 59 UAs but only 2 device_params, 3 screens and 2 GPUs, running all 23 hours.
  - These are a couple of Windows PCs dressed up as many Android phones. The 41% verified suggests someone, or a solver, is getting through.
- **DoorDash ATM PoV K4, "Linux" with Intel Arc on Direct3D**: 873 sampled, 2% High.
  - Traced in q6 / q7 (see the section below). It is a **different group** from the round-7 Ubuntu fleet.

**Grade: all five are Bad.** The cases where they disagree with DI are exactly the ones DI gets wrong.

Top keys per check are in `raw/q4_…`. Key names:
- Amazon IDS K2 (56938EF5)
- Uber SMS K1 (30000F36)
- Uber Account Mgmt K2 (1BE2475D)
- DoorDash ATM PoV K4 (9FB8A1A8)
- Adobe Sign Up K2 (436DD567)
- Adobe Sign-in K5 (430FF2C3)
- Meta Login K2 (2BF0FE95)
- gtop100 (FDED3FA5)
- Roblox Signup K2 (A2A14B1D)
- Roblox Game Join K6 (CC30DB96)
- Coinbase Sign In K3 (32FBE3BC)
- Tinder PreSMS K3 (B5B07C8C)
- Adobe ARP FF Dev K8 (56EBEF67)
- DoorDash Website K1 (DE24F792)

## DoorDash K4: is the Linux + Direct3D group the round-7 Ubuntu fleet? (q6, q7)

**Answer: no, it is a separate group.** They share no sessions and no device_params + screen combination. They look alike from the outside:
- same key;
- both claim Linux;
- both use a fixed, old Chrome version;
- both run all 24 hours;
- both are never challenged, ~89% verified and almost never High.

The hardware underneath is different. Unsampled, 3 Dec:

| | Ubuntu fleet (round 7, UA field) | Linux + Direct3D group (this check) |
|---|---|---|
| Sessions | 9,553 | 27,750 |
| % High / challenged / verified | 0.1% / 0% / 90% | 1.6% / 0% / 88% |
| UA | `X11; Ubuntu` Chrome 158 (99%) | `X11; Linux` Chrome **152** (97%) |
| GPU | **SwiftShader** (software) on 9,456 (99%) | **Intel Arc 140T through Direct3D** on 27,043 (97%) |
| Screens | 3 main (1280×720, 1440×730, 1920×1080), avail = full | 1 (1536×912 of 1536×960: a Windows laptop at 125% scaling) |
| device_params | colour 24, cores 4 / 6 / 8 / 10, font hash `1757D` | colour 32, cores 16, font hash `D379A` (one value for 97%) |
| Shared with the other group | — | 0 dp + screen, 0 sessions. 21 JA4s are shared, but these are ordinary Chrome JA4s, so they are weak evidence. |

What each one is:
- **Ubuntu fleet:** cloud virtual machines. They have no real GPU (hence SwiftShader), and cores and screens vary by machine size.
- **Linux + Direct3D group:** one recent Windows laptop configuration (Intel Core Ultra with Arc 140T) running Chrome that **claims to be Linux**, about 1,100 sessions every hour.
  - The Direct3D GPU gives it away. Its UA, platform and screen are all consistent with each other; only WebGL tells the truth.
  - It was already on this key on 12 Nov, but tiny: 31 sessions, same UA, GPU, screen and font hash.
  - It was 0.85% of the key's desktop traffic on 3 Dec, against 0.3% for the Ubuntu fleet.
- **Same profile on a second DoorDash key (q7, 1/32 sample):** DoorDash Website K1 (DE24F792).
  - 67 sampled on 3 Dec and 48 on 12 Nov, or about 2,100 and 1,500 a day.
  - 0% High, 93% / 58% verified.
- No other key has it. Other Arc 140T traffic on other keys is ordinary Windows with a Windows UA, which is real laptops.

Possibly one operator using two different setups against DoorDash; the data cannot prove that. The practical point:
- **WB2** (Direct3D on non-Windows) catches the laptop group, which DI rates 1.6% High;
- the **List A software-GPU** check (Medium) catches the Ubuntu fleet.

The WebGL field catches **both** DoorDash groups that the UA field had only partly flagged.

## Suspicious: possible on a real device, graded by the proxy

How to read the table: **lift** compares how often a session is rated High against its key's normal rate, for the same platform. "Keys up" counts keys with ≥ 30 hits where lift ≥ 1.5, out of keys with ≥ 30 hits. Both columns are given for 12 Nov / 3 Dec.

| Check | Group | Lift | Keys up | Grade |
|---|---|---|---|---|
| Software GPU on Windows / Linux (List A) | desktop | 1.80 / 1.58 | 46/106, 45/98 | **Medium**: fewer than half the keys |
| WebGL missing (`--`) | desktop | 2.88 / 2.15 | 22/45, 34/52 | **Medium**: half the keys on 3 Dec only |
| WebGL missing (`--`) | mobile | 3.52 / 2.05 | 10/17, 7/15 | **Medium**: half the keys on 12 Nov only |
| Partly empty block (some parts `--`) | desktop | 2.20 / 2.52 | 4/9, 5/7 | **Medium**: half the keys on 3 Dec only |
| Partly empty block | mobile | 0.65 / 0.43 | | Neutral |
| Windows / Mac Chromium **without** ANGLE | desktop | 2.25 / 1.19 | 19/44, 17/42 | **Medium**: raised on one date only |
| Bit depths `16,16,1024,16` | mobile | (none) / 1.69 | 0/0, 1/1 | **Medium**: one date, one key. Watch it. |
| Odd max texture size | desktop | 0.98 / 3.75 | 0/1, 1/1 | Not graded: ~110 sampled a day |
| Vendor vs renderer brand mismatch | all | ≤ 1.28 | | **Dropped**: Neutral, and mostly my parser misreading `Samsung Electronics Co., Ltd.` and `Intel Inc.` |
| Chromium UA but non-Chromium WebGL text | all | mixed | | **Dropped**: mixes old Edge (EdgeHTML, real) with odd cases, so it is not a clean check |

Why "WebGL missing" is not Bad: WebGL can really be off. Examples are a blocked graphics driver, privacy settings, or an app's WebView with it disabled.

Worth knowing: on 3 Dec there is a very large Android WebView group with no WebGL. It is 177,973 sampled sessions across 18 keys, mostly Uber SMS K1, and **97% High**, so DI already catches it. On 12 Nov the whole mobile "missing" group was only 4,318 sessions.

## What this means

- The WebGL field gives **five clean Bad checks**. Three are new (WB2, WB3, WB4), one is extended (WB5), and one is already in List B (WB1).
- Most of their hits are already High. Where they are not, the sessions look like bots: 100% challenged with 0% verified, or a few PCs pretending to be many phones.
- So these checks add the most where today's dictionary match fails. That is the "uplift its efficacy" goal.
- The Suspicious checks are all **Medium**. None reached Strong on both dates. They are inputs for the final combining step, not verdicts on their own.

## What was not done

- No per-key × platform grading table for the Medium checks; only the totals above. The per-key detail is in q2a/q2b (keys up / keys).
- The Windows-on-ARM exclusion in WB4 (Adreno through ANGLE) was not measured on its own.
- The DoorDash Linux + Direct3D group was not traced on dates other than 12 Nov and 3 Dec, and not on other DoorDash keys beyond the 1/32 sample in q7.
- The Uber SMS K1 Android + RTX cluster was not checked on 12 Nov. In the per-key list, Uber SMS K1 WB2 had 585 sessions on 12 Nov.
- No truth-data (TD) check; the proxy is High-risk lift only.
- Nothing was changed in Dataswan / Jira / Confluence / Slack.
- WebGL × screen and WebGL × device_params combinations were left for the combining step.

## Files

| File | What |
|---|---|
| `q0_format_check.sql` | 7-part check + examples |
| `q1_profile.sql` | profile by platform |
| `q2a_candidate_rules_12nov.sql`, `q2b_candidate_rules_03dec.sql` | all candidate checks, lift + keys up |
| `q3_examples_3dec.sql` | top shapes behind each check |
| `q4_bad_rules_by_key_both_dates.sql` | final Bad checks, totals + top keys |
| `q5_uber_sms_trace.sql` | the two Uber SMS clusters |
| `q6_doordash_k4_d3d_vs_ubuntu.sql` | DoorDash K4: Direct3D group vs the Ubuntu fleet (unsampled) |
| `q7_arc140t_all_keys.sql` | the Arc 140T profile across all keys |
| `raw/*_result.txt` | results, one line per row |
