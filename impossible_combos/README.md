# Impossible-combination agents

One agent per combination a real browser cannot produce, such as Windows with an iPhone graphics chip.
Each can be run, trained, evaluated and debugged without touching the others.

Nothing here is deployed. The agents read traffic and report; they do not block or create telltales.

## Agents

Measured on 22 single hours between Nov 14 and Dec 23, 2026, on one attacked SMS key.

- **Peak** is the agent's largest share of that key's traffic in any one hour.
- **Passed** is how many flagged sessions on that key were let through without a challenge.
- **Background** is the share of passed sessions on all *other* keys that the agent would flag. It is a
  rough stand-in for false positives.

| Agent | Peak | Passed | Background | Status |
|---|---|---|---|---|
| `browser-version-from-future` | 7.3% | 31,231 | 0.001% | candidate |
| `chrome-ua-safari-tls` | 20.0% | 135,166 | 0.005% | candidate, reviewed: see below |
| `safari-ua-foreign-tls` | 1.1% | 2,361 | 0.018% | candidate |
| `firefox-ua-foreign-tls` | 14.5% | 82,336 | 0.031% | candidate, re-scored: see below |
| `non-windows-ua-windows-gpu` | 30.3% | 9,533 | 0.052% | candidate |
| `firefox-safari-client-hints` | 5.8% | 28,946 | 0.058% | candidate |
| `windows-ua-non-windows-gpu` | 20.0% | 97,741 | 0.082% | candidate |
| `mac-chrome-ua-safari-tls` | 18.9% | 87,657 | 0.005% | watch: flags real iPhones and iPads, see below |
| `timezone-offset-flipped` | 23.6% | 152,688 | 0.184% | watch: noisy |
| `browser-no-accept-language` | 20.3% | 2,773 | 0.209% | watch: noisy |
| `chrome-ua-no-client-hints` | 28.0% | 212,200 | 2.446% | watch: noisy |

`candidate` means worth a false-positive review. `watch` means alert on jumps only.
Agents overlap, so do not add their counts together.

## False-positive review: `chrome-ua-safari-tls`

Reviewed Dec 31, 2026 on 20 hours, five of them (Dec 24 to 30) never used before. The table above uses the
22 hours instead, so its figures differ.

Half of the passed sessions it flagged on other keys looked like real people. Two exclusions remove them:

| Removed | Passed, other keys | Why |
|---|---|---|
| Apple graphics chip | 2,803 | Apple platform, graphics and TLS all agree. Only the user agent is wrong. |
| `f57a46bbacb6` ciphers with 10 to 12 extensions | 1,646 | Real Safari sends 13 or 14 extensions. These include school networks. The table had matched on the cipher list alone. |

| | Before | After |
|---|---|---|
| Passed on other keys | 8,968 (0.017%) | 4,519 (0.008%) |
| Passed on other keys, five new hours | 2,925 (0.024%) | 2,157 (0.018%) |
| Passed on the attacked key | 133,957 | 133,520 |
| All hits on the attacked key | 371,957 | 269,433 |

- **What is left looks automated.** Three keys hold 4,298 of the 4,519. The largest (3,506) shows about 10 graphics
  cards and 2 Chrome versions across some 2,000 IPs. That key passes everyone, so passing proves nothing there.
- **Not settled:** 78 sessions on one support-site key are varied enough to be real people.
- **Cost:** 102,102 hits from one Nov 28 wave are no longer flagged. All but 103 of them had been challenged anyway.
- **Bypass:** an attacker who also fakes an Apple graphics chip is excluded here. On Windows,
  `windows-ua-non-windows-gpu` flags that. On Android and Linux, nothing does.

## TLS lookup fix and re-score

Fixed Dec 31, 2026. The shared table named a browser from the cipher list alone. Web filters and antivirus reuse
those lists, so real people behind them were flagged. Now:

- A fingerprint must match exactly, or match on cipher list **and** extension count.
- Handshakes without TLS 1.3 or ALPN get no owner. Real browsers always send both.
- Only Chrome's own two cipher lists count as Chrome. Other lists used mostly by Chrome users are web filters.

Passed sessions on other keys, which should be low:

| Agent | 22 hours, before | 22 hours, after | Five newer hours, after |
|---|---|---|---|
| `firefox-ua-foreign-tls` | 19,790 (0.036%) | 16,966 (0.031%) | 7,511 (0.061%) |
| `mac-chrome-ua-safari-tls` | 2,542 (0.005%) | 2,474 (0.005%) | 1,313 (0.011%) |
| `safari-ua-foreign-tls` | 14,977 (0.027%) | 9,732 (0.018%) | 3,463 (0.028%) |

