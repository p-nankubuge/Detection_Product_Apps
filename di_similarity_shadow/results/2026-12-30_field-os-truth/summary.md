# OS + OS version groups checked against truth data

Written by the main session from the agent's report (agent report files are blocked). Per-day numbers: `raw/analysis_output.txt`. Per-session labels were kept out of this folder.

## In short

- **Windows "11" is confirmed Bad.** On Blizzard, all 25 of its verified sessions are labelled fraud (day average 2.4%); it hits 0 genuine users on Figma.
- **No OS at all stays Bad**, on logic and outcomes rather than labels: these sessions almost never pass the challenge (Figma 98% never solve; Blizzard 97% High), so they rarely reach the labelled population. 0 genuine users hit.
- **Most other rules can't be judged on labels yet**: the flagged groups are tiny in labelled traffic (mostly under 30). No rule hit any genuine-user label on Figma, which shows no measurable cost, not proof of none.
- **Old Android isn't steadily riskier with age.** Android 12 is strongly elevated on Blizzard (17% fraud rate vs 4.4%) but swings by day (0–27%) while 11 and 13 aren't elevated: consistent with a campaign using an Android 12 UA, not with "old = risky".
- **Android "x.0.0" is a real reporting format** (consistent with Chrome Client Hints, e.g. Meta Login K2 at normal risk); the risk seen earlier sits in generated UAs on one key (Amazon IDS K2), not in the format.

## Data

- **Figma Registration K2**, 6 and 13 Nov: 182,820 sessions, 2,089 Legit and 1,292 Nonlegit labels (~1.7–1.9% of verified sessions; late Legit labels for 6 Nov added, none in flagged groups).
- **Blizzard ROW Registration K2**, 9–11 Nov: 209,943 sessions, 5,848 Nonlegit labels. Label rate 9.0% / 7.6% (9 Nov halves), 2.5% (10 Nov), 2.4% (11 Nov); pooled baseline 4.4%.
- Labels joined on a 6-hex-character hash prefix of the session ID (checksums matched; 12–14 labels a day dropped for shared prefixes). "Unknown version" and "concentrated" rules use a 1-in-64 all-keys sample.

## Results (pooled; counts under 30 are rough)

| Rule | Figma: sessions / High% / Legit / Nonlegit | Blizzard: sessions / High% / fraud labels / label rate (baseline 4.4%) |
|---|---|---|
| B1 no OS | 105 / 15% / 0 / 0 (98% of challenged never solve) | 179 / 94% / 0 of 14 verified |
| B2 no version (Windows, macOS, iOS, iPadOS, Android) | 31 / 0% / 0 / 0 | 5 / 40% / 1 of 5 |
| **B3 Windows "11"** | 3 / 100% / 0 / 0 | 27 / 15% / **25 of 25 verified (100%)** |
| B4 Android version never released | 0 | 0 |
| S1 obsolete Windows (XP–8.1, Server 2003) | 33 / 82% / 0 / 0 | 159 / 21% / 8 / 6.7% |
| S2 Android x.0.0 | 0 | 1 / 0 / 0 |
| S3 unknown version (< 20 keys) | 60 / 13% / 0 / 0 | 1,165 / 0.6% / 1 / 0.1% (mostly console OS versions) |
| S4 concentrated on few keys | 8 / 0% / 0 / 0 | 39 / 0% / 0 / 0% |
| Android ≤ 8 / 9 / 11 | 8 / 5 / 38 sessions, 0 labels | 13 / 38 / 65 sessions: 0% / 10% / 1.7% |
| **Android 12** | 108 / 3.7% / 0 / 0 | **537 / 49% / 48 / 17.0%** (by day: 23%, 0%, 27%, 4.5%) |
| Android 13 / 14+ | 98 / 1,015 sessions, 0 / 1+4 labels | 207 / 2,893 sessions: 1.6% / 0.8% |
| Android 10 (frozen value) | 15,753 / 4.1% / 8 / 25 | 37,264 / 35% / 0.3% (9 Nov 00–12 only) |

## Android "x.0.0" examples (all keys, 13 Nov, 1-in-64)

2,091 sampled sessions (~134k real) on 4 keys. Meta Login K2: reduced Chrome UA "Android 10; K" with version field 12.0.0–16.0.0, consistent with Client Hints; 0.6% High (key's other Android 1.2%). Amazon IDS K2: 35% of its Android traffic, 70% High vs 16%; UAs look generated (Moto G (4) claiming Android 13; an Android 6 build claiming 11; WebKit 535.19). gtop100, Pinterest Login K1: small, 0% High.

## Proposed classification for the OS field (agent's opinion; adopted as the working version, see `../2026-12-30_field-os/findings.md`)

| Bad (impossible, overrides similarity) | Suspicious (penalty) | Neutral |
|---|---|---|
| Windows "11" | Obsolete Windows (below 10, incl. Server 2003) | Android "10" (frozen) |
| No OS at all | Android ≤ 9 (weak signal) | Android "x.0.0" format |
| Android version never released (on logic) | No version where the OS always reports one (moved from Bad: 31 Figma sessions, 0% High, 29 verified) | Unknown version (as built it catches console OSes; re-test excluding them) |
| | | Concentrated on few keys (no evidence yet) |
| | | Old iOS / iPadOS |

Android 12 is handled separately: check its UA strings on Blizzard as a possible attack signature, rather than making all Android 12 Suspicious.

## Caveats

- Blizzard has no genuine-user labels (no false-positive measure there); its label rate drops sharply after 9 Nov (likely fewer labels sent, not confirmed).
- Apart from Android 12, every flagged group has fewer than 30 labels or verified sessions.
- One all-Athena join timed out and one export was over the response cap; both re-run in smaller pieces.
