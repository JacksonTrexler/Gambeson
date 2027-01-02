#!/usr/bin/env python3
"""Look-direction samples from Util/folk_look_capture.gd: r14-look.png (a row per head: left, center, right, up, down, labelled) and
r14-look.gif (each head turning: round to the left, across to the right, up and down), the head and shoulders at 8x.
python3 Util/folk_look_samples.py <dir> [out_dir] [zoom]"""
import json
import sys

from PIL import Image, ImageDraw

src = sys.argv[1]
dst = sys.argv[2] if len(sys.argv) > 2 else "/mnt/project-files/screenshots/tavern"
z = int(sys.argv[3]) if len(sys.argv) > 3 else 8
BG = (38, 36, 44)
idx = json.load(open(src + "/index.json"))
heads, ways = idx["heads"], idx["ways"]
NAMES = {"villager": "villager", "elf": "elf (pointy ears)", "knight": "knight (helmet)", "curly": "curly fighter", "orc": "orc"}


def box(paths):  # one crop for every drawing of a head: the head and shoulders with a margin
    lo = [99, 99]
    hi = [0, 0]
    for p in paths:
        b = Image.open(p).getbbox()
        lo = [min(lo[0], b[0]), min(lo[1], b[1])]
        hi = [max(hi[0], b[2]), max(hi[1], b[1] + 12)]
    return (lo[0] - 1, max(0, lo[1] - 2), hi[0] + 1, hi[1])


def cell(p, crop):
    c = Image.open(p).convert("RGBA").crop(crop)
    bg = Image.new("RGBA", c.size, BG + (255,))
    bg.alpha_composite(c)
    return bg.resize((c.size[0] * z, c.size[1] * z), Image.NEAREST).convert("RGB")


crops = {}
for h in heads:
    import glob
    crops[h] = box(sorted(glob.glob("%s/look__%s__*.png" % (src, h))) + sorted(glob.glob("%s/turn__%s__*.png" % (src, h))))
cw = max(c[2] - c[0] for c in crops.values()) * z
ch = max(c[3] - c[1] for c in crops.values()) * z
LW, TH = 120, 16
sheet = Image.new("RGB", (LW + cw * len(ways), TH + ch * len(heads)), BG)
d = ImageDraw.Draw(sheet)
for j, w in enumerate(ways):
    d.text((LW + j * cw + cw // 2 - 3 * len(w), 2), w, fill=(230, 230, 230))
for i, h in enumerate(heads):
    d.text((6, TH + i * ch + ch // 2 - 6), NAMES.get(h, h), fill=(230, 230, 230))
    for j, w in enumerate(ways):
        im = cell("%s/look__%s__%s.png" % (src, h, w), crops[h])
        sheet.paste(im, (LW + j * cw + (cw - im.size[0]) // 2, TH + i * ch + (ch - im.size[1]) // 2))
sheet.save(dst + "/r14-look.png")
print(dst + "/r14-look.png", sheet.size)
frames, durs = [], []
for n, (name, hold) in enumerate(idx["turn"]):
    img = Image.new("RGB", (cw * len(heads), TH + ch + 14), BG)
    dd = ImageDraw.Draw(img)
    label = name if name in ways else ""
    for i, h in enumerate(heads):
        im = cell("%s/turn__%s__%03d.png" % (src, h, n), crops[h])
        img.paste(im, (i * cw + (cw - im.size[0]) // 2, TH))
        dd.text((i * cw + 4, 2), NAMES.get(h, h), fill=(200, 200, 200))
    if label:
        dd.text((cw * len(heads) // 2 - 3 * len(label), TH + ch + 1), "looking " + label if label != "center" else "center", fill=(255, 220, 120))
    frames.append(img)
    durs.append(130 * hold)
frames[0].save(dst + "/r14-look.gif", save_all=True, append_images=frames[1:], duration=durs, loop=0, disposal=1)
print(dst + "/r14-look.gif", len(frames), sum(durs))
