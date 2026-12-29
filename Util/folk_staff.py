#!/usr/bin/env python3
"""Folk staffs built from parts (docs/folk/weapons.md "Staff builder"; Jackson, 2026-12-29: "more staff options / how about a wooden gnarled
staff with a crescent at the end, and a ball of fire / casting element for current spell in the center of the crescent? / staff should be
mostly straight up and down to the ground in resting / implement / expand such that it can be created by a player in forge").

A staff is a spec {shaft, head, foot, wood, metal, gem, core}: a shaft (straight, gnarled wood, knotted, twisted, metal-shod), a head
(plain, crescent, orb cradle, forked branch, ring, crystal), a foot (plain, cap, spike) and its tones (wood, metal, gem by name). core says
what sits in the head's socket: "spell" (the current spell's element, drawn live by FolkStaff: a ball of fire for embers, a crackling spark
for lightning ...; a faint ember at rest), "gem" (a fixed gem in the gem's tones) or "none".

Each staff is drawn three ways on the weapons' 24x24 canvas, grip at (12, 12): n (straight up: resting staffs stand upright), nne (the
weapons' rest, 22.5 degrees) and ne (45); every other turn is a flip or transpose of one (Assets/parts/weapons.json drawn). The parts are
pixel maps in Assets/rigs/folk.d/88-staffs.json (written here); addons/paperdoll/folk_staff.gd (FolkStaff) builds the same pixels from
them (Tests/folk_staff_test.gd compares the files this writes).

  python3 Util/folk_staff.py build     # the table: Assets/rigs/folk.d/88-staffs.json
  python3 Util/folk_staff.py art       # the named staffs (PRESETS): Assets/parts/weapon/staff-<name>-{n,nne,ne}-ai.png, sidecars, .tres
  python3 Util/folk_staff.py wizards   # the fire wizard's hat + hair experiments: Assets/uv/folk/runtime/u-firewizard-*-ai.json
  python3 Util/folk_staff.py sample    # r15-staffs.png: every shaft x head at 8x, to /mnt/project-files/screenshots/tavern/
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TABLE = "Assets/rigs/folk.d/88-staffs.json"
ART_DIR = "Assets/parts/weapon"
SHOTS = "/mnt/project-files/screenshots/tavern"
ORIENTS = ["n", "nne", "ne"]

# ---- tones (dark .. highlight) ----
WOODS = {
    "oak": ["#33261a", "#4e3a26", "#6a5236", "#8a7048"],
    "ash": ["#4e463a", "#6c604e", "#8c7e68", "#ae9f86"],
    "ebony": ["#221c20", "#352c30", "#4a3e42", "#665658"],
    "yew": ["#3c1e18", "#5a2e22", "#784230", "#965a40"],
    "bone": ["#58564c", "#7a7666", "#9c9682", "#c0b9a2"],
}
METALS = {
    "brass": ["#5a4620", "#86702f", "#b29848", "#dcc474"],
    "iron": ["#28282e", "#42424a", "#60606a", "#88888f"],
    "silver": ["#565e6c", "#848c9c", "#b0b8c6", "#e0e6ee"],
    "gold": ["#664610", "#9c7416", "#d0a42c", "#f6dc7c"],
    "bronze": ["#462e16", "#6a4826", "#906438", "#b48854"],
}
GEMS = {
    "ruby": ["#5a1018", "#9a1e2a", "#d83a44", "#ffb0b0"],
    "sapphire": ["#142a5e", "#22489c", "#3c78dc", "#b4d8ff"],
    "emerald": ["#0e4024", "#1a7040", "#30a85c", "#b0f0c4"],
    "amethyst": ["#3a2f6e", "#5b4aa8", "#8f7fe0", "#e6e0ff"],
    "topaz": ["#6a3c0c", "#b06c14", "#f0a830", "#fff0b0"],
}

# ---- heads: drawn per orientation, rows top down. 1-4 wood (dark .. light), a-d metal, D M L H gem; o the socket (where the core sits,
# empty in the drawing); ^ (on the last row, not drawn) where the shaft's top pixel is. Lit from the upper left. ----
HEADS = {
    "plain": {
        "n": [".o.",
              ".3.",
              "321",
              ".2.",
              ".b.",
              ".^."],
        "nne": ["..o",
                ".3.",
                "321",
                ".2.",
                ".b.",
                "^.."],
        "ne": ["..o.",
               ".33.",
               ".21.",
               "b...",
               "^..."],
    },
    "crescent": {
        "n": [".3...2.",
              "3.....2",
              "3..o..1",
              "23...21",
              ".23321.",
              "...2...",
              "...^..."],
        "nne": ["..3....",
                ".3....2",
                "3.....2",
                "3..o..1",
                "23...1.",
                ".2321..",
                ".2.....",
                ".^....."],
        "ne": ["..3.....",
               ".3......",
               "3.......",
               "3..o...2",
               "3......1",
               "23...21.",
               ".2321...",
               "^......."],
    },
    "cradle": {
        "n": [".c...b.",
              ".c.o.a.",
              ".cb.ba.",
              "..cba..",
              "...2...",
              "...^..."],
        "nne": ["..c...b",
                ".c..o.a",
                ".cb..ba",
                "..cbba.",
                "..2....",
                "..^...."],
        "ne": ["..c....",
               ".c...b.",
               ".c.o..a",
               ".cb..a.",
               "..cba..",
               ".2.....",
               "^......"],
    },
    "fork": {
        "n": ["3...2",
              "3.o.1",
              ".3.2.",
              "..2..",
              "..^.."],
        "nne": [".3...2",
                ".3.o.1",
                "..3.1.",
                "..22..",
                "..2...",
                ".^...."],
        "ne": ["..3...",
               ".3..2.",
               ".3.o.1",
               "..32..",
               ".2....",
               "^....."],
    },
    "ring": {
        "n": [".cbb.",
              "c...a",
              "c.o.a",
              "b...a",
              ".baa.",
              "..2..",
              "..^.."],
        "nne": ["..cbb.",
                ".c...a",
                ".c.o.a",
                ".b...a",
                "..baa.",
                "..2...",
                ".^...."],
        "ne": ["..cbb.",
               ".c...a",
               ".c.o.a",
               ".b...a",
               "..baa.",
               ".2....",
               "^....."],
    },
    "crystal": {
        "n": ["..H..",
              ".HLM.",
              ".LoD.",
              ".LMD.",
              ".MMD.",
              "c.D.a",
              ".cba.",
              "..^.."],
        "nne": ["...H.",
                "..HLM",
                "..LoD",
                ".LMD.",
                ".MMD.",
                "c.D.a",
                ".cba.",
                ".^..."],
        "ne": ["....HH",
               "...HLM",
               "..LoMD",
               ".LMDD.",
               "cMDD..",
               ".c.a..",
               ".ba...",
               "^....."],
    },
}
# The core's own drawing when it is a gem (centred on the socket, x and y from it), over the head where nothing is drawn.
GEM_CORE = [[0, -1, "L"], [-1, 0, "L"], [0, 0, "M"], [1, 0, "D"], [0, 1, "D"]]
HEAD_CORE = {"plain": "none", "crescent": "spell", "cradle": "spell", "fork": "spell", "ring": "spell", "crystal": "spell"}

# ---- shafts: from the head down. wob: the shaft's sideways step at each pixel (- left, + right), tone: its wood tone (1-4, a-d a metal
# band), left / right: a knot or bark pixel either side (. none), all repeated to the shaft's length. twin: a second column beside it
# (the twisted shaft's spiral), its tones repeated. ----
SHAFTS = {
    "straight": {"wob": "0", "tone": "2", "left": ".", "right": "."},
    "gnarled": {"wob": "0000000-------0000000000",
                "tone": "3223212232221322321223212",
                "left": ".3..........3...........",
                "right": "......1...........1....."},
    "knotted": {"wob": "0", "tone": "22212222122", "left": "...3.......", "right": "....1......"},
    "twisted": {"wob": "0", "tone": "3321", "left": ".", "right": ".", "twin": "1233"},
    "shod": {"wob": "0", "tone": "22da222222222da2222222", "left": ".", "right": "."},
}
FEET = {  # the shaft's last pixels from the bottom up (wood or metal tones), and a side pixel on the lowest metal collar
    "plain": {"tone": "1", "left": ".", "right": "."},
    "cap": {"tone": "ab", "left": "..", "right": ".."},
    "spike": {"tone": "cba", "left": "..c", "right": "..a"},
}
# Where each drawing's shaft runs: rows top to bottom of the canvas the whole staff spans; its column at a row (the grip at 12, 12).
LINES = {"n": {"top": 0, "foot": 26}, "nne": {"top": 0, "foot": 25}, "ne": {"top": 2, "foot": 22}}
CANVAS = [24, 28]  # taller than the weapons' 24x24 (the grip still at 12, 12): an upright staff stands over its wielder's shoulder

PRESETS = {  # named staffs drawn as files (the Tavern's weapon grid, the item catalogue)
    "gnarled-crescent": {"shaft": "gnarled", "head": "crescent", "foot": "plain", "wood": "oak", "metal": "brass", "gem": "ruby", "core": "spell"},
    "ash-cradle": {"shaft": "straight", "head": "cradle", "foot": "cap", "wood": "ash", "metal": "silver", "gem": "sapphire", "core": "gem"},
    "yew-fork": {"shaft": "knotted", "head": "fork", "foot": "plain", "wood": "yew", "metal": "bronze", "gem": "emerald", "core": "spell"},
    "ebony-ring": {"shaft": "twisted", "head": "ring", "foot": "spike", "wood": "ebony", "metal": "iron", "gem": "amethyst", "core": "spell"},
    "iron-crystal": {"shaft": "shod", "head": "crystal", "foot": "spike", "wood": "ash", "metal": "iron", "gem": "sapphire", "core": "gem"},
}
DEFAULT = dict(PRESETS["gnarled-crescent"])
TITLES = {"shaft": {"straight": "straight", "gnarled": "gnarled", "knotted": "knotted", "twisted": "twisted", "shod": "iron-shod"},
          "head": {"plain": "plain", "crescent": "crescent", "cradle": "orb cradle", "fork": "forked", "ring": "ring", "crystal": "crystal"}}

# ---- the core drawn live in the socket (FolkStaff.core_px): per element, frames of 5x5 rows centred on the socket; 1 the element's
# core tone .. 4 its edge (compose.elements); "rest" is the faint ember a staff shows between casts, "lit" while a spell is held ----
CORES = {
    "embers": {"_": "a ball of fire: a bright heart, a licking flame over it, flickering",
               "lit": [[".....", "..3..", ".323.", ".212.", "..3.."],
                       [".....", ".3...", ".223.", ".212.", "..3.."],
                       ["..4..", "..3..", ".213.", ".312.", "..3.."],
                       [".....", "...3.", ".322.", ".212.", "..3.."]],
               "rest": [[".....", ".....", "..3..", "..4..", "....."],
                        [".....", ".....", "..4..", "..3..", "....."]]},
    "lightning": {"_": "a crackling spark: a white point, arcs jumping round it",
                  "lit": [[".....", ".3...", "..13.", ".3...", "....."],
                          [".....", "...3.", ".31..", "...3.", "....."],
                          ["...3.", "..3..", "..1..", "..3..", ".3..."],
                          [".....", ".3.3.", "..1..", ".3.3.", "....."]],
                  "rest": [[".....", ".....", "..3..", ".....", "....."],
                           [".....", ".....", "..4..", ".....", "....."]]},
    "frost": {"_": "a frost shard: a pale diamond, a glint turning on it",
              "lit": [[".....", "..2..", ".213.", "..3..", "....."],
                      [".....", "..3..", ".312.", "..2..", "....."],
                      [".....", "..2..", ".312.", "..3..", "....."],
                      [".....", "..3..", ".213.", "..2..", "....."]],
              "rest": [[".....", ".....", "..3..", "..4..", "....."],
                       [".....", ".....", "..3..", "..4..", "....."]]},
    "radiant": {"_": "a radiant mote: a white point and four rays, pulsing",
                "lit": [[".....", "..3..", ".313.", "..3..", "....."],
                        [".....", "..2..", ".212.", "..2..", "....."],
                        [".....", ".4.4.", "..1..", ".4.4.", "....."],
                        [".....", "..2..", ".212.", "..2..", "....."]],
                "rest": [[".....", ".....", "..2..", ".....", "....."],
                         [".....", ".....", "..3..", ".....", "....."]]},
    "shadow": {"_": "a shadow wisp: a dark knot, a curl of smoke rising off it",
               "lit": [[".....", "..3..", ".434.", ".343.", "....."],
                       [".....", ".3...", ".443.", ".344.", "....."],
                       ["..3..", "...3.", ".434.", ".443.", "....."],
                       [".....", "..3..", ".344.", ".434.", "....."]],
               "rest": [[".....", ".....", "..4..", "..4..", "....."],
                        [".....", ".....", "..4..", ".....", "....."]]},
    "arcane": {"_": "an arcane orb: a round glow, a bright fleck circling",
               "lit": [[".....", ".....", ".213.", ".334.", "....."],
                       [".....", ".....", ".321.", ".433.", "....."],
                       [".....", ".....", ".332.", ".412.", "....."],
                       [".....", ".....", ".433.", ".213.", "....."]],
               "rest": [[".....", ".....", "..3..", "..4..", "....."],
                        [".....", ".....", "..4..", "..3..", "....."]]},
    "venom": {"_": "a venom bead: a round drop, a drip gathering under it",
              "lit": [[".....", ".....", ".213.", ".334.", "....."],
                      [".....", ".....", ".213.", ".334.", "..4.."],
                      [".....", ".....", ".213.", ".334.", "..3.."],
                      [".....", ".....", ".313.", ".234.", "....."]],
              "rest": [[".....", ".....", "..3..", "..4..", "....."],
                       [".....", ".....", "..3..", "..4..", "....."]]},
}
# A spell's element (compose.elements, a figure's "element") or an effect tag, to the core drawn and the tones it takes.
ELEMENTS = {"fire": ["embers", "fire"], "embers": ["embers", "fire"], "storm": ["lightning", "storm"], "lightning": ["lightning", "storm"],
            "sparking": ["lightning", "storm"], "frost": ["frost", "frost"], "holy": ["radiant", "holy"], "radiant": ["radiant", "holy"],
            "buff": ["radiant", "buff"], "shadow": ["shadow", "shadow"], "arcane": ["arcane", "arcane"], "nature": ["venom", "nature"],
            "venom": ["venom", "nature"], "curse": ["venom", "curse"]}

TABLE_DATA = {
    "_note": "Staffs built from parts (Util/folk_staff.py writes this; addons/paperdoll/folk_staff.gd reads it; docs/folk/weapons.md "
             "'Staff builder'). heads: pixel maps per drawing (n, nne, ne): 1-4 wood, a-d metal, DMLH gem, o the socket, ^ the shaft's top. "
             "shafts: per pixel from the head down, wob (-0+), tone, left/right knots, twin (a second column). feet: from the bottom up. "
             "cores: the element drawn live in the socket (5x5 frames centred on it, 1 core .. 4 edge tone), rest between casts, lit while "
             "a spell is held. ??",
    "woods": WOODS, "metals": METALS, "gems": GEMS, "heads": HEADS, "head_core": HEAD_CORE, "gem_core": GEM_CORE, "shafts": SHAFTS,
    "feet": FEET, "lines": LINES, "canvas": CANVAS, "presets": PRESETS, "default": DEFAULT, "titles": TITLES, "cores": CORES, "elements": ELEMENTS,
    "lit_stages": ["charge", "gather", "hold", "release", "channel", "sustain", "cast"],
    "keys": ["shaft", "head", "foot", "wood", "metal", "gem", "core"],
}


def _fdiv(a, b):
    return a // b


def norm(spec):
    """A spec with every key, unknown values replaced by the default's."""
    out = {}
    T = TABLE_DATA
    for k in T["keys"]:
        v = str((spec or {}).get(k, DEFAULT[k]))
        pool = {"shaft": SHAFTS, "head": HEADS, "foot": FEET, "wood": WOODS, "metal": METALS, "gem": GEMS,
                "core": {"spell": 1, "gem": 1, "none": 1}}[k]
        out[k] = v if v in pool else DEFAULT[k]
    return out


