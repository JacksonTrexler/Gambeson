#!/usr/bin/env python3
"""Round 23's looks ?? (docs/folk/looks.md): runtime presets built from parameters, and seeded random units for variety samples.

Jackson, 2027-01-01: "would like to see samples with more unit variation / parametized options etc. / hair with longer / more components
based on parameters / ... refine, create and expand hair, accessory, details, and armor options / long curly dark brown hair that frames
the face / mustache / freckles / short - medium beard / lipstick / eyeshadow / cowboy hat / monocle / long wavy hair (curls / curl
tightness tags or config? / bald / very short hair options. / armor for high fantasy: paladins / heavy plate knights in blue silver,
white gold palettes".

Every look is a figure spec for the live part tree (Assets/uv/folk/runtime/, so the Tavern lists it as a preset): the smooth face with
the face kit (face accessories: freckles, lipstick, eyeshadow, a monocle), a hair_spec and beard_spec made for that face (hair_gen
styles and parameters: length, curl, frame, wave), a garb hat (the cowboy hat) and plate armour (armor / armor2 / armor3 ramps: the
new silver, white, royal, gold and azure). Nothing here is drawn by hand: each part is made from its parameters at load time.

  python3 Util/folk_looks.py presets            # write the presets (Assets/uv/folk/runtime/u-look-*-ai.json)
  python3 Util/folk_looks.py random N [--seed S] [--out DIR]   # N seeded random units (default DIR Assets/uv/folk/looks-random/)
  python3 Util/folk_looks.py sheet [--out PNG]  # the hair and beard parameters side by side on the smooth face, 8x, labelled
  python3 Util/folk_looks.py kit NAME N [--seed S] [--out DIR]  # N units drawn from the kit Assets/uv/folk/kits/NAME.json (weights)

Round 24 (Jackson, 2027-01-02): the Lancin soldier kit (mostly women, blonde and platinum, spears), Wearg (an older warlock leaning hard
on her gnarled staff), the Coven of the Worm (witches, warlocks, a disgraced mage and a hag in worn robes, wands and staves) and a classic
witch (a large brimmed hat, a broomstick, a long black dress with a reactive trim, green eyes, purple hair).
"""
import argparse, json, os, random

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RUNTIME = "Assets/uv/folk/runtime"
P = "Assets/uv/pieces/folk/"
W = "Assets/parts/weapon/"
HEAD = "Assets/uv/parts/folk/smooth-face-ai.png"

PLATE = [P + "body-bare-ai.png", P + "pants-trousers-ai.png", P + "boots-tall-ai.png", P + "cuirass-ai.png", P + "pauldrons-ai.png",
         P + "arm-plate-ai.png", P + "leg-plate-ai.png", P + "gauntlets-ai.png"]
TABARD = [P + "tabard-ai.png"]
LOWER_KNIGHT = [P + "gen-lower-knight-ai.png"]  # fauld and tasset plates (Util/folk_armor.py)
LOWER_FOOTMAN = [P + "gen-lower-footman-ai.png"]  # gambeson skirt and tabard tail

HAIR = {  # hair colours (hex, so the figure's ramps.hair recolours hair, beard and brows alike)
    "purple": "#7a3aa0", "silver": "#b8b8c4",
    "dark_brown": "#4d3226", "chestnut": "#7d5129", "black": "#2e2b3c", "auburn": "#9b4829", "blond": "#c6a150", "ginger": "#cb6729",
    "white": "#d8d5de", "gray": "#a19fa8", "brunette": "#6b4429", "raven": "#2e2b3c", "platinum": "#ddd6c0", "copper": "#b0582a"}
SKIN = ["#f0cdb0", "#e8c0a0", "#d8a886", "#c49a74", "#b08a6c", "#9a7358", "#80583e", "#6a4632", "#553626"]


