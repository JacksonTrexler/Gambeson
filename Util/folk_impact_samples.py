#!/usr/bin/env python3
"""The guard impact's samples (docs/folk/impact.md), from Util/folk_jump_capture.gd captures:

    godot --headless --path . -s Util/folk_jump_capture.gd -- out=/tmp/ghA top=12 side=14 figs=<fighter> \
        seq=walk,guard_hit@0/0/stand,guard_hit@1/0/stand,guard_hit@2/0/stand,guard_hit@3/0/stand,guard_hit@2/1/stand,guard_hit@2/2/stand,\
guard_hit@2/3/stand,guard_hit@1/0/move/4,guard_hit@2/1/move/4,guard_hit@3/3/move/4
    godot --headless --path . -s Util/folk_jump_capture.gd -- out=/tmp/ghB top=12 side=14 figs=<villager>,<orc>,<claymore>,<staff> \
        seq=guard_hit@3/2/stand
    python3 Util/folk_impact_samples.py /tmp/ghA /tmp/ghB <out dir> [zoom]

r17-guard-hit.gif: the one animation at its numbers, each cell on its own clock (a moving cell walks into the blow on the walk's fifth
drawing, then walks on; a standing one holds its guard between plays): impact none to large, stagger small to large, and from a walk;
r17-guard-hit-kinds.gif: a large impact with a medium stagger on bare arms, a sword with an orb, a two-hander and a staff;
r17-guard-hit-keys.png: the key drawings of a large impact with a large stagger and of a walk caught by a medium one."""
import json
import sys

from PIL import Image, ImageDraw

A, B, OUT = sys.argv[1], sys.argv[2], sys.argv[3]
Z = int(sys.argv[4]) if len(sys.argv) > 4 else 6
BG = (38, 36, 44, 255)
GROUND = (64, 60, 72, 255)
TEXT = (225, 225, 230, 255)
MUTED = (150, 150, 160, 255)
TICK = 0.04
HOLD = 0.6
IMP = ["no", "little", "medium", "large"]
STG = ["", "small stagger", "medium stagger", "large stagger"]


def label_of(an):
    i, s, fr = an.split("@")[1].split("/")[:3]
    t = IMP[int(i)] + " impact" + ((", " + STG[int(s)]) if int(s) else "")
    return t, ("moving" if fr == "move" else "standing")


def cell_img(path, z, gy):
    c = Image.open(path).convert("RGBA")
    bg = Image.new("RGBA", c.size, BG)
    ImageDraw.Draw(bg).line([(1, gy), (c.size[0] - 2, gy)], fill=GROUND)
    bg.alpha_composite(c)
    return bg.resize((c.size[0] * z, c.size[1] * z), Image.NEAREST)


def by_anim(files):
    out = {}
    for f in files:
        out.setdefault(f[2], []).append(f)
    return out


def ground(path):
    return Image.open(path).convert("RGBA").getbbox()[3]


def clip(cells):
    """cells: [(title, sub, [(path, dur)])] -> a looping grid GIF's frames."""
    return cells


def grid_gif(cells, out, cols, z, gy):
    c0 = Image.open(cells[0][2][0][0]).size
    cw, ch = c0[0] * z, c0[1] * z
    LH = 28
    rows = (len(cells) + cols - 1) // cols
    W, H = cols * cw, rows * (ch + LH)
    total = max(sum(d for _, d in c[2]) for c in cells) + HOLD
    n = int(total / TICK + 0.5)
    cache, frames = {}, []
    for i in range(n):
        t = i * TICK
        img = Image.new("RGBA", (W, H), BG)
        d = ImageDraw.Draw(img)
        for ci, (title, sub, seq) in enumerate(cells):
            x0, y0 = (ci % cols) * cw, (ci // cols) * (ch + LH)
            acc, pick = 0.0, seq[-1][0]
            for p, dur in seq:
                if t < acc + dur:
                    pick = p
                    break
                acc += dur
            if pick not in cache:
                cache[pick] = cell_img(pick, z, gy)
            img.alpha_composite(cache[pick], (x0, y0 + LH))
            d.text((x0 + 6, y0 + 2), title, fill=TEXT)
            d.text((x0 + 6, y0 + 14), sub, fill=MUTED)
        frames.append(img.convert("P", palette=Image.ADAPTIVE, colors=255))
    frames[0].save(out, save_all=True, append_images=frames[1:], duration=int(TICK * 1000), loop=0, disposal=1)
    print(out, W, H, n, "frames")


def main():
    ia = json.load(open(A + "/index.json"))
    fa = list(ia.values())[0]
    per = by_anim(fa)
    gy = ground(fa[0][0])
    walk = per["walk"]
    cells = []
    for an, fs in per.items():
        if not an.startswith("guard_hit"):
            continue
        title, sub = label_of(an)
        seq = [(f[0], f[1]) for f in fs]
        if sub == "moving":
            k = int(an.split("/")[3])
            before = [(f[0], f[1]) for f in walk if f[6] < k] * 1
            seq = [(f[0], f[1]) for f in walk] + before + seq + [(f[0], f[1]) for f in walk]
        cells.append((title, sub, seq))
    grid_gif(cells, OUT + "/r17-guard-hit.gif", 4, Z, gy)
    ib = json.load(open(B + "/index.json"))
    kinds = {"villager": "bare arms", "orc": "sword and orb", "claymore": "two-hander", "staff": "staff"}
    cb = []
    for nm, fs in ib.items():
        kd = next((v for k, v in kinds.items() if k in nm), nm)
        cb.append((kd, "large impact, medium stagger", [(f[0], f[1]) for f in fs]))
    grid_gif(cb, OUT + "/r17-guard-hit-kinds.gif", 4, Z, ground(list(ib.values())[0][0][0]))
    rows = [(an, [f for f in per[an] if f[7] == 0]) for an in ["guard_hit@2/3/stand", "guard_hit@2/1/move/4"] if an in per]
    z = max(4, Z - 1)
    c0 = Image.open(fa[0][0]).size
    cw, ch = c0[0] * z, c0[1] * z
    per_row = 9
    lines = []
    for an, ks in rows:
        for i in range(0, len(ks), per_row):
            lines.append((an if i == 0 else "", ks[i:i + per_row]))
    W = 170 + per_row * cw
    H = len(lines) * (ch + 14)
    img = Image.new("RGBA", (W, H), BG)
    d = ImageDraw.Draw(img)
    for r, (an, ks) in enumerate(lines):
        y0 = r * (ch + 14)
        if an:
            t, s = label_of(an)
            d.text((6, y0 + ch // 2 - 4), t, fill=TEXT)
            d.text((6, y0 + ch // 2 + 8), s, fill=MUTED)
        for i, f in enumerate(ks):
            x0 = 170 + i * cw
            img.alpha_composite(cell_img(f[0], z, gy), (x0, y0 + 14))
            d.text((x0 + 3, y0 + 1), f[3] or "lead", fill=MUTED)
    img.save(OUT + "/r17-guard-hit-keys.png")
    print(OUT + "/r17-guard-hit-keys.png", W, H)


main()
