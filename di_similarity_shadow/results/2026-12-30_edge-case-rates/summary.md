# Edge-case rates and the Strong / Medium split (30 Dec 2026)

**User decisions (30 Dec):**
1. **2b, 1c and iOS + PC-monitor screen (S6) are Bad.**
2. **Suspicious is split into Strong and Medium.** One mixed class would pull down the weight of the clear signals once everything is added up.
3. **Edge-case rule:** clean 100% signals are rare. If real users are **less than 0.5%** of a rule's hits, Bad or Strong Suspicious is acceptable.

## How the edge-case rate is measured (`q1`)

**Edge-case rate** = of the sessions with this trait that **got through** (verified), the share that were real people (genuine labels).
- It is counted only on keys that send genuine labels (Uber, Payoneer, Figma, GitLab, FlashGap and 2 smaller keys).
- On Uber, only sessions that were **challenged** and then passed count, because Uber labels nothing else.
- Both windows (sessions created 11–13 Nov and 2–4 Dec), no sample.

## Why 0.5% needs two companions

The 0.5% test alone would let through rules that catch no fraud. Example: S9 "desktop, available = screen" has an edge rate of 0.17%, yet it is pure noise. It only looks clean because Uber labels very few desktop users at all (normal rate 0.12–0.58%). So the full test is:

| Test | Question |
|---|---|
| **A. Fraud signal** | Does it catch more fraud than random, in **both** windows (or only in one = a campaign)? (`../2026-12-30_field-device-params/contradictions.md`) |
| **B. Edge cases < 0.5%** | Pooled over both windows. A rule needs **≥ 1,000 passers** to trust the rate; with fewer, Strong is allowed only if there are **0** genuine passers. |
| **C. No key where real users like it** | On no genuine-label key are passers with the trait *more* often genuine than that key's normal rate (the Figma / Uber check). |

**Classes:**
- **Bad:** impossible logic and A + B + C, or the user's decision.
- **Strong Suspicious:** A in both windows + B + C.
- **Medium Suspicious:** some fraud signal (one window, or both but failing B or C).
- **Neutral:** no fraud signal.

**Proposed weights** (spec "Bad and suspicious lists", step 2):
- **Strong:** subtract the culprit field's **full** weight and cap the session at **Band C**.
- **Medium:** subtract **half** the culprit field's weight, with no cap.
- **Neutral:** nothing.

## Result: every device_params and screen rule

Edge % pooled = genuine passers ÷ all passers, both windows together (worst single window in brackets).

| Rule | A fraud signal | B edge % pooled (worst window) | Passers | C | Class |
|---|---|---|---:|---|---|
| **C2b** phone: touch points, touch events off | both windows | **0.04** (1.2 Dec) | 16,221 | ok | **Bad** (user) |
| **C1c** mobile flag, 0 touch points | both | **0.02** (0.03) | 38,974 | ok | **Bad** (user) |
| **S6** iOS + PC-monitor screen | both | **0.02** (0.04) | 33,490 | ok | **Bad** (user) |
| C9 exotic platform | both (DigitalOcean) | 0 | 17 | ok | **Strong** (0 genuine) |
| D1 "--" values (web keys only) | 100% High | 0 | 866 | normal on SDK keys | **Strong, web keys only** |
| C6a iPhone cores ≠ 4 | both | **9.3** (14.1 Nov) | 129 | Uber | **Medium** by the rule (see below) |
| C1b Android, 0 touch points | Dec only | 0.08 (0.64) | 3,761 | ok | Medium (campaign) |
| C1a iPhone/iPad, 0 touch points | Dec only | 0 | 288 | ok | Medium (campaign) |
| C6d Android cores > 12 or ≤ 2 | Dec only | 0.07 (1.3) | 13,110 | ok | Medium (campaign) |
| C4a colour depth not 24/30/32 | Dec only | 3.3 | 209 | Uber | Medium |
| C4b iPhone colour depth ≠ 24 | Dec only | 0.18 (3.0) | 62,403 | **Uber genuine-rich** | Medium |
| C3a Mac + touch points ≠ 5 | both | 10.5 | 38 | Uber | Medium |
| C6c Mac Safari cores ∉ {4, 8} | both, small | 20 | 10 | | Medium |
| C6e cores > 64 | Nov | 2.9 | 35 | | Medium (already ~100% High) |
| C7a cookies disabled | Nov (Roblox) | 2.1 | 48 | | Medium |
| D2a platform `Windows`/`Android` | 99–100% High | 1 of 2 | 2 | | Medium (was Strong; already caught) |
| D2a `Win64` | mixed | 1 of 5 | 5 | | Medium |
| D2b random-string platform | Roblox | 8.8 | 330 | **Uber genuine-rich** | Medium |
| D3a colour depth 32 | key-specific | 0.12 (0.31) | 195,718 | **Figma genuine over-represented** | Neutral globally, per-key candidate |
| D4c odd cores | key-specific | 0.26 (0.68) | 157,651 | **Figma** | Neutral globally, per-key candidate |
| D4b cores = 1 | weak | 0.18 | 1,083 | | Neutral |
| C5a Linux + software GPU | no | 9.8 | 3,622 | Uber genuine-rich | Neutral (never Bad) |
| C5b Linux, no panel | Nov only (Roblox) | 0.52 (2.1) | 39,258 | Uber genuine-rich | Neutral (never Bad) |
| C7c WebSQL on Chrome ≥ 119 | no | 0.16 | 27,537 | Uber genuine-rich | Neutral |
| C8a mobile flag, desktop OS | weak | 1.2 | 930 | | Neutral |
| D5b 1 touch point | key-specific | 0.94 (3.8) | 12,172 | | Neutral |
| S7 iOS size not on Apple's list | weak | 24.5 | 98 | Uber | Neutral |
| C2a, C7b, S9 | no | (low) | | | Neutral |
| C2c touch flags disagree | none measured (97.7% High) | 0 | 12,375 | | Neutral; **worth a look**: 12,182 Uber passers in Nov, 0 genuine |

**C6a (iPhone cores ≠ 4) fails the edge-case rule.** 12 real users out of 129 passers (9.3%), mostly Uber, so the rule makes it Medium. Earlier the user kept it Strong and leaned towards Bad. It stays **Strong until the user confirms the downgrade**. The 129 passers are few, so the rate is uncertain.

**2b's December window alone is 1.2%** (6 genuine of 494 passers). The pooled rate is 0.04%. It was made Bad by the user's decision with that number known.

## Caveats
- The pooled rate is dominated by whichever key has the most passers (often Uber or Bumble). Test C exists to catch keys hidden that way.
- Genuine labels come from 7 keys only. A rule that mostly fires on other keys has few passers to measure.
- December labels were still arriving on 30 Dec.


## Superseded (30 Dec, later)

The user set Bad by logic, not by edge cases, and asked for Strong / Medium to be graded on all keys with an already-challenged / High-risk proxy (D-25). See `../2026-12-30_suspicious-all-keys-proxy/summary.md`. The edge-case rates here remain useful as information.