def look(title, hair=None, beard=None, face=None, textures=None, ramps=None, hat=None, helmet=None, weapon=None, offhand=None,
         body="medium", tags=None, part_tags=None, garb=None, eye="#3a2a20", skin="#d8a886", build=None, support=None, robe=None):
    f = {"title": title + " ??", "ai": True, "rig": "folk", "style": "steady", "body": body, "species": "human",
         "textures": list(textures or [P + "body-bare-ai.png", P + "shirt-tunic-ai.png", P + "pants-trousers-ai.png", P + "boots-low-ai.png"]),
         "head": HEAD, "eyes": "open"}
    r = {"skin": skin, "eye": eye}
    if hair:
        f["hair_spec"] = dict(hair)
        r["hair"] = hair["ramp"]
    if beard:
        f["beard_spec"] = dict(beard)
        r.setdefault("hair", beard["ramp"])
    if face:
        f["face"] = dict(face)
    if helmet:
        f["helmet"] = helmet
    g = dict(garb or {})
    if hat:
        g["hat"] = dict(hat)
    if robe:
        g["robe"] = dict(robe)
    if build:
        f["build"] = dict(build)
    if support is not None:
        f["support"] = support
    if g:
        f["garb"] = g
    if weapon:
        f["weapon"] = W + weapon + "-nne-ai.png"
    if offhand:
        f["offhand"] = W + offhand + "-nne-ai.png"
    r.update(ramps or {})
    f["ramps"] = r
    if tags:
        f["tags"] = list(tags)
    if part_tags:
        f["part_tags"] = dict(part_tags)
    return f


def cowboy(color="#9a7048", trim="#3a2a1c", **kw):
    return dict({"id": "", "kind": "cowboy", "color": color, "trim": trim, "pattern": "none", "brim": 13, "crown": 7, "tip": 4,
                 "trim_rows": 1}, **kw)


