#!/usr/bin/env python3
"""Folk lower armour ?? (docs/folk/armor.md): pelvis pieces drawn by hand as small pixel grids, and their composition.

Jackson, 2026-12-25: "more detail / components on pelvis / lower armor components", "robe and detail shading for pelvis components",
and his part tree: "torso is connected to pelvis (lower torso, belt if present, continuation of armor *or* continuation of legs)".

The hips are 2 texel rows drawn over 2 or 3 pixel rows, so a line drawn there doubles on some frames. What hangs below the belt is
drawn on a skirt cloth instead (folk.py skin: SKIRT pixels read the cloth by whole rows up from the hem and columns out from the
middle), so every lame line, highlight row and dark hem stays one whole pixel row on every body and frame. A cloth's transparent
bottom texels are its cut (the sidecar's skirt_cut: per cloth column, how many rows up from the hem are left out), so a fauld stops
above the knee and a tabard tail is a narrow panel with the legs showing either side (HOOKS.md: skirt_of reads skirt_cut).

Pieces (Assets/uv/pieces/folk/<name>-ai.png, its texels for the belt row and the hips; its cloth Assets/uv/parts/folk/armor-<name>-
cloth-ai.png):
  base skirts (a "skirt" of their own): fauld, mail-skirt, gambeson-skirt, tabard-tail
  overlays (a cloth only composed over a base; alone they show their hips texels): tasset-plates, war-belt, sword-frog
compose(layers) stacks pieces into one (gen-lower-<name>-ai): texels and cloths layered in order (later over earlier), the cut from the
stacked cloth, materials joined, each layer's tags on its own colour materials (component_tags). FolkArmor (folk_armor.gd) composes
the same pixels (Tests/folk_armor_test.gd).

  python3 Util/folk_armor.py pieces     # draw every piece (png, sidecar, .tres, cloth)
  python3 Util/folk_armor.py figures    # the composites and the three armoured figures (m-armor-*)
  python3 Util/folk_armor.py shots      # samples at 8x: /mnt/project-files/screenshots/tavern/armor-*.png / .gif
  python3 Util/folk_armor.py check      # cloths whole above their cut, tones declared, composites up to date
"""
import json, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PIECES = "Assets/uv/pieces/folk"
CLOTHS = "Assets/uv/parts/folk"
FIGS = "Assets/uv/folk/figures"
SHOTS = "/mnt/project-files/screenshots/tavern"
CW, CH = 16, 12  # a skirt cloth: columns out from the middle (8 is just right of it), rows up from the hem (11 is the hem row)

# colour materials, tones dark to light (the folk rig's colour slots, so the Tavern recolours them; "tabard" a cloth of its own)
TONES = {
    "armor": ["#2c2f36", "#4a4f59", "#6b717c", "#959ba5"],
    "armor2": ["#2a1d12", "#3f2c1c", "#574029", "#6e5338"],
    "armor3": ["#4a3810", "#74581a", "#9c7a28", "#c4a040"],
    "accessory": ["#2b1c10", "#40291a", "#563924", "#6c4a30"],
    "tabard": ["#4a1418", "#6e1e22", "#922a2c", "#b03a36"],
}
KEY = {}  # grid letter -> (material, tone): a-d armor, e-h armor2, i-l armor3, m-p accessory, q-t tabard
for _i, _m in enumerate(("armor", "armor2", "armor3", "accessory", "tabard")):
    for _t in range(4):
        KEY[chr(ord("a") + _i * 4 + _t)] = (_m, _t)

