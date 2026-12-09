"""STEP 3 · TRIAGE: turn hourly alerts into episodes, label them, and (in backtest mode) score them
against known incidents.

Input : the packed cell from sql/03_detect_mismatch.sql  ("MM-DD HH|type|pair|n|verified|key_total|baseline;...")
        counts are from a 1% block sample, so x100 ~ real sessions.
Output: a markdown report on stdout.

python3 triage.py data/backtest_uber_raw.txt --incidents data/uber_incidents.json
"""
import argparse, json
from datetime import datetime, timedelta

SCALE = 100          # 1% sample
MERGE_GAP_H = 6      # alerts on the same pair less than 6h apart are one episode


def parse(packed, year=2026):
    rows = []
    for r in packed.strip().split(";"):
        hh, t, v, n, nv, k, base = r.split("|")
        rows.append(dict(ts=datetime.strptime(f"{year}-{hh}", "%Y-%m-%d %H"), type=t, pair=v,
                         n=int(n), nv=int(nv), k=int(k), base=float(base)))
    return rows


def episodes(rows):
    eps = []
    for r in sorted(rows, key=lambda r: (r["type"], r["pair"], r["ts"])):
        e = eps[-1] if eps else None
        if e and e["pair"] == r["pair"] and r["ts"] - e["end"] <= timedelta(hours=MERGE_GAP_H):
            e["end"] = r["ts"]; e["hours"] += 1; e["n"] += r["n"]; e["nv"] += r["nv"]
            e["peak"] = max(e["peak"], r["n"]); e["peak_share"] = max(e["peak_share"], r["n"] / r["k"])
        else:
            eps.append(dict(type=r["type"], pair=r["pair"], start=r["ts"], end=r["ts"], hours=1, n=r["n"], nv=r["nv"],
                            peak=r["n"], peak_share=r["n"] / r["k"], lift=r["n"] / max(r["base"], 1)))
    for e in eps:
        e["ver_rate"] = e["nv"] / e["n"]
        # A label, not a verdict: low verified = mostly blocked bot traffic; high verified = real users OR a leak.
        e["label"] = ("attack, mostly blocked" if e["ver_rate"] < 0.2 else
                      "REVIEW: mostly verified (real users, or attack getting through)" if e["ver_rate"] >= 0.6 else
                      "attack, partly getting through")
    return sorted(eps, key=lambda e: e["start"])


def score(eps, incidents):
    out = []
    for inc in incidents:
        lo = datetime.fromisoformat(inc["wave_start"]); hi = datetime.fromisoformat(inc["complaint"])
        hits = [e for e in eps if lo <= e["start"] <= hi and any(s in e["pair"] for s in inc["match"])]
        first = min(hits, key=lambda e: e["start"]) if hits else None
        out.append((inc, first, (hi - first["start"]).total_seconds() / 3600 if first else None))
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("packed_file"); ap.add_argument("--incidents")
    a = ap.parse_args()
    rows = parse(open(a.packed_file).read())
    eps = episodes(rows)
    print(f"# Mismatch agent backtest\n\n{len(rows)} hourly alerts -> {len(eps)} episodes\n")
    print("| start (UTC) | hours | pair | est. sessions | verified | label |\n|---|---|---|---|---|---|")
    for e in eps:
        print(f"| {e['start']:%b %d %H:00} | {e['hours']} | {e['type']}: {e['pair']} | {e['n']*SCALE:,} | {e['ver_rate']:.0%} | {e['label']} |")
    if a.incidents:
        print("\n## Known incidents: did the agent see them before the complaint?\n")
        print("| incident | complaint | first alert | lead time | pair |\n|---|---|---|---|---|")
        for inc, first, lead in score(eps, json.load(open(a.incidents))):
            print(f"| {inc['name']} | {inc['complaint'][:16].replace('T',' ')} ({inc['ticket']}) | "
                  + (f"{first['start']:%b %d %H:00} | {lead:.0f}h earlier | {first['pair']} |" if first else "missed | - | - |"))


if __name__ == "__main__":
    main()
