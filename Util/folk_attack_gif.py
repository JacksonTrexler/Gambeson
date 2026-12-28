#!/usr/bin/env python3
"""GIFs of attack phases and combos from Util/folk_attack_capture.gd (docs/folk/combat.md "Attack phases"): each figure's sequence side by
side, each drawing held its real length of time (the shortest drawing among the figures sets the step). Usage:
python3 Util/folk_attack_gif.py /tmp/atk out.gif [zoom] [strip.png]"""
import json
import sys

from PIL import Image, ImageDraw

src, dst = sys.argv[1], sys.argv[2]
zoom = int(sys.argv[3]) if len(sys.argv) > 3 else 8
strip = sys.argv[4] if len(sys.argv) > 4 else None
BG = (38, 36, 44)
PH = {"in": (90, 140, 220), "strike": (230, 90, 70), "out": (110, 190, 120), "settle": (220, 200, 90), "": (70, 70, 80)}
index = json.load(open(src + "/index.json"))
names = list(index.keys())
# a common timeline: every figure's drawings at their own times, sampled at each change of any
ends = {}
for n in names:
    t = 0.0
    seq = []
    for path, dur, an, ph, sm, *_ in index[n]:
        seq.append((t, path, an, ph, sm))
        t += dur
    ends[n] = (seq, t)
total = max(e[1] for e in ends.values())
cuts = sorted({round(s[0], 4) for e in ends.values() for s in e[0]} | {round(total, 4)})
cell = Image.open(index[names[0]][0][0]).size
W, H = cell[0] * zoom, cell[1] * zoom
frames, durs = [], []
for ci in range(len(cuts) - 1):
    t0 = cuts[ci]
    img = Image.new("RGB", (W * len(names), H + 6 * zoom // 4), BG)
    d = ImageDraw.Draw(img)
    for i, n in enumerate(names):
        seq, end = ends[n]
        cur = None
        for s in seq:
            if s[0] <= t0 + 1e-6:
                cur = s
        if cur is None or t0 >= end:
            cur = seq[-1]
        c = Image.open(cur[1]).convert("RGBA")
        bg = Image.new("RGBA", c.size, BG + (255,))
        bg.alpha_composite(c)
        img.paste(bg.resize((W, H), Image.NEAREST).convert("RGB"), (i * W, 0))
        d.rectangle([i * W, H, i * W + W - 1, H + 6 * zoom // 4 - 1], fill=PH.get(cur[3], PH[""]))
    frames.append(img)
    durs.append((cuts[ci + 1] - t0) * 1000)
out, carry = [], 0.0
for dd in durs:
    want = dd + carry
    cs = max(2, round(want / 10))
    carry = want - cs * 10
    out.append(cs * 10)
frames[0].save(dst, save_all=True, append_images=frames[1:], duration=out, loop=0, disposal=1)
print("%s: %d frames, %d ms" % (dst, len(frames), sum(out)))
if strip:
    rows = []
    for n in names:
        seq = index[n]
        r = Image.new("RGB", (len(seq) * cell[0] * 4, cell[1] * 4 + 4), BG)
        dr = ImageDraw.Draw(r)
        for j, (path, dur, an, ph, sm, *_) in enumerate(seq):
            c = Image.open(path).convert("RGBA")
            bg = Image.new("RGBA", c.size, BG + (255,))
            bg.alpha_composite(c)
            r.paste(bg.resize((cell[0] * 4, cell[1] * 4), Image.NEAREST).convert("RGB"), (j * cell[0] * 4, 0))
            dr.rectangle([j * cell[0] * 4, cell[1] * 4, j * cell[0] * 4 + max(1, int(dur * 1000 / 4)), cell[1] * 4 + 3], fill=PH.get(ph, PH[""]))
        rows.append(r)
    S = Image.new("RGB", (max(r.width for r in rows), sum(r.height for r in rows)), BG)
    y = 0
    for r in rows:
        S.paste(r, (0, y))
        y += r.height
    S.save(strip)
    print(strip)