# Each piece: title, slot, tags, "base" (a skirt of its own) or not, "tex": {texture row: 16 letters} (rows 8 belt, 9-10 hips),
# "cloth": 12 rows of 16 letters. Light from the upper left; the renderer darkens the trunk's (and a skirt's) edge columns by itself.
DEFS = {
    "fauld": {
        "title": "plate fauld", "slot": "accessory", "tags": ["metallic"], "base": True,
        "_": "two lames under the waist lame: the waist lame on the belt row, lit, with two gilt rivets; a dark line; the second lame's "
             "lit top row and its body. Stops above the knee",
        "tex": {8: "....dddlddld....", 9: "....bbbbbbbb....", 10: "....cccccccc...."},
        "cloth": [".cccccccccccccc."] * 7 + [".bbbbbbbbbbbbbb.", ".dddddddddddddd.", ".cccccccccccccc.", "." * 16, "." * 16],
    },
    "tasset-plates": {
        "title": "tasset plates", "slot": "legs", "tags": ["metallic"], "base": False,
        "_": "two plates hung from the fauld over the thighs, a dark gap between (cloth column 7), each lit along its top, "
             "the back plate's edge by the gap in shadow. Over a fauld or any skirt; alone, on the hips",
        "tex": {9: "....dddadddd....", 10: "....ccbacccc...."},
        "cloth": ["." * 16] * 8 + [".ddddddaddddddd.", ".cccccbaccccccc.", "." * 16, "." * 16],
    },
    "mail-skirt": {
        "title": "mail skirt", "slot": "legs", "tags": ["metallic"], "base": True,
        "_": "fine mail: a checker of the two middle tones (as the mail shirt), its hem row a tone darker",
        "tex": {9: "....bcbcbcbc....", 10: "....cbcbcbcb...."},
        "cloth": [("." + "".join("bc"[(u + v) % 2] for u in range(1, 15)) + ".") for v in range(11)]
                 + ["." + "".join("ab"[(u + 11) % 2] for u in range(1, 15)) + "."],
    },
    "gambeson-skirt": {
        "title": "gambeson skirt", "slot": "legs", "tags": ["fabric"], "base": True,
        "_": "quilted: stitch lines down at cloth columns 5 and 10 and across every fourth row, each quilt's top-left corner lit, "
             "the hem a tone darker; stops a row above a robe's knee hem",
        "tex": {9: "....gfggggfg....", 10: "....gfggggfg...."},
        "cloth": [
            ".hgggfhgggfhggg.",
            ".ggggfggggfgggg.",
            ".ggggfggggfgggg.",
            ".ffffffffffffff.",
            ".hgggfhgggfhggg.",
            ".ggggfggggfgggg.",
            ".ggggfggggfgggg.",
            ".ffffffffffffff.",
            ".hgggfhgggfhggg.",
            ".ggggfggggfgggg.",
            ".ffffeffffeffff.",
            "." * 16,
        ],
    },
    "tabard-tail": {
        "title": "tabard tail", "slot": "over", "tags": ["fabric"], "base": True,
        "_": "a cloth panel four columns wide hanging from the belt between the legs: its back edge lit, its front edge in shadow, a "
             "gilt band over a dark foot. The legs show either side",
        "tex": {},
        "cloth": ["......tssr......"] * 10 + ["......lkkj......", "......qqqq......"],
    },
    "war-belt": {
        "title": "war-belt", "slot": "accessory", "tags": [], "base": False,
        "_": "a broad leather belt, a brass buckle in front (texel 8, which every body shows), a pouch on the front hip: its lit side, "
             "its shadowed side, a brass stud, a dark bottom. Over a skirt the pouch hangs on the cloth",
        "tex": {8: "....noookjon....", 9: ".........pn.....", 10: ".........nm....."},
        "cloth": [".........pn....."] * 8 + [".........kn.....", ".........nm.....", "." * 16, "." * 16],
    },
    "sword-frog": {
        "title": "sword frog and scabbard", "slot": "accessory", "tags": [], "base": False,
        "_": "a frog strap on the back hip and a scabbard down the skirt's back edge to a brass chape at the hem",
        "tex": {9: "....mk..........", 10: "....n..........."},
        "cloth": ["....om.........."] * 8 + ["....o..........."] * 2 + ["....k...........", "....j..........."],
    },
}

