#!/usr/bin/env python3
"""One static report.html from stat buckets (Tuning/meta.json, user://stats/*.json): Chart.js from cdnjs, no server.
  python3 Util/stats_report.py --out DIR [--meta Tuning/meta.json] [--stats-dir ~/Library/Application Support/Godot/app_userdata/Gambeson/stats] [--timing FILE]
Rows are "kind:id" -> counters in Scripts/Stats.gd order. Sim meta has no scenario rows (only player games do); the chart says so."""
import argparse, glob, html, json, os, sys

CHART_JS = "https://cdnjs.cloudflare.com/ajax/libs/Chart.js/4.4.1/chart.umd.min.js"
USES, HITS, DAMAGE, KILLS, TAKEN, DEATHS, FIELDED, WINS, LOSSES = range(9)
EXTRA = 24
ASSISTS, HEALED, MITIGATED, SURVIVED, TURNS = range(EXTRA, EXTRA + 5)
TOP = 15


def g(r, i):
    return r[i] if i < len(r) else 0


def load(paths):
    games, rows = 0, {}
    for p in paths:
        try:
            d = json.load(open(p))
        except (OSError, ValueError):
            continue
        games += int(d.get("games", 0))
        for k, a in d.get("rows", {}).items():
            r = rows.setdefault(k, [0] * (EXTRA + 5))
            for i, v in enumerate(a[: len(r)]):
                r[i] += int(v)
    return games, rows


def kind(rows, k):
    return {key.split(":", 1)[1]: r for key, r in rows.items() if key.startswith(k + ":")}


def rate(r):
    n = g(r, WINS) + g(r, LOSSES)
    return 100.0 * g(r, WINS) / n if n else None


def rates(rows, k, min_games=1):
    out = [(n, rate(r), g(r, WINS) + g(r, LOSSES)) for n, r in kind(rows, k).items()]
    out = [o for o in out if o[1] is not None and o[2] >= min_games]
    return sorted(out, key=lambda o: -o[1])[:TOP]


def build(games, rows, timing=""):
    charts = []

    def bar(cid, title, labels, series, note=""):
        charts.append(dict(id=cid, title=title, labels=labels, series=series, note=note))

    for k in ("skill", "role", "scenario"):
        rs = rates(rows, k)
        note = "" if rs else "no %s rows in this data (scenario rows come from played games, not the sim meta)" % k
        bar("wr_" + k, "Win rate per %s (%%)" % k, [o[0] for o in rs], [("win %", [round(o[1], 1) for o in rs])], note)
    roles = kind(rows, "role")
    names = sorted(roles)
    bar("output", "Damage and healing per role", names,
        [("damage", [g(roles[n], DAMAGE) for n in names]), ("healed", [g(roles[n], HEALED) for n in names]),
         ("mitigated", [g(roles[n], MITIGATED) for n in names])])
    sv = [n for n in names if g(roles[n], FIELDED) > 0]
    bar("survival", "Survivability per role", sv,
        [("survived fights %", [round(100.0 * g(roles[n], SURVIVED) / g(roles[n], FIELDED), 1) for n in sv]),
         ("avg turns lived", [round(g(roles[n], TURNS) / g(roles[n], FIELDED), 2) for n in sv])])
    body = "".join(
        '<section><h2>%s</h2><canvas id="%s" height="120"></canvas><p class="note">%s</p></section>'
        % (html.escape(c["title"]), c["id"], html.escape(c["note"])) for c in charts)
    tm = "<pre>%s</pre>" % html.escape(timing) if timing else ""
    data = json.dumps(charts).replace("</", "<\\/")
    return f"""<!doctype html><html><head><meta charset="utf-8"><title>Gambeson stats report</title>
<style>body{{font:15px system-ui;max-width:900px;margin:2em auto;padding:0 1em}}.note{{color:#888}}</style>
<script src="{CHART_JS}"></script></head><body><h1>Gambeson stats report</h1><p>{games} games, {len(rows)} rows.</p>{tm}{body}
<script>const C={data};for(const c of C){{new Chart(document.getElementById(c.id),{{type:'bar',data:{{labels:c.labels,datasets:c.series.map(s=>({{label:s[0],data:s[1]}}))}}}});}}</script>
</body></html>"""


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", required=True)
    ap.add_argument("--meta", default="Tuning/meta.json")
    ap.add_argument("--stats-dir", default=os.path.expanduser("~/Library/Application Support/Godot/app_userdata/Gambeson/stats"))
    ap.add_argument("--timing", default="", help="text file shown at the top")
    ap.add_argument("--extra", action="append", default=[], help="more bucket json (e.g. this night's meta sim output); repeatable")
    a = ap.parse_args()
    paths = ([a.meta] if a.meta and os.path.exists(a.meta) else []) + sorted(glob.glob(os.path.join(a.stats_dir, "*.json"))) + [e for e in a.extra if os.path.exists(e)]
    seen = set()
    paths = [p for p in paths if not (os.path.realpath(p) in seen or seen.add(os.path.realpath(p)))]
    if not paths:
        sys.exit("no stat files")
    games, rows = load(paths)
    timing = open(a.timing).read() if a.timing and os.path.exists(a.timing) else ""
    os.makedirs(a.out, exist_ok=True)
    with open(os.path.join(a.out, "report.html"), "w") as f:
        f.write(build(games, rows, timing))
    print("%s/report.html: %d games from %d files" % (a.out, games, len(paths)))
    if not games:
        print("WARNING: 0 games: meta sim output empty or missing and no played games (check meta.log)")


if __name__ == "__main__":
    main()