def presets():
    h = HAIR
    return {
        "paladin-blue-silver": look(
            "paladin in blue and silver plate, tower shield", hair={"style": "crop", "ramp": h["blond"]},
            face={"accessories": ["freckles"]}, textures=PLATE + TABARD + LOWER_KNIGHT,
            ramps={"armor": "silver", "armor2": "royal", "armor3": "silver", "pants": "slate", "boots": "black"},
            weapon="bastard-sword", offhand="tower-shield", eye="#3060c0", skin="#e8c0a0"),
        "knight-white-gold": look(
            "heavy plate knight in white and gold, great helm", textures=PLATE + TABARD + LOWER_KNIGHT,
            ramps={"armor": "white", "armor2": "white", "armor3": "gold", "pants": "slate", "boots": "black"},
            helmet="Assets/uv/parts/humanoid/great-helm-ai.png", weapon="claymore", skin="#d8a886"),
        "paladin-white-gold": look(
            "paladin in white and gold, bald, a medium beard, a radiant symbol", hair={"style": "bald", "ramp": h["white"]},
            beard={"length": "medium", "ramp": h["white"]}, textures=PLATE + TABARD + LOWER_FOOTMAN,
            ramps={"armor": "white", "armor2": "white", "armor3": "gold", "pants": "umber", "boots": "brown"},
            weapon="warhammer", offhand="holy-symbol", part_tags={"off": ["radiant", "light_radius=44", "light_power=105"]},
            skin="#9a7358"),
        "knight-blue-silver": look(
            "plate knight in blue and silver, kettle helm, azure trim", textures=PLATE + TABARD + LOWER_KNIGHT,
            ramps={"armor": "silver", "armor2": "royal", "armor3": "azure", "pants": "slate", "boots": "black"},
            helmet="Assets/uv/parts/humanoid/kettle-helm-ai.png", weapon="halberd", skin="#c49a74"),
        "curls-framed": look(
            "long dark brown curls framing the face, freckles, lipstick",
            hair={"style": "curly", "ramp": h["dark_brown"], "length": "long", "curl": "medium", "frame": 1, "seed": 11},
            face={"accessories": ["freckles", "lipstick"]},
            textures=[P + "body-bare-ai.png", P + "shirt-vneck-ai.png", P + "pants-trousers-ai.png", P + "boots-tall-ai.png", P + "belt-ai.png"],
            ramps={"shirt": "wine", "pants": "umber", "boots": "brown"}, weapon="dagger", skin="#e8c0a0", eye="#4a7a3a"),
        "waves-eyeshadow": look(
            "long chestnut waves, violet eyeshadow, rose lipstick", hair={"style": "wavy", "ramp": h["chestnut"], "frame": 1, "seed": 12},
            face={"accessories": ["eyeshadow", "lipstick_rose"], "eyes": "almond"},
            textures=[P + "body-bare-ai.png", P + "elven-tunic-ai.png", P + "pants-trousers-ai.png", P + "boots-low-ai.png"],
            ramps={"pants": "olive", "boots": "tan"}, weapon="wand", offhand="tome", skin="#d8a886", eye="#6a4a2a"),
        "cowboy": look(
            "cowboy hat, moustache, cropped hair", hair={"style": "crop", "ramp": h["brunette"]},
            beard={"length": "mustache", "ramp": h["brunette"]}, hat=cowboy(),
            textures=[P + "body-bare-ai.png", P + "shirt-tunic-ai.png", P + "pants-trousers-ai.png", P + "boots-tall-ai.png", P + "belt-ai.png"],
            ramps={"shirt": "linen", "pants": "slate", "boots": "brown"}, weapon="dagger", skin="#c49a74"),
        "cowboy-black": look(
            "black cowboy hat with silver studs, stubble, long wavy black hair", hair={"style": "wavy", "ramp": h["black"], "seed": 21},
            beard={"length": "stubble", "ramp": h["black"]}, hat=cowboy("#2e2a30", "#5a5460", pattern="stars", pattern_color="#d4dae0"),
            face={"accessories": ["eyeshadow_smoky"]},
            textures=[P + "body-bare-ai.png", P + "shirt-short-ai.png", P + "pants-trousers-ai.png", P + "boots-tall-ai.png", P + "baldric-ai.png"],
            ramps={"shirt": "wine", "pants": "slate", "boots": "black"}, weapon="bastard-sword", skin="#b08a6c"),
        "monocle": look(
            "a monocle, a moustache and a buzz cut", hair={"style": "buzz", "ramp": h["gray"]},
            beard={"length": "mustache", "ramp": h["gray"]}, face={"accessories": ["monocle"], "brows": "heavy"},
            textures=[P + "body-bare-ai.png", P + "shirt-vneck-ai.png", P + "pants-trousers-ai.png", P + "boots-low-ai.png", P + "collar-ai.png"],
            ramps={"shirt": "sky", "pants": "slate", "boots": "black"}, offhand="coin-pouch", weapon="wand", skin="#f0cdb0"),
        "bald-bruiser": look(
            "bald bruiser, a medium beard, brigandine", hair={"style": "bald", "ramp": h["ginger"]},
            beard={"length": "medium", "ramp": h["ginger"]},
            textures=[P + "body-bare-ai.png", P + "pants-trousers-ai.png", P + "boots-tall-ai.png", P + "brigandine-ai.png", P + "vambraces-ai.png"],
            ramps={"pants": "umber", "boots": "brown", "armor": "steel", "armor2": "crimson"}, weapon="maul", body="large", skin="#e8c0a0"),
        "buzz-soldier": look(
            "buzz-cut soldier, stubble, mail shirt", hair={"style": "buzz", "ramp": h["black"]}, beard={"length": "stubble", "ramp": h["black"]},
            textures=[P + "body-bare-ai.png", P + "shirt-tunic-ai.png", P + "pants-trousers-ai.png", P + "boots-tall-ai.png",
                      P + "mail-shirt-ai.png", P + "gloves-leather-ai.png"],
            ramps={"armor": "steel", "shirt": "moss", "pants": "olive", "boots": "black"}, weapon="axe", offhand="round-shield", skin="#6a4632"),
        "tight-curls": look(
            "tight black curls to mid length, dense freckles",
            hair={"style": "curly", "ramp": h["black"], "length": "mid", "curl": "tight", "seed": 13},
            face={"accessories": ["freckles_dense"]},
            textures=[P + "body-bare-ai.png", P + "halfling-vest-ai.png", P + "shirt-short-ai.png", P + "pants-trousers-ai.png", P + "boots-low-ai.png"],
            ramps={"shirt": "linen", "pants": "umber", "boots": "tan"}, weapon="staff", skin="#80583e"),
        "waist-curls": look(
            "loose auburn curls to the waist, gold eyeshadow",
            hair={"style": "curly", "ramp": h["auburn"], "length": "waist", "curl": "loose", "frame": 1, "seed": 14},
            face={"accessories": ["eyeshadow_gold", "lipstick"]},
            textures=[P + "body-bare-ai.png", P + "robe-long-ai.png", P + "boots-low-ai.png"],
            ramps={"boots": "tan"}, weapon="staff-ash-cradle", skin="#f0cdb0", eye="#3a6a8a"),
        "raven-framed": look(
            "very long raven hair with bangs framing the face, a full silver plate", hair={"style": "long", "ramp": h["raven"], "length": 10,
                                                                                          "frame": 2, "fringe": 2, "seed": 15},
            face={"accessories": ["eyeshadow_smoky"]}, textures=PLATE + LOWER_KNIGHT,
            ramps={"armor": "silver", "armor3": "azure", "pants": "slate", "boots": "black"}, weapon="bastard-sword", offhand="parry-dagger",
            skin="#f0cdb0"),
    }


