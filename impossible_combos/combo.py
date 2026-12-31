#!/usr/bin/env python3
"""Command line for the impossible-combination agents. See README.md."""
import argparse
import csv
import json
import statistics
import sys
from datetime import date
from pathlib import Path

import engine

# A background pass rate is the share of *passed* sessions on other keys that the
# agent would flag: a proxy for false positives, not a measured FP rate.
SAFE_BACKGROUND = 0.0001     # 0.01%
REVIEW_BACKGROUND = 0.001    # 0.1%
MAX_REFERENCE_AGE = 28       # days; browsers ship roughly every four weeks
MIN_HISTORY = 3              # hours an alert needs before it can compare
SUBAGENTS = Path(__file__).resolve().parent.parent / ".claude" / "agents"


def read_rows(path):
    """Rows from a CSV export or a saved Superset execute_sql JSON result."""
    text = open(path, encoding="utf-8").read()
    if not text.lstrip().startswith(("{", "[")):
        return list(csv.DictReader(text.splitlines()))
    data = json.loads(text)
    while isinstance(data, dict) and "rows" not in data and "result" in data:
        data = json.loads(data["result"]) if isinstance(data["result"], str) else data["result"]
    if isinstance(data, dict):
        if data.get("success") is False:
            raise SystemExit(f"Query failed: {data.get('error')}")
        data = data["rows"]
    return data


def hours_filter(hours):
    return f"ymdh IN {engine.lits(hours)}"


def eval_sql(agents, key, hours):
    tags = ",\n  ".join(f"IF({a.sql()}, {engine.lit(a.name)})" for a in agents)
    return f"""WITH s AS (
SELECT ymdh, solved,
  IF(public_key = {engine.lit(key)}, 'target', 'others') AS cohort,
  {engine.field_sql(agents)}
FROM arkoselabs.events_faster
WHERE {hours_filter(hours)} AND location = 'session_setup'
), c AS (
SELECT u.agent, cohort, ymdh, count(*) AS hits, count_if(solved = 1) AS passed
FROM s CROSS JOIN UNNEST(ARRAY['_all',
  {tags}]) AS u(agent)
WHERE u.agent IS NOT NULL
GROUP BY 1, 2, 3
)
SELECT agent, cohort, array_join(array_agg(concat(ymdh, ' ', CAST(hits AS varchar), ' ',
  CAST(passed AS varchar)) ORDER BY ymdh), ';') AS series
FROM c GROUP BY 1, 2 ORDER BY 1, 2"""


def train_sql(ref, exclude_key, hours, min_share):
    """Compact output (one row per value) so it fits Superset's response cap."""
    where = (f"{hours_filter(hours)} AND location = 'session_setup' "
             f"AND public_key <> {engine.lit(exclude_key)} AND solved = 1")
    if ref == "max_versions":
        return f"""SELECT name AS names, max(value) AS value FROM (
SELECT browser_name AS name, {engine.MAJOR_SQL} AS value FROM arkoselabs.events_faster
WHERE {where} AND browser_name IN ('Chrome', 'Chrome Mobile', 'Microsoft Edge', 'Firefox', 'Firefox Mobile')
GROUP BY 1, 2 HAVING approx_distinct(user_ip) >= 100 AND approx_distinct(public_key) >= 10
) GROUP BY 1"""
    return f"""WITH s AS (
SELECT cdn__ja4_hash AS j, {engine._family_sql()} AS fam, user_ip, public_key
FROM arkoselabs.events_faster WHERE {where} AND regexp_like(cdn__ja4_hash, {engine.lit(engine.BROWSER_JA4)})
), x AS (
SELECT u.name, s.fam, count(*) AS n, approx_distinct(user_ip) AS ips, approx_distinct(public_key) AS keys
FROM s CROSS JOIN UNNEST(ARRAY[j, {engine.JA4_SHAPE_SQL.format(j='j')}]) AS u(name)
WHERE fam IS NOT NULL GROUP BY 1, 2
), o AS (
SELECT name, max_by(fam, n) AS value FROM x GROUP BY 1
HAVING max_by(ips, n) >= 200 AND max_by(keys, n) >= 10 AND 1.0 * max(n) / sum(n) >= {min_share}
)
SELECT value, array_join(array_agg(name ORDER BY name), ' ') AS names FROM o GROUP BY 1"""


def drop_web_filters(values):
    """Chrome only ever sends two cipher lists. Any other list labelled chromium is a web filter whose users
    mostly run Chrome, and would flag the Firefox and Safari users behind the same filter."""
    def ciphers(name):
        return name[6:].split("_")[0] if name.startswith("shape:") else name.split("_")[1]
    return {n: f for n, f in values.items() if f != "chromium" or ciphers(n) in engine.CHROMIUM_CIPHERS}


def drop_shared_shapes(values):
    """No shape fallback for a cipher list that belongs to more than one browser family."""
    families = {}
    for name, fam in values.items():
        families.setdefault(name.removeprefix("shape:").split("_")[0 if name.startswith("shape:") else 1], set()).add(fam)
    return {n: f for n, f in values.items()
            if not n.startswith("shape:") or len(families[n[6:].split("_")[0]]) == 1}