def line_x(orient, y):
    if orient == "n":
        return 12
    if orient == "nne":
        return 12 + _fdiv(12 - y, 3)
    return 12 + (12 - y)  # ne


def _rep(s, i):
    return s[i % len(s)]


def build(spec):
    """{orient: {(x, y): hex}} on the 24x24 canvas, and {orient: (x, y) the socket}."""
    s = norm(spec)
    wood, metal, gem = WOODS[s["wood"]], METALS[s["metal"]], GEMS[s["gem"]]

    def tone(c):
        if c in "1234":
            return wood[int(c) - 1]
        if c in "abcd":
            return metal["abcd".index(c)]
        if c in "DMLH":
            return gem["DMLH".index(c)]
        return None
    out, sockets = {}, {}
    for o in ORIENTS:
        px = {}
        head = HEADS[s["head"]][o]
        hh = len(head) - 1  # the last row is the attach marker
        ax = head[-1].index("^")
        L = LINES[o]
        top = L["top"] + hh  # the shaft's top row
        foot = L["foot"]
        n = foot - top + 1
        sh = SHAFTS[s["shaft"]]
        ft = FEET[s["foot"]]
        xs = []
        x = line_x(o, top)
        prev = None
        for i in range(n):
            y = top + i
            w = {"-": -1, "0": 0, "+": 1}[_rep(sh["wob"], i)]
            xx = line_x(o, y) + w
            if prev is not None and abs(xx - prev) > 1:  # never a two-pixel step: the wobble gives way to the line's own
                xx = prev + (1 if xx > prev else -1)
            xs.append(xx)
            prev = xx
        for i in range(n):
            y = top + i
            xx = xs[i]
            j = n - 1 - i  # from the bottom
            if j < len(ft["tone"]):
                t, lf, rt = ft["tone"][j], ft["left"][j], ft["right"][j]
            else:
                t, lf, rt = _rep(sh["tone"], i), _rep(sh["left"], i), _rep(sh["right"], i)
            px[(xx, y)] = tone(t)
            if "twin" in sh and j >= len(ft["tone"]):
                px[(xx + 1, y)] = tone(_rep(sh["twin"], i))
            if lf != ".":
                px[(xx - 1, y)] = tone(lf)
            if rt != ".":
                px[(xx + 1 + (1 if "twin" in sh else 0), y)] = tone(rt)
        # the head: its ^ on the shaft's top pixel
        ox = xs[0] - ax
        oy = top - hh
        sock = None
        for r in range(hh):
            for c, ch in enumerate(head[r]):
                if ch == "o":
                    sock = (ox + c, oy + r)
                elif ch != ".":
                    px[(ox + c, oy + r)] = tone(ch)
        core = s["core"]
        if sock is not None and core == "gem":
            for dx, dy, ch in GEM_CORE:
                k = (sock[0] + dx, sock[1] + dy)
                if k not in px:
                    px[k] = tone(ch)
        if sock is None:
            sock = (ox + ax, oy)
        out[o] = {k: v for k, v in px.items() if v is not None and 0 <= k[0] < CANVAS[0] and 0 <= k[1] < CANVAS[1]}
        sockets[o] = sock
    return out, sockets


