# Known cases (ground truth for replays)

## Truth-data keys (preferred for measuring uplift)

These customers send truth data (TD): their own labels for sessions. TD lets us measure **uplift**: labelled-bad sessions a new rule catches that today's detection let through. That is stronger evidence than verify rate or risk band.

| Key | Name | Volume (24h, 24 Nov) | TD notes |
|---|---|---|---|
| `A207F8A1-ED09-4325-ACE6-C8E26A458FBA` | Figma - Registration - Production - Key 2 | ~116k session_setup | **Legit and Nonlegit labels.** Sep 23.0k Legit / 17.1k Nonlegit; Oct 33.9k / 15.8k; Nov (to 23rd) 26.7k / 18.1k. Almost all labelled sessions are verified. Can measure uplift **and** false positives. **Start here.** |
| `E8A75615-1CBA-5DFF-8032-D16BCF234E10` | Blizzard - Production - ROW Registration - Key 2 | ~19k session_setup | Nonlegit only (Sep 60.0k, Oct 69.4k, Nov 75.0k). Uplift only, no FP measure. See caveats below |

(Counts are by the table's `year`/`month` partition, which is when the label was ingested; `session_create_timestamp` can be earlier.)

**Blizzard TD caveats** (from [Blizzard ROW Registration Key 2: initial findings](https://arkoselabs.atlassian.net/wiki/spaces/FP/pages/4857364481), Dimitri Klimenko):
- **Nonlegit labels only.** Blizzard never sends Legit labels, so TD can measure missed bad (recall / uplift) but **not false positives**. Use clean keys or the HTTP/2 vs HTTP/3 split for FP estimates.
- **Verified sessions only** (> 99.9%). Attacks that failed a challenge are never labelled.
- **Outage:** sessions 29 Sep → 13 Oct are almost unlabelled. Exclude that window.
- **Selective:** gmail, KR and iOS are rarely labelled.
- August is the most complete month.
- Dimitri also has a **label store** with a `p_bad` for every session on this key (1 Aug → 16 Nov, ~8M sessions), built from 48 approved rules. It is local for now (ask Dimitri for a copy; a Snowflake table is planned). It can score any new detector session by session.

**Where TD lives:** **Athena** (Superset `database_id: 2`), table **`starfleet_production.truth_data_history`**. **Update 30 Dec 2026:** the labels are also in **Snowflake** as `ARK_PROD.STARFLEET.TRUTH_DATA_HISTORY` (Superset `database_id: 14`); join it to `PROD_INT_SESSION_SUMMARY` inside Snowflake (the similarity re-test matched every label). **Use Snowflake first.** The Athena view `truth_data_history` failed on 30 Dec (missing underlying table).

| Column | Meaning |
|---|---|
| `arkose_session_id` | Session ID; joins to `prod_session_summary.session` |
| `public_key` | Key |
| `session_create_timestamp`, `decision_timestamp`, `ingest_timestamp` | When the session was created, decided, and the label arrived |
| `is_legit` / `is_legit_value` | `'Legit'` / `'Nonlegit'` |
| `fraud_category`, `fraud_event`, `event_type` | Customer's reason, where given |
| `is_verified` | Whether Arkose verified the session |
| `telltale_list`, `suspicion_flags` | What fired on the session |
| `source`, `csv_id` | Upload source |
| `year`, `month`, `day`, `hour` | **Partitions (ingest time). Always filter on them** to keep Athena scans cheap |

**Device data for the same sessions, also in Athena:** `starfleet_production.prod_session_summary` has `session`, `public_key`, `di_dictionary_num_matched_at_session_created`, `di_signature_at_session_created`, `di_matched_signature_at_session_created`, `di_short_term_threshold_ratio_at_session_created` (and the other `di_*` fields), `cdn__ja4_hash_at_session_created`, `os_at_session_created`, `os_version_at_session_created`, `ua_at_session_created`, `webgl_unmasked_renderer_at_session_created`. Check its partition columns and the screen / device_params column names before use.

So a TD test is one Athena query: `truth_data_history` joined to `prod_session_summary` on `session = arkose_session_id`, with both tables filtered on their partitions.

Other TD tables exist in Athena (`truth_data_history_new`, `truth_data_history_raw`, `prod_truth_data`, `truth_data_false_positives`); `truth_data_history` is the one to use unless told otherwise. The session summary in Snowflake has only `SESSION_IS_LEGIT`, which is **Arkose's own decision, not the customer's label**.

Each case has a key, a time window (UTC) and a signature, so it can be replayed. "Expected" is what a correct rule set should do. Verify rates are indicators only: several of these attacks verified at high rates.

## Bad traffic (should NOT reach Band A/B; impossible-combo rules should catch where applicable)

### K1. Uber SMS Key 1: Safari / HTTP-library TLS on Windows claims
- **Key:** `30000F36-CADF-490C-929A-C6A7DD8B33C4`
- **Window:** 25 Oct–2 Nov 2026 (exact counts on the thresholds one-pager)
- **Signatures:**
  - `t13d2613h2_2802a3db6c62_845d286b0d67` claiming Windows Firefox 159 / Chrome 156 / Edge 156 (~1.35M) → **C1**
  - `t13d2014h2_a09f3c656075_14788d8d241b` claiming Windows Chrome 156 / Opera 137 (~300K) → **C1**
  - `t13d1516h1_8daaf6152771_e5627efa2ab1` with Chrome 152/153 (~1.27M) → **C2**
  - `t12d1209h2_d34a8e72043a_e08eabe7240f` claiming Chrome 156/158 on Windows (~30K) → **C3**
- **Expected:** List C catches all; similarity gives no score.

### K2. AT&T Consumer SDK Android K4: WebView Chrome 120 attack
- **Key:** `4DD22AF2-94A7-4F86-8A2B-C91DEB011C24`
- **Window:** 17 Nov ~08:00 → 18 Nov 01:28 UTC
- **Signature:** `location = session_setup`, JA4 IN (`t13d1516h2_8daaf6152771_02713d6af862`, `t13d1517h2_8daaf6152771_b1ff8ab2d16f`), UA matches `; wv\).*Chrome/120\.`
- **Facts:** ~31k sessions, 26k residential IPs, 68 signatures, 4–17% verified (vs 98% normal), mostly dict 3.
- **Expected:** not Band A/B. Old WebView version vs current Android may be an N3/N7-type check.

### K3. Adobe ARP FF K8: solver farm on one hosting IPv6
- **Keys:** `BBCC314C-4937-4CCD-B0A3-FDF0F0F7603C` (ARP FF K8), also `430FF2C3-1AB1-40B7-8BE7-44FC683FE02C` (Sign-in K5)
- **Window:** ramped 12 Nov; active through at least 18 Nov 07:00
- **Signature:** `user_ip LIKE '2a03:4000:6:cc79:%'` (netcup, DE), UA Chrome/146 Windows, JA4 `q13d0311h3_55b375c5d22e_653d80c3fe9d`, ~91% dict 31 at ~3x ST/LT
- **Facts:** 6–9k sessions/day; 29% reach verify, 100% of those verified; ~9 concurrent sessions; fastest solve 1.1s.
- **Expected:** velocity (Dict 31 cell) fires; similarity alone may score it high (real Chrome), so this tests that velocity, not similarity, catches it.

### K4. Adobe Sign Up K2: solver farm
- **Key:** Adobe Sign Up K2 (look up key; IP `38.147.104.247`)
- **Window:** until 15 Nov 15:10 UTC
- **Facts:** ~13k sessions from one IP.

### K5. gtop100.com: UA-randomised vote-bot fleet
- **Key:** `FDED3FA5-1764-490F-8BA3-7CE7B0553BC9`
- **Window:** any day 14–18 Nov
- **Signature:** UA contains `BingSapphire/` and `Chrome/1(0|1|2|3)[0-9].`; ~1 IP and 1 UA per session; some TLS 1.2 no-h2 JA4s (`t12d2010s2_0bf03fa604e3_736b2a1ed4d3`)
- **Facts:** 40–70k sessions/day, 5.4% verified. Real BingSapphire users elsewhere: 97% on Chrome ≥ 140.
- **Expected:** N7 catches; C2/C3-style checks catch the TLS 1.2 subset.

### K6. Headless / software-GPU traffic
- **Signature:** List A renderers; per the thresholds one-pager, Linux + SwiftShader/llvmpipe reaches Dict 63 59% of the time at 75% High risk; iOS/macOS + SwiftShader is 98% High risk.
- **Top keys:** DoorDash Website, Adobe Sign-in, Wells Fargo Login (Detect), Adobe Commerce.
- **Expected:** List A caps; List B no-match.

## Legitimate traffic (should NOT be pushed down)

### L1. Payoneer proxy JA4 change (ESM-7158)
- **Keys:** `EE844FC3-499D-4A4D-A643-D7400F0FD4DE`, `E3EFEFBF-8DE4-42ED-9E7F-92F35B1FD3CF`, `7CC24C4A-611B-41C7-9808-B95722C7861C`
- **Window:** 17 Nov 21:00 → 18 Nov ~20:00 UTC (peak 18 Nov 10:00–14:00)
- **What happened:** proxy JA4 changed `t13d1312h1_…e381dae6da6b` → `t13d1311h1_…485d6013ba69`; every session went to dict 1 (99% at peak), then promoted signatures breached velocity at dict 3/15. ~96% verified.
- **Expected:** similarity with JA4 weight 0 on proxy keys keeps them Band A/B; List C must not fire (proxy key exclusion); thresholds don't fire en masse (G8).

### L2. Googlebot on DoorDash Website K1
- **Key:** `DE24F792-2F8A-4CDC-BF2D-70F94BF1660A`, IPs 66.249.x / 192.178.x, Googlebot UA, JA4 `t13d181200_e8a523a41297_*`
- **Expected:** identify, don't treat as attack (good-bot handling is separate).

### L3. Windows remote desktop / VDI
- **Signature:** Windows + Microsoft Basic Render Driver; ~13% High risk, ~50% solve.
- **Expected:** stays eligible, capped at Band B, own threshold group.

### L4. Android 17 / os_version release (ESM-7076, 3 Nov)
- **Window:** 3 Nov 05:35 UTC onward (Device Detection API 1.4.0)
- **Expected:** a newer OS version is neutral under similarity (no mass demotion).

### L5. Chrome major release / iOS release day
- **Expected:** never-seen UA / OS version is neutral; single-field drift stays Band A/B.

### L6. Adobe ARP FF K8: one key-wide threshold flags common Chrome (ESM-7257)
- **Key:** `BBCC314C-4937-4CCD-B0A3-FDF0F0F7603C`. Example pair, 7 Dec 2026, same user / IP (Vodafone Egypt, ASN 24835) / Intel UHD `0x00009BC4` / Windows 10:
  - Chrome 158 `12718eef189703349.6169612105`: JA4 `q13d0312h3_55b375c5d22e_178839b6cec1`, dict 7, ST 79 / LT 2,783 → ratio 5.27 / 3.09 → High (global score 91), ARP rejected.
  - Edge 158 `91518eef1c85c8395.9064837805`: JA4 `q13d0311h3_55b375c5d22e_653d80c3fe9d`, dict 7, ST 25 / LT 724 → 1.67 / 0.80 → Low.
- **Threshold:** one value for the whole key (threshold = count / ratio; LT = ST × 60), recomputed once a day with the 12:30 UTC dictionary build. ST went 100 (25 Nov) → 15 (7 Dec) → 200 (15 Dec) → 15 (24 Dec) → 20 (30 Dec) while traffic, dict mix and per-signature counts stayed steady; LT breach rate swung 1.2% to 13.5% of the key.
- **Dict mix (stable):** dict 7 ≈ 20% of key traffic, 31 ≈ 14%, 15 ≈ 10%, 3 ≈ 5%, 1 < 1%, 63 ≈ 50%.
- **Per-dict ST counts, 24–30 Dec (session-weighted, 1/1024 sample, uncleaned):** p99 dict 1 ≈ 23, 3 ≈ 474, 7 ≈ 363, 15 ≈ 107, 31 ≈ 44, 63 ≈ 83. Current single threshold (15–20) breaches 36% of dict 3 and 23% of dict 7 sessions vs 3% of dict 31.
- **Expected:** per-dict thresholds stop flagging common dict 3/7 signatures; the Chrome session above should not breach.
- **Update 30–31 Dec (field-level cause):**
  - **Key type:** pass-through proxy key (see `CLAUDE.md`). Both example sessions are QUIC (`q13`), so their JA4 is the user's own.
  - **Where the match breaks:** the signature fields are OS || JA4 || screen || device params || UA || WebGL. Both sessions matched OS + JA4 + screen (dict 7) and broke at field 4.
    - The 5-character hash at the end of device params (`…::352D6`) is rare and never promoted in `general_internet`.
    - Device params without the hash: ~1k values, 0.2% of sessions rare. With the hash: ~12k values, 3.6% rare. The hash sends ~20% of Key 8 to dict 7.
  - **Why Chrome breached and Edge didn't:** the dict 7 short-term count is shared across the OS + JA4 + screen bucket. The Chrome JA4 is 40% of the key, so its bucket counted 79; the Edge JA4 is ~11%, so its bucket counted 25.
  - **`352D6` across keys (Dec):** Adobe K8 / Sign-in K5 / Commerce K3 / Sign Up K2 plus a few other customers, always dict 3/7.
    - The same Egypt profile was flagged 97% on K8 and 0% on Sign-in K5.
    - 70% of K8 `352D6` traffic is one Indonesian group: one ASN (AS131111), active every hour for 16 days, 2 UAs / 2 screens. It looks automated.
  - **Threshold comparison:** K8 has ~4x K5's dict 1–31 traffic but usually a lower ST threshold (15 vs 75).
  - **Interim fix proposed** (ESM internal note 578275, needs owner g.fuente): add `di_short_term_count > 99` to custom TTs 13082343 (LT) and 13082371 (2x LT); leave 13082339 (ST).
    - Validates in Dataswan.
    - Replay 7–29 Dec: Chrome session cleared; EG user 16 flagged → 0; Indonesian group 288 → 274 still flagged.
    - Key-wide LT ~1.47M → ~0.25M hits, 2x LT ~0.90M → ~0.49M.
  - **Ruled out:**
    - Excluding the hash: it would allowlist the Indonesian group, and it is one of 116+ rare hashes.
    - Adobe-only dictionary with volume-based promotion: of dict 1/3/7 sessions on signatures with 20+ Adobe sessions/day, 32% come from one ASN and only 1% from 5+ ASNs, so it would promote farms.
  - **Longer term (user's priority):** per-dict thresholds, then similarity. A field reorder (OS → JA4 → device params without hash → screen → UA → WebGL → hash) is acceptable if built as a challenger dictionary and promoted once stable, like CFP → JA4.
  - **Open:** the adobebbcc-h-di custom TTs were silent from 4 Nov 09:21 to 6 Dec 21:50 UTC, with no changelog entry. What is the hash computed from?