def train(ref, rows, hours, min_share):
    values = {}
    for r in rows:
        if ref == "max_versions":
            values[r["names"]] = int(r["value"])
        else:
            values.update({name: r["value"] for name in r["names"].split()})
    if ref == "ja4_owners":
        values = drop_web_filters(drop_shared_shapes(values))
    if not values:
        raise SystemExit("Training produced an empty reference; nothing written.")
    out = {"trained_at": date.today().isoformat(), "hours": hours, "values": dict(sorted(values.items()))}
    if ref == "ja4_owners":
        out["min_share"] = min_share
    (engine.REFERENCE / f"{ref}.json").write_text(json.dumps(out, indent=1) + "\n")
    print(f"{ref}: {len(values)} entries")


def read_eval(paths):
    """Expand 'ymdh hits passed;...' series; several files can cover different hours."""
    out = []
    for path in paths:
        for r in read_rows(path):
            for point in r["series"].split(";"):
                ymdh, hits, passed = point.split()
                out.append({"agent": r["agent"], "cohort": r["cohort"], "ymdh": ymdh,
                            "hits": hits, "passed": passed})
    return out


def scorecard(rows, agents):
    n = {(r["agent"], r["cohort"], r["ymdh"]): (int(r["hits"]), int(r["passed"])) for r in rows}
    hours = {c: sorted({k[2] for k in n if k[:2] == ("_all", c)}) for c in ("target", "others")}

    def total(agent, cohort, i):
        return sum(n.get((agent, cohort, h), (0, 0))[i] for h in hours[cohort])

    out = []
    for a in agents:
        shares = {h: n.get((a.name, "target", h), (0, 0))[0] / n[("_all", "target", h)][0]
                  for h in hours["target"]}
        peak = max(shares, key=shares.get) if shares else None
        passed_all = total("_all", "others", 1)
        bg = total(a.name, "others", 1) / passed_all if passed_all else None
        verdict = ("NO BACKGROUND DATA" if bg is None else
                   "low background" if bg <= SAFE_BACKGROUND else
                   "review first" if bg <= REVIEW_BACKGROUND else "too noisy alone")
        out.append({"agent": a.name, "hits": total(a.name, "target", 0),
                    "passed": total(a.name, "target", 1), "peak_hour": peak,
                    "peak_share": shares.get(peak, 0), "median_share":
                    statistics.median(shares.values()) if shares else 0,
                    "background": bg, "verdict": verdict})
    return out


def alerts(rows, min_share, lift, min_history=MIN_HISTORY):
    """Hours where an agent jumps above its own median over the *earlier* hours."""
    n = {(r["agent"], r["ymdh"]): (int(r["hits"]), int(r["passed"])) for r in rows if r["cohort"] == "target"}
    hours = sorted(h for a, h in n if a == "_all")
    out = []
    for name in sorted({a for a, _ in n} - {"_all"}):
        history = []
        for h in hours:
            hits, passed = n.get((name, h), (0, 0))
            share = hits / n[("_all", h)][0]
            if len(history) >= min_history and share >= min_share and share >= lift * statistics.median(history):
                out.append((h, name, share, hits, passed))
            history.append(share)
    return sorted(out)


def subagent(a):
    """Claude Code subagent file for one combo. Generated, so edit this template, not the files."""
    traps = "\n".join(f"- {t}" for t in a.spec.get("traps", []))
    return f"""---
name: combo-{a.name}
description: Run, evaluate, train or troubleshoot only the {a.name} impossible-combination agent ({a.spec['summary']}).
tools: Read, Edit, Write, Bash, mcp__Superset_Production__call_tool
---
You own one impossible-combination agent: `{a.name}`. {a.spec['summary']}.

Work from `impossible_combos/`. Read `README.md`, then `agents/{a.name}/agent.json` and `cases.json`.
The only files you may change are those two, and only when asked to tune the rule.
Reference tables are shared by several agents: report that one is stale, never retrain it unasked.

- Why did a session hit or not: `python3 combo.py explain {a.name} '<json>'`
- Test: `python3 combo.py test {a.name}`
- Evaluate: `python3 combo.py eval-sql {a.name} --key KEY --hours H1 H2 ...`, run that SQL unchanged with
  Superset `execute_sql` (database_id 2), save the rows as JSON outside the repo, then
  `python3 combo.py eval {a.name} --rows FILE` and `python3 combo.py alerts {a.name} --rows FILE`.
- Every rule change needs a new case in `cases.json` and a fresh evaluation on hours not used to tune it.

Known false-positive traps:
{traps}

Limits: SELECT queries only, always filtered on `ymdh`. Report totals, never raw sessions or IPs.
Never create or change a telltale. "Passed" means let through without a challenge, not proven human.
"""


def write_subagents(agents):
    SUBAGENTS.mkdir(parents=True, exist_ok=True)
    for old in SUBAGENTS.glob("combo-*.md"):
        old.unlink()
    for a in agents:
        (SUBAGENTS / f"combo-{a.name}.md").write_text(subagent(a))
    print(f"wrote {len(agents)} files to {SUBAGENTS}")


