# Truthdata coverage: daily refresh

Rebuilds `truthdata/index.html` from Athena and republishes it to the shared artifact
`59bf2283-de91-4821-a002-94bd91370a7a` (https://claude.ai/artifact/C5mqoR88mtgLjRGCc8ySWM).
A scheduled task runs this every day at 00:00 Australia/Sydney.

All queries run through the Superset Production connector: `execute_sql` with `database_id: 2`
(Athena). Save each result's `rows` array, exactly as returned, as a JSON list in `refresh/raw/`.

## Steps (run from `truthdata/refresh`)

1. **Volume**: run `python3 sql.py volume` → save rows to `raw/volume.json`.
   Run `python3 build.py keys`. If it lists missing names, look each key up with the Dataswan
   `lookup_key_names` tool, write `raw/names.json` as `{"<public_key>": ["<key name>", "<account>"]}`,
   and run `python3 build.py keys` again.
2. **Telltale strength**: run `python3 sql.py ttrates` → `raw/ttrates.json`. Then `python3 build.py classify`.
3. **Funnel**: run `python3 sql.py funnel raw/keys.json` → `raw/funnel.json`.
4. **Gap**: run `python3 sql.py gap raw/keys.json` → `raw/gap.json`. This must run after step 2,
   because it uses the new Strong and Moderate lists.
5. **FP check**: run `python3 sql.py fpcheck raw/keys.json` → `raw/fp.json`. Only keys in
   `arkoselabs.risk_band_assessments` come back (today Uber SMS, Blizzard Key 2, GitLab, Payoneer Key 3).
   If it fails, skip it: the page reuses the last committed `fp_30d.json`.
6. **Page**: `python3 build.py page`. It refuses to build if funnel and gap totals disagree.

If a funnel or gap query times out, split `raw/keys.json` into batches (biggest keys alone, e.g. 5 / 5 / rest),
build the SQL for each batch from a temporary keys file, run them, and concatenate the rows.

## Publish

1. `get_artifact` on the slug above to get the live `version` and `read` value.
2. `publish_files` with `slug`, `base_version` = that version, `shared_live` = the `read` value
   (leave it out only if it is `owner`), and `files: [{"as": "index.html", "path": "<abs path>/truthdata/index.html"}]`.
   Label it `Daily refresh YYYY-MM-DD`.
3. Do not commit or push from the scheduled run: it is unattended and the push needs approval.
   Commit only when running this by hand.

Do not publish if any step failed or the page looks wrong (for example zero keys, or a total far
from the previous day's). Report what failed instead.

## Fixed inputs

- Roblox keys are excluded on request (`EXCLUDE` in `sql.py`).
- Lift uses Figma Key 2 + Payoneer Key 3 when a telltale fired 100+ times there (`FP` in `sql.py`).
- The "Key-level mirrors" section is hand-checked in Dataswan (15 Dec 2026) and not refreshed.
