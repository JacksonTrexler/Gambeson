#!/usr/bin/env python3
"""Measured style weights (docs/sprite-components.md section 11, the user 2026-12-16: "how long are arms for normal units? how busy is the
palette? total pixel number of left leg in high rated leg sprites?"). Measures the user's own hand-made sprites, writes the table and the
distribution to docs/plans/sprite-metrics.md, and scores any sprite by how far it sits from that distribution, weighted by its sprite tags
(Assets/parts/sprite_tags.json: messy weighs every metric up, formal drops the shoulder and symmetry ones).

  python3 Util/sprite_metrics.py write                  # measure the references, write docs/plans/sprite-metrics.md
  python3 Util/sprite_metrics.py score <png...> [--tags messy ...]   # distance from the references (0 = the median on every metric)
  python3 Util/sprite_metrics.py report                 # score the AI parts and UV figures (parts.py check prints it; never fails)
  python3 Util/sprite_metrics.py check                  # every reference measures, and the doc is current

The references: Units/Journeyer.png, WanderingDuelist.png, OlentArcher.png and Assets/sorted/*/unit-*.png (read only). A sprite 14 px
tall or more is a figure, else a head; each kind has its own distribution, and a name with "olent" carries the olent tag (the user's
word for those sprites). The landmarks are heuristics on the silhouette, good enough to compare like with like:
  neck: the narrowest row of the body's core run (the run through the centre column) in the top 45%; the head is above it.
  crotch: the top of the rows, from the feet up, with two or more runs inside the hip span (the core run at 60% height, 2 px slack);
    legs are below it, left and right of the gap (a robe to the ground has no legs).
  arms: pixels between neck and crotch more than 1 px outside the torso (the core run midway): the longer side; length in rows, width
    the median per row (held weapons count too).
Plain python3 plus PIL.
"""
import argparse, glob, os, statistics, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from tres import ROOT, die, rel
from PIL import Image
import parts
from recolor import families

REFS = ["Units/Journeyer.png", "Units/WanderingDuelist.png", "Units/OlentArcher.png"]
DOC = "docs/plans/sprite-metrics.md"
FIGURE_H = 14
# metric -> the sprite-tag rule that weighs it (parts.rule_weight); unlisted metrics use their own name
RULE = {"shoulder_flat": "soft_shoulders", "eye_gap": "symmetry"}
FIGURE = ["height", "width", "head_h", "head_w", "arm_len", "arm_w", "leg_l", "leg_r", "colours", "families", "tone_step", "lone",
          "shoulder_flat", "eye_gap"]
HEAD = ["height", "width", "colours", "families", "tone_step", "lone", "eye_gap"]
SLOT = {"head": ["width", "colours", "families", "tone_step", "lone", "eye_gap"], "torso": ["colours", "families", "tone_step", "lone",
        "shoulder_flat"], "arm": ["colours", "tone_step", "lone"], "leg": ["colours", "tone_step", "lone"]}


def refs():
    out = [os.path.join(ROOT, p) for p in REFS]
    return out + sorted(glob.glob(os.path.join(ROOT, "Assets/sorted/*/unit-*.png")))


def tags_of(path):
    return ["olent"] if "olent" in os.path.basename(path).lower() else []


def runs(xs):
    """Sorted xs -> their contiguous runs."""
    out = []
    for x in xs:
        if out and x == out[-1][-1] + 1:
            out[-1].append(x)
        else:
            out.append([x])
    return out


def core(row, cx):
    """The contiguous run of xs through cx (or the nearest to it)."""
    if not row:
        return None
    return min(runs(row), key=lambda r: 0 if r[0] <= cx <= r[-1] else min(abs(r[0] - cx), abs(r[-1] - cx)))


