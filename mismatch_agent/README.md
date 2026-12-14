# Mismatch agent

Finds attacks where **what the browser claims** contradicts **what its connection shows**, and alerts when such a
mismatch jumps from ~0 to a big share of a key's traffic. First built and backtested on Uber SMS Key 1 (Nov 14 – Dec 8).

## How an agent is put together (and where each piece lives here)

An agent is a loop: **perceive → decide → act → remember**, with a human approving anything risky.

| Part | What it does here | File |
|---|---|---|
| Perception | Turn raw sessions into "claimed vs real" pairs per hour | `sql/03_detect_mismatch.sql` (CTEs `s`, `p`) |
| Knowledge | What is *normal*: each TLS cipher's usual browser family across all keys; GPU/OS rules; header rules | `cipher_norm` CTE + rules in `p` |
| Memory | Each pair's average over the previous 7 days on the same key | `daily` / `scored` CTEs |
| Decision | Alert when pair ≥ 5% of the key's hour, ≥ 10 sampled sessions, ≥ 10× its baseline | final `WHERE` |
| Triage | Merge alerts into episodes, label by verified rate, score against known incidents | `triage.py` |
| Action (next) | Draft a telltale from the pair, run FP checks, validate, hand to a human | not built yet |
| Tools | Snowflake via Superset `execute_sql` (db 14); later Dataswan `validate_telltale` | — |

Heavy work runs **in Snowflake** (it is too much data to move); Python holds the judgement (episodes, labels, scoring).
The LLM's job, once wrapped, is orchestration and explanation: pick keys, run the tools, read the episodes, write the
draft and the summary. The thresholds stay in code so they are testable.

## The four mismatch checks

| Check | Mismatch | Example caught |
|---|---|---|
| `ua_tls` | UA browser family ≠ the family that TLS cipher belongs to across all production keys (≥ 75%); iOS skipped | Firefox UA on Chrome TLS `8daaf6152771` |
| `os_gpu` | Direct3D off Windows, Apple GPU on Windows/Android, phone GPU on desktop, software renderer | Android UA with Direct3D |
| `headers` | Real browser with no Accept-Language (Content-Type before Content-Length removed 2026-12-10: normal for 99% of Firefox, 97% of Safari) | Nov 28/30 waves |
| `tz` | Browser timezone region ≠ IP timezone region | (never alerted alone: too common) |

## Versions (what changed and why)
- **v1** (`sql/v1_detect_new_pairs.sql`): alert on any *new* pair. 83 alerts in 3 quiet days: browser updates and new
  header orders look "new". Lesson: novelty ≠ attack.
- **v2**: only *impossible* pairs. Missed Firefox-on-8daaf because 8daaf is only 82% Chromium globally (UA switchers
  everywhere) with a 90% cut; flagged Chrome-on-iPhone as impossible (all iOS browsers use WebKit).
- **v3**: 75% cut, iOS skipped, repeatable sample (`SEED`).
- **v4.1** (2026-12-14, current): software renderers (SwiftShader, llvmpipe, Microsoft Basic Render Driver) are labelled before Direct3D, so a Windows VM/headless renderer no longer shows as 'windows UA with Direct3D'.
- **v4** (2026-12-10): Content-Type-first check removed (normal Firefox/Safari behaviour); the four browser cipher sets are pinned and a
  learned cipher must appear on >=5 keys (an Uber attack had taught the reference slice that Firefox's 5b57614c22b0 is Chrome).
  Daily all-keys run is part of the spike-scan SOC pack: `mismatch_pack.py` -> `spike_report.py soc --mismatch` (RUNBOOK step 7i).

## Backtest, Uber Key 1, Nov 14 – Dec 8 (`reports/backtest_uber.md`)
- 168 hourly alerts → 50 episodes (~2/day on a heavily attacked key).
- Every known incident was flagged before the complaint:

| Incident | Complaint | Agent's first alert | Lead |
|---|---|---|---|
| Direct3D on non-Windows UA | Nov 25 06:56 (ZD 145745, ours) | Nov 21 21:00, Android UA with Direct3D | ~82h |
| Nov 28 no-Accept-Language | Nov 29 04:12 (ZD 146327, customer) | Nov 28 09:00 | 19h |
| Nov 30 no-Accept-Language (13M/hr) | Dec 1 02:30 (ZD 146591, customer) | Nov 30 08:00 | 18h |
| Firefox on Chrome TLS | Dec 7 22:20 (ZD 147572, alert) | ~~Dec 4 06:00 (Firefox sends Content-Type first)~~ | ~~88h~~ not valid: that pair is normal Firefox, so the alert measured Firefox volume. Re-score with the `ua_tls` pair only. |

Known gaps:
- **Slow ramps**: after one alert on Dec 4, the Firefox wave grew gradually and the 10× rule stayed quiet until Dec 7.
  Fix: also alert when an impossible pair holds ≥ 10% of a key for 3+ hours, whatever the lift.
- **"Mostly verified" episodes** (about half): real users with an odd setup, or an attack getting through. They need
  the FP checks (step 4) before anyone acts.
- 1% block sample: counts are estimates (×100). Fine for spikes of 100k+/hr, not for small keys.

## Run it
```
python3 render.py sql/03_detect_mismatch.sql key=<public_key> ts_from='2026-11-14 00:00' ts_to='2026-12-09 00:00' \
  sample_pct=1 min_n=10 min_share=0.05 min_lift=10      # paste into execute_sql (database_id 14)
# save the PACKED cell to data/<name>.txt, then
python3 triage.py data/<name>.txt --incidents data/uber_incidents.json
```
