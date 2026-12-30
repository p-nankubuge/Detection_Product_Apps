# Uber SMS K1: like-for-like re-check of every rule where Uber was the "genuine" exception (30 Dec 2026)

**Why:** Uber only labels sessions that were **challenged** (0 labels on ~19 million transparent sessions, `../2026-12-30_field-device-params/q16`). Uber genuine labels were the main reason several device_params and screen rules stayed Suspicious instead of Bad. So for Uber we compare like with like: among sessions that were **challenged and then passed (verified)**, what share carry a genuine label, against the same share for all Uber sessions **of the same device class in the same window** (`q2`)?

**Windows:** sessions created 11–13 Nov and 2–4 Dec 2026, no sample (`q1`, `q2`).

**Baseline (genuine labels as a share of challenged-and-passed sessions):**

| Window | Desktop | Mobile | All |
|---|---:|---:|---:|
| 11–13 Nov | 0.12% | 0.63% | 0.19% |
| 2–4 Dec | 0.58% | **26.35%** | 2.36% |

The mobile baselines differ because in November an attack on mobile was passing the challenge (340,000 passes, 19.8% pass rate), which diluted the labels. In December the mobile challenge pass rate was 0.5%, so passers were mostly people. **The December mobile comparison is the cleaner one.**

## Results

"Ratio" = the rule's genuine share ÷ baseline. Below 1 = people who pass with this trait are *less* often genuine than normal. Above 1 = *more* often genuine.

### Group A: the challenge is being beaten and the passers are not genuine

| Rule | Challenged → passed (pass %) Nov / Dec | Genuine among passers Nov / Dec | Ratio Nov / Dec |
|---|---|---|---|
| **C1c** mobile flag, 0 touch points | 36,641 → 17,551 (48%) / 35,472 → 18,614 (52%) | 0 / 6 | 0 / 0.01 |
| **S6** iOS with a PC-monitor screen | 27,296 → 15,547 (57%) / 30,660 → 17,489 (57%) | 6 / 0 | 0.06 / 0 |
| **C2b** phone: touch points, touch events off | 58,983 → 12,140 (21%) / 1,295,345 → 257 (0.02%) | 1 / 6 | 0.02 / 0.09 |
| **C1b** Android, 0 touch points | 726 → 5 / 1,540 → 454 (29%) | 0 / 3 | – / 0.03 |
| **D3a** colour depth 32 | 115,382 → 52,562 (46%) / 322,184 → 48,370 (15%) | 28 / 134 | 0.26 / 0.12 |
| **D4c** odd core count | 203,898 → 92,405 (45%) / 95,157 → 30,377 (32%) | 32 / 192 | 0.16 / 0.27 |
| **C6d** Android cores > 12 or ≤ 2 | 139,423 → 146 / 101,879 → 409 | 2 / 7 | 2.2 (2 labels) / 0.06 |

**Reading:** half the challenged sessions with C1c or S6 **solve the challenge**, yet almost none are genuine. Expected at the December mobile rate: about 4,600 genuine for S6, and 0 were found. This is a solver or farm that beats today's challenge. A penalty that only leads to a challenge will not stop it; these traits need a Bad verdict or a harder path.

### Group B: the few who pass are genuine (Uber is the exception, as before)

| Rule | Challenged → passed (pass %) Nov / Dec | Genuine among passers Nov / Dec | Ratio Nov / Dec |
|---|---|---|---|
| **C5a** Linux desktop + software GPU | 202,980 → 454 (0.2%) / 150,534 → 681 (0.5%) | 173 / 177 | 318 / 45 |
| **C5b** Linux desktop, no panel | 185,644 → 101 / 256,775 → 467 | 46 / 133 | 380 / 49 |
| **D2b** random-string platform | 95 → 42 / 27 → 7 | 25 / 4 | 313 / 24 |
| **C7c** WebSQL on Chrome ≥ 119 | 21,205 → 66 / 110,773 → 110 | 16 / 27 | 128 / 10 |
| **C8a** mobile flag on desktop OS | 3,067 → 127 / 1,165 → 205 | 4 / 7 | 26 / 5.9 |
| **C4b** iPhone colour depth ≠ 24 | 31,990 → 48 / 62,720 → 301 | 14 / 96 | 46 / 1.2 |

**Reading:** these are mostly bots that **fail** the challenge (99.5–99.9% fail), mixed with a small group of real people who pass it. So on Uber, the challenge already sorts them correctly. A Suspicious penalty (which leads to a challenge) is safe. **A Bad verdict would block those real people.** This is the one place where Uber really is the exception, and it argues against Bad, not against Suspicious.

### Group C: mixed between windows

| Rule | Genuine among passers Nov / Dec | Ratio Nov / Dec |
|---|---|---|
| **C6a** iPhone cores ≠ 4 | 9 of 42 / 2 of 41 | 34 / **0.19** |
| **S7** iOS screen not on Apple's list | 19 of 49 / 5 of 35 | 62 / 0.54 |
| **D5b** exactly 1 touch point | 18 of 337 / 19 of 186 | 8.5 / 0.39 |

The November mobile baseline is diluted by the attack, so those ratios are inflated. On the cleaner December comparison, all three fall *below* normal. C6a is at 0.19×, which supports the user's lean towards Bad.

### Neutral
- **S9** desktop, available = screen: 0.7× / 1.1×.

### Not testable on Uber
- **D2a `Win64`:** 269 sessions, never challenged, 0% High.
- **D2a `Windows`/`Android`:** 2 passes in total.
- **D1 `--`:** 36 million sessions, 100% High, 859 passes, 0 genuine.

## What changes

| Rule | Before | Now |
|---|---|---|
| C2b | strong Suspicious (first Bad candidate) | **Bad candidate**, confirmed on Uber in both windows |
| C1c | strong Suspicious | **Bad candidate**: half beat the challenge, 0 and 6 genuine of ~18,000 passers |
| S6 iOS + PC-monitor screen | strong Suspicious (the "2 Uber genuine" reason) | **Bad candidate**: 0 genuine of 17,489 December passers (~4,600 expected) |
| C6a iPhone cores ≠ 4 | strong Suspicious, user leans Bad | still strong Suspicious; December supports Bad (0.19×) |
| D3a colour depth 32, D4c odd cores | Neutral (Figma genuine over-represented) | Uber points the other way (0.1–0.3×). **Key-specific:** keep Neutral as a global rule, candidate per key |
| C5a, C5b, C7c, C8a, D2b, C4b | Suspicious / Neutral | **Never Bad**: real Uber users who pass the challenge carry these traits. Suspicious at most |

"Bad candidate" is not yet Bad. D-21 makes Bad override similarity, so promoting a rule is the user's decision.

## Caveats
- Uber sends genuine labels only, so "no label" is not fraud. The ratio compares rules with Uber's own labelling rate and assumes Uber labels passers at the same rate whatever their device.
- Labels were counted on all sessions in a group; 3 of 35,802 Uber labels sit outside challenged-and-passed.
- Mixed rules (C1c, D2b, D3a, D4b, D4c, D5b, C7c) are compared with the all-Uber baseline, not split by device class.
- Screen rules are flagged independently here, not first-match as in `../2026-12-30_field-screen/q3`.
- December labels were still arriving on 30 Dec.
