#!/usr/bin/env python3
"""Folk items: any item in either hand (docs/folk/runtime.md; Jackson, 2026-12-27: "is component animation system flexible enough that a
rogue could use a holy symbol in one hand and a wand in the other?", "if a halfling rogue wants to use a staff that needs to be possible,
same with an orc using a holy symbol").

  python3 Util/folk_items.py art     # the new items' art (wand, orb): Assets/parts/weapon/*-ai.png, sidecars, .tres
  python3 Util/folk_items.py build   # the catalogue overlay Assets/rigs/folk.d/72-items.json

The catalogue names every hand item with its tags (one_hand, two_hand, hand_half, light, heavy, reach, blade, point, focus, held_up,
upright, hang, shield, bow, staff, reads) and grip points (tip: where its energy and smear start, slide: a long shaft the hand may slide
along). The Godot runtime (addons/paperdoll/folk_items.gd, FolkItems) reads it: drawing in either hand, the off hand's hold by tags, the
tag presets (the old weapon sets), the casting gate for a focus. The Python reference draws the old items as before; items in the other
hand and the new tags are runtime-only (the live part tree).
"""
import json
import os
import sys

import folk

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ART_DIR = "Assets/parts/weapon"
OVERLAY = "Assets/rigs/folk.d/72-items.json"

WOOD = ["#3d3428", "#483828", "#4f3b28"]  # a wand's haft (the staff's leather tones): 1 2 3
GEM = ["#3a2f6e", "#5b4aa8", "#8f7fe0", "#e6e0ff"]  # violet glass: D M L H
BRASS = ["#5e4a22", "#75602c", "#8c7434"]  # t T B
KEY = {"1": WOOD[0], "2": WOOD[1], "3": WOOD[2], "D": GEM[0], "M": GEM[1], "L": GEM[2], "H": GEM[3],
       "t": BRASS[0], "T": BRASS[1], "B": BRASS[2]}
MATS = {"1": ("leather", WOOD), "2": ("leather", WOOD), "3": ("leather", WOOD), "D": ("accessory", GEM), "M": ("accessory", GEM),
        "L": ("accessory", GEM), "H": ("accessory", GEM), "t": ("trim", BRASS), "T": ("trim", BRASS), "B": ("trim", BRASS)}


def _pts(spec):
    out = {}
    for y, row in spec:
        for x, c in row.items():
            out[(x, y)] = c
    return out


# The wand: a short haft at the staff's slope (three rows a column, through the grip at 12,12), a brass ferrule, a violet gem tip.
WAND = _pts([(14, {11: "1"}), (13, {11: "2"}), (12, {12: "2"}), (11, {12: "3"}), (10, {12: "2"}), (9, {13: "3"}), (8, {13: "B"}),
             (7, {13: "L"}), (6, {14: "H"}), (5, {14: "M"})])
# The orb: a 5 px glass ball resting in the palm (the hand at 12,12), lit from the top left, a brass cradle under it.
WAND_NE = _pts([(13, {11: "1"}), (12, {12: "2"}), (11, {13: "3"}), (10, {14: "2"}), (9, {15: "B"}), (8, {16: "L"}), (7, {17: "H"})])
ORB = _pts([(12, {12: "T"}), (7, {11: "M", 12: "L", 13: "M"}),
            (8, {10: "M", 11: "L", 12: "H", 13: "L", 14: "D"}),
            (9, {10: "M", 11: "L", 12: "L", 13: "M", 14: "D"}),
            (10, {10: "D", 11: "M", 12: "M", 13: "M", 14: "D"}),
            (11, {11: "t", 12: "D", 13: "t"})])

PARTS = {
    "wand": ("wand ??", "weapon", "dagger", {}, {"nne": WAND, "ne": WAND_NE}),
    "orb": ("orb ??", "offhand", "tome", {"rig": "folk", "hold": "present"}, {"nne": ORB}),
}

TRES = """[gd_resource type="Resource" script_class="SpritePart" format=3]

[ext_resource type="Script" path="res://addons/paperdoll/sprite_part.gd" id="1_part"]
[ext_resource type="Texture2D" path="res://{png}" id="2_tex"]
{extra}
[resource]
script = ExtResource("1_part")
slot = &"{slot}"
texture = ExtResource("2_tex")
title = "{title}"
ai = true
{poses}"""