def materials(spec):
    s = norm(spec)
    return {"leather": WOODS[s["wood"]], "trim": METALS[s["metal"]], "accessory": GEMS[s["gem"]]}


def title(spec):
    s = norm(spec)
    return "%s %s staff ??" % (TITLES["shaft"][s["shaft"]], TITLES["head"][s["head"]])


def image(px):
    from PIL import Image
    img = Image.new("RGBA", tuple(CANVAS), (0, 0, 0, 0))
    for (x, y), h in sorted(px.items(), key=lambda t: (t[0][1], t[0][0])):
        img.putpixel((x, y), (int(h[1:3], 16), int(h[3:5], 16), int(h[5:7], 16), 255))
    return img


def cmd_build():
    with open(os.path.join(ROOT, TABLE), "w") as f:
        json.dump({"staffs": TABLE_DATA}, f, indent=1)
        f.write("\n")
    print("wrote", TABLE)


TRES = """[gd_resource type="Resource" script_class="SpritePart" format=3]

[ext_resource type="Script" path="res://addons/paperdoll/sprite_part.gd" id="1_part"]
[ext_resource type="Texture2D" path="res://{png}" id="2_tex"]
[ext_resource type="Texture2D" path="res://{n}" id="3_n"]
[ext_resource type="Texture2D" path="res://{ne}" id="4_ne"]

[resource]
script = ExtResource("1_part")
slot = &"weapon"
texture = ExtResource("2_tex")
title = "{title}"
ai = true
poses = {{
&"n": ExtResource("3_n"),
&"ne": ExtResource("4_ne")
}}
"""


