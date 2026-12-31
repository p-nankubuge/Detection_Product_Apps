# Combination check 6: old Chromium in Android WebView / Chrome (31 Dec 2026)

> **Decided (user, 31 Dec):** Neutral for now (D-32). The emulator-model check is open for later.

Read-only. Data: `ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY`, 1/32 sample, QA key excluded, DI-signature sessions only. Dates: 12 Nov and 3 Dec 2026. Framework: D-25. Spec item: N7.

## Plain-language idea

Android apps show web pages through WebView, and Chrome is the browser. Both update themselves from the Play Store, so most devices are close to the current version.

The question: if a UA claims a Chromium version far behind current, is it a stuck device, or a fixed UA string reused by a script? The spec's example is the gtop100 `BingSapphire` fleet.

- **"Current"** = the 90th percentile of Chromium versions in non-High Android sessions that day: 157 on 12 Nov, 158 on 3 Dec.
- **"Lag"** = current minus the claimed version. Old Android versions can't run new Chromium (D-31), so for them the lag is measured from that Android version's last supported Chromium instead.
- Declared bots (D-31 B0) and Samsung Internet are excluded.

## Results

Lift = how much more often these sessions are High than their key's normal. Figures are given as 3 Dec / 12 Nov.

| Kind | Lag (versions) | Sessions | % High | Lift | Keys up |
|---|---|---|---|---|---|
| Chrome | 0–3 | 153,344 / 124,923 | 12 / 3 | 1.02 / 0.44 | 0/106, 0/110 |
| Chrome | 4–12 | 12,501 / 21,488 | 9 / 42 | 0.69 / 1.27 | 11/39, 9/46 |
| Chrome | 13–24 | 7,966 / 9,375 | 6 / 24 | 0.38 / 1.16 | 7/28, 11/33 |
| Chrome | 25–48 | 14,451 / 17,863 | 32 / 18 | 1.11 / 1.48 | 10/21, 12/23 |
| Chrome | 49+ | 5,981 / 7,351 | 37 / 25 | 1.22 / 1.59 | 2/5, 3/6 |
| WebView | 0–3 | 485,863 / 276,850 | 38 / 3 | 1.01 / 0.55 | 0/82, 1/80 |
| WebView | 4–12 | 4,779 / 6,647 | 7 / 32 | 0.30 / 1.32 | 5/24, 9/21 |
| WebView | 13–24 | 6,822 / 8,410 | 11 / 18 | 0.36 / 1.17 | 3/21, 6/20 |
| WebView | 25–48 | 20,781 / 32,695 | 43 / 47 | 1.01 / 1.54 | 8/23, 10/25 |
| WebView | 49+ | 10,241 / 9,429 | 46 / 23 | 1.00 / 1.38 | 3/10, 2/10 |

There is no steady pattern. Some buckets are a bit raised on 12 Nov, and on 3 Dec they're flat or cleaner than normal.

## What the examples showed (q3, lag ≥ 25, 3 Dec)

- **Most old Chrome on Android is real people on many keys.** These labels use Chrome's frozen `Android 10; K`:

  | Label | Keys | % High | % verified |
  |---|---|---|---|
  | Chrome 131 | 56 | 2% | 86% |
  | Chrome 126 | 27 | 1% | — |
  | Chrome 111 | 28 | 0% | — |
  | Chrome 127 | 24 | 3% | — |

- **The High part is single fleets.** These are already the kind of thing velocity thresholds and the dictionary catch:
  - one key: 1,927 sessions on one WebView label (`Android 13; 23049PCD8G … Chrome/119.0.6045.163`), 100% High, 0% verified;
  - Chrome 114 on 15 keys, 85% High.
- **Side finding: the Android emulator.** The model name `sdk_gphone64_x86_64` is Google's Android emulator. It appears on 3 keys at 1% High, 0% verified, probably developers testing. This is a possible separate "emulator model in UA" check (not done).

## Proposal (D-32)

- **Neutral: an old Chromium version is not a signal by itself.** It doesn't pass the Strong / Medium test on both dates, and the largest old-version groups are real people.
- The spec's N7 example (one app fleet on a fixed old WebView) is a **repeated exact UA** pattern. That belongs to per-dictionary velocity (§4) and the dictionary, not to a version-age rule.
- **Not proposed now:** an "emulator model in UA" check (`sdk_gphone…`, `Android SDK built for x86`, …). It needs its own measurement.

## What I didn't do

- **Single-date reference.** "Current" is a single-day percentile, not a release calendar.
- **No per-app breakdown.** I didn't split by app (the token after `wv)`, e.g. `BingSapphire`), and I didn't re-check the gtop100 fleet named in the spec.
- **No truth data;** proxy grading only.
- **Sampling.** All results are on a 1/32 sample of one day per date.
