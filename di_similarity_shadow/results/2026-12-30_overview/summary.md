# Where we are (30 Dec 2026): similarity, velocity thresholds and field checks vs today's exact matching

A plain-language roll-up of the results so far. Every number links back to a results folder.

Truth data is Figma Registration K2 (genuine and fraud labels) and Blizzard ROW Registration K2 (fraud labels only).

## 1. How DI matches today (strict linear exact match)

- DI checks a session's fields **in a fixed order**, each against the dictionary of known devices:
  1. OS;
  2. JA4;
  3. screen;
  4. device_params;
  5. UA;
  6. WebGL.
- The **dictionary number** says how far it got before the first mismatch: 1 = OS only, 3 = OS + JA4, … 63 = all six matched exactly.
- **Weaknesses:**
  - **One small change stops the chain.** A new Chrome version, a moved browser window or a different zoom ends the match there. Everything after it is ignored, even if it matches perfectly.
  - **Order decides, not importance.** A JA4 mismatch (field 2) drops a real device to Dict 1, even if the other four fields are an exact match.
  - **No sense of "impossible".** The chain only asks "seen before?", never "could this exist?". A spoof that copies a real device's values passes.
  - **Velocity thresholds are one number per dictionary level per key.** A common signature and a rare one get the same limit.
- **What this means in the labels:**
  - On Figma (6 Nov), today's low dictionaries (Dict 1/3) hold **14.3% of genuine users but only 8.1% of fraud**.
  - So a "low match" today points at genuine users more than at fraud (`2026-11-26_similarity-confirm`).

## 2. Similarity check (instead of exact match)

**What changes:**
- Each session is compared with its **closest known real device** (same OS family) on **all six fields at once**, with partial credit:
  - the screen is compared on physical size, not window size;
  - the UA can match on browser + major version.
- It also checks whether pairs of fields **belong together**: "this browser with this hardware", "this screen with this hardware".
- The result is a band from **A** (a known real device) to **D** (not like any known real device). Band D replaces Dict 1/3.

**Results** (current rule "T0", `2026-12-30_similarity-retest`):

| | Today: Dict 1/3 | Similarity: Band D |
|---|---|---|
| Figma 6 Nov: genuine users in the low group | 14.3% | **3.7%** (44) |
| Figma 6 Nov: fraud in the low group | 8.1% | **8.0%** (51) |
| Figma 13 Nov: genuine / fraud in Band D | – | 3.5% (32) / 9.3% (62) |
| Blizzard 9 Nov: fraud in Band D | – | 10.9% (406 of 3,716) |

- **Caveat on the "Today" column:** it comes from the 26 Nov run, which had 807 genuine and 620 fraud labels for 6 Nov. The Band D numbers come from the 30 Dec re-run, after late labels arrived (1,185 / 638). So the comparison is close, not exact.
- **Genuine users moved up:** about **70%** of today's Dict 1/3 sessions are real devices that failed exact matching over a small change. Similarity moves them up to A/B.
- **Real devices stay real:** 95% of Dict 63 stays at A.
- **Overall:** ~65% of sessions keep the same level, ~27% move up, ~7.5% move down.
- **The low group is now fraud-heavy, not genuine-heavy.** Figma Band D over two days: 113 fraud vs 76 genuine labels.
- **Tried and rejected:**
  - extra Band D triggers (T1 / T2 / T3): "browser doesn't fit the hardware" alone, and "2+ warning signs";
  - frequency grades (common / rare / never).

  The extra triggers either flagged more genuine users than fraud (often because of new Chrome releases), or helped on one day and not the next. Frequency grades gave the same bands as before. **Decision D-20: keep T0.**

## 3. Velocity thresholds per signature (instead of one per dictionary level)