def run_cases(agents):
    failed = 0
    for a in agents:
        bad = [c for c in a.cases if a.hit(c["row"]) != c["expect"]]
        failed += len(bad)
        print(f"{'FAIL' if bad else 'ok  '} {a.name}: {len(a.cases) - len(bad)}/{len(a.cases)}")
        for c in bad:
            print(f"     expected {c['expect']}: {c['name']}")
            explain(a, c["row"])
    return failed


def explain(a, row):
    print(f"{a.name}: {'HIT' if a.hit(row) else 'no hit'}")
    for group, c, actual, holds in a.trace(row):
        ok = holds if group == "when" else not holds
        value = json.dumps(c["value"]) if "value" in c else ""
        print(f"  [{'x' if ok else ' '}] {group} {c['field']} {c['op']} {value} | actual: {actual!r}")


def main():
    p = argparse.ArgumentParser(description=__doc__)
    sub = p.add_subparsers(dest="cmd", required=True)
    sub.add_parser("list", help="show every agent")
    sub.add_parser("subagents", help="regenerate the Claude Code subagent files")
    s = sub.add_parser("test", help="run labelled cases")
    s.add_argument("agent", nargs="?")
    s = sub.add_parser("explain", help="show why one session does or does not hit")
    s.add_argument("agent")
    s.add_argument("row", help="JSON object of raw columns, or @file")
    s = sub.add_parser("eval-sql", help="print the evaluation query")
    s.add_argument("agent", nargs="?")
    s.add_argument("--key", required=True)
    s.add_argument("--hours", required=True, nargs="+", help="YYYY/MM/DD/HH ...")
    s = sub.add_parser("eval", help="score agents from evaluation query results")
    s.add_argument("agent", nargs="?")
    s.add_argument("--rows", required=True, nargs="+", help="one or more result files")
    s = sub.add_parser("alerts", help="hours where an agent jumped, from the same results")
    s.add_argument("agent", nargs="?")
    s.add_argument("--rows", required=True, nargs="+", help="one or more result files")
    s.add_argument("--min-share", type=float, default=0.01)
    s.add_argument("--lift", type=float, default=10)
    s = sub.add_parser("train-sql", help="print the query that learns a reference table")
    s.add_argument("reference", choices=["ja4_owners", "max_versions"])
    s.add_argument("--exclude-key", required=True, help="key under attack, kept out of training")
    s.add_argument("--hours", required=True, nargs="+")
    s.add_argument("--min-share", type=float, default=0.98)
    s = sub.add_parser("train", help="write a reference table from query results")
    s.add_argument("reference", choices=["ja4_owners", "max_versions"])
    s.add_argument("--rows", required=True)
    s.add_argument("--hours", required=True, nargs="+")
    s.add_argument("--min-share", type=float, default=0.98)
    a = p.parse_args()

    if a.cmd == "train-sql":
        return print(train_sql(a.reference, a.exclude_key, a.hours, a.min_share))
    if a.cmd == "train":
        return train(a.reference, read_rows(a.rows), a.hours, a.min_share)
    agents = engine.load(getattr(a, "agent", None))
    if a.cmd == "list":
        for x in agents:
            print(f"{x.name:32} {x.spec['status']:9} {x.spec['summary']}")
    elif a.cmd == "subagents":
        write_subagents(agents)
    elif a.cmd == "test":
        sys.exit(1 if run_cases(agents) else 0)
    elif a.cmd == "explain":
        row = open(a.row[1:]).read() if a.row.startswith("@") else a.row
        explain(agents[0], json.loads(row))
    elif a.cmd == "eval-sql":
        print(eval_sql(agents, a.key, a.hours))
    elif a.cmd == "eval":
        for ref in sorted({r for x in agents for r in x.references}):
            age = engine.reference_age_days(engine.load_reference(ref))
            if age is None or age > MAX_REFERENCE_AGE:
                print(f"WARNING: {ref} is {'untrained' if age is None else f'{age} days old'}; retrain first")
        print(f"{'agent':32} {'hits':>9} {'passed':>8} {'median':>8} {'peak':>7} {'peak hour':13} {'background':>10}  verdict")
        for r in scorecard(read_eval(a.rows), agents):
            bg = "-" if r["background"] is None else f"{r['background']:.4%}"
            print(f"{r['agent']:32} {r['hits']:>9,} {r['passed']:>8,} {r['median_share']:>8.3%} "
                  f"{r['peak_share']:>7.1%} {r['peak_hour'] or '-':13} {bg:>10}  {r['verdict']}")
    elif a.cmd == "alerts":
        keep = {x.name for x in agents}
        rows = read_eval(a.rows)
        warmup = sorted({r["ymdh"] for r in rows if r["agent"] == "_all"})[:MIN_HISTORY]
        print(f"Not checked, used as the starting baseline: {', '.join(warmup)}")
        for h, name, share, hits, passed in alerts(rows, a.min_share, a.lift):
            if name in keep:
                print(f"{h}  {name:32} {share:6.1%} of traffic  {hits:>8,} hits  {passed:>8,} passed")


if __name__ == "__main__":
    main()
