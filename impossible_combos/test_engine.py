"""python3 -m unittest test_engine  (the SQL parity test needs `pip install duckdb`)"""
import unittest

import combo
import engine

try:
    import duckdb
except ImportError:
    duckdb = None

RAW = {"browser_name": "varchar", "browser_version": "varchar", "os": "varchar", "cdn__ja4_hash": "varchar",
       "webgl_unmasked_renderer": "varchar", "header_accept_language": "varchar", "cdn__header_order": "varchar"}


class Cases(unittest.TestCase):
    def test_labelled_cases(self):
        self.assertEqual(combo.run_cases(engine.load()), 0)

    def test_every_agent_has_both_labels(self):
        for a in engine.load():
            self.assertEqual({c["expect"] for c in a.cases}, {True, False}, a.name)

    def test_subagent_files_are_current(self):
        """If this fails, run: python3 combo.py subagents"""
        want = {f"combo-{a.name}.md": combo.subagent(a) for a in engine.load()}
        self.assertEqual({p.name: p.read_text() for p in combo.SUBAGENTS.glob("combo-*.md")}, want)

    @unittest.skipUnless(duckdb, "duckdb not installed")
    def test_ja4_owner_sql_matches_python(self):
        """Every learned JA4, plus near misses that must stay unowned."""
        known = [k for k in engine.load_reference("ja4_owners")["values"] if not k.startswith("cipher:")]
        db = duckdb.connect()
        db.execute("CREATE MACRO regexp_like(s, p) AS regexp_matches(s, p)")
        for j in known + [k + "0" for k in known] + ["x" + k for k in known]:
            sql = db.execute(f"SELECT {engine._ja4_owner_sql()} FROM (SELECT ? AS cdn__ja4_hash)", [j]).fetchone()[0]
            self.assertEqual(sql, engine._ja4_owner({"cdn__ja4_hash": j}), j)

    @unittest.skipUnless(duckdb, "duckdb not installed")
    def test_sql_matches_python(self):
        """Every agent against every case. Time zone SQL is Athena-only, so it is left out."""
        agents = [a for a in engine.load() if "tz_offset_flipped" not in a.fields]
        rows = [c["row"] for a in engine.load() for c in a.cases]
        db = duckdb.connect()
        db.execute("CREATE MACRO regexp_like(s, p) AS regexp_matches(s, p)")
        db.execute("CREATE TABLE e (i int, " + ", ".join(f"{k} {t}" for k, t in RAW.items()) + ")")
        for i, r in enumerate(rows):
            db.execute(f"INSERT INTO e VALUES ({', '.join('?' * (len(RAW) + 1))})", [i] + [r.get(k) for k in RAW])
        for a in agents:
            got = {i for (i,) in db.execute(
                f"WITH s AS (SELECT i, {engine.field_sql([a])} FROM e) SELECT i FROM s WHERE {a.sql()}").fetchall()}
            self.assertEqual(got, {i for i, r in enumerate(rows) if a.hit(r)}, a.name)


class Scoring(unittest.TestCase):
    def rows(self, shares):
        out = []
        for i, s in enumerate(shares):
            h = f"2026/12/01/{i:02}"
            out += [dict(agent="_all", cohort="target", ymdh=h, hits=1000, passed=900),
                    dict(agent="x", cohort="target", ymdh=h, hits=s, passed=0)]
        return out

    def test_alert_on_jump_only(self):
        self.assertEqual([a[0] for a in combo.alerts(self.rows([1, 1, 2, 300, 1]), 0.01, 10)], ["2026/12/01/03"])

    def test_no_alert_without_history(self):
        self.assertEqual(combo.alerts(self.rows([300, 1, 1]), 0.01, 10), [])

    def test_steady_noise_is_not_an_alert(self):
        self.assertEqual(combo.alerts(self.rows([50, 50, 50, 60, 55]), 0.01, 10), [])


if __name__ == "__main__":
    unittest.main()