# The armoured figures: a name -> the composed lower layers and the figure around them
FIGURES = {
    "knight": {
        "title": "plate knight ??", "style": "steady", "body": "medium", "layers": ["fauld", "tasset-plates"],
        "textures": ["body-bare", "shirt-tunic", "pants-trousers", "boots-low", "cuirass", "arm-plate", "leg-plate", "gauntlets"],
        "helmet": "Assets/uv/parts/humanoid/great-helm-ai.png", "weapon": "Assets/parts-sample/duelist-sword-nne-ai.png",
        "ramps": {"armor": "steel", "armor2": "navy", "armor3": "gilt", "skin": "#917f69", "eye": "black"},
    },
    "sergeant": {
        "title": "mail sergeant ??", "style": "heavy", "body": "medium", "layers": ["mail-skirt", "war-belt", "sword-frog"],
        "textures": ["body-bare", "shirt-tunic", "pants-trousers", "boots-tall", "mail-shirt", "gloves-leather"],
        "helmet": "Assets/uv/parts/humanoid/kettle-helm-ai.png", "weapon": "Assets/parts/weapon/axe-nne-ai.png",
        "ramps": {"armor": "steel", "armor2": "leather", "armor3": "gilt", "accessory": "leather", "skin": "#a07c62", "eye": "black"},
    },
    "footman": {
        "title": "gambeson footman ??", "style": "nimble", "body": "medium", "layers": ["gambeson-skirt", "tabard-tail"],
        "textures": ["body-bare", "shirt-tunic", "pants-trousers", "boots-low", "gambeson", "belt"],
        "weapon": "Assets/parts/weapon/warhammer-nne-ai.png",
        "ramps": {"armor2": "#a08a62", "armor3": "gilt", "accessory": "leather", "skin": "#c09a78", "hair": "#5a3420", "eye": "black"},
        "head": "Assets/uv/parts/folk/brown-hair-head-ai.png",
    },
}


def hooked():
    """HOOKS.md's skirt_cut until it is merged: folk_garb.skirt_of also reads a sidecar's skirt_cut (so this module's own samples and
    figures draw as they will). A no-op once folk_garb does it itself."""
    import folk_garb
    probe = {}
    folk_garb.skirt_of(probe, {"skirt_cut": [3]})
    if "skirt_cut" in probe:
        return
    plain = folk_garb.skirt_of

    def skirt_of(ctx, side):
        plain(ctx, side)
        if side.get("skirt_cut") and "skirt_cut" not in ctx:
            ctx["skirt_cut"] = [int(c) for c in side["skirt_cut"]]
    folk_garb.skirt_of = skirt_of


def rgb(h):
    return (int(h[1:3], 16), int(h[3:5], 16), int(h[5:7], 16), 255)


def grid_img(rows, w, h, at=0):
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    for v, row in rows.items() if isinstance(rows, dict) else enumerate(rows):
        assert len(row) == w, "row %r is %d long, not %d" % (row, len(row), w)
        for u, ch in enumerate(row):
            if ch != ".":
                m, t = KEY[ch]
                img.putpixel((u, v + at if not isinstance(rows, dict) else v), rgb(TONES[m][t]))
    return img


def mats_of(d):
    used = set()
    for row in list(d["tex"].values()) + list(d["cloth"]):
        for ch in row:
            if ch != ".":
                used.add(KEY[ch][0])
    return {m: list(TONES[m]) for m in sorted(used)}


def cut_of(cloth):
    """Per cloth column, how many rows up from the hem it leaves out (its transparent texels at the bottom; CH for an empty column)."""
    px = cloth.load()
    out = []
    for u in range(cloth.width):
        n = 0
        while n < cloth.height and px[u, cloth.height - 1 - n][3] == 0:
            n += 1
        out.append(n)
    return out