def measure(img):
    """The metrics of one sprite: a dict, None where a landmark isn't found."""
    img = img.convert("RGBA")
    bb = img.getbbox()
    if not bb:
        return None
    img = img.crop(bb)
    w, h = img.size
    px = img.load()
    opaque = {(x, y) for y in range(h) for x in range(w) if px[x, y][3]}
    rows = {y: sorted(x for x, yy in opaque if yy == y) for y in range(h)}
    cx = round(statistics.median(x for x, _ in opaque))
    m = {"kind": "figure" if h >= FIGURE_H else "head", "height": h, "width": w}
    fams = families(img, 5, set())[0]
    m["colours"] = len({px[x, y][:3] for x, y in opaque})
    m["families"] = len(fams)
    m["palette"] = " ".join("%s %d" % (f["role"], len(f["tones"])) for f in fams)
    steps = [parts.value(b) - parts.value(a) for f in fams for a, b in zip(f["tones"], f["tones"][1:])]
    m["tone_step"] = round(statistics.median(steps), 3) if steps else None
    m["lone"] = sum(1 for x, y in opaque if not any((x + dx, y + dy) in opaque for dx in (-1, 0, 1) for dy in (-1, 0, 1) if dx or dy))
    widths = {y: len(core(rows[y], cx) or []) for y in range(h)}
    head_rows = range(0, h) if m["kind"] == "head" else range(0, max(1, int(h * 0.45)))
    neck = None
    if m["kind"] == "figure":
        cand = [y for y in head_rows if y >= 3 and widths[y]]
        neck = min(cand, key=lambda y: (widths[y], -y)) if cand else None
        if neck is not None:
            m["head_h"] = neck
            m["head_w"] = max(widths[y] for y in range(neck)) if neck else None
    crotch = None
    if m["kind"] == "figure" and neck is not None:
        hip = core(rows[int(h * 0.6)], cx) or [cx, cx]
        lo, hi = hip[0] - 2, hip[-1] + 2

        def legs_at(y):  # runs inside the hip span (2 px slack): two or more is a row of separate legs
            xs = [x for x in rows[y] if lo <= x <= hi]
            return [r for r in runs(xs)] if xs else []

        y = next((y for y in range(h - 1, h - 4, -1) if len(legs_at(y)) >= 2), None)
        if y is not None:
            while y - 1 > neck and len(legs_at(y - 1)) >= 2:
                y -= 1
            crotch = y
            m["leg_rows"] = h - crotch  # rows from the crotch to the feet (folk_qa LEGS_SHORT)
            r = legs_at(crotch)
            gap = (r[0][-1] + r[1][0]) / 2
            legs = [(x, yy) for x, yy in opaque if yy >= crotch and lo <= x <= hi]
            m["leg_l"] = sum(1 for x, _ in legs if x < gap)
            m["leg_r"] = sum(1 for x, _ in legs if x > gap)
            t = core(rows[(neck + crotch) // 2], cx) or [cx, cx]
            arm = {"l": {}, "r": {}}
            for x, yy in opaque:
                if neck < yy < crotch:
                    if x < t[0] - 1:
                        arm["l"][yy] = arm["l"].get(yy, 0) + 1
                    elif x > t[-1] + 1:
                        arm["r"][yy] = arm["r"].get(yy, 0) + 1
            sides = [a for a in arm.values() if a]
            if sides:
                longest = max(sides, key=lambda a: (max(a) - min(a), sum(a.values())))
                m["arm_len"] = max(longest) - min(longest) + 1
                m["arm_w"] = statistics.median(longest.values())
    if neck is not None:
        m["shoulder_flat"] = parts.shoulder_run([(x, y) for x, y in opaque if y >= neck and y < (crotch or h)])
    m["eye_gap"] = eye_gap(px, opaque, rows, neck if neck is not None else h, cx)
    return m


def eye_gap(px, opaque, rows, neck, cx):
    """The columns between two eyes: the darkest or the brightest colour of the head, in exactly two spots either side of its centre."""
    head = [(x, y) for x, y in opaque if y < neck]
    if not head:
        return None
    cols = {px[x, y][:3] for x, y in head}
    for c in (min(cols, key=parts.value), max(cols, key=parts.value)):
        xs = sorted({x for x, y in head if px[x, y][:3] == c and y > 1})
        groups = []
        for x in xs:
            if groups and x <= groups[-1][-1] + 1:
                groups[-1].append(x)
            else:
                groups.append([x])
        if len(groups) == 2 and 2 <= groups[1][0] - groups[0][-1] <= 6:
            return groups[1][0] - groups[0][-1]
    return None


_DIST = {}


def distribution():
    """{kind: {metric: (median, lo, hi, n)}} over the references, and the rows measured."""
    if _DIST:
        return _DIST["d"], _DIST["rows"]
    rows = []
    for p in refs():
        m = measure(Image.open(p))
        if m:
            rows.append((p, m))
    d = {}
    for kind, ms in (("figure", FIGURE), ("head", HEAD)):
        d[kind] = {}
        for k in ms:
            vs = [m[k] for _, m in rows if m["kind"] == kind and m.get(k) is not None]
            if vs:
                d[kind][k] = (statistics.median(vs), min(vs), max(vs), len(vs))
    _DIST.update(d=d, rows=rows)
    return d, rows


def score(png, tags=(), metrics=None):
    """How far a sprite sits from the references: the weighted mean over metrics of |value - median| / half the range (so 1 is the edge
    of what the user drew), each weighted by parts.rule_weight(tags, its rule). 0 is the median everywhere. Returns (score, worst metric)."""
    img = png if isinstance(png, Image.Image) else Image.open(png)
    m = measure(img)
    if not m:
        return None, None
    d = distribution()[0][m["kind"]]
    total, wsum, worst = 0.0, 0.0, (0, None)
    for k in metrics or (FIGURE if m["kind"] == "figure" else HEAD):
        if m.get(k) is None or k not in d:
            continue
        med, lo, hi, _ = d[k]
        dev = abs(m[k] - med) / max((hi - lo) / 2, 1e-3 if isinstance(med, float) and med < 1 else 1)
        wt = parts.rule_weight(tags, RULE.get(k, k))
        total, wsum = total + wt * dev, wsum + wt
        worst = max(worst, (wt * dev, k), key=lambda t: t[0])
    return (round(total / wsum, 2) if wsum else None), worst[1]


# ---- the doc ----
COLS = ["height", "width", "head_h", "head_w", "arm_len", "arm_w", "leg_l", "leg_r", "colours", "families", "tone_step", "lone",
        "shoulder_flat", "eye_gap"]


def fmt(v):
    return "" if v is None else ("%g" % v if isinstance(v, float) else str(v))


def doc():
    d, rows = distribution()
    out = ["# Sprite metrics: the user's hand-made sprites, measured",
           "",
           "Written by `python3 Util/sprite_metrics.py write` (do not edit by hand; `check` holds it current). The weights an algorithmic",
           "generator and the checker score against (docs/sprite-components.md section 11). Heuristic landmarks: see the tool's docstring.",
           "Columns: height and width (bbox, px); head_h, head_w (above the neck); arm_len (rows), arm_w (px per row); leg_l, leg_r (pixels);",
           "colours (distinct), families (colour families: a role and its hues, `recolor.py sprite --list`), tone_step (median dV between",
           "a family's adjacent tones); lone (pixels with no neighbour); shoulder_flat (the longest flat shoulder run, neck aside,",
           "`parts.shoulder_run`); eye_gap (columns between the eyes).",
           ""]
    for kind, ms in (("figure", FIGURE), ("head", HEAD)):
        out += ["## Distribution: %ss" % kind, "", "| metric | median | min | max | n |", "|---|---|---|---|---|"]
        for k in ms:
            if k in d[kind]:
                med, lo, hi, n = d[kind][k]
                out.append("| %s | %s | %s | %s | %d |" % (k, fmt(med), fmt(lo), fmt(hi), n))
        out.append("")
    ol = [m for p, m in rows if m["kind"] == "figure" and tags_of(p)]
    if ol:
        out += ["## Olent figures (tag olent: formal + monster), medians", "", "| metric | median | n |", "|---|---|---|"]
        for k in FIGURE:
            vs = [m[k] for m in ol if m.get(k) is not None]
            if vs:
                out.append("| %s | %s | %d |" % (k, fmt(statistics.median(vs)), len(vs)))
        out.append("")
    out += ["## Per sprite", "", "| sprite | kind | " + " | ".join(COLS) + " | palette |", "|---" * (len(COLS) + 3) + "|"]
    for p, m in rows:
        out.append("| %s | %s | %s | %s |" % (rel(p).replace("Assets/sorted/", ""), m["kind"], " | ".join(fmt(m.get(k)) for k in COLS), m["palette"]))
    return "\n".join(out) + "\n"


def cmd_write(a):
    with open(os.path.join(ROOT, DOC), "w") as f:
        f.write(doc())
    print("wrote", DOC, "(%d sprites)" % len(distribution()[1]))


def cmd_score(a):
    for p in a.pngs:
        s, worst = score(p, a.tags or [])
        print("%-60s %s  (furthest: %s)" % (p, s, worst))


def report():
    """Scores for the AI parts (their slot's metrics) and the UV figures (frame 0, as a whole figure): rows of (score, who, worst)."""
    import uv
    out = []
    for png in parts.parts_in([]):
        side = parts.load_sidecar(png)
        slot = parts.LIMBS.get(side.get("slot"), side.get("slot"))
        if side.get("ai") and slot in SLOT and not side.get("pose"):
            s, worst = score(png, side.get("tags", []), SLOT[slot])
            if s is not None:
                out.append((s, rel(png), worst))
    for p in uv.figures():
        fig = uv.load(p)
        s, worst = score(uv.compose(fig)[0], fig.get("tags", []))
        if s is not None:
            out.append((s, rel(p), worst))
    return sorted(out, reverse=True)


def cmd_report(a):
    for s, who, worst in report():
        print("score %5.2f  %s (furthest: %s)" % (s, who, worst))


def cmd_check(a):
    errors = []
    for p in refs():
        try:
            if not measure(Image.open(p)):
                errors.append("%s: nothing opaque to measure" % rel(p))
        except Exception as e:  # a reference that can't be read is a broken reference
            errors.append("%s: %s" % (rel(p), e))
    path = os.path.join(ROOT, DOC)
    if not os.path.exists(path) or open(path).read() != doc():
        errors.append("%s is stale: python3 Util/sprite_metrics.py write" % DOC)
    for e in errors:
        print("ERROR", e)
    print("sprite_metrics.py check: %d references, %d errors" % (len(refs()), len(errors)))
    sys.exit(1 if errors else 0)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)
    sub.add_parser("write")
    s = sub.add_parser("score")
    s.add_argument("pngs", nargs="+")
    s.add_argument("--tags", nargs="*")
    sub.add_parser("report")
    sub.add_parser("check")
    a = ap.parse_args()
    {"write": cmd_write, "score": cmd_score, "report": cmd_report, "check": cmd_check}[a.cmd](a)


if __name__ == "__main__":
    main()