def cmd_art():
    from PIL import Image
    for name, (title, slot, cls, extra, drawn) in PARTS.items():
        for orient, pts in drawn.items():
            stem = os.path.join(ART_DIR, "%s-%s-ai" % (name, orient))
            img = Image.new("RGBA", (24, 24), (0, 0, 0, 0))
            mats = {}
            for (x, y), c in sorted(pts.items()):
                h = KEY[c]
                img.putpixel((x, y), (int(h[1:3], 16), int(h[3:5], 16), int(h[5:7], 16), 255))
                m, tones = MATS[c]
                mats[m] = tones
            folk.save_png(img, os.path.join(ROOT, stem + ".png"))  # unchanged pixels: the file left as it is
            side = {"title": title, "ai": True, "slot": slot, "body": "medium", "materials": mats, "class": cls}
            side.update(extra)
            if orient != "nne":
                side["pose"] = orient
            with open(os.path.join(ROOT, stem + ".json"), "w") as f:
                json.dump(side, f, indent=1)
                f.write("\n")
            print("wrote", stem + ".png")
        rest = os.path.join(ART_DIR, "%s-nne-ai" % name)
        others = [o for o in drawn if o != "nne"]
        ext = "".join('[ext_resource type="Texture2D" path="res://%s-%s-ai.png" id="%d_%s"]\n' % (os.path.join(ART_DIR, name), o, 3 + i, o)
                      for i, o in enumerate(others))
        poses = ("poses = {\n" + ",\n".join('&"%s": ExtResource("%d_%s")' % (o, 3 + i, o) for i, o in enumerate(others)) + "\n}\n") if others else ""
        with open(os.path.join(ROOT, rest + ".tres"), "w") as f:
            f.write(TRES.format(png=rest + ".png", extra=ext, slot=slot, title=title, poses=poses))


W = "Assets/parts/weapon/"
CATALOGUE = {
    # the old weapons: their tags give the same weapon set the old rules did (the tag presets; Tests/folk_runtime_test.gd checks)
    "duelist-sword": {"part": "Assets/parts-sample/duelist-sword-nne-ai.png", "tags": ["one_hand", "blade"]},
    "dagger": {"part": W + "dagger-nne-ai.png", "tags": ["one_hand", "light", "blade", "point"]},
    "axe": {"part": W + "axe-nne-ai.png", "tags": ["one_hand", "blade"]},
    "mace": {"part": W + "mace-nne-ai.png", "tags": ["one_hand", "blunt"]},
    "warhammer": {"part": W + "warhammer-nne-ai.png", "tags": ["one_hand", "heavy"]},
    "bastard-sword": {"part": W + "bastard-sword-nne-ai.png", "tags": ["hand_half", "blade"]},
    "claymore": {"part": W + "claymore-nne-ai.png", "tags": ["two_hand", "blade", "greatsword"]},
    "halberd": {"part": W + "halberd-nne-ai.png", "tags": ["two_hand", "reach"], "slide": True},
    "maul": {"part": W + "maul-nne-ai.png", "tags": ["two_hand", "heavy"]},
    "staff": {"part": W + "staff-nne-ai.png", "tags": ["one_hand", "reach", "staff", "focus"], "slide": True},
    "bow": {"part": W + "bow-n-ai.png", "tags": ["two_hand", "bow"]},
    # the off-hand trinkets
    "holy-symbol": {"part": W + "holy-symbol-nne-ai.png", "tags": ["one_hand", "focus", "held_up", "upright"]},
    "tome": {"part": W + "tome-nne-ai.png", "tags": ["one_hand", "focus", "upright", "reads"]},
    "lantern": {"part": W + "lantern-nne-ai.png", "tags": ["one_hand", "hang", "upright"]},
    "coin-pouch": {"part": W + "coin-pouch-nne-ai.png", "tags": ["one_hand", "hang", "upright"]},
    "buckler": {"part": W + "buckler-nne-ai.png", "tags": ["one_hand", "shield", "upright"]},
    "round-shield": {"part": W + "round-shield-nne-ai.png", "tags": ["one_hand", "shield", "upright"]},
    # new
    "wand": {"part": W + "wand-nne-ai.png", "tags": ["one_hand", "light", "point", "focus"], "preset": "auto"},
    "orb": {"part": W + "orb-nne-ai.png", "tags": ["one_hand", "focus", "held_up", "upright"], "tip": [0, -3], "preset": "auto"},
}

