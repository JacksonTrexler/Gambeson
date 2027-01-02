#!/usr/bin/env python3
"""Before/after GIF of the tempo (docs/folk/runtime.md "Tempo"): two capture dirs from Util/folk_attack_capture.gd, each figure before and
after side by side, segment by segment (walk, attack + combo, hurt, cast), every drawing held its real length; the shorter side holds its
last drawing until the longer ends. Usage: python3 Util/folk_tempo_gif.py before/ after/ out.gif [zoom]"""
import json, sys
from PIL import Image, ImageDraw, ImageFont
before, after, dst = sys.argv[1], sys.argv[2], sys.argv[3]
zoom = int(sys.argv[4]) if len(sys.argv) > 4 else 8
SEGS = [("walk", {"walk"}), ("attack + combo", {"attacking", "attacking.combo"}), ("hurt", {"hurt"}), ("cast", {"cast"})]
PH = {"in": (90, 140, 220), "strike": (230, 90, 70), "out": (110, 190, 120), "settle": (220, 200, 90), "": (70, 70, 80)}
BG = (38, 36, 44)
B, A = json.load(open(before + "/index.json")), json.load(open(after + "/index.json"))
figs = list(B.keys())
cols = []
for f in figs:
    cols.append(("before", f, B[f]))
    cols.append(("after", f, A[f]))
cell = Image.open(B[figs[0]][0][0]).size
W, H = cell[0] * zoom, cell[1] * zoom
try:
    font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 12)
except Exception:
    font = ImageFont.load_default()
top, bar = 40, zoom
frames, durs = [], []
carry = 0.0
for name, anims in SEGS:
    seqs = []
    for tag, f, idx in cols:
        t, seq = 0.0, []
        for path, dur, an, ph, sm in idx:
            if an in anims:
                seq.append((t, path, ph, sm))
                t += dur
        seqs.append((seq, t))
    total = max(s[1] for s in seqs)
    cuts = sorted({round(x[0], 4) for s in seqs for x in s[0]} | {round(total, 4)})
    for ci in range(len(cuts) - 1):
        t0 = cuts[ci]
        img = Image.new("RGB", (W * len(cols), top + H + bar * 2), BG)
        d = ImageDraw.Draw(img)
        for i, (tag, f, idx) in enumerate(cols):
            seq, end = seqs[i]
            cur = None
            for s in seq:
                if s[0] <= t0 + 1e-6:
                    cur = s
            if cur is None:
                continue
            im = Image.open(cur[1]).convert("RGBA").resize((W, H), Image.NEAREST)
            img.paste(im, (i * W, top), im)
            n = len(seq)
            d.text((i * W + 6, 4), "%s %s" % (f.replace("u-", "").replace("-ai", ""), tag), fill=(230, 230, 230), font=font)
            d.text((i * W + 6, 20), "%s: %d in %.2f s, %.1f/s" % (name, n, end, n / end if end else 0), fill=(180, 180, 190), font=font)
            if t0 >= end - 1e-6:
                d.text((i * W + W - 48, top + 4), "held", fill=(120, 120, 130), font=font)
            d.rectangle([i * W + 2, top + H + 2, i * W + W - 3, top + H + bar], fill=PH.get(cur[2], PH[""]))
            if cur[3]:
                d.rectangle([i * W + W // 2 - 8, top + H + bar + 2, i * W + W // 2 + 8, top + H + 2 * bar - 2], fill=(230, 90, 70))
        frames.append(img)
        dt = cuts[ci + 1] - t0 + carry
        ms = max(20, int(round(dt * 100)) * 10)
        carry = dt - ms / 1000.0
        durs.append(ms)
    # a short pause between segments
    durs[-1] += 400
frames[0].save(dst, save_all=True, append_images=frames[1:], duration=durs, loop=0, optimize=False, disposal=1)
print(dst, len(frames), "frames", sum(durs) / 1000.0, "s")