**What changes:**
- Each signature gets its own limit, based on how common it normally is on that key:
  - fire if count > max(min(11, key's current limit), expected × 5 × d);
  - d grows with the dictionary level;
  - the same rule runs over two days for the long-term check.
- Dict 63 is no longer exempt (D-19, decided).

**Results** (`2026-11-26_thresholds-confirm`):

| | Today | Per-signature |
|---|---:|---:|
| Blizzard 9–11 Nov: fraud labels caught | 5 (10 with long-term) | **198** (219 with long-term) |
| Blizzard: fires on clean traffic | 974 | **173** |
| Figma 6 Nov: genuine users fired on | 2 of 807 | 2 of 807 (the same 2) |

## 4. Field checks: Good / Suspicious / Bad (D-21)

- **Before similarity runs,** each field and combination is checked for values that are **impossible (Bad)** or **possible but risky (Suspicious)**.
- **Bad wins over similarity:** a session with a Bad value goes to the bad group even if it otherwise looks like a known real device. An impossible value is what a spoofed copy of a real device looks like.
- **Suspicious** is a penalty, not a verdict.

| Check | Bad | Suspicious | Evidence |
|---|---|---|---|
| **OS + version** (`2026-12-30_field-os-truth`) | Windows "11" (a value real Windows never sends); no OS; Android version never released | Obsolete Windows (below 10); Android ≤ 9 (weak); no version where the OS always sends one | Windows "11": **25 of 25** verified Blizzard sessions are fraud, 0 genuine on Figma |
| **JA4** (`2026-12-30_field-ja4`) | Malformed; TLS 1.0/1.1; connection by IP | Concentrated JA4 (weak) | Bad never occurs (0 sessions). No ALPN / h1 hit 10.9% / 4.9% of Figma's genuine users, so they stay Neutral. JA4 counts for nothing on proxy keys and keys that never send one |
| **OS vs device type** (`2026-12-30_combo-os-device`) | Mobile OS on desktop hardware; desktop OS on phone hardware; Windows + Apple GPU; Android on an x86 desktop platform + software graphics | Desktop OS with a phone-sized screen; iPadOS on desktop with no touch | Bad: **0 genuine** on Figma; **9 of 11** verified Blizzard sessions are fraud. Small screen on Figma: 32 fraud vs 15 genuine (~14× normal) |

- **Protected genuine cases:**
  - iPads reporting "Mac" (they have touch);
  - Windows-on-ARM laptops (phone-style graphics chip);
  - genuine Chrome / Edge behind company network-inspection boxes (odd JA4).
- **How much the Bad checks add:** little catch on top of today, because Arkose already rates ~99% of them High. Their value is as a **safety net** that can't be bypassed by copying a real device's other fields.
- **Exception:** the Android-emulation pattern on **Uber SMS K1** (~152k sessions a day, rated 0% High today, 20% challenged and none verified) would be newly caught. It is not truth-checked.

## 5. Today's flow vs the proposed flow

```
TODAY
session -> exact match in fixed order -> Dict number (1..63)
        -> one velocity threshold per Dict level per key -> fire / no fire

PROPOSED (shadow only)
session -> 1. field checks: any Bad?  -> yes: bad group (blacklist), stop
                            any Suspicious? -> penalty flag
        -> 2. similarity to the closest known real device -> band A / B / C / D
        -> 3. velocity threshold per signature (expected x 5 x d, floor min(11, key ST)) -> fire / no fire
```

## 6. Not done yet / open

- **Remaining fields, each on its own:**
  - screen;
  - device_params;
  - UA;
  - WebGL.
- **Remaining combinations:**
  - JA4 × UA (the real JA4 signal);
  - browser version × OS version.
- **Android 12 on Blizzard** (17% fraud rate, swings by day): check its UA strings as a possible campaign signature.
- **Uber SMS K1 emulation traffic:** confirm with the account owner whether it is their own monitoring.
- **Dictionary clean-up phase (D-17):**
  - pooling the whitelist across the vertical;
  - eligibility rules;
  - the bad lists built from the checks above.
- **Caveats:**
  - Truth data covers two keys only.
  - Blizzard has no genuine labels, so there is no false-alarm measure there.
  - Most flagged groups have fewer than 30 labels.
  - All-keys numbers are sampled.
