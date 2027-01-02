#!/usr/bin/env python3
"""The jump attack's GIF and key strip from Util/folk_jump_capture.gd (docs/folk/combat.md "Jump attack"): each figure side by side on its
tall canvas, every drawing held its real length of time, a ground line under each, a label, a bar for the phase (blue in, white launch,
red strike, green out, yellow settle; a dot on smeared drawings). Usage:
python3 Util/folk_jump_gif.py /tmp/jmp out.gif [zoom] [labels: a|b|c] [keys.png]"""
import json
import sys

from PIL import Image, ImageDraw

src, dst = sys.argv[1], sys.argv[2]
zoom = int(sys.argv[3]) if len(sys.argv) > 3 else 8
labels = sys.argv[4].split("|") if len(sys.argv) > 4 and sys.argv[4] else []
keys_png = sys.argv[5] if len(sys.argv) > 5 else None
BG = (38, 36, 44)
GROUND = (64, 60, 72)
PH = {"in": (90, 140, 220), "launch": (235, 235, 240), "strike": (230, 90, 70), "out": (110, 190, 120), "settle": (220, 200, 90), "": (70, 70, 80)}
index = json.load(open(src + "/index.json"))
names = list(index.keys())
cell = Image.open(index[names[0]][0][0]).size
W, H = cell[0] * zoom, cell[1] * zoom
LH = 12 if labels else 0
BAR = max(4, zoom)


def ground_row(n):  # the lowest drawn row of the figure's first drawing (it stands there)
    im = Image.open(index[n][0][0]).convert("RGBA")
    return im.getbbox()[3]


def tile(path):
    c = Image.open(path).convert("RGBA")
    bg = Image.new("RGBA", c.size, BG + (255,))
    return bg, c


def draw_cell(path, gy):
    bg, c = tile(path)
    d = ImageDraw.Draw(bg)
    d.line([(2, gy), (c.size[0] - 3, gy)], fill=GROUND + (255,))
    bg.alpha_composite(c)
    return bg.resize((W, H), Image.NEAREST).convert("RGB")


grounds = {n: ground_row(n) for n in names}
seqs = {}
for n in names:
    t, seq = 0.0, []
    for row in index[n]:
        seq.append((t, row))
        t += row[1]
    seqs[n] = (seq, t)
total = max(e[1] for e in seqs.values())
cuts = sorted({round(s[0], 4) for e in seqs.values() for s in e[0]} | {round(total, 4)})
frames, durs = [], []
for ci in range(len(cuts) - 1):
    t0 = cuts[ci]
    img = Image.new("RGB", (W * len(names), LH + H + BAR), BG)
    d = ImageDraw.Draw(img)
    for i, n in enumerate(names):
        seq, end = seqs[n]
        cur = seq[-1][1]
        for s in seq:
            if s[0] <= t0 + 1e-6 and t0 < end:
                cur = s[1]
        img.paste(draw_cell(cur[0], grounds[n]), (i * W, LH))
        if labels and i < len(labels):
            d.text((i * W + 4, 1), labels[i], fill=(230, 230, 230))
        d.rectangle([i * W, LH + H, i * W + W - 1, LH + H + BAR - 1], fill=PH.get(cur[3], PH[""]))
        if cur[4]:
            d.rectangle([i * W + W - BAR, LH + H, i * W + W - 1, LH + H + BAR - 1], fill=(255, 255, 255))
    frames.append(img)
    durs.append((cuts[ci + 1] - t0) * 1000)
out, carry = [], 0.0
for dd in durs:
    want = dd + carry
    cs = max(2, round(want / 10))
    carry = want - cs * 10
    out.append(cs * 10)
frames[0].save(dst, save_all=True, append_images=frames[1:], duration=out, loop=0, disposal=1)
print("%s: %d frames, %d ms" % (dst, len(frames), sum(out)))
if keys_png:  # each figure's key drawings in a row, labelled with the key's stage and how long it is held (ms)
    z = max(3, zoom // 2)
    rows = []
    for i, n in enumerate(names):
        ks = [r for r in index[n] if len(r) < 8 or r[7] == 0]
        r = Image.new("RGB", (len(ks) * cell[0] * z, cell[1] * z + 12 + (12 if labels else 0)), BG)
        dr = ImageDraw.Draw(r)
        if labels and i < len(labels):
            dr.text((4, 0), labels[i], fill=(230, 230, 230))
        y0 = 12 if labels else 0
        for j, row in enumerate(ks):
            bg, c = tile(row[0])
            ImageDraw.Draw(bg).line([(2, grounds[n]), (c.size[0] - 3, grounds[n])], fill=GROUND + (255,))
            bg.alpha_composite(c)
            r.paste(bg.resize((cell[0] * z, cell[1] * z), Image.NEAREST).convert("RGB"), (j * cell[0] * z, y0))
            dr.text((j * cell[0] * z + 3, y0 + cell[1] * z), "%s" % (row[5] if len(row) > 5 and row[5] else row[3]), fill=PH.get(row[3], (200, 200, 200)))
        rows.append(r)
    Wk = max(r.size[0] for r in rows)
    o = Image.new("RGB", (Wk, sum(r.size[1] for r in rows)), BG)
    y = 0
    for r in rows:
        o.paste(r, (0, y))
        y += r.size[1]
    o.save(keys_png)
    print(keys_png, o.size)