def holes(cloth):
    """Transparent texels above a column's cut: a base skirt must have none (they would show through to nothing)."""
    px, cut = cloth.load(), cut_of(cloth)
    return [(u, v) for u in range(cloth.width) for v in range(cloth.height - cut[u]) if px[u, v][3] == 0 and cut[u] < cloth.height]


def piece_path(name):
    return "%s/%s-ai.png" % (PIECES, name)


def cloth_path(name):
    return "%s/armor-%s-cloth-ai.png" % (CLOTHS, name)


def tres(png, slot, title):
    return ('[gd_resource type="Resource" script_class="SpritePart" format=3]\n\n'
            '[ext_resource type="Script" path="res://addons/paperdoll/sprite_part.gd" id="1_part"]\n'
            '[ext_resource type="Texture2D" path="res://%s" id="2_tex"]\n\n'
            '[resource]\nscript = ExtResource("1_part")\nslot = &"%s"\ntexture = ExtResource("2_tex")\ntitle = "%s"\nai = true\n'
            % (png, slot, title))


def save(img, side, path, slot=None):
    full = os.path.join(ROOT, path)
    img.save(full)
    with open(os.path.splitext(full)[0] + ".json", "w") as f:
        json.dump(side, f, indent=1)
        f.write("\n")
    if slot:
        with open(os.path.splitext(full)[0] + ".tres", "w") as f:
            f.write(tres(path, slot, side["title"]))


def build(name):
    """(texture image, cloth image, sidecar) of a piece from its grids."""
    d = DEFS[name]
    tex = grid_img(d["tex"], 16, 24)
    cloth = grid_img(d["cloth"], CW, CH)
    side = {"title": d["title"] + " ??", "ai": True, "kind": "piece", "rig": "folk", "slot": d["slot"], "materials": mats_of(d)}
    if d["tags"]:
        side["material_tags"] = list(d["tags"])
    side["armor"] = {"layer": "base" if d["base"] else "over", "cloth": cloth_path(name), "_": d["_"]}
    if d["base"]:
        side["skirt"] = "short"
        side["skirt_tex"] = cloth_path(name)
        side["skirt_cut"] = cut_of(cloth)
        side["_skirt"] = "folk_armor: hangs from the hips by its cloth, read whole rows up from the hem; skirt_cut leaves the rows under its cut out (HOOKS.md)"
    return tex, cloth, side


def cmd_pieces(_a=None):
    for name in DEFS:
        tex, cloth, side = build(name)
        if side["armor"]["layer"] == "base" and holes(cloth):
            raise SystemExit("%s: holes above its cut %s" % (name, holes(cloth)[:4]))
        save(cloth, {"title": DEFS[name]["title"] + " skirt cloth ??", "ai": True, "kind": "part", "materials": side["materials"]},
             cloth_path(name))
        save(tex, side, piece_path(name), side["slot"])
        print("wrote", piece_path(name), cloth_path(name))


# ---- composition ----
def load_side(path):
    with open(os.path.join(ROOT, os.path.splitext(path)[0] + ".json")) as f:
        return json.load(f)


def load_img(path, size):
    full = os.path.join(ROOT, path)
    if not os.path.exists(full):
        return Image.new("RGBA", size, (0, 0, 0, 0))
    return Image.open(full).convert("RGBA")


def over(dst, src):
    """src's opaque pixels over dst (whole pixels: alpha is 0 or 255)."""
    d, s = dst.load(), src.load()
    for y in range(dst.height):
        for x in range(dst.width):
            if s[x, y][3]:
                d[x, y] = s[x, y]


def lower_name(layers):
    import folk_garb
    return "gen-lower-%s" % folk_garb.sig({"layers": list(layers)})


