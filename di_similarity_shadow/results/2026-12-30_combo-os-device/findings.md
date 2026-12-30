# Combination check 1: claimed OS vs device class

- **Question (user, 30 Dec):** can we tell whether the device is a desktop, phone or tablet, separately from the OS it claims, e.g. a desktop sending Android or iOS?
- **Answer:** yes, from fields that describe the hardware: navigator.platform (device_params position 1), max touch points (position 10), the WebGL graphics-chip family, and the physical screen size.
- **Data:** all keys except synthetics, 13 Nov 2026, **1-in-256 sample** (counts are sampled sessions). Query `q1_os_vs_device_class.sql`. Risk = Arkose High band, **not truth data yet**.

## Normal devices (baseline)

| Claimed OS | Platform | Touch | GPU | Screen | Sessions | High % |
|---|---|---|---|---|---:|---:|
| Windows | desktop | no | desktop | large | 74,567 | 14.2 |
| iOS | iPhone | yes | Apple | phone | 70,753 | 1.3 |
| Android | ARM | yes | mobile | phone | 63,396 | 4.0 |
| OS X | Mac | no | Apple | large | 20,515 | 3.9 |

## OS claim contradicts the hardware (Bad candidates)

| Claimed OS | Device evidence | Sessions | Keys | High % |
|---|---|---:|---:|---:|
| iOS | desktop platform, no touch, desktop GPU, large screen | 329 | 6 | 100.0 |
| Android | desktop platform, touch, desktop GPU, large screen | 291 | 6 | 95.5 |
| Android | desktop platform, no touch, desktop GPU, large screen | 179 | 4 | 80.4 |
| Android | ARM platform but Apple GPU (iPhone hardware) | 424 | 6 | 69.8 |
| Windows | iPhone platform, touch, Apple GPU, phone screen | 35 | 2 | 100.0 |
| Windows | ARM platform, touch, mobile GPU, phone screen | 25 | 10 | 100.0 |
| Windows | desktop platform, Apple GPU | 83 | 8 | 98.8 |
| iPadOS | desktop platform, no touch, desktop GPU | 300 | 1 | 81.7 |
| iOS / Android | desktop platform, software GPU | 21–46 each | 1–7 | 58.5–100 |
| OS X | iPhone platform, touch, Apple GPU, phone screen | 24 | 9 | 54.2 (mixed: possibly desktop-mode browsing) |

## Genuine exceptions (protect)

| Pattern | Sessions | Keys | High % | Likely explanation |
|---|---:|---:|---:|---|
| OS X with touch, Apple GPU, large screen | 2,631 | 109 | 1.4 | iPad (Safari on iPad reports macOS by default) |
| Windows with mobile GPU (Adreno / Mali), large screen | 321 + 112 | 55 + 37 | 4.4 / 7.1 | Windows on ARM laptops (Snapdragon / Adreno) |
| Windows / Mac with phone-sized screen | 243, 194, 85 | 14–45 | 0–2.5 | small or zoomed displays |
| Android, desktop platform, touch, software GPU, phone screen | 633 | 9 | 4.3 | unclear (Android apps on Chromebooks? emulators?): needs examples |

## Proposed (not decided)

- **Bad:** a mobile OS on clear desktop hardware (desktop platform + desktop or software GPU), or a desktop OS on clear phone hardware (iPhone / ARM platform + phone GPU).
- **Neutral (protected):** Mac with touch (iPad), Windows with Adreno / Mali (Windows on ARM), small screens.
- **Check first:** Android on x86 platform with software GPU and phone screen.
- **Next:** check against truth data (labels are in Snowflake: `ARK_PROD.STARFLEET.TRUTH_DATA_HISTORY`), pull examples for the unclear group.
