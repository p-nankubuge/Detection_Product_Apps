# Does the layer pattern hold on other keys? (31 Dec 2026)

Keys: AT&T Consumer Login Web K3, Adobe Sign Up K2, Air Canada Login K1, GitLab Sign Up K1. Day: 1 Dec 2026. Full tables are in `analysis_layers_other_keys.md`.

These keys have no (or almost no) customer labels, so two stand-ins are used instead:
- **Challenged / High risk:** what Arkose already did with the session today. A hint, not proof.
- **False-positive sample:** sessions the Athena table `risk_band_assessments` marks `is_fp = 1`: Arkose challenged them although its risk model scored them low. Treated as "probably genuine". This is not accurate (the user said so), and the samples are small (about 200 per key).

## Column meanings

| Column | Meaning |
|---|---|
| Share of sessions flagged | % of the key's sessions this step would flag |
| High-risk rate of flagged | % of the flagged sessions Arkose rated High risk |
| False-positive sample flagged (of 100) | Of 100 "probably genuine" sessions, how many this step flags. Lower is better |
| Extra sessions | Sessions this step flags that the step before did not |

## Step 2 (single-field rules on top of similarity)

| Key | Extra sessions | High-risk rate of the extra | Extra false-positive-sample sessions |
|---|---:|---:|---:|
| AT&T (1/10 sample) | 17 | 71% | 0 |
| Adobe (1/10 sample) | 368 | 59% | 0 |
| Air Canada | 6 | 50% | 0 |
| GitLab | 808 | 17% | 3 |

Same pattern as Figma: on AT&T and Air Canada, step 2 adds almost nothing. On Adobe it adds a few hundred mostly High-risk sessions. **GitLab is the exception**: 808 sessions at only 17% High. That looks like the Blizzard Nintendo case (a real device that trips single-field rules) and needs the same check before trusting it.

## Step 3 (cross-field rules built so far)

| Key | Extra sessions | High-risk rate of the extra | Extra false-positive-sample sessions |
|---|---:|---:|---:|
| AT&T (1/10 sample) | 1,496 | 52% | 0 |
| Adobe (1/10 sample) | 761 | 87% | 2 |
| Air Canada | 475 | 24% | 3 |
| GitLab | 1,698 | 40% | 10 |

Step 3 adds the most again, and mostly high-risk traffic on AT&T and Adobe. On Air Canada and GitLab it is mixed.

## Similarity versus today's DI

Today's "dict 3 or lower" against similarity Band D:

| Key | Share flagged: today / similarity | High-risk rate: today / similarity | False-positive sample flagged (of 100): today / similarity |
|---|---|---|---|
| AT&T | 2.2% / 3.2% | 35% / 28% | 1.6 / 3.7 |
| Adobe | 11.6% / 16.0% | 81% / 84% | 3.8 / 9.6 |
| Air Canada | 2.8% / 2.2% | 16% / 21% | 7.0 / 3.5 |
| GitLab | 5.3% / 10.7% | 20% / 34% | 2.2 / 8.9 |

(The two numbers in each cell are today's DI first, then similarity.)

This is **less clear-cut than Figma**. Similarity flags a bigger share on three of the four keys, and catches more of the false-positive sample there. Its flagged group is more often High risk on Adobe, Air Canada and GitLab, but not on AT&T. Air Canada is the only key where similarity wins on everything. The false-positive counts are small: 3 vs 7 sessions out of about 200 is within noise.

GitLab truth data for 1 Dec has only 2 genuine and 144 fraud labels (labels can arrive up to 2 weeks late). Similarity Band D catches only 2 of 100 of those fraud sessions, and step 3 catches 3.5 of 100.

## Caveats

- One day per key. AT&T and Adobe are a 1/10 sample.
- Whitelists are built from the key's own Dict 63 traffic (AT&T sampled 1/16, Adobe 1/4).
- The false-positive stand-in is a risk-model disagreement, not ground truth. "Challenged" and "High risk" are also not ground truth.
- Step 3 is partial. The single-field rules still lack the Nintendo Switch exception (see `blizzard_step2_nintendo.md`).