FEM = {"torso_w": -1, "broad": 0}  # a woman's build as the kits lean it: narrower, rounder shoulders


def garb_sample(kind, name):
    g = json.load(open(os.path.join(ROOT, "Assets/rigs/folk.d/30-garb.json")))["garb"][kind + "s"][name]
    return dict(g)


def presets24():
    h = HAIR
    robe_tex = [P + "body-bare-ai.png", P + "shirt-tunic-ai.png", P + "pants-trousers-ai.png", P + "boots-low-ai.png"]
    return {
        "lancin-soldier": look(
            "Lancin foot-soldier: mail, light plate, blue trim, a spear; platinum hair in a ponytail",
            hair={"style": "straight", "ramp": h["platinum"], "length": "chin", "tail": 7, "seed": 31},
            face={"eyes": "almond", "brows": "soft"}, build=FEM,
            textures=[P + t + "-ai.png" for t in ["body-bare", "shirt-tunic", "pants-trousers", "boots-tall", "mail-shirt", "pauldrons", "vambraces", "belt"]],
            ramps={"armor": "silver", "armor2": "royal", "armor3": "azure", "shirt": "sky", "pants": "slate", "boots": "brown"},
            weapon="spear", offhand="round-shield", skin="#f0cdb0", eye="#3060c0"),
        "lancin-javelin": look(
            "Lancin skirmisher: mail, blue trim, javelins; blonde hair to the shoulder",
            hair={"style": "straight", "ramp": h["blond"], "length": "shoulder", "tail": 5, "seed": 32},
            face={"eyes": "round", "brows": "arched", "accessories": ["freckles"]}, build=FEM,
            textures=[P + t + "-ai.png" for t in ["body-bare", "shirt-tunic", "pants-trousers", "boots-tall", "mail-shirt", "vambraces", "belt"]],
            ramps={"armor": "silver", "armor2": "royal", "armor3": "azure", "shirt": "sky", "pants": "slate", "boots": "brown"},
            weapon="javelin", offhand="buckler", skin="#e8c0a0", eye="#4a7a3a"),
        "wearg": look(
            "Wearg: an old warlock in faded purple robes, leaning hard on her gnarled staff",
            hair={"style": "long", "ramp": h["gray"], "length": "mid", "frame": 1, "seed": 33},
            face={"eyes": "droopy", "brows": "heavy", "accessories": ["beauty_mark"]}, build=FEM, support=3,
            robe=garb_sample("robe", "wearg-faded"), textures=robe_tex, ramps={"pants": "umber", "boots": "black"},
            weapon="staff-gnarled-crescent", skin="#d8a886", eye="#6a5a8a", tags=["elder", "warlock"]),
        "coven-witch": look(
            "Coven of the Worm: a witch, a worn robe, a wand", hair={"style": "wild", "ramp": h["white"], "stiffness": 30, "seed": 34},
            face={"eyes": "narrow", "brows": "arched", "accessories": ["eyeshadow_smoky"]}, build=FEM, support=1,
            hat=garb_sample("hat", "witch-classic"), robe=garb_sample("robe", "coven-worm"), textures=robe_tex,
            ramps={"pants": "umber", "boots": "black"}, weapon="wand", offhand="tome", skin="#c49a74", eye="#4a7a3a", tags=["old"]),
        "coven-warlock": look(
            "Coven of the Worm: a hooded warlock, a black cult robe, an old staff", beard={"length": "long", "ramp": h["gray"]},
            hair={"style": "straight", "ramp": h["gray"], "seed": 35}, support=2, robe=garb_sample("robe", "cult-black"), textures=robe_tex,
            ramps={"pants": "slate", "boots": "black"}, weapon="staff", skin="#b08a6c", eye="#8a2a2a", tags=["elder", "warlock"]),
        "coven-mage": look(
            "Coven of the Worm: a disgraced mage, a worn wizard's robe, a wand and tome", hair={"style": "crop", "ramp": h["silver"]},
            beard={"length": "medium", "ramp": h["silver"]}, face={"accessories": ["monocle"], "brows": "heavy"}, support=1,
            robe=dict(garb_sample("robe", "gray"), wear=2, hem="tattered", id=""), textures=robe_tex,
            ramps={"pants": "slate", "boots": "brown"}, weapon="wand", offhand="tome", skin="#e8c0a0", tags=["old"]),
        "coven-hag": look(
            "Coven of the Worm: a hag, rags, bent over her cane", hair={"style": "wild", "ramp": h["gray"], "stiffness": 20, "seed": 36},
            face={"eyes": "droopy", "accessories": ["beauty_mark", "freckles_dense"]}, build=FEM, support=3,
            robe=garb_sample("robe", "hag-rags"), textures=robe_tex, ramps={"pants": "umber", "boots": "black"},
            weapon="cane", skin="#9a7358", eye="#6a8a3a", tags=["frail"]),
        "witch-classic": look(
            "a classic witch: a large brimmed hat, a broomstick, a long black dress with a reactive purple trim, green eyes, purple hair",
            hair={"style": "wavy", "ramp": h["purple"], "frame": 1, "seed": 37}, face={"eyes": "almond", "brows": "arched", "accessories": ["lipstick"]},
            build=FEM, hat=garb_sample("hat", "witch-reactive"), robe=garb_sample("robe", "witch-dress"), textures=robe_tex,
            ramps={"pants": "slate", "boots": "black"}, weapon="broomstick", skin="#f0cdb0", eye="#3aa04a"),
    }


