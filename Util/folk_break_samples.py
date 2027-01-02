#!/usr/bin/env python3
"""The guard break's samples (docs/folk/impact.md "Guard break and parried"), from Util/folk_jump_capture.gd captures:

    godot --headless --path . -s Util/folk_jump_capture.gd -- out=/tmp/gbA top=12 side=14 figs=<fighter> \
        seq=walk,guard_break,guard_break@move/4,parried,knelt,get_up
    godot --headless --path . -s Util/folk_jump_capture.gd -- out=/tmp/gbB top=12 side=14 figs=<villager>,<orc>,<claymore>,<staff> \
        seq=guard_break,knelt,get_up
    python3 Util/folk_break_samples.py /tmp/gbA /tmp/gbB <out dir> [zoom]

r18-guard-break.gif: a guard broken standing and from a walk, and a parried attack, each into the kneel (held a while, breathing) and up
again to the idle, on its own clock; r18-guard-break-kinds.gif: the same on bare arms, a sword with an orb, a two-hander and a staff;
r18-guard-break-keys.png: the key drawings of each part."""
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
KNEEL_LOOPS = 2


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


def seq_of(per, fs):
    return [(f[0], f[1]) for f in fs] + [(f[0], f[1]) for f in per["knelt"]] * KNEEL_LOOPS + [(f[0], f[1]) for f in per["get_up"]]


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
    fa = list(json.load(open(A + "/index.json")).values())[0]
    per = by_anim(fa)
    gy = ground(fa[0][0])
    walk = [(f[0], f[1]) for f in per["walk"]]
    before = [(f[0], f[1]) for f in per["walk"] if f[6] < 4]
    cells = [("guard break", "standing, then the kneel and up", seq_of(per, per["guard_break"])),
             ("guard break", "from a walk", walk + before + seq_of(per, per["guard_break@move/4"])),
             ("parried", "the attack turned aside", seq_of(per, per["parried"]))]
    grid_gif(cells, OUT + "/r18-guard-break.gif", 3, Z, gy)
    ib = json.load(open(B + "/index.json"))
    kinds = {"villager": "bare arms", "orc": "sword and orb", "claymore": "two-hander", "staff": "staff"}
    cb = []
    for nm, fs in ib.items():
        p = by_anim(fs)
        cb.append((next((v for k, v in kinds.items() if k in nm), nm), "guard break, kneel, get up", seq_of(p, p["guard_break"])))
    grid_gif(cb, OUT + "/r18-guard-break-kinds.gif", 4, Z, ground(list(ib.values())[0][0][0]))
    rows = [(an, [f for f in per[an] if f[7] == 0]) for an in ["guard_break", "guard_break@move/4", "parried", "knelt", "get_up"]]
    z = max(4, Z - 1)
    c0 = Image.open(fa[0][0]).size
    cw, ch = c0[0] * z, c0[1] * z
    W = 170 + max(len(r[1]) for r in rows) * cw
    H = len(rows) * (ch + 14)
    img = Image.new("RGBA", (W, H), BG)
    d = ImageDraw.Draw(img)
    names = {"guard_break": "guard break", "guard_break@move/4": "guard break, from a walk", "parried": "parried", "knelt": "kneel (held)",
             "get_up": "get up"}
    for r, (an, ks) in enumerate(rows):
        y0 = r * (ch + 14)
        d.text((6, y0 + ch // 2), names[an], fill=TEXT)
        for i, f in enumerate(ks):
            x0 = 170 + i * cw
            img.alpha_composite(cell_img(f[0], z, gy), (x0, y0 + 14))
            d.text((x0 + 3, y0 + 1), f[3] or "lead", fill=MUTED)
    img.save(OUT + "/r18-guard-break-keys.png")
    print(OUT + "/r18-guard-break-keys.png", W, H)


main()
