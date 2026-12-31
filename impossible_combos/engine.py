"""Impossible-combination agents: one definition -> SQL, Python check and trace.

An agent is a folder in agents/ holding agent.json (the rule) and cases.json
(labelled examples). A session is a hit when every `when` condition holds and no
`unless` condition does. Fields are defined once, in FIELDS, as a SQL expression
plus the equivalent Python, so what is tested here is what runs in Athena.
"""
import json
import re
from datetime import date, datetime, timezone
from pathlib import Path
from zoneinfo import ZoneInfo

ROOT = Path(__file__).resolve().parent
AGENTS = ROOT / "agents"
REFERENCE = ROOT / "reference"

CHROMIUM = ["Chrome", "Chrome Mobile", "Chrome Webview", "Microsoft Edge",
            "Samsung Browser", "Opera", "Brave"]
GECKO = ["Firefox", "Firefox Mobile"]
WEBKIT = ["Safari", "Mobile Safari"]
IOS = ["iOS", "iPadOS"]


def load_reference(name):
    path = REFERENCE / f"{name}.json"
    return json.loads(path.read_text()) if path.exists() else {"trained_at": None, "values": {}}


def reference_age_days(ref):
    if not ref.get("trained_at"):
        return None
    return (date.today() - date.fromisoformat(ref["trained_at"])).days


def lit(v):
    if isinstance(v, bool):
        return "TRUE" if v else "FALSE"
    if isinstance(v, (int, float)):
        return str(v)
    return "'" + str(v).replace("'", "''") + "'"


def lits(vs):
    return "(" + ", ".join(lit(v) for v in vs) + ")"


# ---- fields -----------------------------------------------------------------

def _text(row, col):
    v = row.get(col)
    return None if v is None or v == "" else str(v)


def _major(row):
    m = re.match(r"^\d{1,9}(?=\.|$)", _text(row, "browser_version") or "")
    return int(m.group()) if m else None


def _family(row):
    if row.get("os") in IOS:
        return "webkit"          # every browser on iOS uses Apple's network stack
    b = row.get("browser_name")
    return ("chromium" if b in CHROMIUM else "gecko" if b in GECKO
            else "webkit" if b in WEBKIT else None)


def _family_sql():
    return (f"CASE WHEN os IN {lits(IOS)} THEN 'webkit' "
            f"WHEN browser_name IN {lits(CHROMIUM)} THEN 'chromium' "
            f"WHEN browser_name IN {lits(GECKO)} THEN 'gecko' "
            f"WHEN browser_name IN {lits(WEBKIT)} THEN 'webkit' END")


# JA4 is <protocol><TLS version><d|i><cipher count><extension count><ALPN>_<ciphers>_<extensions>.
# Browsers always offer TLS 1.3 and ALPN. Handshakes that do not come from web filters, antivirus
# and scripts, which look like Chrome only because most people behind them use Chrome.
BROWSER_JA4 = "^.13.....[^0]"
CHROMIUM_CIPHERS = ("8daaf6152771", "55b375c5d22e")     # over TCP and over QUIC
JA4_SHAPE_SQL = "'shape:' || split_part({j}, '_', 2) || '_' || substr({j}, 7, 2)"


def _ja4_owner(row):
    """Whole-JA4 owner first, else the owner of its shape (cipher list + extension count)."""
    j = _text(row, "cdn__ja4_hash")
    if not j or not re.search(BROWSER_JA4, j) or "_" not in j:
        return None
    owners = load_reference("ja4_owners")["values"]
    return owners.get(j) or owners.get(f"shape:{j.split('_')[1]}_{j[6:8]}")


def _ja4_regex(ja4s):
    """One anchored pattern, grouped by shared prefix to keep the query short."""
    groups = {}
    for j in sorted(ja4s):
        prefix, last = j.rsplit("_", 1)
        groups.setdefault(prefix, []).append(last)
    return "^(" + "|".join(f"{p}_({'|'.join(v)})" for p, v in groups.items()) + ")$"


def _ja4_owner_sql():
    exact, shape = {}, {}
    owners = load_reference("ja4_owners")["values"]
    for k, fam in owners.items():
        if k.startswith("shape:"):
            shape.setdefault(fam, []).append(k)
        elif owners.get(f"shape:{k.split('_')[1]}_{k[6:8]}") != fam:   # else the shape rule covers it
            exact.setdefault(fam, []).append(k)
    if not owners:
        return "CAST(NULL AS varchar)"
    whens = [f"WHEN NOT regexp_like(cdn__ja4_hash, {lit(BROWSER_JA4)}) THEN NULL"]
    whens += [f"WHEN regexp_like(cdn__ja4_hash, {lit(_ja4_regex(v))}) THEN {lit(f)}" for f, v in sorted(exact.items())]
    whens += [f"WHEN {JA4_SHAPE_SQL.format(j='cdn__ja4_hash')} IN {lits(sorted(v))} THEN {lit(f)}"
              for f, v in sorted(shape.items())]
    return "CASE " + " ".join(whens) + " END"


MAJOR_SQL = "TRY_CAST(split_part(browser_version, '.', 1) AS bigint)"


def _versions_ahead(row):
    top = load_reference("max_versions")["values"].get(row.get("browser_name"))
    v = _major(row)
    return None if top is None or v is None else v - top


def _versions_ahead_sql():
    tops = load_reference("max_versions")["values"]
    if not tops:
        return "CAST(NULL AS bigint)"
    whens = " ".join(f"WHEN {lit(b)} THEN {v}" for b, v in sorted(tops.items()))
    return f"({MAJOR_SQL} - CASE browser_name {whens} END)"


