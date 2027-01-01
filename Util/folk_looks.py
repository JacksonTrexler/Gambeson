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
    "dark_brown": "#4d3226", "chestnut": "#7d5129", "black": "#2e2b3c", "auburn": "#9b4829", "blond": "#c6a150", "ginger": "#cb6729",
    "white": "#d8d5de", "gray": "#a19fa8", "brunette": "#6b4429", "raven": "#2e2b3c", "platinum": "#e6e0c8", "copper": "#b0582a"}
SKIN = ["#f0cdb0", "#e8c0a0", "#d8a886", "#c49a74", "#b08a6c", "#9a7358", "#80583e", "#6a4632", "#553626"]


def look(title, hair=None, beard=None, face=None, textures=None, ramps=None, hat=None, helmet=None, weapon=None, offhand=None,
         body="medium", tags=None, part_tags=None, garb=None, eye="#3a2a20", skin="#d8a886"):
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
    sh = sp.add_parser("sheet")
    sh.add_argument("--out", default="/mnt/project-files/screenshots/tavern/r23-hair-options.png")
    a = ap.parse_args()
    if a.cmd == "sheet":
        return cmd_sheet(a)
    if a.cmd == "presets":
        for k, f in presets().items():
            print("wrote", write(k, f, RUNTIME))
    else:
        rng = random.Random(a.seed)
        for i in range(a.n):
            print(write("r%02d" % i, random_look(rng, i), a.out))


if __name__ == "__main__":
    main()