def weighted(rng, d):
    """A choice from {choice: weight} (weights need not sum to 1), in the kit's own order."""
    items = [(k, float(v)) for k, v in d.items() if not k.startswith("_")]
    t = rng.random() * sum(w for _, w in items)
    for k, w in items:
        t -= w
        if t <= 0:
            return k
    return items[-1][0]


VALUE_KEYS = ("build", "ramps", "textures")  # kit keys whose dicts are values, not weights


def kit_pick(rng, kit, key, sex):
    """A kit key's choice: its weights under the unit's sex if it has them, else its own weights (a dict), else the value as it is."""
    v = kit.get(key)
    if key in VALUE_KEYS:
        return v.get(sex, v) if isinstance(v, dict) and sex in v else v
    if isinstance(v, dict) and sex in v and isinstance(v[sex], dict) and all(isinstance(x, (int, float)) for x in v[sex].values()):
        return weighted(rng, v[sex])
    if isinstance(v, dict) and sex in v:
        return v[sex]
    if isinstance(v, dict) and v and all(isinstance(x, (int, float)) for x in v.values()):
        return weighted(rng, v)
    return v


def kit_unit(rng, kit, i):
    sex = weighted(rng, kit.get("sex", {"female": 0.5, "male": 0.5}))
    hc = kit_pick(rng, kit, "hair_color", sex)
    hair = {"style": kit_pick(rng, kit, "hair_style", sex), "ramp": HAIR.get(hc, hc), "seed": rng.randrange(1, 99)}
    if hair["style"] not in ("crop", "buzz", "bald"):
        hair["length"] = kit_pick(rng, kit, "hair_length", sex)
    tl = int(kit_pick(rng, kit, "hair_tail", sex) or 0)
    if tl:
        hair["tail"] = tl
    bd = kit_pick(rng, kit, "beard", sex)
    acc = kit_pick(rng, kit, "accessories", sex)
    face = {"eyes": kit_pick(rng, kit, "eyes", sex), "brows": kit_pick(rng, kit, "brows", sex)}
    if acc and acc != "none":
        face["accessories"] = [acc]
    off = kit_pick(rng, kit, "offhand", sex)
    return look("%s %d (%s)" % (kit.get("title", "unit"), i + 1, sex), hair=hair,
                beard={"length": bd, "ramp": hair["ramp"]} if bd and bd != "none" else None, face=face,
                textures=[P + t + "-ai.png" for t in kit.get("textures", [])], ramps=dict(kit.get("ramps", {})),
                weapon=kit_pick(rng, kit, "weapon", sex), offhand=None if off in (None, "none") else off,
                body=kit_pick(rng, kit, "body", sex) or "medium", build=kit_pick(rng, kit, "build", sex) or None,
                skin=kit_pick(rng, kit, "skin", sex), eye=kit_pick(rng, kit, "eye", sex))


