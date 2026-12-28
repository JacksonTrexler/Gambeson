#!/usr/bin/env python3
"""GIFs of the live tree's draw rate from Util/folk_rate_capture.gd's drawings, each drawing shown its own length of time (docs/folk/runtime.md,
"Draw rate"). A key drawing gets a dot in the corner. Usage: python3 Util/folk_rate_gif.py /tmp/rate /mnt/project-files/screenshots/tavern [zoom]"""
import json
import sys

from PIL import Image

src, dst = sys.argv[1], sys.argv[2]
zoom = int(sys.argv[3]) if len(sys.argv) > 3 else 8
BG = (38, 36, 44, 255)
KEY = (232, 196, 90, 255)
index = json.load(open(src + "/index.json"))
for name, e in sorted(index.items()):
    frames, durs = [], []
    for path, dur, key in e["frames"]:
        cell = Image.open(path).convert("RGBA")
        img = Image.new("RGBA", cell.size, BG)
        img.alpha_composite(cell)
        if key:
            img.putpixel((1, 1), KEY)
        frames.append(img.resize((cell.width * zoom, cell.height * zoom), Image.NEAREST).convert("RGB"))
        durs.append(max(20, round(dur * 1000)))
    # GIF times are in hundredths: carry the rounding so the loop keeps its real length.
    out, carry = [], 0.0
    for d in durs:
        want = d + carry
        cs = max(2, round(want / 10))
        carry = want - cs * 10
        out.append(cs * 10)
    path = "%s/rate-%s.gif" % (dst, name)
    frames[0].save(path, save_all=True, append_images=frames[1:], duration=out, loop=0, disposal=1)
    print("%s: %d drawings, %d ms, %s a second" % (path, len(frames), sum(out), round(e["rate"])))
