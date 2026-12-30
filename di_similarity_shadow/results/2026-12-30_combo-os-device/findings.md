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

## Truth-data check (30 Dec, `q2_os_vs_device_truth.sql`, no sampling)

- Figma Registration K2, 6 and 13 Nov: 182,818 sessions, 2,103 Legit and 1,305 Nonlegit labels.
- Blizzard ROW Registration K2, 9–11 Nov: 209,943 sessions, 5,852 Nonlegit labels; pooled label rate 4.4% of verified.
- Labels were joined inside Snowflake (`ARK_PROD.STARFLEET.TRUTH_DATA_HISTORY`).
- Figma's Nonlegit-label rate among verified sessions is 0.77%. Blizzard's is 4.4%.

| Group | Figma: sessions / High / verified / Legit / Nonlegit | Blizzard: sessions / High / verified / Nonlegit |
|---|---|---|
| Bad candidates together (iOS or Android on desktop hardware, desktop OS on phone platform, Windows + Apple GPU, iOS + software GPU) | 56 / 50 / 21 / **0** / 1 | 806 / 801 (99.4%) / 11 / **9 of 11 verified (82%)** |
| iPadOS, desktop, no touch | 6 / 0 / 6 / 0 / 0 | 0 |
| Mac with touch (iPad) | 1,399 / 73 / 1,294 / 4 / 2 (0.15% of verified) | 245 / 32 / 227 / 4 (1.8%) |
| Windows with Adreno / Mali (Windows on ARM) | 422 / 22 / 395 / 5 / 2 (0.5%) | 96 / 6 / 90 / 0 |
| **Desktop OS with a phone-sized screen** | 370 / 56 / 299 / **15 / 32 (10.7% of verified, ~14× baseline)** | 813 / 67 / 747 / 2 (0.27%) |

- The groups Android with Apple GPU and the unclear Android software-GPU group had 0 sessions on these two keys.

**Reading:**
- **Bad is confirmed as safe:** 0 genuine users hit on Figma. Where Blizzard fraud got through, 9 of 11 such sessions were labelled fraud.
- **Bad catches little on top of today:** Arkose already rates 99% of these sessions High, so very few get through. It is a safety net, not a big new catch (9 of 5,852 Blizzard fraud labels).
- **The protected groups look genuine.** Their fraud rates are at or below baseline on both keys.
- **New Suspicious candidate: desktop OS with a phone-sized screen on Figma.**
  - 32 fraud vs 15 genuine labels, about 14× Figma's normal fraud rate.
  - On Blizzard it is below baseline.
  - So this is a penalty (Suspicious), not Bad: 15 genuine users would be hit.
- **iPadOS desktop with no touch:** 6 sessions on Figma, all verified, 0% High. That conflicts with the 82% High on one key across all keys, so it moves to Suspicious.

## Examples of the unclear group (`q3_unclear_android_examples.sql`, all keys, 13 Nov, 1-in-16)

The pattern is an Android claim with platform "Linux x86_64", SwiftShader software graphics, touch and a phone-sized screen. It is **not genuine phones or Chromebooks**. Four kinds:

1. **Uber SMS Production K1: ~152k sessions a day.**
   - Pixel 7 / Pixel 8 Pro / Galaxy S24 / moto g(100) / OnePlus UAs.
   - Exactly 1 touch point and screens of 892×412 or 915×412.
   - This is consistent with headless Chrome on a Linux server using Chrome's built-in phone emulation.
   - Arkose rates it **0% High**. 20% are challenged and **none verify**.
   - This is the same key as the JA4 part-c variant oddity.
   - Most likely automation that today's scoring does not see. That is not proven: it could be Uber's own monitoring. Worth raising with the Uber account owner.
2. **The same emulation pattern on 5 keys** (Pixel 7, Android 14): 96% High.
3. **Spoofed phone profiles with 3 touch points:**
   - Many phone models, UAs with a stray "; )" and the misspelling "Bulid/".
   - On DoorDash, Adobe ARP K8 and Uber Account Management K2, 50–100% High.
   - Consistent with an anti-detect / fingerprint-spoofing tool.
4. **The Android Studio emulator** ("sdk_gphone64_x86_64", 5 touch points): a handful on DoorDash, 100% verified. Developers testing apps.

**Proposal:**
- Move this group to **Bad**: an Android claim on an x86 desktop platform with software graphics.
- Exception: keep the Android Studio emulator Suspicious, not Bad, because it is visible and named in the UA and renderer.
- Not truth-checked: there are no labels on these keys.

**Update (30 Dec, later): Uber's own labels.**
- Uber SMS K1 sends truth data, but only genuine labels: 152,447 in November.
- On 13 Nov, none of the 152,663 emulation-group sessions carry a label (1,804 labels fall on the key's other ~13M sessions).
- So the labels neither confirm nor rule out that this traffic is automation.
- Treat the Bad proposal for this group as unconfirmed on Uber until we see how Uber chooses which sessions to label.