def write(name, fig, folder):
    p = os.path.join(ROOT, folder, "u-look-%s-ai.json" % name)
    os.makedirs(os.path.dirname(p), exist_ok=True)
    with open(p, "w") as f:
        json.dump(fig, f, indent=1)
        f.write("\n")
    return os.path.relpath(p, ROOT)


# ---- seeded random units: every parameter drawn from the option lists ----
STYLES = ["straight", "long", "wavy", "curly", "coily", "wild", "crop", "buzz", "bald"]
LENGTHS = ["short", "chin", "shoulder", "mid", "long", "waist"]
CURLS = ["loose", "medium", "tight"]
BEARDS = [None, None, None, "stubble", "mustache", "short", "medium", "long"]
ACCS = [[], [], ["freckles"], ["freckles_dense"], ["lipstick"], ["lipstick_rose"], ["eyeshadow"], ["eyeshadow_smoky"],
        ["eyeshadow_gold", "lipstick"], ["monocle"], ["glasses"], ["scar"], ["beauty_mark"], ["eyeshadow", "lipstick_rose"]]
OUTFITS = [
    ([P + "shirt-tunic-ai.png", P + "pants-trousers-ai.png", P + "boots-low-ai.png"], {"shirt": "linen"}),
    ([P + "shirt-vneck-ai.png", P + "pants-trousers-ai.png", P + "boots-tall-ai.png", P + "belt-ai.png"], {"shirt": "wine"}),
    ([P + "elven-tunic-ai.png", P + "pants-trousers-ai.png", P + "boots-low-ai.png"], {}),
    ([P + "shirt-tunic-ai.png", P + "pants-trousers-ai.png", P + "boots-tall-ai.png", P + "gambeson-ai.png", P + "belt-ai.png"], {"armor2": "leather"}),
    ([P + "shirt-tunic-ai.png", P + "pants-trousers-ai.png", P + "boots-tall-ai.png", P + "mail-shirt-ai.png"], {"armor": "steel"}),
    ([P + "pants-trousers-ai.png", P + "boots-tall-ai.png", P + "brigandine-ai.png", P + "vambraces-ai.png"], {"armor": "steel", "armor2": "crimson"}),
    (PLATE[1:] + TABARD + LOWER_KNIGHT, {"armor": "silver", "armor2": "royal", "armor3": "silver"}),
    (PLATE[1:] + TABARD + LOWER_KNIGHT, {"armor": "white", "armor2": "white", "armor3": "gold"}),
    (PLATE[1:] + LOWER_KNIGHT, {"armor": "silver", "armor3": "azure"}),
    ([P + "robe-long-ai.png", P + "boots-low-ai.png"], {}),
]
WEAPONS = ["bastard-sword", "dagger", "axe", "mace", "staff", "wand", "warhammer", "halberd", "claymore", "staff-gnarled-crescent"]
OFFHANDS = [None, None, "round-shield", "buckler", "tower-shield", "tome", "holy-symbol", "parry-dagger", "lantern"]


