#!/usr/bin/env python3
"""The Starnest demo's seven powered tiles as a labelled sheet (docs/folk/demo.md): each a 3 x 2 field drawn by tileforge.compose (the
Python reference TileCompose is held to), dressed with its power sigil, its word, its name and what a unit ending its turn on it gets (the effect file's
id, or an inline effect's stat and amount).

  python3 Util/starnest_tiles.py [out.png]   (default /mnt/project-files/screenshots/tavern/starnest-tiles.png, 3x)
"""
import os
import re
import sys

from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import tileforge as tf  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
# word -> terrain id (Scripts/FolkDemoDark.gd POWERED)
TILES = [("heal", "healing_star"), ("empower", "empowering_star"), ("protect", "warding_star"), ("energize", "energizing_star"),
         ("debuff", "withering_star"), ("daze", "dazing_star"), ("damage", "searing_star")]
PANEL = (96, 64)
LABEL = 30
GAP = 8
SCALE = 3


def what(tid):
    """'Name: Effect (stat amount)' from the terrain file: its name and its at_end effects (inline or Effects/<id>.tres)."""
    text = open(os.path.join(ROOT, "Terrain/%s.tres" % tid)).read()
    res = text[text.index("\n[resource]\n"):]
    name = re.search(r'^name = "([^"]*)"', res, re.M).group(1).replace(" ??", "")
    subs = {m.group(1): m.group(2) for m in re.finditer(r'\[sub_resource type="Resource" id="([^"]+)"\]\n(.*?)(?=\n\[|\Z)', text, re.S)}
    exts = dict(re.findall(r'\[ext_resource type="Resource" path="res://Effects/([a-z_]+)\.tres" id="([^"]+)"\]', text))
    exts = {v: k for k, v in exts.items()}
    out = []
    m = re.search(r"^at_end = .*?\(\[(.*)\]\)$", res, re.M)
    for ref in re.findall(r'(Sub|Ext)Resource\("([^"]+)"\)', m.group(1) if m else ""):
        if ref[0] == "Ext" and ref[1] in exts:
            out.append(exts[ref[1]])
        elif ref[0] == "Sub" and ref[1] in subs:
            st = re.search(r'stat = "([^"]+)"', subs[ref[1]])
            am = re.search(r"amount = ([-0-9.]+)", subs[ref[1]])
            out.append("%s %s" % (st.group(1) if st else "?", am.group(1) if am else "1"))  # (Effect.amount's default, 1, isn't written)
    return name, ", ".join(out)


def main():
    out_path = sys.argv[1] if len(sys.argv) > 1 else "/mnt/project-files/screenshots/tavern/starnest-tiles.png"
    looks = tf.looks()
    W = GAP + len(TILES) * (PANEL[0] + GAP)
    H = GAP + PANEL[1] + LABEL + GAP
    sheet = Image.new("RGBA", (W, H), (14, 12, 26, 255))
    d = ImageDraw.Draw(sheet)
    for i, (word, tid) in enumerate(TILES):
        x0 = GAP + i * (PANEL[0] + GAP)
        lk = tf.dress(looks[tid], [word])  # its power sigil (wt5-powerlook: the game picks it from the effect's sign, TileCompose.power_words)
        for ty in range(PANEL[1] // 32):
            for tx in range(PANEL[0] // 32):
                px = tf.compose([lk, lk, lk, lk], (tx % tf.MACRO, ty % tf.MACRO), (tx * 3 + ty * 5 + i) % 4)
                for y, row in enumerate(px):
                    for x, c in enumerate(row):
                        sheet.putpixel((x0 + tx * 32 + x, GAP + ty * 32 + y), tuple(c))
        name, eff = what(tid)
        d.text((x0, GAP + PANEL[1] + 2), word, fill=(240, 236, 220, 255))
        d.text((x0, GAP + PANEL[1] + 11), name, fill=(190, 186, 210, 255))
        d.text((x0, GAP + PANEL[1] + 20), eff[:17], fill=(150, 200, 150, 255) if i < 4 else (220, 140, 150, 255))
    sheet = sheet.resize((W * SCALE, H * SCALE), Image.NEAREST)
    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    sheet.save(out_path)
    print("wrote", out_path)


if __name__ == "__main__":
    main()
