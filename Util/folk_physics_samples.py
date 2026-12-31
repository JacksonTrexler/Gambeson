#!/usr/bin/env python3
"""Before/after samples of the loose parts answering motion (docs/plans/folk-physics.md), from two Util/folk_jump_capture.gd captures
of the same seq and figs (one on the old branch, one on this):

    godot --headless --path . -s Util/folk_jump_capture.gd -- out=<dir> top=12 side=14 figs=<fighter>,<firewizard>,<barbarian>,<halfling> \
        seq=walk,walk_out,run,run_out,jump,backflip,pirouette,duck_roll,twirl,guard_hit@3/3/stand,guard_hit@2/1/move/4,hurt,attacking,idle
    python3 Util/folk_physics_samples.py <before dir> <after dir> <out dir> [r2|r3|r3h]   # r2: the review round's builds (SHEETS2); r3, r3h: round 3's

Each <name>.png: the picked drawings of one figure, before above, after below, cropped to the figure; <name>.gif the same playing at
their own lengths of time, before left, after right."""
import json
import sys

from PIL import Image, ImageDraw

A, B, OUT = sys.argv[1], sys.argv[2], sys.argv[3]
BG = (38, 36, 44, 255)
DOT = (46, 44, 52, 255)
TEXT = (225, 225, 230, 255)
GOLD = (230, 200, 120, 255)
GREEN = (140, 230, 140, 255)
# name: figure index, animations[:from-to], crop [x, y, w, h], zoom
SHEETS = {
    "run-stop-fighter": (0, "run,run_out,idle:0-1", [14, 8, 34, 36], 5),
    "run-stop-robe": (1, "run:4-7,run_out,idle:0-1", [12, 12, 36, 34], 5),
    "jump-land-fighter": (0, "jump:8-19", [14, 6, 34, 38], 5),
    "guard-hit-walk-robe": (1, "guard_hit@2/1/move/4:2-12", [8, 10, 40, 34], 4),
    "hurt-robe": (1, "hurt:0-5", [12, 12, 36, 34], 5),
    "twirl-robe": (1, "twirl:3-10", [8, 4, 44, 40], 4),
    "walk-fighter": (0, "walk", [14, 8, 34, 36], 5),
}
# round 2 (review): figs=<fighter>,<firewizard>,<villager-drained>,<death-knight>,<wizard-classic>,<rogue-hooded>,<halfling>,<orc-tiara>,
# <orc-cleric-symbol>,figures/m-armor-knight,<rogue-symbol-wand>; seq as above with guard_hit@1/2/stand,guard_hit@2/2/move/4 after the
# other two guard hits
SHEETS2 = {
    "r2-orc-hair-run-guard": (8, "run:0-3,guard_hit@2/1/move/4:3-6,guard_hit@1/2/stand:6-9", [12, 4, 40, 36], 4),
    "r2-knight-plates-hurt": (9, "run:6-7,run_out,hurt:0-3", [12, 4, 40, 40], 4),
    "r2-backflip-robe": (1, "backflip:4-9", [6, 0, 48, 44], 4),
    "r2-halfling-hurt": (6, "hurt:0-5", [12, 6, 40, 38], 4),
}

# round 3: run-stop seam into the idle (figs=<fighter>,<firewizard>, seq=run,run_out,idle)
SHEETS3 = {
    "r3-stop-idle-fighter": (0, "run:6-7,run_out,idle:0-3", [14, 6, 34, 38], 4),
    "r3-stop-idle-robe": (1, "run:6-7,run_out,idle:0-2", [12, 10, 36, 36], 4),
}

# round 3, the hats (figs=<curl-beard>,<cone-wild>,<hood>,<orc-tiara>,<flop-braid>,<spirit-embers>,<barbarian>,<paladin>,
# seq=run,run_out,idle,jump,guard_hit@3/3/stand,hurt,twirl)
SHEETS3H = {
    "r3-hat-tip-roll": (1, "guard_hit@3/3/stand:2-7,hurt:1-3", [10, 10, 30, 24], 5),
    "r3-hat-tip-stop": (1, "run:6-7,run_out,idle:0-1", [12, 8, 32, 34], 4),
}


def frames(idx, fi, spec):
    files = next(v for k, v in idx.items() if k.startswith("%d-" % fi))  # by the capture's figure number (its index keys come sorted)
    out = []
    for part in spec.split(","):
        an, _, rg = part.partition(":")
        fs = list(enumerate([f for f in files if f[2] == an]))
        if rg:
            a, _, b = rg.partition("-")
            fs = fs[int(a):int(b or a) + 1]
        out += [(an, i, f) for i, f in fs]
    return out


def cell(f, box, z):
    x, y, w, h = box
    c = Image.open(f[0]).convert("RGBA").crop((x, y, x + w, y + h))
    bg = Image.new("RGBA", c.size, BG)
    for gx in range(0, w, 2):
        for gy in range(0, h, 2):
            bg.putpixel((gx, gy), DOT)
    bg.alpha_composite(c)
    return bg.resize((w * z, h * z), Image.NEAREST)


def sheet(name, fi, spec, box, z, ia, ib):
    fa, fb = frames(ia, fi, spec), frames(ib, fi, spec)
    w, h = box[2] * z, box[3] * z
    lab = 56
    im = Image.new("RGBA", (lab + len(fa) * (w + 2), 2 * (h + 14)), (20, 20, 24, 255))
    d = ImageDraw.Draw(im)
    for r, (fs, txt, col) in enumerate([(fa, "before", GOLD), (fb, "after", GREEN)]):
        y = r * (h + 14)
        d.text((4, y + h // 2), txt, fill=col)
        for n, (an, i, f) in enumerate(fs):
            x = lab + n * (w + 2)
            im.paste(cell(f, box, z), (x, y + 14))
            d.text((x + 2, y + 1), "%s %d %s" % (an[:10], i, f[5][:7]), fill=TEXT)
    im.convert("RGB").save("%s/%s.png" % (OUT, name))
    # the GIF: both sides at their own lengths, a tick of 40 ms
    zz = 3
    gw, gh = box[2] * zz, box[3] * zz
    ticks = []
    for fs in (fa, fb):
        t = []
        for an, i, f in fs:
            t += [f] * max(1, round(float(f[1]) / 0.04))
        ticks.append(t)
    n = max(len(t) for t in ticks)
    out = []
    for k in range(n + 12):
        g = Image.new("RGBA", (2 * gw + 6, gh + 12), (20, 20, 24, 255))
        dd = ImageDraw.Draw(g)
        for s, t in enumerate(ticks):
            f = t[min(k, len(t) - 1)]
            g.paste(cell(f, box, zz), (s * (gw + 6), 12))
            dd.text((s * (gw + 6) + 2, 0), ("before", "after")[s], fill=(GOLD, GREEN)[s])
        out.append(g.convert("P", palette=Image.ADAPTIVE, colors=64))
    out[0].save("%s/%s.gif" % (OUT, name), save_all=True, append_images=out[1:], duration=40, loop=0, optimize=True)


ia, ib = json.load(open(A + "/index.json")), json.load(open(B + "/index.json"))
ROUND = sys.argv[4] if len(sys.argv) > 4 else ""
for nm, (fi, spec, box, z) in {"r2": SHEETS2, "r3": SHEETS3, "r3h": SHEETS3H}.get(ROUND, SHEETS).items():
    sheet(nm, fi, spec, box, z, ia, ib)
    print(nm)
