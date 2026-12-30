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

## Proposed checks for this field (not yet decided)

| Check | Treatment |
|---|---|
| Malformed or never-existed version (Windows 11, Android 6.5, Android "x.0.0" for 9+) | Fail (impossible) |
| Unknown: not on the release list (built from many keys over several days) | Warning |
| Obsolete Windows / Android / macOS (cut-off per OS) | Warning |
| Obsolete iOS / iPadOS | Neutral |
| Frozen value | Neutral |
| No OS / no version where one is expected | Warning |

## Next

1. Measure each rule on truth data (Figma Legit / Nonlegit, Blizzard Nonlegit).
2. Write down the release list and the obsolete cut-offs per OS.
3. Then the next field (JA4).
