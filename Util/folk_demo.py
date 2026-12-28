#!/usr/bin/env python3
"""The dark demo's art and data (docs/folk/demo.md). ??

  python3 Util/folk_demo.py art     the shadow greatsword (from the imported void-shades dark sword), the greataxe, the star nest
  python3 Util/folk_demo.py build   Assets/rigs/folk.d/78-demo.json (catalogue entries, item tags, the energetic modifier, lighting
                                    defaults, the randomized party's pools, the spirits' template and types)
  python3 Util/folk_demo.py spirits Assets/uv/folk/runtime/u-spirit-<type>-ai.json (docs/folk/spirits.md)

Jackson, 2026-12-27: "what does gaunt/death knight look like using this system applies to one of the dark shadowey swords in imported
assets?"; "demo scene of tired villager in a star nest, two nearby starmen ..."; "use composition / tags heavily".
"""
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
W = "Assets/parts/weapon/"
PROPS = "Assets/props/"
OVERLAY = "Assets/rigs/folk.d/78-demo.json"


def _save(img, png):
    """folk.save_png: skip a write when the pixels are unchanged (zlib builds churn bytes; review-10)."""
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    import folk
    folk.save_png(img, png)
DARK_SWORD = "Assets/sorted/sheet-base-sprites-void-shades-monsters-auto/weapon-dark-sword.png"

# the dark sword's own colours (read from the imported icon), by role
SHADOW = {"a": "#1c1c1c", "b": "#1f1920", "c": "#2e282f", "g": "#2d272e", "f": "#201a21",  # blade: outline, dark, core
          "d": "#352e36", "e": "#383838",  # guard
          "h": "#6b6b6b", "i": "#7d7d7d",  # grip wrap
          "j": "#2a0f2e"}  # the violet of the pommel and the guard's stone
SHADOW_MATS = {"metal": ["#1c1c1c", "#1f1920", "#201a21", "#2d272e", "#2e282f"], "trim": ["#352e36", "#383838"],
               "leather": ["#6b6b6b", "#7d7d7d"], "accessory": ["#2a0f2e"]}

# the greataxe: the axe's iron and a long haft of the staff's wood
AXE = {"D": "#3e3e3e", "m": "#5d5d5d", "M": "#6a6a6a", "L": "#8c8c8c", "1": "#3d3428", "2": "#483828", "3": "#4f3b28", "T": "#75602c"}
AXE_MATS = {"metal": ["#3e3e3e", "#5d5d5d", "#6a6a6a", "#8c8c8c"], "leather": ["#3d3428", "#483828", "#4f3b28"], "trim": ["#75602c"]}

TRES = """[gd_resource type="Resource" script_class="SpritePart" format=3]

[ext_resource type="Script" path="res://addons/paperdoll/sprite_part.gd" id="1_part"]
[ext_resource type="Texture2D" path="res://{png}" id="2_tex"]
{extra}
[resource]
script = ExtResource("1_part")
slot = &"weapon"
texture = ExtResource("2_tex")
title = "{title}"
ai = true
{poses}"""


def _rows(rows, x0=0, y0=0):
    out = {}
    for y, row in enumerate(rows):
        for x, c in enumerate(row):
            if c != ".":
                out[(x0 + x, y0 + y)] = c
    return out


def _shadow_nne():
    """The dark sword at the rest turn (nne, 22.5 degrees off upright): the icon's 45-degree blade redrawn three rows a column, its
    four-wide cross-section (outline, core, dark, outline), the curled guard with the violet stone, the grey wrap, the violet pommel.
    The hand (12, 12) on the wrap under the guard, as every weapon's."""
    px = {}
    for y in range(0, 10):
        cx = 17 - y // 3
        if y == 0:
            px[(cx, y)] = "a"
        elif y == 1:
            px.update({(cx - 1, y): "a", (cx, y): "c", (cx + 1, y): "a"})
        else:
            px.update({(cx - 2, y): "a", (cx - 1, y): "c", (cx, y): "b", (cx + 1, y): "a"})
    px.update({(9, 9): "d", (16, 9): "d"})  # the guard's curled ends
    for x in range(9, 17):
        px[(x, 10)] = "e" if 10 <= x <= 15 else "d"
    px[(13, 10)] = "j"
    px.update({(12, 11): "i", (12, 12): "h", (12, 13): "i", (11, 14): "h", (11, 15): "i", (10, 16): "d", (11, 16): "j"})
    return px


