#!/usr/bin/env python3
"""Round 19's samples (docs/folk/impact.md), from Util/folk_jump_capture.gd captures (each figure's animations in one index):

    python3 Util/folk_r19_samples.py <out.gif> <cols> "<capture dir>|<figure index>|<anim>+<anim>...|<title>|<subtitle>" ...

Each cell plays its animations one after another on its own clock (held on its last drawing until the longest cell is done, then all
start again): r19-hair.gif (the hair before and after: the old snap from one side to the other, the new swing), r19-shields.gif (a round
shield, a tower shield, a buckler and a parry dagger taking the same blows), r19-barrier.gif (the open hand's magic barrier: raised, two
blows, a guard break that shatters it, the kneel and the get-up), r19-guard-break.gif (the guarding hand or weapon flung up and back)."""
import json
import sys

from PIL import Image, ImageDraw

OUT, COLS = sys.argv[1], int(sys.argv[2])
SPECS = sys.argv[3:]
Z = 6
BG = (38, 36, 44, 255)
GROUND = (64, 60, 72, 255)
TEXT = (225, 225, 230, 255)
MUTED = (150, 150, 160, 255)
TICK = 0.04
HOLD = 0.6

cells = []
gy = None
for sp in SPECS:
    d, fi, anims, title, sub = sp.split("|")
    idx = json.load(open(d + "/index.json"))
    files = list(idx.values())[int(fi)]
    seq = []
    for an in anims.split("+"):
        rep = 1
        if "*" in an:
            an, rep = an.split("*")
            rep = int(rep)
        seq += [(f[0], f[1]) for f in files if f[2] == an] * rep
    if gy is None:
        gy = Image.open(files[0][0]).convert("RGBA").getbbox()[3]
    cells.append((title, sub, seq))

c0 = Image.open(cells[0][2][0][0]).size
cw, ch = c0[0] * Z, c0[1] * Z
LH = 28
rows = (len(cells) + COLS - 1) // COLS
W, H = COLS * cw, rows * (ch + LH)
total = max(sum(dd for _, dd in c[2]) for c in cells) + HOLD
n = int(total / TICK + 0.5)
cache, frames = {}, []


def cell_img(path):
    c = Image.open(path).convert("RGBA")
    bg = Image.new("RGBA", c.size, BG)
    ImageDraw.Draw(bg).line([(1, gy), (c.size[0] - 2, gy)], fill=GROUND)
    bg.alpha_composite(c)
    return bg.resize((c.size[0] * Z, c.size[1] * Z), Image.NEAREST)


for i in range(n):
    t = i * TICK
    img = Image.new("RGBA", (W, H), BG)
    dr = ImageDraw.Draw(img)
    for ci, (title, sub, seq) in enumerate(cells):
        x0, y0 = (ci % COLS) * cw, (ci // COLS) * (ch + LH)
        acc, pick = 0.0, seq[-1][0]
        for p, dur in seq:
            if t < acc + dur:
                pick = p
                break
            acc += dur
        if pick not in cache:
            cache[pick] = cell_img(pick)
        img.alpha_composite(cache[pick], (x0, y0 + LH))
        dr.text((x0 + 6, y0 + 2), title, fill=TEXT)
        dr.text((x0 + 6, y0 + 14), sub, fill=MUTED)
    frames.append(img.convert("P", palette=Image.ADAPTIVE, colors=255))
frames[0].save(OUT, save_all=True, append_images=frames[1:], duration=int(TICK * 1000), loop=0, disposal=1)
print(OUT, W, H, n, "frames")