def cmd_art():
    import folk
    for name, spec in PRESETS.items():
        px, socks = build(spec)
        for o in ORIENTS:
            stem = os.path.join(ART_DIR, "staff-%s-%s-ai" % (name, o))
            folk.save_png(image(px[o]), os.path.join(ROOT, stem + ".png"))
            side = {"title": title(spec), "ai": True, "slot": "weapon", "body": "medium", "materials": materials(spec), "class": "staff",
                    "slide": True, "staff": norm(spec), "socket": list(socks[o])}
            if o != "nne":
                side["pose"] = o
            with open(os.path.join(ROOT, stem + ".json"), "w") as f:
                json.dump(side, f, indent=1)
                f.write("\n")
        base = os.path.join(ART_DIR, "staff-%s-" % name)
        with open(os.path.join(ROOT, base + "nne-ai.tres"), "w") as f:
            f.write(TRES.format(png=base + "nne-ai.png", n=base + "n-ai.png", ne=base + "ne-ai.png", title=title(spec)))
        print("wrote", base + "{n,nne,ne}-ai.png")


def cmd_sample():
    """Every shaft x head (gnarled oak and the preset tones), each as n | nne | ne, at 8x on a dark ground."""
    from PIL import Image, ImageDraw
    Z = 8
    BG = (38, 36, 44, 255)
    heads = list(HEADS)
    shafts = list(SHAFTS)
    cw, ch = 3 * 24 + 4, CANVAS[1] + 10
    sheet = Image.new("RGBA", (len(heads) * cw * Z, len(shafts) * ch * Z), BG)
    d = ImageDraw.Draw(sheet)
    tones = {"straight": ("ash", "silver", "sapphire", "plain"), "gnarled": ("oak", "brass", "ruby", "plain"),
             "knotted": ("yew", "bronze", "emerald", "plain"), "twisted": ("ebony", "iron", "amethyst", "spike"),
             "shod": ("ash", "iron", "topaz", "spike")}
    for r, sname in enumerate(shafts):
        for c, hname in enumerate(heads):
            w, m, g, ft = tones[sname]
            spec = {"shaft": sname, "head": hname, "wood": w, "metal": m, "gem": g, "foot": ft,
                    "core": "gem" if hname in ("cradle", "crystal") else "none"}
            px, socks = build(spec)
            cell = Image.new("RGBA", (cw, ch), BG)
            for i, o in enumerate(ORIENTS):
                cell.alpha_composite(image(px[o]), (i * 24 + i, 0))
            sheet.alpha_composite(cell.resize((cw * Z, ch * Z), Image.NEAREST), (c * cw * Z, r * ch * Z))
            d.text((c * cw * Z + 6, (r * ch + CANVAS[1] + 1) * Z), "%s / %s" % (sname, hname), fill=(210, 204, 220, 255))
    os.makedirs(SHOTS, exist_ok=True)
    sheet.convert("RGB").save(os.path.join(SHOTS, "r15-staffs.png"))
    print("wrote", os.path.join(SHOTS, "r15-staffs.png"))




