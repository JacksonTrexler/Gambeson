#!/usr/bin/env python3
"""Bioforge's Cut tab, the file side (docs/plans/bio-cut.md). The tool itself is GDScript (Scripts/Forge/CutOps.gd; `god build cut --say ...`);
this checks what it wrote with the same rules `uv.py check` and `parts.py check` hold the project's parts to, for a --to dir laid out like the
project (Assets/uv/parts/<rig>/, Assets/uv/pieces/<rig>/, Assets/parts/weapon/), before it is laid over the project.

  python3 Util/biocut.py check <dir>      # every part under dir: tones declared, alpha 0/255, a joint, slot texels, weapon canvas and grip
  python3 Util/biocut.py sheet <dir> <out.png> [--source <png>] [--scale 4]   # the parts at 1x and 4x (and the source beside them)
"""
import argparse, glob, json, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from PIL import Image
import parts, rig, uv


def found(d):
    """[(kind, png)] under d: ridden parts, pieces, held parts."""
    out = []
    for kind, pat in (("ride", "Assets/uv/parts/*/*-ai.png"), ("piece", "Assets/uv/pieces/*/*-ai.png"), ("held", "Assets/parts/weapon/*-ai.png")):
        out += [(kind, p) for p in sorted(glob.glob(os.path.join(d, pat)))]
    return out


def check(d, rep):
    spec = parts.table("spec")
    bodies, wc = parts.table("bodies"), parts.table("weapons")
    n = 0
    for kind, png in found(d):
        side_p = os.path.splitext(png)[0] + ".json"
        if not os.path.exists(side_p):
            rep.err(png, "no sidecar")
            continue
        side = json.load(open(side_p))
        n += 1
        if kind == "ride":
            rig.check_ridden(rep, png, side)
            uv.check_tones(rep, png, side, spec)
            if side.get("slot") == "helmet" and side.get("covers") not in ("none", "hair", "full"):
                rep.err(png, "a helmet says what it covers")
        elif kind == "piece":
            rig.check_piece(rep, png, side)
            uv.check_tones(rep, png, side, spec)
        else:
            old = parts.ROOT
            parts.ROOT = d  # the .tres names res:// paths as if d were the project (a staging copy)
            try:
                parts.check_part(png, rep, spec, bodies, wc, None)
            finally:
                parts.ROOT = old
        if not side.get("title", "").endswith("??"):
            rep.err(png, "an AI's title ends with ' ??'")
        if not side.get("pose") and not os.path.exists(os.path.splitext(png)[0] + ".tres"):
            rep.err(png, "no .tres (the Tavern lists SpritePart .tres files)")
    return n


def cmd_check(a):
    rep = parts.Report()
    n = check(a.dir, rep)
    for w in rep.warns:
        print("warn ", w)
    for e in rep.errors:
        print("error", e)
    print("biocut check: %d parts, %d errors" % (n, len(rep.errors)))
    sys.exit(1 if rep.errors or not n else 0)


def cmd_sheet(a):
    imgs = []
    if a.source:
        imgs.append(Image.open(a.source).convert("RGBA"))
    imgs += [Image.open(p).convert("RGBA") for _, p in found(a.dir) if "-ne-" not in os.path.basename(p)]
    s, gap = a.scale, 4
    w1 = sum(i.width for i in imgs) + gap * (len(imgs) + 1)
    h1 = max(i.height for i in imgs)
    out = Image.new("RGBA", (max(w1, sum(i.width * s for i in imgs) + gap * (len(imgs) + 1)), h1 + gap * 3 + h1 * s), uv.GROUND)
    x = gap
    for i in imgs:
        out.alpha_composite(i, (x, gap))
        x += i.width + gap
    x = gap
    for i in imgs:
        out.alpha_composite(i.resize((i.width * s, i.height * s), Image.NEAREST), (x, h1 + gap * 2))
        x += i.width * s + gap
    out.save(a.out)
    print("wrote", a.out)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sp = ap.add_subparsers(dest="cmd", required=True)
    c = sp.add_parser("check")
    c.add_argument("dir")
    c.set_defaults(fn=cmd_check)
    s = sp.add_parser("sheet")
    s.add_argument("dir")
    s.add_argument("out")
    s.add_argument("--source")
    s.add_argument("--scale", type=int, default=4)
    s.set_defaults(fn=cmd_sheet)
    a = ap.parse_args()
    a.fn(a)


if __name__ == "__main__":
    main()
