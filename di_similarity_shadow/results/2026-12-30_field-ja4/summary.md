# Field 2: JA4 on its own (30 Dec)

Written by the main session from the impossible-combos agent's report. Agents cannot write report files.

## Headline

- **No JA4 rule on its own catches fraud that today's DI lets through.**
- The checks that would be impossible for a real browser never fire, on any key:
  - malformed JA4;
  - TLS 1.0/1.1 or SSL;
  - SNI = IP (the browser connected by IP address instead of a hostname).
- The common oddities, no ALPN (`00`) and HTTP/1.1 (`h1`), hit many genuine Figma users: 10.9% and 4.9% of all Legit labels.
- The real signal is in **JA4 × UA** (for example "a Chrome UA, but a TLS handshake Chrome can't produce"). That belongs to the combination step.

## Data and method

- **Step 1 (what exists):**
  - All keys on 13 Nov, sampled 1-in-256 (~296k sessions), and 1-in-64 / 1-in-16 for reference counts.
  - Synthetics, proxy and Arkose-internal keys were excluded.
- **Truth data:**
  - Figma: 6 and 13 Nov, 182,818 sessions, 2,103 Legit and 1,305 Nonlegit labels.
  - Blizzard: 9–11 Nov, 209,943 sessions, 5,852 Nonlegit labels.
  - Labels were joined in Snowflake (`ARK_PROD.STARFLEET.TRUTH_DATA_HISTORY`, latest label per session).
  - They were cross-checked against the earlier Athena exports, and the two agree.
- **Main queries:**
  - final rule × label: `q6_rules_by_label_snowflake_td.sql`;
  - who carries the no-ALPN / h1 hits: `q7_no_alpn_h1_by_ja4_labels.sql`.
- **Outputs and scripts:** outputs are in `raw/`; per-day detail is in `raw/analysis_output.txt`. The scripts in `_scripts/` read label files that stay in the scratchpad only. No per-session lists are committed.

## What exists (13 Nov, all keys)

- **Format:** 293k well-formed, 2,490 empty, 0 malformed.
- **TLS version:**
  - QUIC `q13`: 62% of sessions, 3.8% High.
  - `t13`: 19.4% High.
  - `t12`: 3,730 sessions on 52 keys, 39% High.
  - TLS 1.0/1.1 and SSL: none.
- **SNI:** always `d` (domain).
- **ALPN:**
  - `h3`: 3.8% High.
  - `h2`: 18.6% High.
  - `00` (none): 5,801 sessions, 53% High.
  - `h1`: 4,818 sessions, 23% High.
  - `s2`: gtop100 bot fleet only.
- **Cipher / extension counts** on normal keys:
  - TCP: 10–87 ciphers, 6–19 extensions.
  - QUIC: 3 ciphers, 10–15 extensions.
  - The "99" bucket (99 or more ciphers) on TCP is 91.5% High.
  - **QUIC with 4 ciphers is a real client** (0.7% High), so "QUIC always offers 3" is wrong.
- **Rarity (whole JA4):**

| Keys the JA4 is on | High % |
|---|---:|
| 50 or more | 8.6 |
| 20–49 | 10.2 |
| 6–19 | 38.2 |
| 2–5 | 34.7 |
| 1 | 55.6 |

  Rarer means riskier, but see J8 below.
- **Oddity:** ~20 part-c variants of `t13d1517h2_8daaf6152771_*`, all about the same size, on 112–124 keys (top key Uber SMS K1). Something varies the extension hash per session, which makes "unknown whole JA4" unstable.
- **Proxy keys (one JA4 on ≥ 98% of sessions):**
  - The 3 Payoneer keys are confirmed.
  - New: two Bank of America Dev Beacon keys, `B34FF33B-…` and `282E022B-…`.
  - 5 Arkose "Baseline Latency Test" keys were excluded as internal.
  - Near misses: AT&T Consumer Login Web Dev K3 at 97.9%; Highlight AI Chat Prompt K1 at 97.4%, which looks like attack traffic rather than a proxy.
- **Missing JA4:** only on Microsoft Azure Production K1 (100% of its sessions) and the Azure WAF Synthetics key. This is a property of the key (server-side integration), not of a session. Set the JA4 weight to 0 on such keys.

## Rules × truth data

| Rule | Figma Legit / Nonlegit hit (share of all Legit) | Blizzard Nonlegit / label rate (baseline 4.4%) |
|---|---|---|
| J1 malformed, J2 missing, J3 TLS ≤ 1.1, J4 SNI = IP | 0 / 0 | 0 |
| J5 no ALPN | 230 / 9 (**10.9%**) | 38 / 6.4% (9 Nov 15.2%; 10–11 Nov 1.1%) |
| J6 ALPN h1 | 102 / 4 (4.9%) | 0 |
| J7 counts out of range | 10 / 1 (rough) | 0 |
| J8 JA4 on < 20 keys in the previous 7 days | 73 / 10 (3.5%) | 8 / 0.4% |
| J9 concentrated on the key | 0 / 0 (97% of challenged never solved) | 0 (99% verified, low risk) |
| Any rule | 358 / 19 (17.0%) | 44 / 2.2% |

- **Who the hits are:**
  - Figma's genuine no-ALPN / h1 users are mostly Edge and Chrome on Windows, on JA4s seen on ~100 keys at low risk. This is consistent with corporate TLS-inspection boxes, but not proven (the IP-tag split was not run).
  - Blizzard's 34 Nonlegit in J5 are all on one JA4, `t13d131000_f57a46bbacb6_e7c285222651`, claiming Chrome on Windows and seen on 27 keys.
  - High-risk h1 traffic (`undici`, Python Requests) is already stopped today.

## Proposed classification (for D-21)

| Group | Checks | Evidence |
|---|---|---|
| **Bad** | J1 malformed, J3 TLS ≤ 1.1 / SSL, J4 SNI = IP | On logic only: 0 sessions anywhere, so no cost and no measured catch |
| **Suspicious** | J9 concentrated (weak); candidate: TCP "99" ciphers (needs a re-test, not on truth-data keys) | Mixed |
| **Neutral** | J5 no ALPN, J6 h1, J7 (without the QUIC-3 part), J8 unknown JA4, other ALPN | Too many genuine users on their own |
| **Key-level** | J2 missing JA4 | JA4 weight 0 on keys that never send one |

## Moves to the combination step

- Chromium UA + no ALPN / h1, excluding known middlebox JA4s (N9 / C2).
- Browser UA + `t12` (C3 / N11).
- Per-browser cipher and extension sets (N10), replacing J7's global range.
- Non-browser clients with browser UAs.
- QUIC 4-cipher clients.
- Uber part-c variants.

## Not done / approximations

- Not done:
  - IP-tag (`vpn_proxy_description`) split of the hits;
  - known-case replays beyond the truth-data keys;
  - proxy check on keys under ~1,600 sessions a day.
- Step 1 and the reference counts are sampled.
- High risk and verified are indicators, not truth.
- Blizzard has no Legit labels, so its false-positive rate can't be measured there. Its label rate also drops sharply after 9 Nov.
- Most flagged groups have fewer than 30 labels, except J5, J6 and J8 on Figma and J5 on Blizzard.
