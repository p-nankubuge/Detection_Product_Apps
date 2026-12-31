# Does each layer add value? (31 Dec 2026)

## The question

We add checks one step at a time and ask: does each step catch more fraud without catching many more genuine users? Is there a step that adds nothing?

1. **Step 1, similarity:** the `ja4_sim_v1` similarity check alone.
2. **Step 2, + single-field rules:** add the 46 rules that look at one field on its own (e.g. a misspelt OS name in the user agent, impossible device_params, a software GPU in WebGL).
3. **Step 3, + cross-field rules built so far:** add the rules that compare two fields (UA × platform, JA4 × UA, GPU × OS / browser, version × OS). **This step is partial.** It must be redone as a full field × field review later.

A session counts as "flagged" in two ways:
- **Narrow net:** similarity Band D, or the combined field verdict (D-33) says Bad.
- **Wider net:** similarity Band C or D, or the field verdict says Bad or Strong.

## How to read the tables

| Column | Meaning |
|---|---|
| Share of sessions flagged | Of all the key's sessions that day, the % this step would flag |
| High-risk rate | Of the flagged sessions, the % Arkose already rated High risk. A hint, not proof |
| Genuine flagged (of 100) | Of 100 sessions the customer labelled genuine, how many get flagged. **Lower is better** |
| Fraud flagged (of 100) | Of 100 sessions the customer labelled fraud, how many get flagged. **Higher is better** |
| Extra sessions | Sessions this step flags that the step before did not |

"Today DI" rows show the current dictionary number, for comparison.

## Figma, 5 weekdays pooled (4, 6, 10, 13, 17 Nov), narrow net

| Step | Genuine flagged (of 100) | Fraud flagged (of 100) | Fraud ÷ genuine |
|---|---:|---:|---:|
| Today DI: below 63 | 55.3 | 62.2 | 1.1 |
| Today DI: dict 3 or lower | 9.5 | 8.5 | 0.9 |
| 1 Similarity | 3.7 | 7.3 | 2.0 |
| 2 + single-field | 3.7 | 7.4 | 2.0 |
| 3 + cross-field so far | 4.1 | 9.6 | 2.3 |

## Answers

- **Similarity beats today's DI.** Today's DI flags genuine and fraud at about the same rate (ratio about 1), so it does not separate them. Similarity flags 2 fraudsters for every 1 genuine user, and it flags far fewer genuine users (3.7 of 100 vs 9.5).
- **Step 2 (single-field) adds almost nothing in session counts on top of similarity.** Figma: 7–35 extra sessions a day and no change in genuine or fraud flagged. Uber: 308 extra in the 1/256 sample. The extra sessions are mostly High risk (Figma 38–90%, Uber 90%), so they are not wrong. Similarity just already catches most of them.
  - Exception: Blizzard. Step 2 adds 188 sessions at only 3.2% High. Needs a look before trusting single-field on Blizzard.
  - Bumble: in the wider net, single-field Strong adds 13,317 sessions at 99.7% High. One cluster that similarity misses (see below).
- **Step 3 (cross-field so far) adds the most.** About 1,000–1,200 extra Figma sessions a day. Pooled Figma fraud caught goes from 7.4 to 9.6 of 100; genuine goes from 3.7 to 4.1 of 100. It catches about 5 extra fraudsters for every extra genuine user, but the extra group is only 5–9% High risk.
  - Bumble: step 3 makes that 13k cluster Bad (99.7% High). Only 2 of them carry fraud labels, which probably means the customer did not label that traffic, not that it is clean.
  - Uber: step 3 adds 3,252 sample sessions at 58% High, and 14 more genuine flagged (11.6 → 12.8 of 100).
- **So, is there a step that adds nothing?** Yes. **On Figma, step 2 adds almost nothing on top of similarity.** Single-field checks mostly catch the same devices similarity already marks as unfamiliar. Their value shows on Bumble's cluster and on Uber. The partial step 3 adds clear value. That makes a full field × field review worth doing.

## Per key-day

All tables are in `analysis_layers_output.md`. Session totals match earlier runs: Figma 6 Nov 91,613; Figma 13 Nov 91,193; Blizzard 73,502.

## What this run did not do / caveats

- Step 3 is **partial**: only the cross-field rules from D-28 to D-31. It is not the full field × field review.
- No screen-only or JA4-only single-field rules exist yet, so step 2 covers UA, device_params, WebGL and declared bots only.
- Blizzard and Bumble send only fraud labels; Uber sends only genuine labels. Only Figma has both.
- Labels are chosen by the customer and are incomplete. An unlabelled session is not "genuine".
- Bumble and Uber whitelists were built from the key itself, not the account. The Uber whitelist was sampled 1/16. Uber sessions are the labelled sessions plus a 1/256 sample.
- The JA4 family reference is from 3 Dec.
- One day each for Blizzard, Bumble and Uber.