def compose(layers, name=None):
    """Pieces (paths, bottom first) stacked into one lower-armour piece: (texture, cloth, sidecar). Texels and cloths are laid over
    each other in order; the cut is the stacked cloth's; materials join (first tones kept); each layer's tags go on the colour
    materials it declares (component_tags), so mail keeps its glint and a tabard its trail. FolkArmor.compose is the same."""
    name = name or lower_name(layers)
    tex = Image.new("RGBA", (16, 24), (0, 0, 0, 0))
    cloth = Image.new("RGBA", (CW, CH), (0, 0, 0, 0))
    mats, comp, titles, skirt = {}, {}, [], False
    for p in layers:
        side = load_side(p)
        over(tex, load_img(p, (16, 24)))
        cp = (side.get("armor") or {}).get("cloth") or side.get("skirt_tex")
        if cp:
            over(cloth, load_img(cp, (CW, CH)))
            skirt = True
        for m in sorted(side.get("materials", {})):
            mats.setdefault(m, list(side["materials"][m]))
            for t in side.get("material_tags", []):
                if t not in comp.setdefault(m, []):
                    comp[m].append(t)
        titles.append(side.get("title", p).replace(" ??", ""))
    cpath = "%s/%s-cloth-ai.png" % (CLOTHS, name)
    side = {"title": "lower armour: %s ??" % ", ".join(titles), "ai": True, "kind": "piece", "rig": "folk", "slot": "over",
            "materials": {m: mats[m] for m in sorted(mats)}}
    comp = {m: comp[m] for m in sorted(comp) if comp[m]}
    if comp:
        side["component_tags"] = comp
    side["armor"] = {"layer": "composite", "layers": list(layers), "cloth": cpath}
    if skirt:
        side["skirt"] = "short"
        side["skirt_tex"] = cpath
        side["skirt_cut"] = cut_of(cloth)
    return tex, cloth, side


def save_composite(layers, name):
    tex, cloth, side = compose(layers, name)
    if holes(cloth):
        raise SystemExit("%s: the stacked cloth has holes above its cut %s" % (name, holes(cloth)[:4]))
    save(cloth, {"title": side["title"].replace(" ??", " skirt cloth ??"), "ai": True, "kind": "part", "materials": side["materials"]},
         side["skirt_tex"])
    save(tex, side, piece_path(name), "over")
    return piece_path(name)


def figure(key):
    F = FIGURES[key]
    low = save_composite([piece_path(n) for n in F["layers"]], "gen-lower-" + key)
    fig = {"title": F["title"], "ai": True, "rig": "folk", "style": F["style"], "body": F["body"], "species": "human",
           "textures": [piece_path(t) for t in F["textures"]] + [low],
           "head": F.get("head", "Assets/uv/parts/folk/brown-hair-head-ai.png"), "eyes": "open"}
    for k in ("helmet", "weapon"):
        if F.get(k):
            fig[k] = F[k]
    fig["ramps"] = dict(F["ramps"])
    fig["armor"] = {"lower": list(F["layers"]), "_": "Util/folk_armor.py figures: the lower layers composed into %s" % low}
    return fig


def cmd_figures(_a=None):
    import folk
    hooked()
    for key in FIGURES:
        fig = figure(key)
        p = os.path.join(ROOT, FIGS, "m-armor-%s-ai.json" % key)
        with open(p, "w") as f:
            json.dump(fig, f, indent=1)
            f.write("\n")
        folk.save_png(folk.strip(folk.compose(fig)), os.path.splitext(p)[0] + ".png")
        print("wrote", os.path.relpath(p, ROOT))


# ---- review images ----
def _frames(fig, names, pad=4):
    import folk
    hooked()
    style = fig.get("style", "steady")
    ctx = folk.prepare(dict(fig))
    st = folk.stand(style)
    A = folk.armed(folk.anims(style), folk.folk_compose.casting_set(fig))
    out = {}
    for n in names:
        out[n] = [folk.frame(fig, ctx, folk.folk_body.posed(fig, folk.full(style, p), st, n, k), {"a": n, "k": k}, pad)
                  for k, p in enumerate(A[n]["frames"])]
    return out