def random_look(rng, i):
    st = rng.choice(STYLES)
    hc = rng.choice(sorted(HAIR))
    hair = {"style": st, "ramp": HAIR[hc], "seed": rng.randrange(1, 99)}
    if st in ("straight", "curly", "coily", "long", "wavy"):
        hair["length"] = rng.choice(LENGTHS) if st not in ("long", "wavy") else rng.choice(["shoulder", "mid", "long", "waist"])
        if rng.random() < 0.4:
            hair["frame"] = rng.choice([1, 2])
    if st in ("curly", "coily"):
        hair["curl"] = rng.choice(CURLS)
    bd = rng.choice(BEARDS)
    tex, rm = rng.choice(OUTFITS)
    hat = None
    if rng.random() < 0.15 and st not in ("long",):
        hat = cowboy(rng.choice(["#9a7048", "#2e2a30", "#e6dcc8", "#6a4a2e"]), rng.choice(["#3a2a1c", "#5a5460", "#8a2a2a"]))
    f = look("random unit %d" % i, hair=hair, beard={"length": bd, "ramp": HAIR[hc]} if bd else None,
             face={"accessories": list(rng.choice(ACCS))}, textures=[P + "body-bare-ai.png"] + tex,
             ramps=dict(rm, pants=rng.choice(["slate", "umber", "olive"]), boots=rng.choice(["black", "brown", "tan"])),
             hat=hat, weapon=rng.choice(WEAPONS), offhand=rng.choice(OFFHANDS), skin=rng.choice(SKIN),
             eye=rng.choice(["#3a2a20", "#3060c0", "#4a7a3a", "#6a4a2a", "#3a6a8a"]))
    return f


SHEET = [  # (row title, [(label, kind, spec)])
    ("length", [(n, "hair", {"style": "straight", "length": n, "seed": 1, "ramp": "chestnut"})
                for n in ["short", "chin", "shoulder", "mid", "long", "waist"]]),
    ("curl", [("loose", "hair", {"style": "curly", "curl": "loose", "length": "shoulder", "seed": 2, "ramp": "auburn"}),
              ("medium", "hair", {"style": "curly", "curl": "medium", "length": "shoulder", "seed": 2, "ramp": "auburn"}),
              ("tight", "hair", {"style": "curly", "curl": "tight", "length": "shoulder", "seed": 2, "ramp": "auburn"}),
              ("long curls", "hair", {"style": "curly", "curl": "medium", "length": "long", "seed": 11, "ramp": "dark_brown"}),
              ("+ frame", "hair", {"style": "curly", "curl": "medium", "length": "long", "frame": 1, "seed": 11, "ramp": "dark_brown"}),
              ("coily", "hair", {"style": "coily", "seed": 4, "ramp": "black"})]),
    ("style", [("long", "hair", {"style": "long", "seed": 4, "ramp": "blond"}),
               ("wavy", "hair", {"style": "wavy", "seed": 4, "ramp": "blond"}),
               ("wavy frame 2", "hair", {"style": "wavy", "frame": 2, "seed": 4, "ramp": "blond"}),
               ("crop", "hair", {"style": "crop", "ramp": "black"}),
               ("buzz", "hair", {"style": "buzz", "ramp": "black"}),
               ("bald", "hair", {"style": "bald", "ramp": "black"})]),
    ("beard", [(n, "beard", {"length": n, "ramp": "brunette"}) for n in ["stubble", "mustache", "short", "medium", "long", "flowing"]]),
]


