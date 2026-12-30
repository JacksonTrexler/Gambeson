#!/usr/bin/env python3
"""A GIF from Util/folk_lightorb_capture.gd's frames (docs/folk/magic.md "Light orbs"): zoomed nearest-neighbour, each panel labelled
with its element, at the capture's rate (24 fps as ffmpeg's alternating 4 and 5 cs delays, so it is exactly 24 frames a second).
Usage: python3 Util/folk_lightorb_gif.py /tmp/lightorb /mnt/project-files/screenshots/tavern/r16-lightorb.gif [zoom]"""
import json
import sys

from PIL import Image, ImageDraw

src, dst = sys.argv[1], sys.argv[2]
zoom = int(sys.argv[3]) if len(sys.argv) > 3 else 4
ix = json.load(open(src + "/index.json"))
pw, ph = ix["panel"]
cols = ix["cols"]
frames = []
for p in ix["frames"]:
    im = Image.open(p).convert("RGB")
    im = im.resize((im.width * zoom, im.height * zoom), Image.NEAREST)
    d = ImageDraw.Draw(im)
    for i, lab in enumerate(ix["labels"]):
        x, y = (i % cols) * pw * zoom + 4, (i // cols) * ph * zoom + 3
        d.text((x + 1, y + 1), lab, fill=(0, 0, 0))
        d.text((x, y), lab, fill=(236, 232, 244))
    frames.append(im.quantize(colors=255, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE))
fps = ix.get("fps", 24)
durs = []
for i in range(len(frames)):  # whole centiseconds adding up to the exact rate (24 fps: 4, 4, 5, 4, 4, 5 ... = 4.1667 cs on average)
    nxt = round((i + 1) * 100 / fps)
    durs.append(int(nxt - round(i * 100 / fps)) * 10)
frames[0].save(dst, save_all=True, append_images=frames[1:], duration=durs, loop=0, optimize=False, disposal=1)
print("wrote", dst, len(frames), "frames")