def _sheet(rows, z=8, bg=(64, 68, 76, 255)):
    W = max(sum(f.width for f in r) for r in rows)
    H = sum(r[0].height for r in rows)
    s = Image.new("RGBA", (W, H), bg)
    y = 0
    for r in rows:
        x = 0
        for f in r:
            s.alpha_composite(f, (x, y))
            x += f.width
        y += r[0].height
    return s.resize((W * z, H * z), Image.NEAREST)


def _gif(frames, path, z=8, ms=125, bg=(64, 68, 76, 255)):
    out = []
    for f in frames:
        b = Image.new("RGBA", f.size, bg)
        b.alpha_composite(f)
        out.append(b.convert("RGB").resize((f.width * z, f.height * z), Image.NEAREST))
    out[0].save(path, save_all=True, append_images=out[1:], duration=ms, loop=0)


def sample_fig(layers):
    return {"title": "sample ??", "rig": "folk", "style": "steady", "body": "medium",
            "textures": ["Assets/uv/pieces/folk/body-bare-ai.png", "Assets/uv/pieces/folk/shirt-tunic-ai.png",
                         "Assets/uv/pieces/folk/pants-trousers-ai.png", "Assets/uv/pieces/folk/boots-low-ai.png"] + list(layers),
            "head": "Assets/uv/parts/folk/brown-hair-head-ai.png", "eyes": "open",
            "ramps": {"skin": "#917f69", "eye": "black"}}


def cmd_shots(_a=None):
    os.makedirs(SHOTS, exist_ok=True)
    import tempfile
    rows = []
    for name in DEFS:  # each piece alone on a medium body: idle, a walk's contact and passing, a run's flight (cropped to the body)
        layers = [piece_path(name)]
        if DEFS[name]["base"] is False:  # an overlay alone, and over a mail skirt
            tmp = os.path.join(tempfile.gettempdir(), "armor-sample-%s" % name)
            rows.append(_row(sample_fig(layers)))
            tex, cloth, side = compose([piece_path("mail-skirt"), piece_path(name)], "x")
            rows.append(_row(sample_fig([_temp_piece(tex, cloth, side, tmp)])))
        else:
            rows.append(_row(sample_fig(layers)))
    _sheet(rows, 8).save(os.path.join(SHOTS, "armor-pieces.png"))
    print("wrote", os.path.join(SHOTS, "armor-pieces.png"))
    for key in FIGURES:
        fig = json.load(open(os.path.join(ROOT, FIGS, "m-armor-%s-ai.json" % key)))
        fr = _frames(fig, ("idle", "walk", "run", "attack"))
        _sheet([fr[n] for n in fr], 8).save(os.path.join(SHOTS, "armor-%s.png" % key))
        _gif(fr["idle"] + fr["walk"] + fr["walk"] + fr["run"] + fr["run"] + fr["attack"], os.path.join(SHOTS, "armor-%s.gif" % key))
        print("wrote", os.path.join(SHOTS, "armor-%s.png / .gif" % key))


def _row(fig):
    fr = _frames(fig, ("idle", "walk", "run"), 0)
    return [f.crop((4, 12, 28, 32)) for f in (fr["idle"][0], fr["walk"][0], fr["walk"][2], fr["walk"][4], fr["run"][0], fr["run"][3])]


def _temp_piece(tex, cloth, side, base):
    """A composite saved outside the project for a sample (absolute paths in its sidecar)."""
    cp = base + "-cloth.png"
    cloth.save(cp)
    with open(base + "-cloth.json", "w") as f:
        json.dump({"title": "sample cloth ??", "ai": True, "kind": "part", "materials": side["materials"]}, f)
    side = dict(side, skirt_tex=cp)
    side["armor"] = dict(side["armor"], cloth=cp)
    tex.save(base + ".png")
    with open(base + ".json", "w") as f:
        json.dump(side, f)
    return base + ".png"