Passed sessions caught on the attacked key barely moved: 82,498 to 82,336 for Firefox and 87,660 to 87,657 for Mac.
Safari fell from 2,745 to 2,361. The last web-filter step was applied by counting and subtracting what it removes.

- **Firefox: what is left is mostly fake.** In a 10-hour sample, at least 85% also sent `sec-ch-ua`, which Firefox
  never does. Most of it is one key fed by about 8 IPs. The rest is not settled.
- **Mac: what is left is mostly real iPhones and iPads.** Chrome there uses Apple's TLS and claims to be a Mac when
  it asks for the desktop site. It does not send `sec-ch-ua`. The Dec 6 wave did, on 148,664 of 148,691 hits.
- **Not applied yet:** requiring `sec-ch-ua` in the Mac agent would cut its other-key count from 2,474 to 40 and keep
  87,043 of 87,657 on the attacked key. An attacker could avoid it by dropping that header.

## Use one agent

From this folder:

```bash
python3 combo.py list
```

```bash
python3 combo.py test firefox-ua-foreign-tls
```

`explain` shows each condition, whether it held, and the value it saw:

```bash
python3 combo.py explain windows-ua-non-windows-gpu '{"os": "Windows", "webgl_unmasked_renderer": "Apple GPU"}'
```

In Claude Code, each agent is also a subagent named `combo-<agent>`. For example: "use
combo-firefox-ua-foreign-tls to evaluate yesterday 15:00 on this key".

## Evaluate

1. Print the query. Leave the agent name out to score all of them in one scan.

   ```bash
   python3 combo.py eval-sql firefox-ua-foreign-tls --key YOUR_LOGIN_PUBLIC_KEY --hours 2026/12/02/04 2026/12/10/20
   ```

2. Run it in Superset and save the result as CSV or JSON outside the repo. Eight hours took about 15 seconds.
3. Score it:

   ```bash
   python3 combo.py eval firefox-ua-foreign-tls --rows results.json
   ```

4. List the hours where it jumped to at least 1% of traffic and 10 times its earlier median:

   ```bash
   python3 combo.py alerts firefox-ua-foreign-tls --rows results.json
   ```

   The first three hours are only a baseline and cannot alert, so include some quiet hours first.

## Train

The rules are fixed logic. What gets trained is the two reference tables they compare against, learned from
passed traffic on other keys:

| Table | Holds | Retrain |
|---|---|---|
| `ja4_owners` | Which browser each TLS fingerprint (JA4), or cipher list plus extension count, belongs to | monthly |
| `max_versions` | Newest real version of each browser | monthly |

```bash
python3 combo.py train-sql max_versions --exclude-key YOUR_LOGIN_PUBLIC_KEY --hours 2026/12/22/15 2026/12/09/03
```

```bash
python3 combo.py train max_versions --rows results.json --hours 2026/12/22/15 2026/12/09/03
```

Always exclude the key under attack, or the attacker trains the table. `eval` warns when a table is over 28
days old. A table is shared by every agent that uses it, so run `test` with no agent name after retraining.
A fingerprint missing from the table is never flagged.

## Add or change an agent

1. Create `agents/<name>/agent.json`: every `when` condition must hold and no `unless` condition may.
2. Add at least one hit and one non-hit to `cases.json`, including the closest legitimate look-alike.
3. Regenerate the subagents, then run the tests (`pip install duckdb` for the SQL checks):

   ```bash
   python3 combo.py subagents
   ```

   ```bash
   python3 -m unittest test_engine
   ```

The SQL, the Python check and `explain` all come from `agent.json`. Fields and operators are in `engine.py`.

## Known limits

- **"Passed" is not "human".** It means no challenge was shown. An attack passing on another key raises
  the background figure; a real user who was challenged is missing from it.
- **Hours are samples.** The other hours of those weeks have not been checked. The rules were written after
  looking at some of the 22 hours. Eight were unseen, and their background figures ran up to 2.2 times
  higher. That put `windows-ua-non-windows-gpu` just over the 0.1% "too noisy" line on those eight.
- **A consistent fake is invisible here.** On Dec 7 at 15:00 about 688,000 sessions claimed Firefox 158 with
  the TLS fingerprint of real Firefox. Nothing contradicts, so no agent fires, and blocking that fingerprint
  would hit real Firefox users.
- **Header order is not covered.** A learned list of real orders was too noisy to use.
- **The time zone rule's SQL is only tested on live data.** The local test database cannot run it.
