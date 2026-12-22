#!/usr/bin/env python3
"""Gambeson analytics, flat files (Util/ANALYTICS.md): sims write JSON lines under reports/analytics/<date>/, this reads them.

  python3 Util/analytics.py skill-use [--days 14] [--min-held 30]   # the AI's use of each skill, across seeds and days: never used, rarely used
  python3 Util/analytics.py nightly [--out DIR] [--days 14]        # the same as a markdown section (Util/nightly.sh appends it to summary.md) + ai_skill_use_summary.csv in DIR
  python3 Util/analytics.py delegates                                # docs/agents/metrics.csv by model and effort
  python3 Util/analytics.py check                                   # layout and schema of everything on disk (stdlib only; a fresh checkout has no data and passes)
"""
import csv, json, re, sys
from collections import defaultdict
from datetime import date, timedelta
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DATA = ROOT / "reports" / "analytics"
METRICS = ROOT / "docs" / "agents" / "metrics.csv"

MIN_HELD = 30     # unit-turns a skill must have been held before "never" or "rarely" means anything
RARE_RATE = 0.02  # casts per unit-turn held below this: rarely used
DAYS = 14

# table -> {field: type}; one JSON object per line, files named <table>.<tag>.jsonl
SCHEMAS = {
    "ai_skill_use": {"table": str, "v": int, "seed": int, "skill": str, "name": str, "held": int, "cast": int, "idle": int, "units": int},
}
METRIC_RESULTS = {"landed", "blocked", "dropped", "ok"}  # "ok": the early rows (before the column was landed/blocked/dropped)
DATE_RE = re.compile(r"^\d{4}-\d{2}-\d{2}$")
FILE_RE = re.compile(r"^([a-z_]+)\.([A-Za-z0-9_-]+)(?:\.([a-z]+))?\.jsonl$")  # <table>.<tag>[.<scenario>].jsonl; none: the open field
SCENARIO = "open"


def row_problems(table, r):
    """What is wrong with one row of `table`, as strings (empty: fine)."""
    sch = SCHEMAS[table]
    bad = [f"missing {k}" for k in sch if k not in r] + [f"unknown {k}" for k in r if k not in sch]
    for k, t in sch.items():
        if k in r and (type(r[k]) is not t):
            bad.append(f"{k} is not {t.__name__}")
    if bad:
        return bad
    if r["table"] != table:
        bad.append(f"table is {r['table']}")
    if table == "ai_skill_use":
        if min(r["held"], r["cast"], r["idle"], r["units"]) < 0:
            bad.append("negative count")
        if r["idle"] > r["held"]:
            bad.append("idle exceeds held")
        if r["units"] > r["held"]:
            bad.append("units exceeds held")
    return bad


def day_dirs(days=None):
    if not DATA.is_dir():
        return []
    out = sorted(d for d in DATA.iterdir() if d.is_dir() and DATE_RE.match(d.name))
    if days:
        cut = (date.today() - timedelta(days=days)).isoformat()
        out = [d for d in out if d.name >= cut]
    return out


def load(table, days=None):
    """Every row of `table` in the newest `days` days of folders, each with its day (and scenario, from the file name) added."""
    rows = []
    for d in day_dirs(days):
        for f in sorted(d.glob(f"{table}.*.jsonl")):
            m = FILE_RE.match(f.name)
            for line in f.read_text().splitlines():
                if line.strip():
                    r = json.loads(line)
                    r["day"] = d.name
                    r["scenario"] = (m.group(3) if m else None) or SCENARIO
                    rows.append(r)
    return rows


def aggregate_skill_use(rows):
    """skill id -> totals over every row, with the seeds and days it was seen in."""
    out = {}
    for r in rows:
        a = out.setdefault(r["skill"], {"skill": r["skill"], "name": r["name"], "held": 0, "cast": 0, "idle": 0, "units": 0, "seeds": set(), "days": set()})
        for k in ("held", "cast", "idle", "units"):
            a[k] += r[k]
        a["seeds"].add((r["day"], r["seed"]))
        a["days"].add(r["day"])
    for a in out.values():
        a["rate"] = a["cast"] / a["held"] if a["held"] else 0.0
    return out


def by_scenario(rows):
    """scenario -> skill id -> totals (as aggregate_skill_use), for the per-scenario view."""
    sc = defaultdict(list)
    for r in rows:
        sc[r.get("scenario", SCENARIO)].append(r)
    return {k: aggregate_skill_use(v) for k, v in sorted(sc.items())}