def cmd_sheet(a):
    import sys
    sys.path.insert(0, os.path.join(ROOT, "Util"))
    from PIL import Image, ImageDraw
    import folk_hair as FH
    fpx, side = FH.face_px_of("smooth")
    Z, CW, CH, OX, OY = 8, 22, 32, 7, 9
    rows = len(SHEET)
    cols = max(len(r[1]) for r in SHEET)
    LW = 70
    img = Image.new("RGBA", (LW + cols * CW * Z, rows * (CH * Z + 14)), (56, 54, 64, 255))
    d = ImageDraw.Draw(img)
    for ri, (rt, cells) in enumerate(SHEET):
        y0 = ri * (CH * Z + 14)
        d.text((6, y0 + CH * Z // 2), rt, fill=(225, 225, 230, 255))
        for ci, (lab, kind, spec) in enumerate(cells):
            sp = dict(spec)
            ramp = [tuple(c[:3]) + (255,) for c in FH.ramp(sp.pop("ramp"))]
            res = FH.hair(fpx, side, sp) if kind == "hair" else FH.beard(fpx, side, sp)
            tile = Image.new("RGBA", (CW, CH), (0, 0, 0, 0))
            def put(k, c):
                X, Y = k[0] + OX, k[1] + OY
                if 0 <= X < CW and 0 <= Y < CH:
                    tile.putpixel((X, Y), c)
            for k, t in res["tones"].items():
                if res["layer"].get(k) == "back":
                    put(k, ramp[t])
            for k, c in fpx.items():
                put(k, c)
            for k, t in res["tones"].items():
                if res["layer"].get(k) != "back":
                    put(k, ramp[t])
            img.alpha_composite(tile.resize((CW * Z, CH * Z), Image.NEAREST), (LW + ci * CW * Z, y0))
            d.text((LW + ci * CW * Z + 4, y0 + CH * Z), lab, fill=(170, 170, 180, 255))
    img.save(a.out)
    print("wrote", a.out)


def main():
    ap = argparse.ArgumentParser()
    sp = ap.add_subparsers(dest="cmd", required=True)
    sp.add_parser("presets")
    r = sp.add_parser("random")
    r.add_argument("n", type=int)
    r.add_argument("--seed", type=int, default=23)
    r.add_argument("--out", default="Assets/uv/folk/looks-random")
    k = sp.add_parser("kit")
    k.add_argument("name")
    k.add_argument("n", type=int)
    k.add_argument("--seed", type=int, default=24)
    k.add_argument("--out", default="Assets/uv/folk/looks-random")
    sh = sp.add_parser("sheet")
    sh.add_argument("--out", default="/mnt/project-files/screenshots/tavern/r23-hair-options.png")
    a = ap.parse_args()
    if a.cmd == "sheet":
        return cmd_sheet(a)
    if a.cmd == "presets":
        for k, f in dict(presets(), **presets24()).items():
            print("wrote", write(k, f, RUNTIME))
    elif a.cmd == "kit":
        kit = json.load(open(os.path.join(ROOT, "Assets/uv/folk/kits", a.name + ".json")))
        rng = random.Random(a.seed)
        for i in range(a.n):
            print(write("%s-%02d" % (a.name, i), kit_unit(rng, kit, i), a.out))
    else:
        rng = random.Random(a.seed)
        for i in range(a.n):
            print(write("r%02d" % i, random_look(rng, i), a.out))


if __name__ == "__main__":
    main()
