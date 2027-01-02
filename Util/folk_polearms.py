#!/usr/bin/env python3
"""Round 24's hand items ?? (docs/folk/weapons.md "Ground items"): a spear, a trident, a pitchfork, a cane, a javelin and a broomstick,
drawn from shaft parameters on the 24 x 24 weapon canvas (the grip at 12, 12; a shaft at the staff's slope, a column every three rows).

Jackson, 2027-01-02: "new weapons: spear, trident/pitchfork, cane, javelin", "classic witch unit with large brimmed cap, broomstick".

Each is a shaft (wood, or ash for the spear and javelin) from `foot` (rows under the grip) to `top` (rows over it), with a head drawn over
its top from a small pixel map (steel tones s S H, iron i I, straw b B, a wrapped grip w): the spear's leaf blade, the trident's three
prongs, the pitchfork's two long tines, the cane's crook, the javelin's slim head, the broom's bristles at the foot. Every one that
reaches the ground is tagged `ground` (docs/folk/weapons.md: FolkHold stands it and may lean on it).

  python3 Util/folk_polearms.py art     # Assets/parts/weapon/<name>-nne-ai.png, sidecars, .tres
"""
import json
import os

import folk

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ART_DIR = "Assets/parts/weapon"

ASH = ["#4a3a26", "#5e4a30", "#74603e"]  # 1 2 3: a pale haft
WOOD = ["#3d3428", "#483828", "#4f3b28"]  # 4 5 6: dark wood (the staff's)
STEEL = ["#5a606b", "#7f8794", "#b4bcc8"]  # s S H
IRON = ["#3c3e44", "#5c5f66"]  # i I
STRAW = ["#7a5e2a", "#a8863e", "#cfae5a"]  # b B Y
WRAP = ["#3a2418", "#5a3a26"]  # w W: a leather wrap
KEY = {"1": ASH[0], "2": ASH[1], "3": ASH[2], "4": WOOD[0], "5": WOOD[1], "6": WOOD[2], "s": STEEL[0], "S": STEEL[1], "H": STEEL[2],
       "i": IRON[0], "I": IRON[1], "b": STRAW[0], "B": STRAW[1], "Y": STRAW[2], "w": WRAP[0], "W": WRAP[1]}
MATS = {"1": ("leather", ASH), "2": ("leather", ASH), "3": ("leather", ASH), "4": ("leather", WOOD), "5": ("leather", WOOD),
        "6": ("leather", WOOD), "s": ("metal", STEEL), "S": ("metal", STEEL), "H": ("metal", STEEL), "i": ("metal", IRON),
        "I": ("metal", IRON), "b": ("cloth", STRAW), "B": ("cloth", STRAW), "Y": ("cloth", STRAW), "w": ("trim", WRAP), "W": ("trim", WRAP)}


def sx(y):
    """The shaft's column at row y: 12 at the grip row, a column toward screen right every three rows up (the staff's slope)."""
    return 12 + (12 - y + (1 if y < 12 else 0)) // 3 if y <= 12 else 12 - (y - 12 + 2) // 3


def shaft(top, foot, tones):
    """{(x, y): key} of a shaft from `top` rows over the grip to `foot` rows under it, lit every third pixel (a grain)."""
    out = {}
    for y in range(12 - top, 12 + foot + 1):
        k = (y - (12 - top)) % 3
        out[(sx(y), y)] = tones[2] if k == 0 else (tones[1] if k == 1 else tones[0])
    return out


def over(base, rows, y0, anchor_x=None):
    """A small map laid over base: rows of strings, top row at y0, each row's "@" (or its first column) on the shaft's column there."""
    out = dict(base)
    for i, row in enumerate(rows):
        y = y0 + i
        ax = row.index("@") if "@" in row else 0
        for j, c in enumerate(row):
            if c in ". ":
                continue
            x = sx(y) + j - ax if anchor_x is None else anchor_x + j
            out[(x, y)] = c if c != "@" else "S"
    return out


