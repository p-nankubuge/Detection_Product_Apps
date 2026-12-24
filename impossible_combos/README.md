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
| `chrome-ua-safari-tls` | 20.9% | 135,766 | 0.016% | candidate |
| `safari-ua-foreign-tls` | 1.2% | 2,745 | 0.027% | candidate |
| `firefox-ua-foreign-tls` | 14.5% | 82,498 | 0.036% | candidate |
| `non-windows-ua-windows-gpu` | 30.3% | 9,533 | 0.052% | candidate |
| `firefox-safari-client-hints` | 5.8% | 28,946 | 0.058% | candidate |
| `windows-ua-non-windows-gpu` | 20.0% | 97,741 | 0.082% | candidate |
| `mac-chrome-ua-safari-tls` | 18.9% | 87,660 | 0.005% | watch: other keys' cases mostly pass, cause unknown |
| `timezone-offset-flipped` | 23.6% | 152,688 | 0.184% | watch: noisy |
| `browser-no-accept-language` | 20.3% | 2,773 | 0.209% | watch: noisy |
| `chrome-ua-no-client-hints` | 28.0% | 212,200 | 2.446% | watch: noisy |

`candidate` means worth a false-positive review. `watch` means alert on jumps only.
Agents overlap, so do not add their counts together.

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
| `ja4_owners` | Which browser each TLS fingerprint (JA4) belongs to | monthly |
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
