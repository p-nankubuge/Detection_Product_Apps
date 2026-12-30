# Field 1: OS + OS version, checked on their own

- **Data:** all keys except the synthetics key, sessions created 13 Nov 2026, **1-in-256 sample** (counts below are sampled sessions; real volume ≈ ×256). Top 120 OS / version combinations. Query: `q1_os_versions_all_keys.sql`.
- **Risk measure:** Arkose's own High-risk band (`latest_risk_band`). Not truth data yet.
- **Keys:** how many customer keys a value appears on (real versions appear on many keys; hand-made ones on few).

## What the data shows

### Malformed or never existed

| OS / version | Sampled sessions | Keys | High % | Why |
|---|---:|---:|---:|---|
| Windows "11" | 836 | 13 | 82.2 | Browsers report Windows 11 as "10"; a UA claiming 11 is hand-made |
| Android 6.5.0 | 141 | 1 | 100.0 | Android 6.5 never existed (6.0, 6.0.1) |
| Android 12.0.0 / 11.0.0 / 10.0.0 / 9.0.0 / 13.0.0 | 133 / 119 / 98 / 70 / 42 | 1–2 | 57 / 76 / 79 / 74 / 43 | Real Android 9+ reports a plain integer |
| iOS 26.10.01 | 70 | 3 | 0.0 | Odd format (leading zero; 26.10 not a known release); low risk |

### Obsolete

| OS / version | Sampled sessions | Keys | High % |
|---|---:|---:|---:|
| Windows 7 | 245 | 33 | 37.1 |
| Windows 8.1 | 83 | 17 | 39.8 |
| Android 9 | 486 | 43 | 22.8 |
| Android 8.1.0 | 186 | 27 | 17.7 |
| Android 7.1.2 | 51 | 5 | 64.7 |
| iOS 15.8.8 | 112 | 23 | 1.8 |
| iOS 16.7.16 | 477 | 47 | 2.5 |

Obsolete Windows / Android is risky; obsolete iOS (Apple's patched legacy builds) is not.

### Doesn't exist yet

Nothing clearly from the future in this sample. iOS 27.3 (144 sampled, 40 keys, 0% High) looks like a real or beta release. A per-OS release list is needed; the best source is the data (seen on many keys over several days = real).

### Empty, frozen or concentrated

| OS / version | Sampled sessions | Keys | High % | Note |
|---|---:|---:|---:|---|
| (no OS) | 5,572 | 86 | 40.6 | no OS reported |
| GNU/Linux, no version | 6,843 | 144 | 50.3 | |
| Windows 10 | 102,607 | 219 | 14.8 | frozen (Windows 10 and 11) |
| Android 10 | 22,054 | 168 | 3.6 | frozen |
| OS X 10.15.7 | 19,351 | 187 | 5.4 | frozen |
| iOS 16.7 | 91 | 5 | 97.8 | real version, concentrated on 5 keys: consistent with one tool reusing a fixed UA |
| Chrome OS 16733.57.0 | 43 | 1 | 69.8 | every other Chrome OS session reports frozen 14541.0.0 |

## Proposed checks for this field (updated with the user's corrections, 30 Dec; not yet decided)

Every field is sorted into three groups (D-21): **Good** (whitelist), **Suspicious** (possible but risky: a penalty) and **Bad** (impossible: overrides similarity, straight to the bad group even if the other fields match a whitelisted device).

| Bad (impossible) | Suspicious (possible but risky) | Good / neutral |
|---|---|---|
| No OS at all (every real session has an OS) | Obsolete Windows (7, 8.1) and Android (9 and older) | Current versions seen on many keys over several days |
| No version on an OS that always reports one (Windows, macOS, iOS, Android) | Version not on the release list (unknown) | Frozen values (Windows "10", Android "10", macOS "10.15.7") |
| Windows "11" (browsers can't report it) | Real version concentrated on very few keys (e.g. iOS 16.7, 5 keys, 98% High) | Old iOS / iPadOS (Apple's patched legacy builds) |
| A version that never existed (e.g. Android 6.5.0) | Android "x.0.0" format for 9+ (until truth data or examples show whether it's impossible) | No version on Linux / Ubuntu / HarmonyOS (their UAs never carry one) |

"Suspicious" is used instead of "High risk" so it isn't confused with Arkose's own High-risk band.

## Checked against truth data (30 Dec): working classification

See `../2026-12-30_field-os-truth/summary.md`. Android "12.0.0" is a real version (AOSP / developer format, Android 12 = 12.0.0; user note), and the "x.0.0" format turned out to be neutral (consistent with Chrome Client Hints); the risk was in generated UAs on one key.

| Bad (impossible, overrides similarity) | Suspicious (penalty) | Neutral |
|---|---|---|
| Windows "11" (Blizzard: 25 of 25 verified labelled fraud) | Obsolete Windows (below 10, incl. Server 2003) | Android "10" (frozen), Windows "10", OS X "10.15.7" |
| No OS at all | Android ≤ 9 (weak signal) | Android "x.0.0" format |
| Android version that never existed (e.g. 6.5.0; on logic) | No version where the OS always reports one (moved from Bad: no evidence it's impossible) | Unknown version (re-test excluding console / TV OSes) |
| | | Concentrated on few keys (no evidence yet) |
| | | Old iOS / iPadOS; no version on Linux / Ubuntu / HarmonyOS |

**Open:** Android 12 on Blizzard (17% fraud rate vs 4.4%, swinging by day) looks like a campaign signature; check its UA strings rather than flagging all Android 12.

## Next field

JA4 (then screen, device_params, UA, WebGL), each first on its own, then in combinations.
