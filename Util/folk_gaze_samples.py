#!/usr/bin/env python3
"""Glance samples from Util/folk_gaze_capture.gd: r15-eyes.png (per head and eye shape a "before" and an "after" row: slight left,
centre, slight right, up, down, and a 3/4 head glancing back and forward) and r15-look.gif (the look-around emotes, after), the head
at 8x. python3 Util/folk_gaze_samples.py <after_dir> [before_dir] [out_dir] [zoom]"""
import glob
import json
import sys

from PIL import Image, ImageDraw

after = sys.argv[1]
before = sys.argv[2] if len(sys.argv) > 2 and sys.argv[2] != "-" else None
dst = sys.argv[3] if len(sys.argv) > 3 else "/mnt/project-files/screenshots/tavern"
z = int(sys.argv[4]) if len(sys.argv) > 4 else 8
BG = (38, 36, 44)
idx = json.load(open(after + "/index.json"))
heads, ways = idx["heads"], idx["ways"]
NAMES = {"villager": "round eyes", "dot": "dot eyes", "almond": "almond eyes", "sharp": "sharp eyes", "elf": "elf (round)",
         "knight": "knight (helmet)", "drawn": "drawn head", "drawn elf": "drawn elf head"}


def head_box(paths):  # the head only: from the top of the drawing down 12 rows
    lo, hi = [99, 99], [0, 0]
    for p in paths:
        b = Image.open(p).getbbox()
        lo = [min(lo[0], b[0]), min(lo[1], b[1])]
        hi = [max(hi[0], b[2]), max(hi[1], b[1] + 11)]
    return (lo[0] - 1, max(0, lo[1] - 1), hi[0] + 1, hi[1])


def cell(p, crop):
    c = Image.open(p).convert("RGBA").crop(crop)
    bg = Image.new("RGBA", c.size, BG + (255,))
    bg.alpha_composite(c)
    return bg.resize((c.size[0] * z, c.size[1] * z), Image.NEAREST).convert("RGB")


dirs = [("before", before), ("after", after)] if before else [("after", after)]
crops = {}
for h in heads:
    ps = []
    for _, d in dirs:
        ps += sorted(glob.glob("%s/way__%s__*.png" % (d, h)))
    crops[h] = head_box(ps)
cw = max(c[2] - c[0] for c in crops.values()) * z + 8
ch = max(c[3] - c[1] for c in crops.values()) * z + 6
LW, TH = 170, 18
rows = [(h, tag, d) for h in heads for tag, d in dirs]
sheet = Image.new("RGB", (LW + cw * len(ways), TH + ch * len(rows) + 4 * len(heads)), BG)
dr = ImageDraw.Draw(sheet)
for j, w in enumerate(ways):
    dr.text((LW + j * cw + cw // 2 - 3 * len(w), 3), w, fill=(230, 230, 230))
y = TH
for i, (h, tag, d) in enumerate(rows):
    if i and tag == dirs[0][0]:
        dr.line((0, y + 1, sheet.size[0], y + 1), fill=(70, 66, 80))
        y += 4
    dr.text((6, y + ch // 2 - 12), NAMES.get(h, h), fill=(230, 230, 230))
    dr.text((6, y + ch // 2 + 2), tag, fill=(255, 220, 120) if tag == "after" else (170, 170, 170))
    for j in range(len(ways)):
        im = cell("%s/way__%s__%d.png" % (d, h, j), crops[h])
        sheet.paste(im, (LW + j * cw + (cw - im.size[0]) // 2, y + (ch - im.size[1]) // 2))
    y += ch
sheet.save(dst + "/r15-eyes.png")
print(dst + "/r15-eyes.png", sheet.size)

eh = idx["emote_heads"]
ecrop = {}
for h in eh:
    ecrop[h] = head_box(sorted(glob.glob("%s/emote__*__%s__*.png" % (after, h))))
ew = max(c[2] - c[0] for c in ecrop.values()) * z + 8
ehh = max(c[3] - c[1] for c in ecrop.values()) * z + 6
frames, durs = [], []
for em, (n, fps) in idx["emotes"].items():
    for loop in range(2):
        for s in range(n):
            img = Image.new("RGB", (ew * len(eh), TH + ehh + 4), BG)
            dd = ImageDraw.Draw(img)
            dd.text((6, 3), "%s  (%d fps)" % (em.replace("_", " "), fps), fill=(255, 220, 120))
            for i, h in enumerate(eh):
                im = cell("%s/emote__%s__%s__%03d.png" % (after, em, h, s), ecrop[h])
                img.paste(im, (i * ew + (ew - im.size[0]) // 2, TH))
            frames.append(img)
            durs.append(int(1000 / fps))
frames[0].save(dst + "/r15-look.gif", save_all=True, append_images=frames[1:], duration=durs, loop=0, disposal=1)
print(dst + "/r15-look.gif", len(frames), sum(durs))
