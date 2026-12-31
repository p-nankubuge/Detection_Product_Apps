# Combination check 2: UA × JA4, UA × platform, UA × DI's OS (31 Dec 2026)

Read-only. Data: `ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY`, 1/32 sample.
- Excluded: the QA key and the three Payoneer proxy keys (on those keys the JA4 belongs to the customer's proxy, not the browser).
- Dates: 12 Nov and 3 Dec 2026.
- Framework: D-25 (Bad by logic; Strong / Medium by the all-keys High-lift proxy).

All six fields are now graded on their own (D-21 to D-27). This is the step after that: checking whether **two fields agree with each other**. It covers the items the JA4 and UA write-ups left for "the combination step".

## Plain-language idea

A device tells us who it is in several independent ways:
- **UA:** the browser label, e.g. "Windows, Chrome".
- **navigator.platform:** the first value in device_params, e.g. `Win32`, `MacIntel`, `iPhone`, `Linux armv81`. Browsers take it from the real operating system.
- **JA4:** the shape of the TLS "hello" the network library sends. Apple devices, Chrome and Firefox each have their own.
- **DI's own OS column.**

A spoofing tool usually changes the UA but forgets one of the others. A real device never disagrees with itself.

## First finding: the OS column is not taken from the UA (q1)

- The UA in the signature is identical to `ua_at_session_created` in 100% of 343,631 sessions (1/256 sample, 3 Dec).
- DI's OS column agrees with the signature OS in 98.4% of them.
- In **0.37%**, the OS column names a different OS from the UA string, and 40% of those are High.
  - Example: OS column "iOS", browser "Mobile Safari", but the UA says "Windows … Chrome".
  - So the OS column comes from somewhere else.
- So:
  1. All checks below take the claimed OS **from the UA string itself** (q2/q3). The first pass (q0) used the OS column and mixed the two sources.
  2. "UA OS ≠ DI's OS" became a check of its own (**N1**).

## Results

How to read the table: lift and keys up are given as 12 Nov / 3 Dec. Keys up = keys with ≥ 30 hits where lift ≥ 1.5, out of keys with ≥ 30 hits.

### Bad: impossible on a real device (logic), with the data check

| Check | Why it's impossible | n (12 Nov / 3 Dec) | % High | Lift | Keys up |
|---|---|---|---|---|---|
| **P1w** Windows UA, platform not `Win…` | Windows browsers always report `Win32` | 8,992 / 22,369 | 96 / 73 | 2.72 / 2.29 | 19/29, 19/30 |
| **P1i** iPhone / iPad UA, platform not `iPhone` / `iPad` / `MacIntel` | iOS always reports its own device | 10,572 / 6,693 | 95 / 95 | 2.05 / 2.09 | 9/11, 9/11 |
| **P1a** Android UA, platform `Win32` / `MacIntel` / `iPhone` / `iPad` | Android reports `Linux arm…` (or `Linux x86_64` on emulators and Chromebooks, which are **not** flagged) | 35,995 / 11,598 | 82 / 63 | 1.81 / 1.20 | 6/9, 1/4 |
| **P1l** Linux / ChromeOS UA, platform `Win32` / `MacIntel` / `iPhone` / `iPad` | Linux reports `Linux …` | 11,911 / 208 | 92 / 43 | 1.50 / 2.08 | 5/7, 1/3 |
| **P1m′** Mac UA, platform not `MacIntel`, **except** platform `iPhone` with an Apple GPU | Macs (Intel and Apple-chip) always report `MacIntel` | ~4,300 / ~3,580 | ~96 / ~96 | (P1m incl. the exception: 2.47 / 2.79) | 12/18, 8/11 |
| **K3** Apple TLS (cipher hash `a09f3c656075` / `2802a3db6c62`) with a Windows / Linux / ChromeOS / Android UA | Apple's TLS library exists only on Apple systems. This is the spec's C1, now on the UA OS. | 253 / 7,281 | 91 / 3 | 2.65 / 0.16 | 1/2, 0/1 |

What the data shows (q4):
- **P1w:** the leaks are mostly:
  - platform `Linux x86_64` (Linux PCs and cloud machines with a Windows UA);
  - `Linux aarch64` + a phone GPU (Android phones with a Windows UA): 100% High;
  - `iPhone` + Apple GPU (iPhones with a Windows UA): 7,680 on Uber SMS K1, only 26% High and 7% verified. This chunk is why 3 Dec drops to 73%.
- **P1i:** iPhone UAs coming from Windows PCs (Direct3D GPU) or Linux cloud machines (SwiftShader). 90–100% High everywhere.
- **P1a:** Android UAs from Windows PCs (Direct3D or SwiftShader) and from iPhones.
  - Uber SMS K1: 4,720 at 35% High, likely the same "PCs dressed as Android" group found in the WebGL check.
  - Uber Account Mgmt K2 on 12 Nov: 28,569 at 83%.
- **P1l:** mostly High on 12 Nov. On 3 Dec it is small (208 sessions, 1/32 sample) and less often High, on DoorDash K4 and two other keys.
- **P1m:** carved out: **Mac UA + platform `iPhone` + Apple GPU**, 3,131 sessions at 14% High, 48% verified, 9 keys.
  - This is very likely an iPhone using Safari's "Request Desktop Website", which changes the UA to Mac but leaves the platform as `iPhone`.
  - It is treated as **real** and not flagged.
  - The rest (platform `Linux x86_64` / `Win32`, any GPU) is 83–100% High.
- **K3:** on 3 Dec it is mostly Uber SMS K1, at 3% High. These are iPhones (Apple TLS, iPhone platform, Apple GPU) whose UA says "Windows, Chrome". The device is lying, and DI misses it. It is already List C1 in the spec, so it stays Bad.

### Strong / Medium / Neutral: graded by the proxy

| Check | Group | Lift | Keys up | Grade |
|---|---|---|---|---|
| **N1** UA OS ≠ DI's OS column (excluding the naming pairs below) | desktop | 2.89 / 1.62 | 3/6, 4/6 | **Strong** |
| N1 | mobile | 0.82 / 0.52 | | Neutral: mostly naming (Android vs Fire OS / HarmonyOS, iOS vs iPadOS) |
| **K1** Chromium UA with TLS ALPN `h1` or none (TCP) | mobile | 4.13 / 2.39 | 6/8, 7/9 | **Strong** |
| K1 | desktop | 2.52 / 1.41 | 16/68, 19/61 | **Medium**: corporate middleboxes (e.g. an Edge JA4 with no ALPN on 91 keys at 0% High) |
| **K4s** iPhone / iPad UA (not Chrome for iOS) with Chrome's TLS cipher hash | mobile | 2.05 / 2.22 | 6/7, 6/6 | **Strong**. Not Bad, because apps with their own network library exist. |
| K4c Chrome for iOS (`CriOS`) with Chrome's TLS cipher hash | mobile | 1.05 / 2.14 | 2/7, 4/9 | **Medium** |
| K2 browser UA with TLS ≤ 1.2 | desktop | 2.26 / 0.98 | 3/13, 1/14 | **Medium**: one date |
| K2 | mobile | 1.64 / 1.42 | 3/4, 1/4 | **Medium**: mostly old Android browsers on gtop100 |
| K5 Firefox UA with Chrome's TLS cipher hash | desktop | 0.52 / 0.70 | | **Neutral** (see the note below) |
| K5 | mobile | 1.74 / 0.49 | | **Medium**: one date |
| P1im iPhone UA, platform `MacIntel` | mobile | 0.89 / 0.79 | | Neutral |
| K6 Mac Chrome UA with Apple TLS | desktop | | | Not graded: 3–13 sessions |

N1 naming pairs not counted as mismatches:
- Android vs Fire OS or HarmonyOS (DI names these OSes separately; the UA says Android);
- iOS vs iPadOS;
- iOS UA vs Mac.

They are 0–5% High and are normal devices.

Note on K5: about 25,000 sampled sessions a day carry an ordinary Firefox UA with the cipher hash we treated as "Chrome's" (`8daaf6152771`), at 4% High. Either recent Firefox shares that cipher hash, or the hash is not unique to Chrome. So **a cipher hash alone is not a safe browser marker**. Telling browsers apart by TLS needs the per-browser JA4 family map (spec C4 / N10). K4s is still kept as Strong because its proxy result is strong on both dates.

## What this means

- **Platform vs UA is the clearest new signal.** Browsers report platform from the real OS, and spoofing tools often forget to change it. The five platform checks catch PCs and cloud machines pretending to be phones, and the other way round. Most is already High, but some large groups are not:
  - Uber SMS K1: iPhones with Windows UAs; PCs with Android UAs.
- **TLS vs UA works for Apple's TLS** (K3 / C1). The Chrome / Firefox distinction is not safe yet.
- **N1** shows DI already has a second opinion on the OS. Where that disagrees with the UA on desktop, risk is raised on both dates.

## What was not done

- No truth-data check.
- The P1m′ numbers are worked out from the q4 breakdown (P1m minus the iPhone + Apple GPU group), not from a separate query.
- The source of DI's OS column was not looked up. It could be Client Hints or a server-side parser; this matters for how much N1 can be trusted.
- The per-browser JA4 family map (C4 / N10) was not built, so K4 / K5 rely on a single cipher hash.
- No IP / proxy-tag split for K1 / K2. Middlebox JA4s were not excluded, apart from the Payoneer proxy keys.
- Other pairs are not done yet: screen × WebGL, UA browser version × JA4 version, device_params × WebGL beyond the earlier OS-vs-device-class check.

## Files

| File | What |
|---|---|
| `q0_first_pass_os_column_3dec.sql`, `q0b_first_pass_examples_3dec.sql` | first pass using the OS column (superseded) and its examples |
| `q1_source_check.sql` | signature UA / OS vs the session columns |
| `q2_rules_03dec.sql`, `q3_rules_12nov.sql` | all checks, lift + keys up |
| `q4_platform_and_os_breakdown.sql` | what sits behind the Bad candidates and N1 |
| `raw/*_result.txt` | results, one line per row |
