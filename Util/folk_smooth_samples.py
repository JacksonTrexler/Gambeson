#!/usr/bin/env python3
"""Before/after samples of the live tree's motion (Util/folk_smooth_capture.gd writes the drawings).

    python3 Util/folk_smooth_samples.py <before dir> <after dir> [out dir]

Writes smooth-<anim>.gif (each figure a row, before | after, 8x, 24 fps) and smooth-onion.png (every drawing of a move laid over the
others, faint, with the paths of the wrists, head, hips and ankles drawn through them: before | after).
"""
import json
import os
import sys

from PIL import Image, ImageDraw, ImageFont

Z = 8
CELL = 32
BG = (36, 34, 44, 255)
PATHS = {"wrist_r": (255, 96, 80), "wrist_l": (255, 200, 64), "head": (120, 220, 255), "pelvis": (160, 255, 140),
         "ankle_r": (230, 140, 255), "elbow_r": (255, 150, 150)}


def frames(d, stem):
    out = []
    i = 0
    while os.path.exists(os.path.join(d, "%s-%03d.png" % (stem, i))):
        out.append(Image.open(os.path.join(d, "%s-%03d.png" % (stem, i))).convert("RGBA"))
        i += 1
    meta = None
    if os.path.exists(os.path.join(d, stem + ".json")):
        meta = json.load(open(os.path.join(d, stem + ".json")))
    return out, meta


def big(img):
    return img.resize((img.width * Z, img.height * Z), Image.NEAREST)


def label(draw, x, y, text):
    font = ImageFont.load_default()
    draw.text((x, y), text, fill=(220, 220, 230, 255), font=font)


def gif(rows, path):
    """rows: [(name, before frames, after frames)]"""
    n = max(max(len(b), len(a)) for _, b, a in rows)
    W = 2 * CELL * Z + 3 * 8
    H = len(rows) * (CELL * Z + 16) + 16
    out = []
    for k in range(n):
        im = Image.new("RGBA", (W, H), BG)
        d = ImageDraw.Draw(im)
        label(d, 8, 2, "before")
        label(d, 16 + CELL * Z, 2, "after")
        for r, (name, b, a) in enumerate(rows):
            y = 16 + r * (CELL * Z + 16)
            label(d, 8, y + CELL * Z + 2, name)
            for c, fr in enumerate((b, a)):
                if fr:
                    cell = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
                    cell.alpha_composite(fr[k % len(fr)])
                    im.alpha_composite(big(cell), (8 + c * (CELL * Z + 8), y))
        out.append(im.convert("RGB").quantize(colors=255, method=Image.Quantize.MEDIANCUT))
    out[0].save(path, save_all=True, append_images=out[1:], duration=42, loop=0, disposal=1)


def onion(fr, meta):
    im = Image.new("RGBA", (CELL * Z, CELL * Z), BG)
    for f in fr:
        ghost = big(f)
        a = ghost.getchannel("A").point(lambda v: v * 40 // 255)
        ghost.putalpha(a)
        im.alpha_composite(ghost)
    if meta:
        d = ImageDraw.Draw(im)
        for j, col in PATHS.items():
            pts = [((f["joints"][j][0] + 0.5) * Z, (f["joints"][j][1] + 0.5) * Z) for f in meta["frames"] if j in f["joints"]]
            if len(pts) > 1:
                d.line(pts + ([pts[0]] if meta.get("loop") else []), fill=col + (200,), width=2)
            for i, (x, y) in enumerate(pts):
                key = meta["frames"][i]["step"] == 0
                r = 3 if key else 2
                d.rectangle([x - r, y - r, x + r, y + r], fill=col + (255,) if key else col + (150,))
    return im


def main():
    bdir, adir = sys.argv[1], sys.argv[2]
    out = sys.argv[3] if len(sys.argv) > 3 else "/mnt/project-files/screenshots/tavern"
    os.makedirs(out, exist_ok=True)
    stems = sorted({f[:-5] for f in os.listdir(adir) if f.endswith(".json")})
    groups = {"walk": ["walk"], "attack": ["attacking", "attack"], "cast": ["cast"], "idle": ["idle"]}
    for g, anims in groups.items():
        rows = []
        for s in stems:
            fig, anim = s.rsplit("-", 1) if not any(s.endswith("-" + a) for a in anims) else (s[: s.rfind("-")], s[s.rfind("-") + 1:])
            if anim not in anims:
                continue
            b, _ = frames(bdir, s)
            a, _ = frames(adir, s)
            if a:
                rows.append(("%s %s" % (fig.replace("u-", "").replace("-ai", ""), anim), b, a))
        if rows:
            gif(rows[:4], os.path.join(out, "smooth-%s.gif" % g))
            print("smooth-%s.gif" % g, len(rows[:4]), "rows")
    picks = ["u-barbarian-greataxe-ai-attacking", "u-orc-cleric-symbol-ai-attack", "u-wizard-classic-ai-cast", "u-starman-ai-walk",
             "u-orc-cleric-symbol-ai-walk"]
    tiles = []
    for s in picks:
        b, bm = frames(bdir, s)
        a, am = frames(adir, s)
        if a:
            tiles.append((s, onion(b, bm) if b else None, onion(a, am)))
    W = 2 * CELL * Z + 24
    H = len(tiles) * (CELL * Z + 16) + 16
    im = Image.new("RGBA", (W, H), BG)
    d = ImageDraw.Draw(im)
    label(d, 8, 2, "before (every drawing, joint paths)")
    label(d, 16 + CELL * Z, 2, "after")
    for r, (s, b, a) in enumerate(tiles):
        y = 16 + r * (CELL * Z + 16)
        label(d, 8, y + CELL * Z + 2, s.replace("u-", "").replace("-ai-", " "))
        if b:
            im.alpha_composite(b, (8, y))
        im.alpha_composite(a, (16 + CELL * Z, y))
    im.convert("RGB").save(os.path.join(out, "smooth-onion.png"))
    print("smooth-onion.png", len(tiles), "rows")


if __name__ == "__main__":
    main()