def _shadow_ne():
    """The imported icon itself at 45 degrees (16 x 16), set so its wrap under the guard is the hand (12, 12)."""
    from PIL import Image
    im = Image.open(os.path.join(ROOT, DARK_SWORD)).convert("RGBA")
    inv = {v: k for k, v in SHADOW.items()}
    px = {}
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = im.getpixel((x, y))
            if a:
                px[(x + 8, y)] = inv["#%02x%02x%02x" % (r, g, b)]
    return px


def _greataxe_nne():
    """A two-handed axe at the rest turn: a long haft at the staff's slope through the hand (12, 12), a broad crescent bit forward
    (lit along its edge), a short spike behind, a brass cap."""
    px = {}
    for y in range(1, 17):
        x = 15 - (y - 1) // 3
        px[(x, y)] = "123"[(y // 2) % 3] if y > 1 else "2"
    px[(15, 0)] = "T"
    bit = {1: {16: "m", 17: "L"}, 2: {16: "m", 17: "M", 18: "L"}, 3: {16: "m", 17: "M", 18: "M", 19: "L"},
           4: {15: "D", 16: "m", 17: "M", 18: "M", 19: "L"}, 5: {15: "D", 16: "m", 17: "M", 18: "M", 19: "L"},
           6: {15: "D", 16: "m", 17: "M", 18: "L"}, 7: {14: "D", 15: "m", 16: "L"}, 8: {14: "D", 15: "L"}}
    for y, row in bit.items():
        for x, c in row.items():
            px[(x, y)] = c
    px.update({(13, 4): "m", (13, 5): "D", (12, 5): "D"})  # the back spike
    return px


def _save_item(name, title, drawn, key, mats, side_extra):
    from PIL import Image
    for orient, pts in drawn.items():
        stem = W + "%s-%s-ai" % (name, orient)
        img = Image.new("RGBA", (24, 24), (0, 0, 0, 0))
        for (x, y), c in sorted(pts.items()):
            h = key[c]
            img.putpixel((x, y), (int(h[1:3], 16), int(h[3:5], 16), int(h[5:7], 16), 255))
        _save(img, os.path.join(ROOT, stem + ".png"))
        side = {"title": title, "ai": True, "slot": "weapon", "body": "medium", "materials": mats}
        side.update(side_extra)
        if orient != "nne":
            side["pose"] = orient
        with open(os.path.join(ROOT, stem + ".json"), "w") as f:
            json.dump(side, f, indent=1)
            f.write("\n")
        print("wrote", stem + ".png")
    rest = W + "%s-nne-ai" % name
    others = [o for o in drawn if o != "nne"]
    ext = "".join('[ext_resource type="Texture2D" path="res://%s%s-%s-ai.png" id="%d_%s"]\n' % (W, name, o, 3 + i, o)
                  for i, o in enumerate(others))
    poses = ("poses = {\n" + ",\n".join('&"%s": ExtResource("%d_%s")' % (o, 3 + i, o) for i, o in enumerate(others)) + "\n}\n") if others else ""
    with open(os.path.join(ROOT, rest + ".tres"), "w") as f:
        f.write(TRES.format(png=rest + ".png", extra=ext, title=title, poses=poses))


# ---- the star nest: a woven ring of twigs seen from above and in front, in two halves so a unit stands in it ----
TWIG = ["#2a2018", "#3a2c1e", "#4e3a26", "#6a5034"]  # deep, shadow, base, light
STAR = ["#c8a040", "#f0d070", "#fff6d0"]  # dim gold, gold, white-hot
NEST_W, NEST_H = 40, 18


def _nest():
    """-> (back, front, stars) {(x, y): hex}: a bowl of woven twigs seen from above and in front (outer rx 18, ry 7; the hollow rx 13,
    ry 3.5, set back so its far wall shows): strokes running round it, lit on the top rim, darker underneath; the back half drawn
    behind a unit, the front rim (below the hollow's middle) over its feet and shins; star motes caught in the weave (they shine)."""
    cx2, cy2 = NEST_W - 1, 2 * 9  # doubled centre
    back, front = {}, {}
    rim = []
    for y in range(NEST_H):
        for x in range(NEST_W):
            dx, dy = 2 * x - cx2, 2 * y - cy2
            if dx * dx * 196 + dy * dy * 1296 > 1296 * 196:
                continue
            iy = dy + 4
            inner = dx * dx * 49 + iy * iy * 676 <= 676 * 49
            if inner:
                back[(x, y)] = TWIG[0] if iy < 2 else TWIG[1]  # the hollow: its far wall in shadow, the floor a tone up
                continue
            t = (x + 2 * y) % 5 if dy < 0 else (x - 2 * y) % 5  # strokes running round
            tone = 3 if t == 0 else (2 if t in (1, 3) else 1)
            if dy > 8:
                tone = max(0, tone - 1)  # the underside
            (front if 2 * y >= 2 * 7 + 1 else back)[(x, y)] = TWIG[tone]
            rim.append((x, y))
    stars = {}
    for j, (x, y) in enumerate(sorted(rim, key=lambda p: ((p[0] * 7 + p[1] * 13) % 23, p))):
        if j >= 7:
            break
        stars[(x, y)] = STAR[2] if j % 3 == 0 else STAR[1]
        if j % 3 == 0:
            for d in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                q = (x + d[0], y + d[1])
                if q in back or q in front:
                    stars[q] = STAR[0]
    for k, c in stars.items():
        (front if k in front else back)[k] = c
    return back, front, stars


# ---- the demo map's ground: grass (three variants), a trodden path, starry moss round the nest; 32 px tiles that tile ----
GRASS = ["#2c4a26", "#36582c", "#426a34", "#56803e"]
PATH = ["#3e3426", "#4c3f2c", "#5c4c34", "#6e5c40"]
MOSS = ["#24403a", "#2c4c44", "#365a50", "#c8a040"]


def _tile(seed, tones, strokes, specks=0):
    """A 32 px tile: the base tone, then short strokes (2-3 px, a blade or a crack) in the other tones, wrapping at the edges so the
    tiles meet without a seam; specks: single bright pixels (a star caught in the moss)."""
    import random
    rng = random.Random(seed)
    px = {(x, y): tones[1] for y in range(32) for x in range(32)}
    for _ in range(strokes):
        x, y = rng.randrange(32), rng.randrange(32)
        t = rng.choice([0, 2, 2, 3]) if len(tones) > 3 else rng.choice([0, 2])
        ln = rng.choice([2, 2, 3])
        dx = rng.choice([0, 0, 1, -1])
        for i in range(ln):
            px[((x + dx * (i // 2)) % 32, (y - i) % 32)] = tones[t]
    for _ in range(specks):
        px[(rng.randrange(32), rng.randrange(32))] = tones[3]
    return px


def cmd_art():
    from PIL import Image
    tiles = [_tile(11, GRASS, 90), _tile(12, GRASS, 110), _tile(13, GRASS, 70), _tile(21, PATH, 60), _tile(31, MOSS[:3] + [MOSS[2]], 70, 0)]
    moss = _tile(31, MOSS[:3] + [MOSS[2]], 70)
    import random
    rng = random.Random(32)
    for _ in range(9):
        moss[(rng.randrange(32), rng.randrange(32))] = MOSS[3]
    tiles[4] = moss
    os.makedirs(os.path.join(ROOT, PROPS), exist_ok=True)
    img = Image.new("RGBA", (32 * len(tiles), 32), (0, 0, 0, 0))
    for i, t in enumerate(tiles):
        for (x, y), h in t.items():
            img.putpixel((i * 32 + x, y), (int(h[1:3], 16), int(h[3:5], 16), int(h[5:7], 16), 255))
    _save(img, os.path.join(ROOT, PROPS + "night-tiles-ai.png"))
    with open(os.path.join(ROOT, PROPS + "night-tiles-ai.json"), "w") as f:
        json.dump({"title": "night meadow tiles ??", "ai": True, "tiles": ["grass", "grass", "grass", "path", "star moss"],
                   "materials": {"grass": GRASS, "dirt": PATH, "moss": MOSS}}, f, indent=1)
        f.write("\n")
    print("wrote", PROPS + "night-tiles-ai.png")
    _save_item("shadow-greatsword", "shadow greatsword (from the void-shades dark sword) ??", {"nne": _shadow_nne(), "ne": _shadow_ne()},
               SHADOW, SHADOW_MATS, {"class": "blade", "grip": "two", "hilt": 2, "grip_sets": {"two": "twohand"},
                                     "source": DARK_SWORD})
    _save_item("greataxe", "greataxe ??", {"nne": _greataxe_nne()}, AXE, AXE_MATS,
               {"class": "axe", "grip": "two", "hilt": 3, "grip_sets": {"two": "maul"}})
    os.makedirs(os.path.join(ROOT, PROPS), exist_ok=True)
    back, front, stars = _nest()
    for nm, px in (("back", back), ("front", front)):
        img = Image.new("RGBA", (NEST_W, NEST_H), (0, 0, 0, 0))
        for (x, y), h in px.items():
            if 0 <= x < NEST_W and 0 <= y < NEST_H:
                img.putpixel((x, y), (int(h[1:3], 16), int(h[3:5], 16), int(h[5:7], 16), 255))
        p = PROPS + "star-nest-%s-ai.png" % nm
        _save(img, os.path.join(ROOT, p))
        print("wrote", p)
    with open(os.path.join(ROOT, PROPS + "star-nest-ai.json"), "w") as f:
        json.dump({"title": "star nest ??", "ai": True, "kind": "prop", "parts": ["star-nest-back-ai.png", "star-nest-front-ai.png"],
                   "materials": {"wood": TWIG, "light": STAR}, "stars": sorted([list(k) for k in stars]), "feet": [20, 14],
                   "light_tags": ["light=#f0d070", "light_radius=40", "light_power=110", "flicker=1"]}, f, indent=1)
        f.write("\n")


# ---- data ----
CATALOGUE = {
    "shadow-greatsword": {"part": W + "shadow-greatsword-nne-ai.png", "tags": ["two_hand", "blade", "point"]},
    "greataxe": {"part": W + "greataxe-nne-ai.png", "tags": ["two_hand", "heavy", "blade"]},
}
MORE_TAGS = {"shadow-greatsword": ["glint"], "greataxe": ["glint"]}

# energetic: a bouncy idle, the weight shifting foot to foot (8 phases over the idle), knees dipping on the low beats, the arms and
# head bobbing a beat behind, loose hair swinging the other way
ENERGETIC = {
    "_note": "the energetic idle (modifier energetic): a bounce on the beat (air), the weight shifting foot to foot (x, lean), the "
             "knees dipping on the low beats, the arms a beat behind, the hair's loose strands swaying the other way (sway) and "
             "bouncing (hair up/down). In the idle and ready loops only ??",
    "anims": ["idle", "ready", "waiting"],
    "air": [0, 1, 1, 0, 0, 1, 1, 0],
    "x": [0, 0, 1, 1, 0, 0, -1, -1],
    "lean": [0, 1, 2, 1, 0, -1, -2, -1],
    "knee": [8, 0, 0, 8, 8, 0, 0, 8],
    "arms": [0, -6, -10, -6, 0, 6, 10, 6],
    "head": [[0, 0], [0, 0], [0, -1], [0, 0], [0, 0], [0, 0], [0, -1], [0, 0]],
    "sway": [0, -1, -2, -1, 0, 1, 2, 1],
    "hair": [["down", 1], None, ["up", 1], None, ["down", 1], None, ["up", 1], None],
}

# star_arms: the Starman's pose (Units/Starman.png: arms raised in a V, the figure a five-pointed star) in its resting loops: each arm
# up and out at 45 degrees (angles from straight down), both drawn in front
STAR_ARMS = {"title": "star arms: arms raised in a V, as the Starman stands ??",
             "rules": [{"anims": ["idle", "ready", "waiting"], "set": {"al": [-135, -135], "ar": [135, 135], "back": []}}]}

# ---- the spirits (docs/folk/spirits.md; Jackson, 2026-12-27: "keep the template and rename them as 'Spirit of' 'Lightning' / love to see
# a sample of other spirit types / use starman sprite as base before ripping it apart and creating a composed version") ----
# A spirit is the shared base (the composed starman: small, floating, a stiff wild crown that shines and wears a halo, glowing eyes, a
# short starry robe whose pattern gives off light, one body light) merged with its type's fragment (dicts merge, anything else
# replaces: FolkSpirit.figure does the same). Each type: its word (the title "Spirit of <Word> ??"), its effect tag (the magic tag its
# robe pattern, hands and crown carry), its colours, its small part swaps (the crown's spikes, the robe's pattern), and `line`: the
# Starman-sprite version (FolkSpirit.line_image: the Starman's ring head and one-pixel limbs drawn on the folk skeleton, in its colour).
SPIRIT_BASE = {
    "ai": True, "rig": "folk", "style": "steady", "species": "human", "body": "small", "modifiers": ["float"],
    "textures": ["Assets/uv/pieces/folk/body-bare-ai.png", "Assets/uv/pieces/folk/pants-shorts-ai.png"],
    "head": "Assets/uv/parts/folk/smooth-face-ai.png", "eyes": "open",
    "hair_spec": {"style": "wild", "stiffness": 100, "spikes": 5, "spike_len": 3, "seed": 1},
    "garb": {"robe": {"id": "short", "pattern": "stars", "sleeves": "short", "width": 0, "seed": 3}},
    "part_tags": {"unit": ["light_radius=46", "light_power=90", "flicker=1"], "hair": ["light_radius=24", "light_power=60"]},
}


def _spirit(word, tag, skin, eye, crown, robe, trim, light, pants, line, hair=None, robe_more=None, tags=None, title=None):
    frag = {"title": title or ("Spirit of %s ??" % word), "spirit": {"word": word, "tag": tag, "line": line},
            "ramps": {"skin": skin, "eye": eye, "hair": crown, "pants": pants},
            "hair_spec": dict({"ramp": crown}, **(hair or {})),
            "garb": {"robe": dict({"color": robe, "trim": trim, "pattern_color": trim}, **(robe_more or {}))},
            "material_tags": {"robe_pattern": ["%s=%s" % (tag, trim)]},
            "part_tags": {"unit": ["light!=%s" % light] + list(BASE_UNIT), "hair": ["glow=%s" % crown, "aura=%s" % crown] + list(BASE_HAIR),
                          "eyes": ["glow=%s" % eye]}}
    for part, more in (tags or {}).items():
        frag["part_tags"][part] = frag["part_tags"].get(part, []) + more
    return frag


BASE_UNIT = SPIRIT_BASE["part_tags"]["unit"]
BASE_HAIR = SPIRIT_BASE["part_tags"]["hair"]
# the types: lightning is the composed starman Jackson kept, as it was (its colours, crown and starry robe, radiating), its free hand now
# crackling; the others swap the crown's spikes, the robe's pattern and the effect tag
SPIRITS = {
    "lightning": _spirit("Lightning", "radiating", "#9aaee8", "#ffd040", "#ffe680", "#2a3070", "#ffe680", "#e8e0c0", "#3a4080",
                         {"color": "#e1f0ff", "glow": "#ffd040"}, tags={"hand_l": ["sparking!"]}),
    "embers": _spirit("Embers", "embers", "#e09a6a", "#ffe070", "#ff9a40", "#5a1c12", "#ffb040", "#ffb070", "#3a1a10",
                      {"color": "#ffd0a0", "glow": "#ff8a30"}, hair={"spikes": 4, "spike_len": 4, "seed": 4}, robe_more={"pattern": "sun"}),
    "frost": _spirit("Frost", "frost", "#c8e4ff", "#a0e0ff", "#e8f8ff", "#24507a", "#d0f0ff", "#c0e0ff", "#203a60",
                     {"color": "#e8f8ff", "glow": "#a0d8ff"}, hair={"spikes": 6, "spike_len": 2, "seed": 6}, robe_more={"pattern": "runes"}),
    "radiant": _spirit("Radiance", "radiant", "#f4e0b8", "#ffffff", "#fff3a0", "#e8d8a8", "#ffd860", "#fff0c0", "#b09050",
                       {"color": "#fff8e0", "glow": "#ffd860"}, hair={"spikes": 7, "spike_len": 2, "seed": 7}, robe_more={"pattern": "circle"}),
    "shadow": _spirit("Shadow", "arcane", "#585070", "#c070ff", "#3a2c50", "#1a1424", "#8a5cc8", "#a070ff", "#141020",
                      {"color": "#8a7aa8", "glow": "#c070ff"}, hair={"style": "long", "seed": 8}, robe_more={"pattern": "moons"},
                      tags={"unit": ["shadow"]}),
    "venom": _spirit("Venom", "venom", "#8cc070", "#e0ff60", "#70e060", "#1e3a1a", "#a0e060", "#a0e080", "#18301a",
                     {"color": "#c8f0a0", "glow": "#70e060"}, hair={"style": "curly", "seed": 9}, robe_more={"pattern": "eyes"}),
}
SPIRIT_ORDER = ["lightning", "embers", "frost", "radiant", "shadow", "venom"]
# the Starman sprite's own palette (Units/Starman.png: one pale blue) and the glow every starman wears, by its power
STARMAN = {"sprite": "Units/Starman.png", "color": "#e1f0ff",
           "_glow": "the glow by power (FolkSpirit.halo): level 0..4 from power / max power (any power: at least 1); ring: alpha of the "
                    "1 px ring round the silhouette by level; outer: the faint second ring's (level 3 and up, flickering pixel by pixel); "
                    "embers: rising sparks a loop by level; light: the body light's radius and power by level ??",
           "glow": {"inner": "#ffd84a", "outer": "#ff9a30", "ring": [0, 48, 72, 96, 120], "outer_ring": [0, 0, 0, 32, 48],
                    "embers": [0, 1, 2, 3, 4], "drop": [0, 22, 16, 12, 8], "flicker": [100, 88, 100, 76, 100, 94, 82, 100],
                    "light_radius": [0, 26, 32, 38, 44], "light_power": [0, 35, 50, 65, 80], "fps": 8},
           "_siphon": "the siphon's look (FolkSpirit): motes a tether, their life (s), the wobble (px) off the straight line, colours, the fade "
                      "in / out (percent of life); pallor: steps 0..4 from the share of HP and Energy lost (half each), how far a step "
                      "moves a colour toward its pale grey (percent), and the playback speed a step takes off (percent) ??",
           "tether": {"motes": 5, "life": 2.4, "wobble": 2, "color": "#ffe680", "twinkle": "#fff8d8", "fade_in": 15, "fade_out": 30, "fps": 12},
           "pallor": {"steps": 4, "pale": 18, "slow": 12}}


def spirit_figure(kind):
    """SPIRIT_BASE merged with the type's fragment, as FolkSpirit.figure merges them (dicts merge, anything else replaces)."""
    import copy

    def merge(a, b):
        out = copy.deepcopy(a)
        for k, v in b.items():
            out[k] = merge(out[k], v) if isinstance(out.get(k), dict) and isinstance(v, dict) else copy.deepcopy(v)
        return out
    return merge(SPIRIT_BASE, SPIRITS[kind])


def cmd_spirits():
    """Assets/uv/folk/runtime/u-spirit-<type>-ai.json: every spirit type's figure, for Bioforge and the samples."""
    for k in SPIRIT_ORDER:
        out = os.path.join(ROOT, "Assets/uv/folk/runtime/u-spirit-%s-ai.json" % k)
        fig = spirit_figure(k)
        with open(out, "w") as f:
            json.dump({"title": fig.pop("title"), **fig}, f, indent=1)
            f.write("\n")
        print("wrote", out)


LIGHT = {
    "_note": "lighting tags (docs/folk/demo.md, FolkLight): what each tag emits from the part it's on: colour, radius (px), power "
             "(percent of full; negative darkens), flicker (0..3), whether the part itself shines (glow: drawn full-bright, not "
             "darkened by the night) and whether it wears an aura (a halo round it). light_radius, light_power, flicker on the same "
             "part override. ??",
    "tags": {
        "light": {"color": "#ffe6b0", "radius": 28, "power": 80},
        "glow": {"color": "#ffffff", "radius": 20, "power": 60, "glow": True},
        "emissive": {"color": "#ffffff", "radius": 20, "power": 60, "glow": True},
        "aura": {"color": "#a060ff", "radius": 18, "power": 45, "aura": True},
        "radiating": {"color": "#fff3a0", "radius": 26, "power": 80, "glow": True},
        "radiant": {"color": "#ffd860", "radius": 34, "power": 100, "glow": True, "flicker": 1},
        "embers": {"color": "#ff8a30", "radius": 28, "power": 90, "glow": True, "flicker": 2},
        "frost": {"color": "#a0d8ff", "radius": 22, "power": 60, "glow": True},
        "arcane": {"color": "#a070ff", "radius": 26, "power": 80, "glow": True, "flicker": 1},
        "lightning": {"color": "#c8e0ff", "radius": 30, "power": 90, "glow": True, "flicker": 3},
        "venom": {"color": "#70e060", "radius": 20, "power": 55, "glow": True},
        "sparking": {"color": "#ffe070", "radius": 20, "power": 60, "glow": True, "flicker": 3},
        "shadow": {"color": "#000000", "radius": 18, "power": -45},
    },
    "flicker": [[100, 100, 100, 100, 100, 100, 100, 100], [100, 96, 100, 92, 100, 96, 104, 100],
                [100, 84, 108, 92, 76, 104, 88, 100], [100, 40, 120, 70, 30, 110, 60, 90]],
    "aura": [55, 25],
    "glow_boost": 125,
    "bands": 4,
    "_night": "ambient: the night's own light, every lit pixel times it before any light (a moonlit night: unlit units read clearly); "
              "pool_tint / unit_tint: percent of each light's own colour (times its stepped strength) added over the map / units, so a "
              "pool reads as its light's colour, not the ground's brightened; tile_light: the light a glowing tile gives off (its glow "
              "level steps radius and power; colour its ground's ramp lightened by lift percent), generator: a generator's. ??",
    "ambient": "#6a7096",
    "pool_tint": 14,
    "unit_tint": 6,
    "tile_light": {"radius": 20, "radius_step": 6, "power": 35, "power_step": 10, "lift": 20, "flicker": 1},
    "generator": {"color": "#ff9a48", "radius": 44, "power": 80, "flicker": 2},
    "gain": 125,
    "self": 30,
    "most": 140,
    "moon": {"color": "#3c4a78", "dir": [-1, -1]},
    "rim": 70,
    "back": 30,
    "max": 32,
}

# the randomized party: each pick seeded (FolkDemo.random_member), every combination valid (items by hand rules, colours by ramp)
PARTY = {
    "species": ["human", "orc", "halfling", "dwarf", "elf"],
    "bodies": ["small", "medium", "large"],
    "styles": ["steady", "nimble", "heavy"],
    "skins": ["#f0c8a0", "#c49a74", "#8a5a3a", "#5f8a4a", "#b0b8c8", "#e0b090"],
    "hair_styles": ["straight", "long", "curly", "coily", "wild"],
    "hair_colours": ["#2a1a10", "#6a4a2a", "#c0a060", "#a03020", "#e0e0e8", "#8a44c0", "#306090"],
    "eye_colours": ["black", "#3060c0", "#40a040", "#c08020", "#f070b8"],
    "outfits": [
        ["Assets/uv/pieces/folk/body-bare-ai.png", "Assets/uv/pieces/folk/pants-trousers-ai.png", "Assets/uv/pieces/folk/boots-low-ai.png", "Assets/uv/pieces/folk/belt-ai.png"],
        ["Assets/uv/pieces/folk/body-bare-ai.png", "Assets/uv/pieces/folk/pants-trousers-ai.png", "Assets/uv/pieces/folk/boots-winged-ai.png", "Assets/uv/pieces/folk/cuirass-ai.png", "Assets/uv/pieces/folk/gauntlets-ai.png"],
        ["Assets/uv/pieces/folk/body-bare-ai.png", "Assets/uv/pieces/folk/pants-trousers-ai.png", "Assets/uv/pieces/folk/boots-low-ai.png", "Assets/uv/pieces/folk/cuirass-ai.png", "Assets/uv/pieces/folk/pauldrons-ai.png", "Assets/uv/pieces/folk/cuisses-ai.png", "Assets/uv/pieces/folk/greaves-ai.png", "Assets/uv/pieces/folk/gauntlets-ai.png"],
    ],
    "ramps": {"pants": ["slate", "brown"], "boots": ["brown", "black"], "armor": ["steel", "bronze"]},
    "mains": ["duelist-sword", "dagger", "axe", "mace", "warhammer", "bastard-sword", "claymore", "halberd", "maul", "staff",
              "wand", "greataxe", "holy-symbol", "orb"],
    "offs": ["", "", "buckler", "round-shield", "lantern", "holy-symbol", "tome", "orb", "dagger", "wand"],
    "glows": ["", "", "radiant", "embers", "arcane", "frost", "lightning"],
    "moods": ["", "", "alert", "relaxed", "energetic"],
}


def cmd_build():
    out = {"items": {"catalogue": CATALOGUE, "more_tags": MORE_TAGS},
           "combat": {"energetic": ENERGETIC},
           "modifiers": {"energetic": {"title": "energetic: a bouncy idle ??", "rules": []}, "star_arms": STAR_ARMS},
           "light": LIGHT,
           "spirits": {"base": SPIRIT_BASE, "types": SPIRITS, "order": SPIRIT_ORDER, "starman": STARMAN},
           "demo": {"party": PARTY}}
    with open(os.path.join(ROOT, OVERLAY), "w") as f:
        json.dump(out, f, indent=1)
        f.write("\n")
    print("wrote", OVERLAY)


if __name__ == "__main__":
    {"art": cmd_art, "build": cmd_build, "spirits": cmd_spirits}[sys.argv[1] if len(sys.argv) > 1 else "build"]()
