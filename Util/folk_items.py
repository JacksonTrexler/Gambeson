#!/usr/bin/env python3
"""Folk items: any item in either hand (docs/folk/runtime.md; Jackson, 2026-12-27: "is component animation system flexible enough that a
rogue could use a holy symbol in one hand and a wand in the other?", "if a halfling rogue wants to use a staff that needs to be possible,
same with an orc using a holy symbol").

  python3 Util/folk_items.py art     # the new items' art (wand, orb): Assets/parts/weapon/*-ai.png, sidecars, .tres
  python3 Util/folk_items.py build   # the catalogue overlay Assets/rigs/folk.d/72-items.json
  python3 Util/folk_items.py orbs    # the light orbs' art (light-orb[-<element>]-nne-ai.png, sidecars, .tres): docs/folk/magic.md "Light orbs"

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
    "buckler": {"part": W + "buckler-nne-ai.png", "tags": ["one_hand", "shield", "upright", "buckler", "light"]},
    "round-shield": {"part": W + "round-shield-nne-ai.png", "tags": ["one_hand", "shield", "upright"]},
    # r19 (Jackson, 2026-12-31: "tower shield samples: should be heavier ... buckler / parry dagger samples, should be lighter"): the guard's
    # weight from these tags (combat.impact.weight: tower / heavy, buckler / parry / light)
    "tower-shield": {"part": W + "tower-shield-nne-ai.png", "tags": ["one_hand", "shield", "upright", "heavy", "tower"]},
    "parry-dagger": {"part": W + "parry-dagger-nne-ai.png", "tags": ["one_hand", "light", "blade", "point", "parry"]},
    # r24 (Jackson, 2027-01-02: "new weapons: spear, trident/pitchfork, cane, javelin", a witch's broomstick; Util/folk_polearms.py): ground
    # items FolkHold stands on the ground and a unit may lean on (support); hand_half polearms play the pole set in two hands
    "spear": {"part": W + "spear-nne-ai.png", "tags": ["hand_half", "reach", "point", "ground", "spear", "throwable"], "slide": True},
    "trident": {"part": W + "trident-nne-ai.png", "tags": ["hand_half", "reach", "point", "ground", "spear"], "slide": True},
    "pitchfork": {"part": W + "pitchfork-nne-ai.png", "tags": ["hand_half", "reach", "point", "ground", "spear", "farm"], "slide": True},
    "cane": {"part": W + "cane-nne-ai.png", "tags": ["one_hand", "ground", "cane", "support", "blunt"], "preset": "staff"},
    "javelin": {"part": W + "javelin-nne-ai.png", "tags": ["one_hand", "light", "point", "throwable", "reach"], "preset": "standard"},
    "broomstick": {"part": W + "broomstick-nne-ai.png", "tags": ["one_hand", "reach", "staff", "focus", "ground", "broom"], "slide": True},
    # new
    "wand": {"part": W + "wand-nne-ai.png", "tags": ["one_hand", "light", "point", "focus"], "preset": "auto"},
    "orb": {"part": W + "orb-nne-ai.png", "tags": ["one_hand", "focus", "held_up", "upright"], "tip": [0, -3], "preset": "auto"},
}


# ---- light orbs (r16b; Jackson, 2026-12-29: "offhand "weapon" holding magic light / element ball to illuminate "magic lightsource"") ----
# A small ball of magic light (or an element) floating just above the open palm: the palm-up hold's palm item, drawn live by the tree
# (FolkLightOrb, addons/paperdoll/folk_light_orb.gd) frame by frame from `frames` (5 x 5, tones 1 core .. 4 edge, "." none; its centre
# 3 px above the grip), bobbing a pixel (`bob`) and floating `float` rows over the palm; its own light from its part tags (glow, radius,
# power, flicker: FolkLight), so it lights its holder, the units round it and the ground. The art file is frame 0 (what the baked strips
# and the Python reference draw).
ORB_AT = (10, 7)  # the 5 x 5 box's top-left on the 24 x 24 canvas: its centre (12, 9), 3 px above the grip (12, 12); nothing at or below the grip row
ORB_BALL = [".....", ".324.", ".213.", ".434.", "....."]


def _orb(base, put=None, rows=None):
    """A frame: base rows (or rows given whole) with single pixels put {(x, y): tone}."""
    g = [list(r) for r in (rows or base)]
    for (x, y), t in sorted((put or {}).items()):
        g[y][x] = str(t)
    return ["".join(r) for r in g]


def _frames():
    B = ORB_BALL
    F = {}
    # plain magic light: a soft pulse, the corners brightening, then a faint halo at the four sides
    hi = _orb(B, rows=[".....", ".223.", ".212.", ".323.", "....."])
    halo = _orb(hi, {(2, 0): 4, (0, 2): 4, (4, 2): 4, (2, 4): 4})
    F["light"] = [B, B, hi, halo, halo, hi, B, B]
    # flame: a ball of fire, a tongue licking up off it, leaning and guttering
    fa = [".....", ".323.", ".212.", ".434.", "....."]
    F["flame"] = [_orb(fa, {(2, 0): 3}), _orb(fa, {(1, 0): 3}), _orb(fa, {(2, 0): 2}), _orb(fa, {(3, 0): 3, (3, 1): 3, (2, 1): 2}),
                  _orb(fa, {(1, 1): 2, (3, 1): 2, (2, 1): 3}), _orb(fa, {(2, 0): 3}), _orb(fa, {(3, 0): 3}), _orb(fa, {(1, 0): 3})]
    # spark: a white point in a yellow cross, blue arcs jumping round it
    sp = [".....", ".424.", ".212.", ".424.", "....."]
    arcs = [[(0, 1), (4, 3)], [(3, 0), (1, 4)], [(0, 3), (4, 1)], [(1, 0), (3, 4)], [(0, 2), (4, 2)], [(2, 0), (2, 4)], [(4, 1), (0, 1)],
            [(3, 0), (0, 3)]]
    F["spark"] = [_orb(sp, {**{a: 3 for a in arc}, **({(1, 1): 3, (3, 3): 3} if i % 2 else {})}) for i, arc in enumerate(arcs)]
    # frost: a pale faceted light, a glint turning round its rim, a twinkle now and then
    rim = [(1, 1), (2, 1), (3, 1), (3, 2), (3, 3), (2, 3), (1, 3), (1, 2)]
    F["frost"] = [_orb(B, {rim[i]: 1, **({(4, 0): 2} if i == 3 else {(0, 4): 3} if i == 7 else {})}) for i in range(8)]
    # radiant: a white mote, four rays pulsing out of it, then a glint at its corners
    ra = [".....", ".323.", ".212.", ".323.", "....."]
    rays = lambda t: _orb(ra, {(2, 0): t, (0, 2): t, (4, 2): t, (2, 4): t})
    F["radiant"] = [ra, ra, rays(3), _orb(rays(2), {(1, 1): 2, (3, 1): 2, (1, 3): 2, (3, 3): 2}), rays(3),
                    _orb(ra, {(1, 1): 4, (3, 1): 4, (1, 3): 4, (3, 3): 4}), _orb(ra, {(0, 0): 4, (4, 0): 4, (0, 4): 4, (4, 4): 4}), ra]
    # shadow: a dark knot with a purple rim, a curl of smoke rising off it (its light drinks the light round it)
    sh = [".....", ".234.", ".343.", ".434.", "....."]
    F["shadow"] = [sh, _orb(sh, {(2, 0): 3}), _orb(sh, {(3, 0): 3}), _orb(sh, {(3, 0): 4}), sh, _orb(sh, {(1, 0): 3}), _orb(sh, {(1, 0): 4}), sh]
    # arcane: a round violet glow, a bright fleck circling it (dimmer passing behind, at the top)
    orbit = [((1, 0), 3), ((3, 0), 3), ((4, 1), 2), ((4, 3), 2), ((3, 4), 1), ((1, 4), 1), ((0, 3), 2), ((0, 1), 2)]
    F["arcane"] = [_orb(B, {at: t}) for at, t in orbit]
    # venom: a green bead, a drip gathering under it and falling
    F["venom"] = [B, _orb(B, {(1, 1): 2}), _orb(B, {(2, 4): 4}), _orb(B, {(2, 4): 3}), _orb(B, {(2, 4): 3, (1, 3): 3, (3, 3): 3}), B,
                  _orb(B, {(1, 1): 2}), B]
    return F


# element -> its words (hold off light <word>), its tones (core, light, mid, edge), its light (FolkLight spec keys) and frames
LIGHT_ORBS = {
    "light": {"words": ["light", "magic", "plain", "wisp"], "tones": ["#ffffff", "#e0fbff", "#a0e0f0", "#5aa0c8"],
              "light": {"color": "#d8f4ff", "radius": 32, "power": 85, "flicker": 1}},
    "flame": {"words": ["flame", "fire", "embers"], "tones": ["#fff4c0", "#ffc444", "#f0741c", "#a83418"],
              "light": {"color": "#ff9a40", "radius": 34, "power": 95, "flicker": 3}},
    "spark": {"words": ["spark", "lightning", "storm", "sparking"], "tones": ["#ffffe8", "#fff070", "#c0c8ff", "#6070d0"],
              "light": {"color": "#d0d8ff", "radius": 30, "power": 85, "flicker": 3}},
    "frost": {"words": ["frost", "ice", "cold"], "tones": ["#f4ffff", "#b8ecff", "#6cb8f0", "#3a6cc0"],
              "light": {"color": "#a0dcff", "radius": 30, "power": 75, "flicker": 0}},
    "radiant": {"words": ["radiant", "holy", "sun"], "tones": ["#fffff0", "#fff0a8", "#f0c850", "#b08a30"],
                "light": {"color": "#fff0a0", "radius": 36, "power": 95, "flicker": 1}},
    "shadow": {"words": ["shadow", "dark", "void"], "tones": ["#e8d8f0", "#a080c0", "#603c88", "#301c50"],
               "light": {"color": "#7a50c0", "radius": 30, "power": -75, "flicker": 1}},
    "arcane": {"words": ["arcane", "mana"], "tones": ["#f4f0ff", "#c8b8ff", "#8c74f0", "#5a3fb0"],
               "light": {"color": "#b090ff", "radius": 32, "power": 85, "flicker": 1}},
    "venom": {"words": ["venom", "nature", "poison"], "tones": ["#f0ffd8", "#b4ec6c", "#5cb848", "#2c7838"],
              "light": {"color": "#a0f070", "radius": 28, "power": 75, "flicker": 2}},
}
for _el, _f in _frames().items():
    LIGHT_ORBS[_el]["frames"] = _f


def orb_id(el):
    return "light-orb" if el == "light" else "light-orb-" + el


def orb_part_tags(el):
    L = LIGHT_ORBS[el]["light"]
    return ["glow=" + L["color"], "light_radius=%d" % L["radius"], "light_power=%d" % L["power"], "flicker=%d" % L["flicker"]]


def orb_pixels(el, f=0):
    """{(x, y): hex} of frame f on the 24 x 24 canvas."""
    E = LIGHT_ORBS[el]
    out = {}
    for y, row in enumerate(E["frames"][f]):
        for x, c in enumerate(row):
            if c != ".":
                out[(ORB_AT[0] + x, ORB_AT[1] + y)] = E["tones"][int(c) - 1]
    return out


def orb_problems():
    """Every frame 8-connected (no orphan pixel), inside the box, nothing at or below the grip row."""
    bad = []
    for el, E in LIGHT_ORBS.items():
        for i, fr in enumerate(E["frames"]):
            pts = {(x, y) for y, r in enumerate(fr) for x, c in enumerate(r) if c != "."}
            if len(fr) != 5 or any(len(r) != 5 for r in fr):
                bad.append("%s %d: not 5 x 5" % (el, i))
            seen, stack = set(), [min(pts)]
            while stack:
                q = stack.pop()
                if q in seen:
                    continue
                seen.add(q)
                stack += [(q[0] + dx, q[1] + dy) for dx in (-1, 0, 1) for dy in (-1, 0, 1) if (q[0] + dx, q[1] + dy) in pts]
            if seen != pts:
                bad.append("%s %d: detached pixels %s" % (el, i, sorted(pts - seen)))
    return bad


def cmd_orbs():
    from PIL import Image
    bad = orb_problems()
    if bad:
        sys.exit("light orbs: " + "; ".join(bad))
    for el, E in LIGHT_ORBS.items():
        stem = os.path.join(ART_DIR, orb_id(el) + "-nne-ai")
        img = Image.new("RGBA", (24, 24), (0, 0, 0, 0))
        art = orb_pixels(el)
        art[(12, 12)] = E["tones"][3]  # the grip pixel (a wisp's tail under the fist; left out on an open palm, and by the live drawing)
        for (x, y), h in sorted(art.items()):
            img.putpixel((x, y), (int(h[1:3], 16), int(h[3:5], 16), int(h[5:7], 16), 255))
        folk.save_png(img, os.path.join(ROOT, stem + ".png"))
        title = "light orb ??" if el == "light" else "%s light orb ??" % el
        side = {"title": title, "ai": True, "slot": "offhand", "body": "medium", "materials": {"accessory": E["tones"]}, "class": "tome",
                "rig": "folk", "hold": "present", "light_orb": el}
        with open(os.path.join(ROOT, stem + ".json"), "w") as f:
            json.dump(side, f, indent=1)
            f.write("\n")
        with open(os.path.join(ROOT, stem + ".tres"), "w") as f:
            f.write(TRES.format(png=stem + ".png", extra="", slot="offhand", title=title, poses=""))
        print("wrote", stem + ".png")


for _el in LIGHT_ORBS:
    CATALOGUE[orb_id(_el)] = {"part": W + orb_id(_el) + "-nne-ai.png", "tags": ["one_hand", "focus", "held_up", "light", "upright"],
                              "tip": [0, -3], "preset": "auto", "palm": True, "palm_upper": [10, 20], "palm_fore": [55, 65], "light_orb": _el, "part_tags": orb_part_tags(_el)}

ITEMS = {
    "_about": "Hand items: any item in either hand (docs/folk/runtime.md; python3 Util/folk_items.py build writes this). ??",
    "catalogue": CATALOGUE,
    "_presets": "tag presets: the first rule whose tags the main-hand item all has names its weapon set (the old per-weapon sets); "
                "an upright item (a symbol, an orb, a tome) takes none: the style's own arms",
    "presets": [[["upright"], ""], [["bow"], "bow"], [["two_hand", "reach"], "pole"], [["two_hand", "heavy"], "maul"],
                [["two_hand"], "twohand"], [["hand_half", "reach"], "pole"], [["hand_half"], "bastard"], [["staff"], "staff"], [["heavy"], "heavy"],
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
    "_light_orbs": "the light orbs (docs/folk/magic.md \"Light orbs\"; FolkLightOrb): per element its words, tones and frames; float: rows "
                   "clear of the palm; bob: rows up by frame (not in no_bob, whose bodies bob already); glint: the share its light lifts the pixels beside it, 1 px then 2 px away",
    "light_orbs": {"elements": {el: {k: v for k, v in E.items() if k != "light"} for el, E in LIGHT_ORBS.items()},
                   "float": 2, "bob": [0, 0, 0, 1, 1, 1, 1, 0], "no_bob": ["walk", "run"], "glint": [35, 15], "box": [5, 5], "centre": [2, 2]},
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
    {"art": cmd_art, "build": cmd_build, "attach": cmd_attach, "orbs": cmd_orbs}[sys.argv[1] if len(sys.argv) > 1 else "build"]()