def spear():
    s = shaft(10, 11, "123")
    return over(s, [" H", "H@", "HS", "S@s", ".@s", ".s", "w@", "W@"], 0)


def trident():
    s = shaft(9, 11, "456")
    return over(s, ["H.H.H", "S.S.S", "S.@.s", "sSSSs", "..@", "..i"], 0)


def pitchfork():
    s = shaft(9, 11, "123")
    return over(s, ["H..H", "S..S", "S..S", "s..s", "sSS@", "..@"], 0)


def cane():
    s = shaft(1, 11, "456")
    hook = {(12, 10): "6", (13, 9): "6", (14, 9): "5", (15, 10): "5", (15, 11): "4"}
    s.update(hook)
    s[(sx(23), 23)] = "i"  # an iron ferrule at the foot
    return s


def javelin():
    s = shaft(7, 8, "123")
    return over(s, [" H", "H@", "S@", ".s", "w@"], 12 - 7 - 2)


def broom():
    s = shaft(12, 7, "456")
    fan = [(19, "w@"), (20, "B@b"), (21, "YB@b"), (22, "YBB@bb"), (23, "B.B@b.b")]
    for y, row in fan:
        ax = row.index("@")
        for j, c in enumerate(row):
            if c == ".":
                continue
            s[(sx(y) + j - ax, y)] = c if c != "@" else "b"
    return s


PARTS = {  # name: (title, drawing, sidecar extras)
    "spear": ("spear ??", spear, {"class": "polearm", "grip": "hand_half", "hilt": 4, "grip_sets": {"one": "standard", "two": "pole"}}),
    "trident": ("trident ??", trident, {"class": "polearm", "grip": "hand_half", "hilt": 4, "grip_sets": {"one": "standard", "two": "pole"}}),
    "pitchfork": ("pitchfork ??", pitchfork, {"class": "polearm", "grip": "hand_half", "hilt": 4, "grip_sets": {"one": "standard", "two": "pole"}}),
    "cane": ("cane ??", cane, {"class": "staff"}),
    "javelin": ("javelin ??", javelin, {"class": "polearm", "grip": "one"}),
    "broomstick": ("broomstick ??", broom, {"class": "staff"}),
}

TRES = """[gd_resource type="Resource" script_class="SpritePart" format=3]

[ext_resource type="Script" path="res://addons/paperdoll/sprite_part.gd" id="1_part"]
[ext_resource type="Texture2D" path="res://{png}" id="2_tex"]

[resource]
script = ExtResource("1_part")
slot = &"weapon"
texture = ExtResource("2_tex")
title = "{title}"
ai = true
"""


def cmd_art():
    from PIL import Image
    for name, (title, draw, extra) in PARTS.items():
        stem = os.path.join(ART_DIR, "%s-nne-ai" % name)
        img = Image.new("RGBA", (24, 24), (0, 0, 0, 0))
        mats = {}
        for (x, y), c in sorted(draw().items(), key=lambda kv: (kv[0][1], kv[0][0])):
            if not (0 <= x < 24 and 0 <= y < 24):
                continue
            h = KEY[c]
            img.putpixel((x, y), (int(h[1:3], 16), int(h[3:5], 16), int(h[5:7], 16), 255))
            m, tones = MATS[c]
            mats[m] = sorted(set(mats.get(m, [])) | set(tones))  # steel and iron are both metal: keep every tone
        folk.save_png(img, os.path.join(ROOT, stem + ".png"))
        side = {"title": title, "ai": True, "slot": "weapon", "body": "medium", "materials": mats}
        side.update(extra)
        with open(os.path.join(ROOT, stem + ".json"), "w") as f:
            json.dump(side, f, indent=1)
            f.write("\n")
        with open(os.path.join(ROOT, stem + ".tres"), "w") as f:
            f.write(TRES.format(png=stem + ".png", title=title))
        print("wrote", stem + ".png")


if __name__ == "__main__":
    import sys
    {"art": cmd_art}[sys.argv[1] if len(sys.argv) > 1 else "art"]()