def _zone(name):
    # Events store zones lower-case; zoneinfo is case sensitive.
    fixed = "/".join("_".join(w.capitalize() for w in part.split("_")) for part in name.split("/"))
    for candidate in (name, fixed, name.upper()):
        try:
            return ZoneInfo(candidate)
        except Exception:
            pass
    return None


def _tz_offset_flipped(row):
    name, reported, ymdh = _text(row, "timezone"), row.get("fp_timezone_offset"), _text(row, "ymdh")
    if name is None or reported in (None, "") or ymdh is None:
        return None
    zone = _zone(name)
    if zone is None:
        return None
    at = datetime.strptime(ymdh, "%Y/%m/%d/%H").replace(tzinfo=timezone.utc)
    expected = -int(at.astimezone(zone).utcoffset().total_seconds() // 60)
    return expected != 0 and int(reported) == -expected


_AT = "at_timezone(with_timezone(date_parse(ymdh, '%Y/%m/%d/%H'), 'UTC'), timezone)"
_TZ_SQL = (f"TRY(fp_timezone_offset <> 0 AND fp_timezone_offset = "
           f"timezone_hour({_AT}) * 60 + timezone_minute({_AT}))")

# name -> (raw columns, SQL builder, Python)
FIELDS = {
    "browser": (["browser_name"], lambda: "browser_name", lambda r: _text(r, "browser_name")),
    "os": (["os"], lambda: "os", lambda r: _text(r, "os")),
    "browser_major": (["browser_version"], lambda: MAJOR_SQL, _major),
    "family": (["browser_name", "os"], _family_sql, _family),
    "ja4_owner": (["cdn__ja4_hash"], _ja4_owner_sql, _ja4_owner),
    "gpu": (["webgl_unmasked_renderer"], lambda: "NULLIF(webgl_unmasked_renderer, '')",
            lambda r: _text(r, "webgl_unmasked_renderer")),
    "accept_language": (["header_accept_language"], lambda: "NULLIF(header_accept_language, '')",
                        lambda r: _text(r, "header_accept_language")),
    "header_order": (["cdn__header_order"], lambda: "NULLIF(cdn__header_order, '')",
                     lambda r: _text(r, "cdn__header_order")),
    "versions_ahead": (["browser_name", "browser_version"], _versions_ahead_sql, _versions_ahead),
    "tz_offset_flipped": (["timezone", "fp_timezone_offset", "ymdh"], lambda: _TZ_SQL, _tz_offset_flipped),
}

# op -> (SQL, Python). A missing value never satisfies an op, except `empty`.
OPS = {
    "in": (lambda e, v: f"{e} IN {lits(v)}", lambda x, v: x in v),
    "not_in": (lambda e, v: f"{e} NOT IN {lits(v)}", lambda x, v: x not in v),
    "eq": (lambda e, v: f"{e} = {lit(v)}", lambda x, v: x == v),
    "gt": (lambda e, v: f"{e} > {lit(v)}", lambda x, v: x > v),
    "matches": (lambda e, v: f"regexp_like({e}, {lit(v)})", lambda x, v: bool(re.search(v, x))),
    "not_matches": (lambda e, v: f"NOT regexp_like({e}, {lit(v)})", lambda x, v: not re.search(v, x)),
    "empty": (lambda e, v: f"{e} IS NULL", None),
    "not_empty": (lambda e, v: f"{e} IS NOT NULL", lambda x, v: True),
}


class Agent:
    def __init__(self, folder):
        self.name = folder.name
        self.spec = json.loads((folder / "agent.json").read_text())
        self.cases = json.loads((folder / "cases.json").read_text())
        for c in self.spec["when"] + self.spec.get("unless", []):
            if c["field"] not in FIELDS or c["op"] not in OPS:
                raise ValueError(f"{self.name}: unknown field or op in {c}")

    @property
    def references(self):
        used = {c["field"] for c in self.spec["when"] + self.spec.get("unless", [])}
        return [ref for field, ref in (("ja4_owner", "ja4_owners"), ("versions_ahead", "max_versions"))
                if field in used]

    def trace(self, row):
        """[(group, condition, actual value, holds)] - the troubleshooting view."""
        out = []
        for group in ("when", "unless"):
            for c in self.spec.get(group, []):
                x = FIELDS[c["field"]][2](row)
                if c["op"] == "empty":
                    holds = x is None
                else:
                    holds = x is not None and OPS[c["op"]][1](x, c.get("value"))
                out.append((group, c, x, holds))
        return out

    def hit(self, row):
        t = self.trace(row)
        return all(h for g, _, _, h in t if g == "when") and not any(h for g, _, _, h in t if g == "unless")

    @property
    def fields(self):
        return sorted({c["field"] for c in self.spec["when"] + self.spec.get("unless", [])})

    def sql(self):
        """The rule over f_<field> columns; field_sql() supplies those."""
        def one(c):
            return f"COALESCE({OPS[c['op']][0]('f_' + c['field'], c.get('value'))}, FALSE)"
        parts = [one(c) for c in self.spec["when"]]
        parts += [f"NOT {one(c)}" for c in self.spec.get("unless", [])]
        return " AND ".join(parts)


def field_sql(agents):
    """Each field the agents need, computed once: '<expression> AS f_<field>'."""
    return ",\n  ".join(f"{FIELDS[f][1]()} AS f_{f}" for f in sorted({f for a in agents for f in a.fields}))


def load(name=None):
    agents = {p.name: Agent(p) for p in sorted(AGENTS.iterdir()) if (p / "agent.json").exists()}
    if name is None:
        return list(agents.values())
    if name not in agents:
        raise SystemExit(f"No agent '{name}'. Available: {', '.join(agents)}")
    return [agents[name]]
