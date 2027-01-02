#!/usr/bin/env python3
"""GIFs from Util/folk_hold_capture.gd's drawings: each sample's panels side by side, every drawing shown its own length of time (a
panel shorter than the longest loops). Usage: python3 Util/folk_hold_gif.py /tmp/hold /mnt/project-files/screenshots/tavern [zoom] [prefix]"""
import json
import sys

from PIL import Image, ImageDraw

src, dst = sys.argv[1], sys.argv[2]
zoom = int(sys.argv[3]) if len(sys.argv) > 3 else 8
prefix = sys.argv[4] if len(sys.argv) > 4 else "r13-"
BG = (38, 36, 44, 255)
GROUND = (58, 54, 66, 255)
index = json.load(open(src + "/index.json"))
for sample, panels in index.items():
    tracks = []
    for p in panels:
        tr = []
        t = 0
        for path, dur, anim in p["frames"]:
            ms = max(10, round(dur * 1000 / 10) * 10)
            tr.append((t, Image.open(path).convert("RGBA"), anim))
            t += ms
        tracks.append((tr, t))
    total = max(t for _, t in tracks)
    cuts = set()
    for tr, T in tracks:
        k = 0
        while k * T < total:
            for t0, _, _ in tr:
                if k * T + t0 < total:
                    cuts.add(k * T + t0)
            k += 1
    cuts = sorted(cuts)
    cell = 32
    W = cell * len(tracks)
    frames, durs = [], []
    for ci, c in enumerate(cuts):
        img = Image.new("RGBA", (W, cell), BG)
        for x in range(W):
            img.putpixel((x, 30), GROUND)  # under the feet (their lowest row is 29)
        names = []
        for i, (tr, T) in enumerate(tracks):
            tt = c % T
            cur = tr[0]
            for e in tr:
                if e[0] <= tt:
                    cur = e
            img.alpha_composite(cur[1], (i * cell, 0))
            names.append(cur[2])
        big = img.resize((W * zoom, cell * zoom), Image.NEAREST).convert("RGB")
        lab = Image.new("RGB", (W * zoom, 14), BG[:3])
        d = ImageDraw.Draw(lab)
        for i, p in enumerate(panels):
            d.text((i * cell * zoom + 3, 1), (p["label"] + " " + names[i]).strip(), fill=(200, 196, 210))
        out = Image.new("RGB", (W * zoom, cell * zoom + 14), BG[:3])
        out.paste(big, (0, 0))
        out.paste(lab, (0, cell * zoom))
        frames.append(out)
        durs.append((cuts[ci + 1] if ci + 1 < len(cuts) else total) - c)
    path = "%s/%s%s.gif" % (dst, prefix, sample)
    frames[0].save(path, save_all=True, append_images=frames[1:], duration=durs, loop=0, disposal=1)
    print("%s: %d drawings, %d ms" % (path, len(frames), total))