# ---- fire wizard experiments (Jackson, 2026-12-29: "for fire wizard lets experiment with hat + hairstyle, as well as more staff options"):
# the fire wizard's robe and crescent staff with a hat (the wizard hat's brim, tip, flop and trim varied, a hood, a circlet, none) and a
# hairstyle that shows under or round it. Live-tree looks (Assets/uv/folk/runtime/, the Tavern's presets), the hair cut by the hat's brim.
FIRE_HAT = {"color": "#8e2a1c", "trim": "#4a1a12", "pattern": "sigils", "pattern_color": "#ff9a30", "density": 3, "seed": 4,
            "pattern_tags": ["radiating=#ff9a30"]}
FIRE_ROBE = {"id": "fire", "color": "#9a2e1e", "trim": "#4a1a12", "pattern": "sigils", "pattern_color": "#ff9a30", "seed": 4, "width": 2,
             "belt": "#2a1a14", "pattern_tags": ["radiating=#b8482a"]}
WIZARDS = {
    "cone-wild": ("classic cone, wild hair", {"hat": {"tip": 9, "flop": 3, "brim": 12}}, {"style": "wild", "seed": 3}, None, "#5a3420"),
    "wide-long": ("wide drooping brim, long hair falling from under it", {"hat": {"tip": 8, "flop": 2, "brim": 14, "droop": 1, "trim": "#c8862a"}},
                  {"style": "long", "seed": 5}, None, "#6a3a1c"),
    "tall-curls": ("tall straight tip, curls at the sides", {"hat": {"tip": 10, "flop": 0, "brim": 11, "trim_rows": 2, "trim": "#d8a040", "pattern": "stars"}},
                   {"style": "curly", "seed": 2}, None, "#3a2418"),
    "flop-braid": ("flopped crown, a braid down the back", {"hat": {"tip": 9, "flop": 4, "brim": 12}},
                   {"style": "straight", "seed": 6, "braid": 1}, None, "#c89a48"),
    "curl-beard": ("tip curled down behind, a flowing beard", {"hat": {"tip": 11, "flop": 6, "brim": 13, "pattern": "stars"}},
                   {"style": "straight", "seed": 4}, {"length": "flowing", "sway": 2}, "#c8c0b8"),
    "hood": ("a raised cowl, short beard", {"robe": {"hood": "up", "hood_style": "cowl", "hood_depth": 1}}, {"style": "straight", "seed": 1},
             {"length": "short"}, "#4a2a18"),
    "circlet": ("a gold circlet, long hair parted", {"circlet": {"id": "gold-ruby", "color": "#d8b040", "gem": "#c02838", "gem_tags": ["radiating=#ff4050"]}},
                {"style": "long", "seed": 7, "fringe": 0}, None, "#a04a20"),
    "bare": ("no hat, wild ginger hair, stubble", {}, {"style": "wild", "seed": 9}, {"length": "stubble"}, "#b8521c"),
}


