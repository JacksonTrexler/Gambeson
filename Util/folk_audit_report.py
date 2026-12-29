#!/usr/bin/env python3
"""The live tree audit's report (docs/folk/audit.md; Util/folk_audit.gd runs the audit, Util/folk_audit_run.gd writes it).

    python3 Util/folk_audit_report.py <audit dir> [--before <before dir>] [--md out.md] [--sheet out.png] [--title words]

Reads <audit dir>/audit.json and its worst_NN.png / worst_NN_marks.png, writes a ranked Markdown report (counts by kind, before and after
when --before is given, the figures and animations with the most flags, the worst drawings) and a contact sheet of the worst drawings
at 4x: each drawing, then the same with the flagged pixels marked (red: face covered, amber: a held item or hand hidden, magenta: energy
on the face).
"""
import argparse
import json
import os
import sys

from PIL import Image, ImageDraw

KINDS = ["face_cover", "held_hidden", "detached", "outside", "energy_face", "hair_lost", "order_flip"]
WORDS = {
    "face_cover": "face anchors covered (item, energy, hand, or hair past the fringe)",
    "held_hidden": "held item or hand in front hidden (body, beard, hair, robe)",
    "detached": "detached parts",
    "outside": "parts outside the cell",
    "energy_face": "energy stamp on the face",
    "hair_lost": "hair lost on one side (braid, back strands)",
    "order_flip": "draw-order flicker between drawings",
}


def load(d):
    with open(os.path.join(d, "audit.json")) as f:
        return json.load(f)


def top_groups(by, n=15):
    per = {}
    for k, v in by.items():
        fig, anim, kind = k.split("|")
        per.setdefault((fig, anim), {}).setdefault(kind, 0)
        per[(fig, anim)][kind] += v
    rows = sorted(per.items(), key=lambda kv: -sum(kv[1].values()))
    return rows[:n]


def report(A, B, title):
    out = ["# %s ??" % title, ""]
    out.append("Live tree layering audit (Util/folk_audit.gd, docs/folk/audit.md): %d figures, %d drawings (every animation of each "
               "figure's style at the tree's own drawings)." % (A.get("figure_count", 0), A["drawings"]))
    out.append("")
    if B:
        out.append("| kind | before | after |")
        out.append("|---|---|---|")
        for k in KINDS:
            out.append("| %s | %d | %d |" % (WORDS[k], B["counts"].get(k, 0), A["counts"].get(k, 0)))
        out.append("| drawings | %d | %d |" % (B["drawings"], A["drawings"]))
    else:
        out.append("| kind | flagged drawings |")
        out.append("|---|---|")
        for k in KINDS:
            out.append("| %s | %d |" % (WORDS[k], A["counts"].get(k, 0)))
    out.append("")
    out.append("## Most flagged animations")
    out.append("")
    out.append("| figure | animation | flags |")
    out.append("|---|---|---|")
    for (fig, anim), ks in top_groups(A["by"]):
        out.append("| %s | %s | %s |" % (fig, anim, ", ".join("%s %d" % (k, v) for k, v in sorted(ks.items()))))
    out.append("")
    out.append("## Worst drawings (ranked by score; the contact sheet in this order)")
    out.append("")
    out.append("| # | figure | animation | drawing (key.step) | score | kinds | detail |")
    out.append("|---|---|---|---|---|---|---|")
    for i, w in enumerate(A["worst"]):
        det = []
        if w.get("face_cover", 0) > 0:
            det.append("face %.0f%%" % (100 * w["face_cover"]))
        if w.get("held_hidden", 0) > 0:
            det.append("%s %.0f%% hidden" % (w.get("held_what", ""), 100 * w["held_hidden"]))
        if w.get("flip_pairs"):
            det.append("flips " + " ".join(w["flip_pairs"]))
        out.append("| %d | %s | %s | %d (%d.%d) | %.2f | %s | %s |" % (i + 1, w["fig"], w["anim"], w["i"], w["key"], w["step"], w["score"],
                                                                    " ".join(w["flags"]), "; ".join(det)))
    out.append("")
    return "\n".join(out)


def sheet(d, A, path, scale=4, cols=6):
    W = A["worst"]
    n = len(W)
    if n == 0:
        Image.new("RGBA", (64, 64), (40, 40, 48, 255)).save(path)
        return
    tw = 32 * scale * 2 + 6
    th = 32 * scale + 22
    rows = (n + cols - 1) // cols
    img = Image.new("RGBA", (cols * (tw + 8) + 8, rows * (th + 8) + 8), (40, 40, 48, 255))
    dr = ImageDraw.Draw(img)
    for i, w in enumerate(W):
        x = 8 + (i % cols) * (tw + 8)
        y = 8 + (i // cols) * (th + 8)
        im = Image.open(os.path.join(d, "worst_%02d.png" % i)).convert("RGBA")
        mk = Image.open(os.path.join(d, "worst_%02d_marks.png" % i)).convert("RGBA")
        big = im.resize((32 * scale, 32 * scale), Image.NEAREST)
        bg = Image.new("RGBA", big.size, (70, 70, 82, 255))
        bg.alpha_composite(big)
        img.paste(bg, (x, y))
        marked = im.copy()
        dim = Image.new("RGBA", im.size, (0, 0, 0, 0))
        for yy in range(32):
            for xx in range(32):
                p = im.getpixel((xx, yy))
                if p[3]:
                    dim.putpixel((xx, yy), (p[0] // 2, p[1] // 2, p[2] // 2, 255))
                m = mk.getpixel((xx, yy))
                if m[3]:
                    dim.putpixel((xx, yy), m)
        b2 = dim.resize((32 * scale, 32 * scale), Image.NEAREST)
        bg2 = Image.new("RGBA", b2.size, (70, 70, 82, 255))
        bg2.alpha_composite(b2)
        img.paste(bg2, (x + 32 * scale + 6, y))
        label = "%d %s %s#%d" % (i + 1, w["fig"].replace("-ai", "")[:16], w["anim"][:14], w["i"])
        dr.text((x, y + 32 * scale + 2), label, fill=(230, 230, 230, 255))
        dr.text((x, y + 32 * scale + 11), " ".join(k.split("_")[0] for k in w["flags"])[:40], fill=(255, 190, 120, 255))
    img.save(path)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("dir")
    ap.add_argument("--before")
    ap.add_argument("--md")
    ap.add_argument("--sheet")
    ap.add_argument("--title", default="Folk live tree audit")
    a = ap.parse_args()
    A = load(a.dir)
    B = load(a.before) if a.before else None
    md = report(A, B, a.title)
    if a.md:
        with open(a.md, "w") as f:
            f.write(md)
    else:
        sys.stdout.write(md)
    if a.sheet:
        sheet(a.dir, A, a.sheet)


if __name__ == "__main__":
    main()
