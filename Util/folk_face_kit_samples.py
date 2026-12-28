#!/usr/bin/env python3
"""Review samples of the face kit (docs/folk/face.md "The face kit") from frames the Godot runtime rendered from the live part tree:

  godot --headless --path . -s Util/folk_face_kit_capture.gd -- /tmp/fkit
  python3 Util/folk_face_kit_samples.py /tmp/fkit [out_dir]

Writes face-anchors.png (one head across the facings, plain and with its anchors marked), face-options.png (a grid of face shapes, eye
shapes, eye distances, brows, noses, mouths, ears, accessories and jewelry), face-sweep2.gif (several heads sweeping their facings) and
jewelry.gif (a necklace and earrings through a walk and a run), all nearest-neighbour at 8x on a dark ground."""
import json
import os
import sys
from collections import defaultdict

from PIL import Image, ImageDraw

Z = 8
BG = (58, 64, 72, 255)
SHEET = (30, 30, 36, 255)
INK = (220, 220, 220, 255)
LABELS = ["L prof", "L 3/4+", "L 3/4", "L slight", "front", "R slight", "R 3/4", "R 3/4+", "R prof"]
MARK = {"eye": (90, 200, 255, 255), "nose": (255, 200, 60, 255), "mouth": (255, 90, 90, 255), "cheek": (140, 230, 120, 255),
        "lobe": (220, 120, 255, 255)}


def on_bg(img):
    bg = Image.new("RGBA", img.size, BG)
    bg.alpha_composite(img.convert("RGBA"))
    return bg


def big(img, z=Z):
    return img.resize((img.width * z, img.height * z), Image.NEAREST)


def head_box(paths, w=16, h=14):
    """A w x h box round the heads (the opaque pixels of rows 0..11: the crowns), centred."""
    x0, x1, y0 = 32, 0, 32
    for p in paths:
        a = Image.open(p).convert("RGBA").getchannel("A").crop((0, 0, 32, 11))
        b = a.getbbox()
        if b:
            x0, x1, y0 = min(x0, b[0]), max(x1, b[2]), min(y0, b[1])
    cx = (x0 + x1) // 2
    top = max(0, min(y0 - 1, 14))
    return (max(cx - w // 2, 0), top, max(cx - w // 2, 0) + w, top + h)


def frames(src, prefix):
    out = defaultdict(list)
    for f in sorted(os.listdir(src)):
        if f.startswith(prefix + "__") and f.endswith(".png"):
            parts = f[:-4].split("__")
            out[parts[1]].append(os.path.join(src, f))
    return out


def save_gif(path, ims, ms):
    ims[0].save(path, save_all=True, append_images=ims[1:], duration=ms, loop=0, disposal=2)


def anchors(src, out):
    marks = json.load(open(os.path.join(src, "anchors.json")))
    paths = [os.path.join(src, "anchors__%d.png" % i) for i in range(9)]
    box = head_box(paths)
    cw, ch = (box[2] - box[0]) * Z, (box[3] - box[1]) * Z
    sheet = Image.new("RGBA", (9 * (cw + 6) + 6, 2 * (ch + 6) + 60), SHEET)
    d = ImageDraw.Draw(sheet)
    for i, lab in enumerate(LABELS):
        d.text((6 + i * (cw + 6) + 4, 6), "%d %s" % (i - 4, lab), fill=INK)
        im = Image.open(paths[i]).convert("RGBA")
        plain = big(on_bg(im.crop(box)))
        sheet.paste(plain, (6 + i * (cw + 6), 22))
        marked = plain.copy()
        md = ImageDraw.Draw(marked)
        for kind, x, y in marks[str(i)]:
            px, py = (x - box[0]) * Z, (y - box[1]) * Z
            md.rectangle((px + 1, py + 1, px + Z - 2, py + Z - 2), outline=MARK[kind], width=2)
        sheet.paste(marked, (6 + i * (cw + 6), 28 + ch))
    x = 6
    for kind, col in MARK.items():
        d.rectangle((x, 2 * ch + 40, x + 10, 2 * ch + 50), outline=col, width=2)
        d.text((x + 14, 2 * ch + 39), kind, fill=INK)
        x += 90
    sheet.save(os.path.join(out, "face-anchors.png"))


def options(src, out):
    groups = json.load(open(os.path.join(src, "options.json")))
    order = ["shape", "eyes", "eye_distance", "eye_distance_dot", "brows", "nose", "mouth", "ears", "accessory", "jewelry"]
    paths = [os.path.join(src, f) for f in os.listdir(src) if f.startswith("opt__")]
    box = head_box(paths, 14, 15)
    cw, ch = (box[2] - box[0]) * Z, (box[3] - box[1]) * Z
    cols = max(len(v) for v in groups.values())
    sheet = Image.new("RGBA", (120 + cols * (cw + 6), sum(ch + 22 for g in order if g in groups) + 8), SHEET)
    d = ImageDraw.Draw(sheet)
    y = 4
    for g in order:
        if g not in groups:
            continue
        d.text((4, y + ch // 2), g.replace("_", " "), fill=INK)
        for j, n in enumerate(groups[g]):
            im = Image.open(os.path.join(src, "opt__%s__%s.png" % (g, n))).convert("RGBA")
            sheet.paste(big(on_bg(im.crop(box))), (120 + j * (cw + 6), y + 14))
            d.text((120 + j * (cw + 6) + 2, y), n.replace("_", " ")[:18], fill=INK)
        y += ch + 22
    sheet.save(os.path.join(out, "face-options.png"))


def sweep(src, out):
    sw = frames(src, "sweep")
    names = sorted(sw)
    box = head_box([p for v in sw.values() for p in v])
    cw, ch = (box[2] - box[0]) * Z, (box[3] - box[1]) * Z
    n = min(len(v) for v in sw.values())
    ims = []
    for i in range(n):
        fr = Image.new("RGBA", (len(names) * (cw + 6), ch + 16), SHEET)
        dd = ImageDraw.Draw(fr)
        for j, h in enumerate(names):
            fr.paste(big(on_bg(Image.open(sw[h][i]).convert("RGBA").crop(box))), (j * (cw + 6), 16))
            dd.text((j * (cw + 6) + 4, 2), h, fill=INK)
        ims.append(fr)
    save_gif(os.path.join(out, "face-sweep2.gif"), ims, 160)


def jewelry(src, out):
    jw = frames(src, "jewel")
    ims = []
    for an in ["walk", "run"]:
        for p in jw[an]:
            im = Image.open(p).convert("RGBA").crop((4, 0, 28, 30))
            fr = Image.new("RGBA", (im.width * Z, im.height * Z + 16), SHEET)
            fr.paste(big(on_bg(im)), (0, 16))
            ImageDraw.Draw(fr).text((4, 2), an, fill=INK)
            ims.append(fr)
    save_gif(os.path.join(out, "jewelry.gif"), ims, 110)


def main():
    src = sys.argv[1]
    out = sys.argv[2] if len(sys.argv) > 2 else "/mnt/project-files/screenshots/tavern"
    os.makedirs(out, exist_ok=True)
    anchors(src, out)
    options(src, out)
    sweep(src, out)
    jewelry(src, out)
    print("wrote face-anchors.png, face-options.png, face-sweep2.gif, jewelry.gif to", out)


if __name__ == "__main__":
    main()