def classify(agg, min_held=MIN_HELD, rare=RARE_RATE):
    """(never, rare, ok) lists of aggregates: never = held often, cast never; rare = cast rate under `rare`."""
    never, rarely, ok = [], [], []
    for a in sorted(agg.values(), key=lambda a: (-a["held"], a["skill"])):
        if a["held"] < min_held:
            continue
        (never if a["cast"] == 0 else rarely if a["rate"] < rare else ok).append(a)
    return never, rarely, ok


def skill_table(items):
    lines = ["| skill | held | cast | rate | units | seeds |", "|---|---:|---:|---:|---:|---:|"]
    for a in items:
        lines.append(f"| {a['name']} (`{a['skill']}`) | {a['held']} | {a['cast']} | {a['rate']:.1%} | {a['units']} | {len(a['seeds'])} |")
    return lines


def skill_use_md(days=DAYS, min_held=MIN_HELD, rare=RARE_RATE):
    rows = load("ai_skill_use", days)
    if not rows:
        return ["## AI skill use", "", "no `ai_skill_use` rows in reports/analytics (Tests/sims/skill_use.gd writes them)."], {}
    agg = aggregate_skill_use(rows)
    never, rarely, ok = classify(agg, min_held, rare)
    per = by_scenario(rows)
    seeds = {s for a in agg.values() for s in a["seeds"]}
    out = ["## AI skill use", "",
           f"{len(agg)} skills held by the AI over {len(seeds)} seeds, {len({r['day'] for r in rows})} days (last {days}); \"held\" = unit-turns on the bar, rate = casts / held. Flags need {min_held}+ held, counted over every scenario ({', '.join(per)}): a skill is never used only if it is cast in none of the scenarios where it is held.",
           "", f"**Never used** ({len(never)}): held often, cast never in any scenario.", ""]
    out += skill_table(never) if never else ["none"]
    out += ["", f"**Rarely used** ({len(rarely)}): under {rare:.0%} of held turns.", ""]
    out += skill_table(rarely) if rarely else ["none"]
    if len(per) > 1:
        out += ["", "**Per scenario** (held skills cast at least once / held 30+ never cast):", "", "| scenario | skills held | cast | never (held 30+) | rows |", "|---|---:|---:|---|---:|"]
        for sc, a in per.items():
            nv, _, _ = classify(a, min_held, rare)
            out.append(f"| {sc} | {len(a)} | {sum(1 for x in a.values() if x['cast'])} | {', '.join(x['name'] for x in nv) or 'none'} | {sum(1 for r in rows if r['scenario'] == sc)} |")
        out += ["", "Cast in a scenario that is not `open` only (what the maps unlocked): " + (", ".join(sorted(agg[k]["name"] for k in agg if agg[k]["cast"] and not per.get(SCENARIO, {}).get(k, {"cast": 0})["cast"])) or "none") + "."]
    out += ["", f"Used fine: {len(ok)}; held under {min_held} unit-turns (too few to judge): {sum(1 for a in agg.values() if a['held'] < min_held)}."]
    return out, agg


def write_summary_csv(agg, path, rows=()):
    with open(path, "w", newline="") as f:
        w = csv.writer(f)
        w.writerow(["scenario", "skill", "name", "held", "cast", "idle", "units", "seeds", "days", "rate"])
        for sc, a_ in [("all", agg)] + list(by_scenario(rows).items() if rows else []):
            for a in sorted(a_.values(), key=lambda a: (a["rate"], -a["held"])):
                w.writerow([sc, a["skill"], a["name"], a["held"], a["cast"], a["idle"], a["units"], len(a["seeds"]), len(a["days"]), f"{a['rate']:.4f}"])


def read_metrics():
    if not METRICS.is_file():
        return []
    lines = [l for l in METRICS.read_text().splitlines() if l.strip() and not l.startswith("#")]
    return list(csv.DictReader(lines))


def delegates_md():
    rows = read_metrics()
    if not rows:
        return ["## Delegate metrics", "", "no docs/agents/metrics.csv rows."]
    g = defaultdict(list)
    for r in rows:
        g[(r["model"], r["effort"])].append(r)
    out = ["## Delegate metrics", "", f"{len(rows)} delegates (docs/agents/metrics.csv).", "",
           "| model | effort | n | landed | mean tokens | mean minutes |", "|---|---|---:|---:|---:|---:|"]
    for (m, e), rs in sorted(g.items()):
        out.append(f"| {m} | {e} | {len(rs)} | {sum(r['result'] in ('landed', 'ok') for r in rs)} | {sum(int(r['subagent_tokens']) for r in rs) // len(rs)} | {sum(int(r['duration_ms']) for r in rs) / len(rs) / 60000:.1f} |")
    return out