def cmd_wizards():
    for name, (what, garb, hair, beard, colour) in WIZARDS.items():
        g = {"robe": dict(FIRE_ROBE)}
        if "hat" in garb:
            h = dict(FIRE_HAT)
            h.update(garb["hat"])
            g["hat"] = h
        if "robe" in garb:
            g["robe"].update(garb["robe"])
            g["robe"]["id"] = ""
        if "circlet" in garb:
            g["circlet"] = garb["circlet"]
        hs = dict(hair)
        hs["ramp"] = colour
        fig = {"title": "fire wizard: %s ??" % what, "ai": True, "rig": "folk", "style": "steady", "body": "medium", "species": "human",
               "textures": ["Assets/uv/pieces/folk/body-bare-ai.png", "Assets/uv/pieces/folk/shirt-tunic-ai.png",
                            "Assets/uv/pieces/folk/pants-trousers-ai.png", "Assets/uv/pieces/folk/boots-low-ai.png"],
               "head": "Assets/uv/parts/folk/smooth-face-ai.png", "eyes": "open", "tags": ["wizard"], "hair_spec": hs,
               "weapon": "Assets/parts/weapon/staff-gnarled-crescent-nne-ai.png", "element": "fire",
               "ramps": {"skin": "#b08a6c", "hair": colour, "eye": "black", "pants": "umber", "boots": "black", "shirt": "linen"},
               "garb": g}
        if beard:
            b = dict(beard)
            b["ramp"] = colour
            fig["beard_spec"] = b
        path = os.path.join(ROOT, "Assets/uv/folk/runtime/u-firewizard-%s-ai.json" % name)
        with open(path, "w") as f:
            json.dump(fig, f, indent=1)
            f.write("\n")
        print("wrote", os.path.relpath(path, ROOT))


if __name__ == "__main__":
    {"build": cmd_build, "art": cmd_art, "sample": cmd_sample, "wizards": cmd_wizards}[sys.argv[1] if len(sys.argv) > 1 else "build"]()