def check(rep):
    """Every piece is its grids, a base cloth has no holes above its cut, a composite is its layers composed."""
    for name in DEFS:
        tex, cloth, side = build(name)
        p = piece_path(name)
        if not os.path.exists(os.path.join(ROOT, p)):
            rep("error", "%s: not drawn (python3 Util/folk_armor.py pieces)" % p)
            continue
        if load_img(p, (16, 24)).tobytes() != tex.tobytes() or \
                load_img(cloth_path(name), (CW, CH)).tobytes() != cloth.tobytes() or load_side(p) != side:
            rep("error", "%s: differs from its grids (python3 Util/folk_armor.py pieces)" % p)
        if side["armor"]["layer"] == "base" and holes(cloth):
            rep("error", "%s: its cloth has holes above its cut" % p)
    import folk
    cat = folk.R().get("armor", {})  # Assets/rigs/folk.d/70-armor.json: the catalogue FolkArmor reads
    if sorted(cat.get("bases", [])) != sorted(n for n in DEFS if DEFS[n]["base"]) or \
            sorted(cat.get("overlays", [])) != sorted(n for n in DEFS if not DEFS[n]["base"]) or sorted(cat.get("order", [])) != sorted(DEFS) or \
            cat.get("figures") != {k: F["layers"] for k, F in FIGURES.items()}:
        rep("error", "Assets/rigs/folk.d/70-armor.json: its pieces and figures are not folk_armor's")
    for key, F in FIGURES.items():
        p = piece_path("gen-lower-" + key)
        if not os.path.exists(os.path.join(ROOT, p)):
            rep("error", "%s: not composed (python3 Util/folk_armor.py figures)" % p)
            continue
        tex, cloth, side = compose([piece_path(n) for n in F["layers"]], "gen-lower-" + key)
        if load_img(p, (16, 24)).tobytes() != tex.tobytes() or load_side(p) != side or \
                load_img(side["skirt_tex"], (CW, CH)).tobytes() != cloth.tobytes():
            rep("error", "%s: differs from its layers composed (python3 Util/folk_armor.py figures)" % p)
    for name in [n for n in DEFS if DEFS[n]["base"]] + ["gen-lower-" + k for k in FIGURES]:
        n = see_through(sample_fig([piece_path(name)]))
        if n:
            rep("error", "%s: %d skirt pixels see through (an empty cloth texel above the cut)" % (piece_path(name), n))


def see_through(fig):
    """Skirt pixels whose cloth texel is empty, over every body and every steady animation frame (they would draw nothing)."""
    import folk
    hooked()
    bad = 0
    for body in sorted(folk.R()["bodies"]):
        f = dict(fig, body=body)
        ctx = folk.prepare(dict(f))
        if not ctx.get("skirt") or "skirt_img" not in ctx:
            continue
        for a in folk.anims("steady").values():
            for p in a["frames"]:
                pose = dict(folk.full("steady", p), skirt=ctx["skirt"], skirt_len=ctx.get("skirt_len", ""), skirt_w=ctx.get("skirt_w", 0),
                            skirt_tex=list(ctx["skirt_size"]) + list(ctx.get("skirt_cut", [])))
                px, _ = folk.skin(folk.folk_body.body_of(f), pose)
                bad += sum(1 for (u, v, b) in px.values() if b & folk.SKIRT and ctx["skirt_img"][u, v][3] == 0)
    return bad


def cmd_check(_a=None):
    n = [0]

    def rep(kind, msg):
        n[0] += kind == "error"
        print("%s: %s" % (kind, msg))
    check(rep)
    print("folk_armor check: %d errors" % n[0])
    sys.exit(1 if n[0] else 0)


if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else "check"
    {"pieces": cmd_pieces, "figures": cmd_figures, "shots": cmd_shots, "check": cmd_check}[cmd]()
