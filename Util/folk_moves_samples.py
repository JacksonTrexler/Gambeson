#!/usr/bin/env python3
"""The moves' samples (docs/folk/moves.md), from Util/folk_jump_capture.gd captures:

    godot --headless --path . -s Util/folk_jump_capture.gd -- out=/tmp/mvA top=12 side=10 \
        seq=jump,guard,duck,duck_roll,duck_cover,sneak,sneak_attack,backflip,pirouette,twirl figs=<fighter>,<villager>
    godot --headless --path . -s Util/folk_jump_capture.gd -- out=/tmp/mvB top=12 side=10 seq=guard,duck_cover \
        figs=<fighter>,<fighter>,<villager>,<claymore> set=1:offhand=null
    python3 Util/folk_moves_samples.py /tmp/mvA /tmp/mvB <out dir> [zoom]

r16-moves.gif: every move on each figure in a grid, each cell playing its drawings at their real length of time (looping on its own clock,
the idle's first drawing held between); r16-guards.png: the guard's and the duck-and-cover's held drawings by what the hands hold (shield,
weapon, bare arms, a two-hander); r16-moves-keys.png: each move's key drawings (the first figure, then the second), stage above each."""
import json
import sys

from PIL import Image, ImageDraw

A, B, OUT = sys.argv[1], sys.argv[2], sys.argv[3]
Z = int(sys.argv[4]) if len(sys.argv) > 4 else 8
BG = (38, 36, 44, 255)
GROUND = (64, 60, 72, 255)
TEXT = (225, 225, 230, 255)
MUTED = (150, 150, 160, 255)
LABELS = {"jump": "jump", "guard": "guard", "duck": "duck", "duck_roll": "duck & roll", "duck_cover": "duck & cover", "sneak": "sneak",
          "sneak_attack": "sneak attack", "backflip": "backflip", "pirouette": "pirouette", "twirl": "twirl"}
TICK = 0.04  # the GIF's frame, seconds
HOLD = 0.5  # the idle held after a move before it plays again


def load(d):
    idx = json.load(open(d + "/index.json"))
    return idx


def cell_img(path, z, gy=None):
    c = Image.open(path).convert("RGBA")
    bg = Image.new("RGBA", c.size, BG)
    if gy is not None:
        ImageDraw.Draw(bg).line([(1, gy), (c.size[0] - 2, gy)], fill=GROUND)
    bg.alpha_composite(c)
    return bg.resize((c.size[0] * z, c.size[1] * z), Image.NEAREST)


def ground(path):
    return Image.open(path).convert("RGBA").getbbox()[3]


def label(d, xy, s, fill=TEXT):
    d.text(xy, s, fill=fill)


def by_anim(files):
    out = {}
    for f in files:
        out.setdefault(f[2], []).append(f)
    return out


def moves_gif(idx):
    figs = list(idx.keys())
    per = [by_anim(idx[n]) for n in figs]
    moves = [m for m in LABELS if m in per[0]]
    c0 = Image.open(idx[figs[0]][0][0]).size
    cw, ch = c0[0] * Z, c0[1] * Z
    cols = 5
    rows_per_fig = (len(moves) + cols - 1) // cols
    LH = 16
    W = cols * cw
    H = len(figs) * rows_per_fig * (ch + LH)
    lengths = [[sum(f[1] for f in p[m]) for m in moves] for p in per]
    total = max(max(l) for l in lengths) + HOLD
    n = int(total / TICK + 0.5)
    gys = [ground(idx[f][0][0]) for f in figs]
    cache = {}
    frames = []
    for i in range(n):
        t = i * TICK
        img = Image.new("RGBA", (W, H), BG)
        d = ImageDraw.Draw(img)
        for fi, p in enumerate(per):
            for mi, m in enumerate(moves):
                r = fi * rows_per_fig + mi // cols
                x0, y0 = (mi % cols) * cw, r * (ch + LH)
                fs = p[m]
                acc, pick = 0.0, fs[0]
                for f in fs:
                    if t < acc + f[1]:
                        pick = f
                        break
                    acc += f[1]
                else:
                    pick = fs[-1]
                key = (pick[0], gys[fi])
                if key not in cache:
                    cache[key] = cell_img(pick[0], Z, gys[fi])
                img.alpha_composite(cache[key], (x0, y0 + LH))
                label(d, (x0 + 6, y0 + 2), LABELS[m], TEXT)
                if mi % cols == 0:
                    label(d, (W - 6 - 7 * len(figs[fi].split("-", 1)[1]), y0 + 2), figs[fi].split("-", 1)[1].replace("-ai", ""), MUTED)
        frames.append(img.convert("P", palette=Image.ADAPTIVE, colors=255))
    frames[0].save(OUT + "/r16-moves.gif", save_all=True, append_images=frames[1:], duration=int(TICK * 1000), loop=0, disposal=1)
    print(OUT + "/r16-moves.gif", W, H, n, "frames")


