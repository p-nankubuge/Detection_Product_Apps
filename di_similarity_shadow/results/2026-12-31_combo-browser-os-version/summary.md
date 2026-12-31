# Combination check 5: browser version vs OS version (31 Dec 2026)

> **Decided (user, 31 Dec):** as proposed (D-31).

Read-only. Data: `ARK_PROD.STARFLEET.PROD_INT_SESSION_SUMMARY`, 1/32 sample, QA key excluded, DI-signature sessions only. Dates: 12 Nov and 3 Dec 2026. Framework: D-25. Spec item: N3. Everything is read from the UA string.

## Plain-language idea

Browsers stop releasing new versions for old operating systems. If a UA claims a browser version that was never released for the OS it also claims, the UA was edited or made up.

| # | Check | Last real version (cut-off) |
|---|---|---|
| V1 | Chrome / Edge / Opera (Chromium) on old Windows | XP / Vista: 49. Windows 7 / 8 / 8.1: 109 |
| V2 | Chromium on old macOS | ≤ 10.10: 87. 10.11–10.12: 103. 10.13–10.14: 116. 10.15 written other than the frozen `10_15_7`: 128 |
| V3 | Firefox on old OS | XP / Vista: 52. Windows 7 / 8 / 8.1: 115 ESR. macOS 10.12–10.14: 115. ≤ 10.11: 78 |
| V4a | iOS Safari `Version/` **newer** than the iOS version | Safari ships with iOS, so they match. Allowed: Safari 26+ with iOS `18_x`, because iOS 26 freezes the OS part at `18_6` (and `19_0` from betas) |
| V4b | iOS Safari `Version/` **older** than the iOS version | |
| V5 | Chromium (incl. WebView) on old Android | ≤ 4: 81. 5: 95. 6: 106. 7: 119. 8–9: 138 |
| B0 | Declared bot in a browser-style UA | `bot`, `compatible;`, `Synthetics`, `GoogleOther`, `crawler`, `spider` |

Frozen UAs are not checked: Chrome writes every Windows 10/11 as `NT 10.0`, every recent macOS as `10_15_7` and every recent Android as `Android 10; K`. The cut-offs are from browser release notes as I know them. They are not re-checked online here.

## What the examples showed (q2)

- **V1 is not impossible in practice.**
  - `Chrome/158` on `Windows NT 6.1` and on `6.3`: 428 of the 587 sessions on 3 Dec, 2–3 keys, 0% High, ~92% verified.
  - There are maintained browser forks that keep running on Windows 7. One showed up in V3 by name (`r3dfox`, a Firefox fork). Chromium ones exist too (e.g. Supermium).
- **V3:** the same story. Small numbers on many keys, with the fork named.
- **V2:** many small groups, e.g. `Mac OS X 10_14_3` + `Chrome/149`. 83% High, mostly not verified.
- **V4a:**
  - `Version/27.2` on iOS 15_0 / 16_0: 100% High. Safari 27 hasn't shipped yet, so these are doubly impossible.
  - One clean group goes against this: `Version/26.6` on `iPhone OS 14_4` (3 keys, 0% High, 0% verified).
- **V4b:** the `Version/` token sits in the wrong place (after `Mobile/`), with made-up `Safari/538.1` / `589.1` builds. These are in-app browsers writing their own UA. Almost none are real Safari (10–12 sessions once the format is required).
- **V5 was almost all declared bots** in the first pass:
  - Googlebot's smartphone UA (`Android 6.0.1; Nexus 5X … Chrome/158 … Googlebot/2.1`);
  - Google-CloudVertexBot, GoogleOther, DatadogSynthetics.
  - These were split out as B0.

## Grading (final q3a / q3b)

| Check | Sessions (3 Dec / 12 Nov) | Keys | % High | Lift | Keys up | Proposed |
|---|---|---|---|---|---|---|
| V1 Chromium too new for Windows | 587 / 292 | 28 / 29 | 11 / 55 | 0.63 / 1.97 | 1/2, 2/4 | **Medium** (raised on one date; forks exist) |
| V2 Chromium too new for macOS | 90 / 93 | 11 / 8 | 83 / 81 | 10.3 / 7.0 | 1/1, 1/1 | **Bad** (logic) |
| V3 Firefox too new for OS | 78 / 74 | 21 / 18 | 32 / 32 | 1.86 / 1.71 | 0/0, 0/0 | **Medium** (no key ≥ 30; forks exist) |
| V4a iOS Safari newer than iOS | 237 / 270 | 16 / 16 | 78 / 86 | 14.8 / 10.4 | 2/2, 3/3 | **Bad** (logic) |
| V4b iOS Safari older than iOS | 10 / 12 | 6 / 7 | 0 / 33 | 0.00 / 1.58 | 0/0 | **Neutral** (in-app labels) |
| V5 Chromium too new for Android (bots removed) | 414 / 422 | 17 / 20 | 40 / 50 | 1.10 / 1.73 | 0/3, 2/3 | **Medium** (raised on one date) |
| B0 declared bot, desktop | 14,153 / 4,064 | 46 / 39 | 92 / 86 | 5.23 / 3.41 | 8/15, 6/12 | **Strong** |
| B0 declared bot, mobile | 7,678 / 8,204 | 30 / 34 | 92 / 91 | 4.59 / 11.9 | 5/6, 4/5 | **Strong** |

## Proposal (D-31)

- **Bad:**
  - **V2:** a Chromium version newer than the last one released for the macOS version in the UA. This excludes the frozen `10_15_7`.
  - **V4a:** iOS Safari `Version/` newer than the iOS version, except Safari 26+ with iOS 18 / 19. This uses the real Safari format only (`Version/… Mobile/… Safari/`).
- **Medium:** V1 (Chromium on Windows XP–8.1), V3 (Firefox on old OS) and V5 (Chromium on old Android). The logic doesn't fully hold, because forks and custom builds keep newer versions running on old systems, and the data is mixed.
- **Neutral:** V4b.
- **Strong:** B0, a declared bot in a browser-style UA.
  - **This one is honest automation, not a fake device.** Googlebot is a real crawler; see the DoorDash Googlebot note in `CLAUDE.md`.
  - DI reporting it is useful, but whether to let it through is the customer's choice. It may be better kept as its own label than mixed into Suspicious.
- **Keep the cut-off table updated.** It needs a new row each time a browser drops an OS.

## What I didn't do

- **The cut-offs weren't checked online.** They come from release notes as I know them.
- **Not covered:**
  - ChromeOS / Linux versions;
  - Edge's and Opera's own version numbers (only the Chromium `Chrome/` number is used);
  - Samsung Internet's own version;
  - iPadOS desktop-mode UAs (which look like Mac);
  - a "browser version from the future" check, i.e. newer than any release on that date. It would catch `Version/27.2`, but it needs a dated release list.
- **The clean V4a group** (`Version/26.6` on `iPhone OS 14_4`, 3 keys, 0% High) was not traced.
- **No truth data;** proxy grading only.
- **Sampling.** All results are on a 1/32 sample of one day per date.