def check():
    bad = []
    # the rules themselves, on a made-up table: a mutation here fails this
    mk = lambda **kw: dict({"table": "ai_skill_use", "v": 1, "seed": 0, "skill": "a", "name": "A", "held": 40, "cast": 0, "idle": 40, "units": 4, "day": "2026-01-01"}, **kw)
    rows = [mk(), mk(seed=1, skill="b", cast=5, idle=35), mk(seed=2, skill="c", cast=1, idle=39, held=100), mk(skill="d", held=5, idle=5),
            mk(seed=3, cast=0)]
    never, rarely, ok = (set(a["skill"] for a in x) for x in classify(aggregate_skill_use(rows)))
    if (never, rarely, ok) != ({"a"}, {"c"}, {"b"}):
        bad.append(f"classify: never {never} rare {rarely} ok {ok}")
    two = by_scenario([mk(skill="a", cast=0), mk(skill="a", cast=3, scenario="choke")])  # held in two scenarios, cast in one: not never overall
    flat = aggregate_skill_use([mk(skill="a", cast=0), mk(skill="a", cast=3, scenario="choke")])
    if set(two) != {"open", "choke"} or two["open"]["a"]["cast"] != 0 or classify(flat)[0]:
        bad.append(f"scenarios: per {({k: v['a']['cast'] for k, v in two.items()})} never {[a['skill'] for a in classify(flat)[0]]}")
    if not (FILE_RE.match("ai_skill_use.nightly.choke.jsonl") and FILE_RE.match("ai_skill_use.local.jsonl") and not FILE_RE.match("ai_skill_use.a.b.c.jsonl")):
        bad.append("FILE_RE scenario names")
    raw = lambda **kw: {k: v for k, v in mk(**kw).items() if k not in ("day", "scenario")}  # a row as the sim writes it
    for what, r in (("idle over held", raw(idle=99)), ("units over held", raw(units=99)), ("negative", raw(cast=-1)), ("extra field", {**raw(), "extra": 1}),
                    ("float count", raw(held=40.0)), ("wrong table", raw(table="x"))):
        if not row_problems("ai_skill_use", r):
            bad.append(f"row_problems accepts a bad row ({what})")
    if row_problems("ai_skill_use", raw()):
        bad.append("row_problems rejects a good row")
    # what is on disk
    if DATA.is_dir():
        for d in sorted(DATA.iterdir()):
            if not d.is_dir():
                continue
            if not DATE_RE.match(d.name):
                bad.append(f"{d.relative_to(ROOT)}: folder is not a date")
                continue
            for f in sorted(d.iterdir()):
                if f.suffix == ".csv":
                    continue
                m = FILE_RE.match(f.name)
                if not m or m.group(1) not in SCHEMAS:
                    bad.append(f"{f.relative_to(ROOT)}: not <table>.<tag>.jsonl of a known table")
                    continue
                for i, line in enumerate(f.read_text().splitlines(), 1):
                    if not line.strip():
                        continue
                    try:
                        r = json.loads(line)
                    except ValueError:
                        bad.append(f"{f.relative_to(ROOT)}:{i}: not JSON")
                        continue
                    bad += [f"{f.relative_to(ROOT)}:{i}: {p}" for p in row_problems(m.group(1), r)]
    for i, r in enumerate(read_metrics(), 1):
        try:
            date.fromisoformat(r["date"])
            [int(r[k]) for k in ("subagent_tokens", "tool_uses", "duration_ms")]
            assert r["result"] in METRIC_RESULTS
        except (ValueError, KeyError, AssertionError, TypeError):
            bad.append(f"docs/agents/metrics.csv row {i}: {r}")
    for b in bad[:30]:
        print("analytics:", b)
    print("analytics check", "FAILED" if bad else "ok")
    return 1 if bad else 0


def main(argv):
    def opt(name, default, cast=int):
        return cast(argv[argv.index(name) + 1]) if name in argv else default
    cmd = argv[0] if argv else ""
    if cmd == "check":
        return check()
    if cmd == "skill-use":
        print("\n".join(skill_use_md(opt("--days", DAYS), opt("--min-held", MIN_HELD))[0]))
    elif cmd == "nightly":
        md, agg = skill_use_md(opt("--days", DAYS))
        if agg and "--out" in argv:
            out = Path(opt("--out", "", str))
            out.mkdir(parents=True, exist_ok=True)
            write_summary_csv(agg, out / "ai_skill_use_summary.csv", load("ai_skill_use", opt("--days", DAYS)))
        print("\n".join(md + [""] + delegates_md()))
    elif cmd == "delegates":
        print("\n".join(delegates_md()))
    else:
        print(__doc__)
        return 2
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