def keys_png(idx):
    figs = list(idx.keys())
    per = [by_anim(idx[n]) for n in figs]
    moves = [m for m in LABELS if m in per[0]]
    c0 = Image.open(idx[figs[0]][0][0]).size
    z = max(4, Z // 2 + 2)
    cw, ch = c0[0] * z, c0[1] * z
    LH, SH = 14, 12
    rows = []
    for m in moves:
        for fi in range(len(figs)):
            keys = [f for f in per[fi][m] if f[7] == 0 and f[3] != "settle"]
            rows.append((m, fi, keys))
    W = 110 + max(len(r[2]) for r in rows) * cw
    H = len(rows) * (ch + SH)
    img = Image.new("RGBA", (W, H), BG)
    d = ImageDraw.Draw(img)
    gys = [ground(idx[f][0][0]) for f in figs]
    for ri, (m, fi, keys) in enumerate(rows):
        y0 = ri * (ch + SH)
        if fi == 0:
            label(d, (6, y0 + SH + ch // 2 - 6), LABELS[m], TEXT)
        for ki, f in enumerate(keys):
            x0 = 110 + ki * cw
            img.alpha_composite(cell_img(f[0], z, gys[fi]), (x0, y0 + SH))
            label(d, (x0 + 3, y0 + 1), (f[5] or "lead")[:11] + ("*" if f[4] else ""), MUTED)
    img.save(OUT + "/r16-moves-keys.png")
    print(OUT + "/r16-moves-keys.png", W, H)


def guards_png(idx):
    figs = list(idx.keys())
    names = ["shield", "weapon", "bare arms", "two-hander (its own guard)"]
    per = [by_anim(idx[n]) for n in figs]
    c0 = Image.open(idx[figs[0]][0][0]).size
    cw, ch = c0[0] * Z, c0[1] * Z
    LH = 16
    cols = [("guard", "rest"), ("guard", "hold"), ("duck_cover", "hold")]
    W = 150 + len(cols) * cw
    H = LH + len(figs) * ch
    img = Image.new("RGBA", (W, H), BG)
    d = ImageDraw.Draw(img)
    for ci, (m, st) in enumerate(cols):
        label(d, (150 + ci * cw + 6, 2), {"rest": "standing", "hold": "held"}[st] + " " + LABELS[m] if m != "guard" or st != "rest" else "standing", TEXT)
    for fi in range(len(figs)):
        gy = ground(idx[figs[fi]][0][0])
        label(d, (6, LH + fi * ch + ch // 2 - 6), names[fi] if fi < len(names) else figs[fi], TEXT)
        for ci, (m, st) in enumerate(cols):
            fs = per[fi][m]
            pick = fs[0] if st == "rest" else next((f for f in fs if f[5] == st and f[7] == 0), fs[len(fs) // 2])
            img.alpha_composite(cell_img(pick[0], Z, gy), (150 + ci * cw, LH + fi * ch))
    img.save(OUT + "/r16-guards.png")
    print(OUT + "/r16-guards.png", W, H)


ia, ib = load(A), load(B)
moves_gif(ia)
keys_png(ia)
guards_png(ib)