ITEMS = {
    "_about": "Hand items: any item in either hand (docs/folk/runtime.md; python3 Util/folk_items.py build writes this). ??",
    "catalogue": CATALOGUE,
    "_presets": "tag presets: the first rule whose tags the main-hand item all has names its weapon set (the old per-weapon sets); "
                "an upright item (a symbol, an orb, a tome) takes none: the style's own arms",
    "presets": [[["upright"], ""], [["bow"], "bow"], [["two_hand", "reach"], "pole"], [["two_hand", "heavy"], "maul"],
                [["two_hand"], "twohand"], [["hand_half"], "bastard"], [["staff"], "staff"], [["heavy"], "heavy"],
                [["one_hand"], "standard"]],
    "_classes": "tags of a part the catalogue doesn't list, from its sidecar's class (then its grip and hold add theirs)",
    "classes": {"blade": ["one_hand", "blade"], "dagger": ["one_hand", "light", "blade", "point"], "axe": ["one_hand", "blade"],
                "heavy": ["one_hand", "heavy"], "polearm": ["two_hand", "reach"], "staff": ["one_hand", "reach", "staff", "focus"],
                "bow": ["two_hand", "bow"], "tome": ["one_hand", "upright"], "shield": ["one_hand", "shield", "upright"],
                "unarmed": ["one_hand"]},
    "_holds": "the off hand's hold by its item's tags (the first that matches; grips.offhand.holds has the arm angles); a sidecar's own hold wins",
    "holds": [["shield", "cover"], ["hang", "hang"], ["held_up", "present"], ["upright", "grip"], ["reach", "grip"], ["one_hand", "guard"]],
    "_carry": "a held_up item in the main hand: carried before the body (the far arm at this hold plus half the frame's swing) in these animations",
    "carry": {"anims": ["idle", "walk", "run", "ready", "waiting", "walk_in", "walk_out", "run_in", "run_out", "ready_in", "ready_out"],
              "hold": [12, 96], "follow": 0.5},
    "_off_turn": "an off-hand item that isn't upright (a dagger, a wand) points this many 22.5 degree turns from its rest (forward and up)",
    "off_turn": 1,
    "gate": "focus",
}
GRIPS = {"offhand": {"holds": {"present": [20, 64], "guard": [-4, 56]}}}


# ---- attachments: small parts riding a joint, drawn only by the live part tree (FolkTreePose: a piece's sidecar "attach") ----
FEATHER = ["#9c9cae", "#c8c8d6", "#eeeef6"]  # f F W
WING = _pts([(0, {0: "W"}), (1, {0: "F", 1: "W"}), (2, {1: "f", 2: "F"})])  # three feathers swept up and back, the root at (2, 2)
ATTACH_DIR = "Assets/uv/parts/folk"
PIECES = "Assets/uv/pieces/folk"


def cmd_attach():
    """The winged boots: the tall boots' texels (the same drawing, its own piece) with a feathered wing at each heel (boot-wing-ai)."""
    import shutil
    from PIL import Image
    img = Image.new("RGBA", (3, 3), (0, 0, 0, 0))
    key = {"f": FEATHER[0], "F": FEATHER[1], "W": FEATHER[2]}
    for (x, y), c in WING.items():
        h = key[c]
        img.putpixel((x, y), (int(h[1:3], 16), int(h[3:5], 16), int(h[5:7], 16), 255))
    stem = os.path.join(ATTACH_DIR, "boot-wing-ai")
    folk.save_png(img, os.path.join(ROOT, stem + ".png"))
    with open(os.path.join(ROOT, stem + ".json"), "w") as f:
        json.dump({"title": "boot wing ??", "ai": True, "kind": "part", "rig": "folk", "materials": {"accessory": FEATHER},
                   "joint": [2, 2]}, f, indent=1)
        f.write("\n")
    src = os.path.join(ROOT, PIECES, "boots-tall-ai.png")
    dst = os.path.join(ROOT, PIECES, "boots-winged-ai")
    shutil.copyfile(src, dst + ".png")
    side = json.load(open(os.path.join(ROOT, PIECES, "boots-tall-ai.json")))
    side["title"] = "winged boots ??"
    side["attach"] = [{"part": stem + ".png", "joint": "ankle", "at": [-1, -1], "_": "a wing at each heel: the near one over the leg, the far one behind"}]
    with open(dst + ".json", "w") as f:
        json.dump(side, f, indent=1)
        f.write("\n")
    print("wrote", stem + ".png", "and", os.path.relpath(dst, ROOT) + ".png")


def cmd_build():
    out = dict(ITEMS)
    out = {"items": ITEMS, "grips": GRIPS}
    with open(os.path.join(ROOT, OVERLAY), "w") as f:
        json.dump(out, f, indent=1)
        f.write("\n")
    print("wrote", OVERLAY)


if __name__ == "__main__":
    {"art": cmd_art, "build": cmd_build, "attach": cmd_attach}[sys.argv[1] if len(sys.argv) > 1 else "build"]()
