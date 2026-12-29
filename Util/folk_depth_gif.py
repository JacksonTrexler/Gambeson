#!/usr/bin/env python3
"""Before / after GIF of the live tree's draw order by depth (docs/folk/tree.md "Draw order by depth").

    godot --headless --path . -s Util/folk_depth_capture.gd -- out=/tmp/depth job=u-wizard-classic-ai:invoke_coalesce_held ...
    python3 Util/folk_depth_gif.py /tmp/depth out.gif [scale] [--pairs tag1,tag2:...]

One row per job: before (the fixed order) and after side by side (a job captured after-only fills one cell; two jobs given as tag1+tag2 in
--rows show side by side, e.g. a braid near and far), each drawing held its own time (the tree's schedule), at scale (8) nearest-neighbour.
"""
import argparse
import json
import os

from PIL import Image, ImageDraw


def frames(d, tag, mode, n):
    return [Image.open(os.path.join(d, "%s_%s_%02d.png" % (tag, mode, i))).convert("RGBA") for i in range(n)]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("dir")
    ap.add_argument("out")
    ap.add_argument("scale", nargs="?", type=int, default=8)
    ap.add_argument("--rows", help="rows as cell+cell+...;cell+cell (a cell: tag/mode)")
    ap.add_argument("--labels", help="row labels, ;-separated")
    a = ap.parse_args()
    idx = json.load(open(os.path.join(a.dir, "index.json")))
    by = {(e["tag"], e["mode"]): e for e in idx}
    if a.rows:
        rows = [[tuple(c.split("/")) for c in r.split("+")] for r in a.rows.split(";")]
    else:
        tags = []
        for e in idx:
            if e["tag"] not in tags:
                tags.append(e["tag"])
        rows = [[(t, m) for m in ("before", "after") if (t, m) in by] for t in tags]
    labels = a.labels.split(";") if a.labels else [" | ".join("%s %s" % (t.replace("-ai", ""), m) for t, m in r) for r in rows]
    sc = a.scale
    cw = 32 * sc + 8 * sc  # the cell and the pad either side the tree may draw into (items past the cell)
    ch = 32 * sc
    lab = 14
    cols = max(len(r) for r in rows)
    W = cols * (cw + 8) + 8
    H = len(rows) * (ch + lab + 8) + 8
    # a common timeline: every cell's drawing at each time step of 1/24 s
    step = 1.0 / 24.0
    seqs = {}
    total = 0.0
    for r in rows:
        for c in r:
            e = by[c]
            seqs[c] = (frames(a.dir, c[0], c[1], e["n"]), e["durs"])
            total = max(total, sum(e["durs"]))
    total = max(total, 0.5)
    out = []
    durs = []
    t = 0.0
    last = None
    while t < total - 1e-6:
        img = Image.new("RGBA", (W, H), (52, 52, 64, 255))
        dr = ImageDraw.Draw(img)
        key = []
        for j, r in enumerate(rows):
            y = 8 + j * (ch + lab + 8)
            dr.text((8, y), labels[j] if j < len(labels) else "", fill=(225, 225, 225, 255))
            for i, c in enumerate(r):
                fs, ds = seqs[c]
                L = sum(ds)
                tt = t % L if L > 0 else 0
                k = 0
                acc = 0.0
                while k < len(ds) - 1 and acc + ds[k] <= tt:
                    acc += ds[k]
                    k += 1
                key.append(k)
                x = 8 + i * (cw + 8)
                bg = Image.new("RGBA", (cw, ch), (70, 70, 84, 255))
                bg.alpha_composite(fs[k].resize((32 * sc, 32 * sc), Image.NEAREST), (4 * sc, 0))
                img.paste(bg, (x, y + lab))
        if key == last and durs:
            durs[-1] += step
        else:
            out.append(img.convert("P", palette=Image.ADAPTIVE, colors=255))
            durs.append(step)
            last = key
        t += step
    out[0].save(a.out, save_all=True, append_images=out[1:], duration=[max(20, int(round(d * 1000))) for d in durs], loop=0, disposal=2)


if __name__ == "__main__":
    main()
