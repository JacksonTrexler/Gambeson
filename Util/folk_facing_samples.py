#!/usr/bin/env python3
"""Review samples of the head's facing model (docs/folk/facing.md) from frames the Godot runtime rendered from the live part tree:

  godot --headless --path . -s Util/folk_facing_capture.gd -- /tmp/fcap
  python3 Util/folk_facing_samples.py /tmp/fcap [out_dir]

Writes facing-strip.png (every facing, labelled, with and without hair, the head at 8x), facing-sweep.gif (heads sweeping left profile to
right profile and back), look-around.gif (look_calm, look_ordinary, look_frantic side by side) and hair-dangle.gif (curls and long hair
through a run), all nearest-neighbour at 8x on a dark ground."""
import os
import sys
from collections import defaultdict

from PIL import Image, ImageDraw

Z = 8
BG = (58, 64, 72, 255)
SHEET = (30, 30, 36, 255)
LABELS = ["L prof", "L 3/4+", "L 3/4", "L slight", "front", "R slight", "R 3/4", "R 3/4+", "R prof"]


def on_bg(img):
    bg = Image.new("RGBA", img.size, BG)
    bg.alpha_composite(img.convert("RGBA"))
    return bg


def big(img, z=Z):
    return img.resize((img.width * z, img.height * z), Image.NEAREST)


BOX = [None]


def crop_head(img, box=None):
    return img.crop(box or BOX[0] or (2, 0, 22, 18))


def head_box(paths):
    """A 20 x 18 box round the heads of every frame (the opaque pixels of rows 0..11: the crowns), centred."""
    x0, x1, y0 = 32, 0, 32
    for p in paths:
        a = Image.open(p).convert("RGBA").getchannel("A").crop((0, 0, 32, 11))
        b = a.getbbox()
        if b:
            x0, x1, y0 = min(x0, b[0]), max(x1, b[2]), min(y0, b[1])
    cx = (x0 + x1) // 2
    top = max(0, min(y0 - 1, 14))
    return (max(cx - 10, 0), top, max(cx - 10, 0) + 20, top + 18)


def frames(src, prefix):
    out = defaultdict(list)
    for f in sorted(os.listdir(src)):
        if f.startswith(prefix + "__") and f.endswith(".png"):
            parts = f[:-4].split("__")
            out[parts[1]].append(os.path.join(src, f))
    return out


def save_gif(path, ims, ms):
    ims[0].save(path, save_all=True, append_images=ims[1:], duration=ms, loop=0, disposal=2)


def main():
    src = sys.argv[1]
    out = sys.argv[2] if len(sys.argv) > 2 else "/mnt/project-files/screenshots/tavern"
    os.makedirs(out, exist_ok=True)
    BOX[0] = head_box([os.path.join(src, f) for f in os.listdir(src) if f.startswith(("strip__", "sweep__"))])
    # the strip: rows of heads (with hair, bald), a column per facing
    strip = defaultdict(dict)
    for f in os.listdir(src):
        if f.startswith("strip__"):
            _, head, fc, kind = f[:-4].split("__")
            strip[(head, kind)][int(fc)] = Image.open(os.path.join(src, f)).convert("RGBA")
    keys = sorted(strip.keys(), key=lambda k: (k[0], k[1] != "hair"))
    cw, ch = 20 * Z, 18 * Z
    sheet = Image.new("RGBA", (110 + 9 * (cw + 6), 24 + len(keys) * (ch + 6)), SHEET)
    d = ImageDraw.Draw(sheet)
    for i, lab in enumerate(LABELS):
        d.text((110 + i * (cw + 6) + 4, 6), "%d %s" % (i - 4, lab), fill=(220, 220, 220, 255))
    for r, k in enumerate(keys):
        y = 24 + r * (ch + 6)
        d.text((4, y + ch // 2 - 6), "%s (%s)" % k, fill=(220, 220, 220, 255))
        for i in range(9):
            if i in strip[k]:
                sheet.paste(big(on_bg(crop_head(strip[k][i]))), (110 + i * (cw + 6), y))
    sheet.save(os.path.join(out, "facing-strip.png"))
    # the sweep: the heads side by side
    sw = frames(src, "sweep")
    names = sorted(sw)
    n = min(len(v) for v in sw.values())
    ims = []
    for i in range(n):
        fr = Image.new("RGBA", (len(names) * (20 * Z + 6), 18 * Z), SHEET)
        for j, h in enumerate(names):
            fr.paste(big(on_bg(crop_head(Image.open(sw[h][i])))), (j * (20 * Z + 6), 0))
        ims.append(fr)
    save_gif(os.path.join(out, "facing-sweep.gif"), ims, 125)
    # the look-around emotes
    lk = frames(src, "look")
    order = ["look_calm", "look_ordinary", "look_frantic"]
    n = min(len(lk[e]) for e in order)
    ims = []
    for i in range(n):
        fr = Image.new("RGBA", (3 * (20 * Z + 6), 18 * Z + 16), SHEET)
        dd = ImageDraw.Draw(fr)
        for j, e in enumerate(order):
            fr.paste(big(on_bg(crop_head(Image.open(lk[e][i])))), (j * (20 * Z + 6), 16))
            dd.text((j * (20 * Z + 6) + 4, 2), e, fill=(220, 220, 220, 255))
        ims.append(fr)
    save_gif(os.path.join(out, "look-around.gif"), ims, 83)
    # hair dangling through a run (whole figure)
    dg = frames(src, "dangle")
    names = sorted(dg)
    n = min(len(v) for v in dg.values())
    ims = []
    for i in range(n):
        fr = Image.new("RGBA", (len(names) * (32 * Z + 6), 32 * Z), SHEET)
        for j, h in enumerate(names):
            fr.paste(big(on_bg(Image.open(dg[h][i]))), (j * (32 * Z + 6), 0))
        ims.append(fr)
    save_gif(os.path.join(out, "hair-dangle.gif"), ims, 83)
    print("wrote facing-strip.png, facing-sweep.gif, look-around.gif, hair-dangle.gif to", out)


if __name__ == "__main__":
    main()
