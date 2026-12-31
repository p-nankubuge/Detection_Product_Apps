# Combination check 3: hardware consistency (31 Dec 2026)

> **Decided (user, 31 Dec):** H2 is **Bad** on mobile and desktop. The rest is as proposed below (D-29).

Read-only. Data: `ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY`, 1/32 sample, QA key excluded. Dates: 12 Nov and 3 Dec 2026. The claimed OS comes from the UA string (D-28). Framework: D-25.

## Plain-language idea

The graphics chip (GPU) is the hardest part of a fingerprint to fake, so it can be checked against the rest:
- the browser;
- the CPU core count;
- the "mobile" flag;
- the touch screen;
- the screen size.

The checks below ask: "does this GPU belong on this kind of device?"

## Results

How to read the table: n, lift and keys up are 12 Nov / 3 Dec. Keys up = keys with ≥ 30 hits where lift ≥ 1.5, out of keys with ≥ 30 hits.

| Check | Idea | n | % High | Lift | Keys up | Grade |
|---|---|---|---|---|---|---|
| **H2** Safari UA, but an `ANGLE (…)` renderer (mobile) | Safari reports `Apple GPU` / `Apple Mx`, while ANGLE strings come from Chromium | 1,439 / 466 | 97 / 94 | 2.10 / 2.35 | 6/7, 3/5 | **Strong** |
| H2 (desktop) | same | 512 / 83 | 97 / 93 | 2.10 / 4.59 | 2/3, 0/0 | **Medium**: too few keys |
| **H1** desktop Chrome / Edge UA, but Safari's masked renderer `Apple GPU` | Desktop Chromium shows `ANGLE (Apple, … Apple M…)` | 512 / 7,873 | 81 / 27 | 4.05 / 0.98 | 2/3, 4/5 | **Medium**: one date |
| **H4** desktop GPU (Direct3D / NVIDIA / AMD / Intel) with the mobile flag on (mobile UA) | PC GPU pretending to be a phone (e.g. DevTools emulation) | 8,768 / 10,018 | 87 / 63 | 1.99 / 1.23 | 9/10, 6/8 | **Medium**: Dec lift < 1.5 |
| **H7** desktop GPU, mobile UA, touch screen | | 2,013 / 3,283 | 82 / 7 | 1.58 / 0.16 | 5/6, 3/5 | **Medium**: one date (3 Dec looks like Android apps on Intel Chromebooks) |
| **H3** Mac Chrome on an Apple M-chip reporting < 8 cores | Every Apple M-chip has ≥ 8 cores | 936 / 959 | 38 / 7 | 1.93 / 0.40 | 3/7, 0/4 | **Medium**: one date. Real Macs do this (57 keys, 7% High on 3 Dec), so the premise does not hold. |
| **H8** Android phone GPU with 1 core | | 429 / 31 | 90 / 3 | 4.19 / 0.41 | 1/1, 0/0 | **Medium**: one key |
| H5 Android phone GPU, screen ≥ 1280 wide | tablets, Samsung DeX | 7,331 / 5,564 | 8 / 6 | 0.74 / 0.55 | | Neutral |
| H6 phone GPU, no touch | Android TV boxes | 242 / 186 | 8 / 2 | 0.72 / 0.39 | | Neutral |

**No new Bad.** None of these is certain enough on logic:
- **H2** is very likely impossible, but I am not fully certain how every Safari version reports its renderer. It is graded on data: Strong on mobile, Medium on desktop. If you are comfortable that Safari never shows an `ANGLE (` renderer, it could move to Bad.
- **H1:** apps can set their own UAs on Apple hardware.
- **H3:** wrong premise; real Macs do it.

Most "impossible-looking" hardware mixes are already caught as Bad elsewhere:
- WebGL WB1–WB5 (D-27): Direct3D on non-Windows, Apple GPU on non-Apple, phone GPU on Apple / Windows without ANGLE;
- the platform checks P1* (D-28);
- the earlier OS-vs-device-class check (`2026-12-30_combo-os-device`).

## What was not done

- No examples query or key trace for the low-High 3 Dec groups (H1 at 27% High on 16 keys, H7 at 7%). This was only reasoned from shape.
- Screen size × iPhone model / GPU, and colour depth × GPU, were not tested.
- No truth-data check.
- UA browser version × JA4 version (spec C4) still needs the per-browser JA4 family map.

## Files

`q1_rules_03dec.sql`, `q2_rules_12nov.sql`, with results in `raw/`.
