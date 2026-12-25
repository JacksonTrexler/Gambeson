#!/usr/bin/env python3
"""Folk garb (docs/folk/garb.md): wizard hats and robes generated from a config, seeded, with patterns and inherited component tags.
addons/paperdoll/folk_garb.gd (class FolkGarb) makes the same pixels from the same config (Tests/folk_garb_test.gd compares them).

A hat is a helmet-slot part (seat_helm seats its brim, the widest lowest row, 1 above the eyes): brim width, a trim band, a cone of a
tip length that bends by its flop (whole pixels, a round bend, no flat crown), and a pattern (none, stars, sigils, stripes, moons).
A robe is an "over" piece on the folk texture: sleeves (none, short, long), length (knee, shin, ankle: the skirt), width (the skirt's
flare), a hood (none, down: a cowl on the shoulders, up: a part over the head that frames the face), and the same patterns.
Components (trim, pattern, hood, belt) take their garment's tags, then their own ("-x" takes one away): a component's own tags go into
the figure's material_tags under its colour material, the garment's into its sidecar, so folk_materials gives each pixel both.

  python3 Util/folk_garb.py samples      # the sample hats, robes and hoods (Assets/uv/parts/folk/gen-hat-*, pieces/folk/gen-robe-*)
  python3 Util/folk_garb.py figures      # the two wizards (Assets/uv/folk/figures/g-*, h-*) expanded from their garb configs
  python3 Util/folk_garb.py shots        # review images to /mnt/project-files/screenshots/tavern/garb-*.png

A figure spec may say "garb": {"hat": {..}, "robe": {..}}; expand(fig) (called by folk.prepare, HOOKS.md) sets its helmet, adds the robe
to its textures and the components' tags to its material_tags. Generated files: the named sample when its sidecar's config is the same,
else a cache file (Python) or a garb:// part held in memory (Godot).
"""
import json, os, sys, tempfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from PIL import Image

HATS = "Assets/uv/parts/folk"
ROBES = "Assets/uv/pieces/folk"
FIGS = "Assets/uv/folk/figures"
SHOTS = "/mnt/project-files/screenshots/tavern"
TW, TH = 16, 24  # the folk texture
SKIRT_W, SKIRT_H = 16, 12  # a robe's skirt cloth (HOOKS.md: the skirt reads it by whole pixels from its hem and its middle)
PATTERNS = ("none", "stars", "sigils", "stripes", "moons")

# sin of k * 5.625 degrees, x 256, k = 0..16 (a quarter turn): the hat's bend in whole numbers, the same in both runtimes
SIN = (0, 25, 50, 74, 98, 121, 142, 162, 181, 198, 213, 226, 237, 245, 251, 255, 256)

GLYPHS = {  # 3x3 marks: "#" its light tone, "+" its base tone
    "star": [".+.", "+#+", ".+."],
    "moon": [".##", "#..", ".##"],
    "sigils": [[".#.", "#.#", ".#."], ["#.#", ".#.", "#.#"], ["##.", ".#.", ".##"], [".#.", ".##", "##."], [".#.", "#.#", "#.#"],
               ["#.#", "###", ".#."]],
}

HAT = {"id": "", "brim": 11, "droop": 1, "crown": 7, "tip": 8, "flop": 2, "flop_dir": "back", "color": "#33509e",
       "trim": "#e8b83a", "trim_rows": 1, "pattern": "stars", "pattern_color": "#f4d24a", "density": 3, "seed": 1,
       "tags": [], "trim_tags": [], "pattern_tags": []}
ROBE = {"id": "", "color": "#33509e", "trim": "#e8b83a", "trim_rows": 1, "pattern": "stars", "pattern_color": "#f4d24a",
        "density": 3, "seed": 1, "sleeves": "long", "length": "ankle", "width": 1, "hood": "none", "hood_color": "", "belt": "",
        "tags": ["fabric"], "trim_tags": [], "pattern_tags": [], "hood_tags": [], "belt_tags": []}


def h3(a, b, c):
    """A hash of three integers (folk_materials.h3): 32 bits, the same in GDScript's 64-bit ints."""
    n = (a * 374761393 + b * 668265263 + c * 1442695041) & 0xffffffff
    n = ((n ^ (n >> 13)) * 1274126177) & 0xffffffff
    return n ^ (n >> 16)


# ---- config ----
def norm(cfg, base):
    """The config over its defaults, numbers as ints and tag lists as lists of strings (a JSON number may come back a float)."""
    out = {}
    for k in sorted(base):
        v = cfg.get(k, base[k]) if cfg else base[k]
        if isinstance(base[k], bool) or isinstance(base[k], int):
            v = int(v)
        elif isinstance(base[k], list):
            v = [str(x) for x in (v or [])]
        else:
            v = str(v if v is not None else "")
        out[k] = v
    return out


def canon(cfg):
    """A config as one string (sorted keys, lists joined): what two configs compare by, and the cache name's hash."""
    parts = []
    for k in sorted(cfg):
        v = cfg[k]
        parts.append("%s=%s" % (k, ",".join(v) if isinstance(v, list) else str(v)))
    return ";".join(parts)


def sig(cfg):
    n = 7
    for ch in canon(cfg):
        n = h3(n, ord(ch), 31)
    return "%08x" % n


def inherit(parent, own):
    """A component's tags: its garment's, then its own ("-x" takes x away, also one the garment has)."""
    out = []
    for t in list(parent) + list(own):
        if t.startswith("-"):
            out = [x for x in out if x.split("=")[0] != t[1:]]
        else:
            out = [x for x in out if x.split("=")[0] != t.split("=")[0]] + [t]
    return out


# ---- colour ----
def hexc(c):
    return "#%02x%02x%02x" % (c[0], c[1], c[2])


def tones(spec, material):
    """A colour spec's 4 tones (deep, shadow, base, light) as (r, g, b): "#rrggbb" a dye, "name" or "material:name" a ramps.json ramp."""
    from recolor import ramp_of, tone
    spec = str(spec)
    if spec.startswith("#"):
        r = ramp_of(material, spec)
    else:
        m, _, n = spec.rpartition(":")
        r = ramp_of(m or material, n)
    return [tuple(r[tone(i, 4, len(r))][:3]) for i in range(4)]


def palette(mats, shift=0):
    """[(material, spec, ramp material)] -> {material: [4 tones]}, every tone at least 3 apart from those before it in some channel
    (recolouring tells them apart), nudged in blue if not. shift: red moved 2 (a hat's tones are never a robe's of the same colour,
    since folk_materials tells a pixel's material by its colour, figure-wide)."""
    out, seen = {}, []
    for m, spec, rm in mats:
        ts = []
        for c in tones(spec, rm):
            c = list(c)
            if shift:
                c[0] = c[0] + 2 if c[0] <= 253 else c[0] - 2
            while any(max(abs(c[i] - s[i]) for i in range(3)) <= 2 for s in seen):
                c[2] = c[2] + 3 if c[2] <= 249 else c[2] - 9
            seen.append(tuple(c))
            ts.append(tuple(c))
        out[m] = ts
    return out


def put(px, x, y, c):
    px[(x, y)] = c


def place(cands, region, glyph, seed, salt, gap, count):
    """Where a pattern's marks go: candidate places (a mark's top-left) scored by a hash, taken best first if every '#'/'+' of the mark
    lands in the region and it is gap or more (Chebyshev) from those taken. -> [(x, y)] in the order taken."""
    scored = sorted(cands, key=lambda p: (h3(seed * 131 + salt, p[0] + 64, p[1] + 64), p[1], p[0]))
    got = []
    for (x, y) in scored:
        if len(got) >= count:
            break
        g = glyph(x, y)
        if not all((x + i, y + j) in region for j, row in enumerate(g) for i, ch in enumerate(row) if ch != "."):
            continue
        if any(max(abs(x - a), abs(y - b)) < gap for a, b in got):
            continue
        got.append((x, y))
    return got


def stamp(px, g, x, y, ts, light=3):
    for j, row in enumerate(g):
        for i, ch in enumerate(row):
            if ch == "#":
                px[(x + i, y + j)] = ts[light]
            elif ch == "+":
                px[(x + i, y + j)] = ts[2]


def sigil(seed, x, y):
    gs = GLYPHS["sigils"]
    return gs[h3(seed * 17 + 5, x + 64, y + 64) % len(gs)]


def pattern_on(px, region, cfg, ts, salt):
    """The config's pattern stamped over px inside region (a set of places): stars (one big, the rest single), moons, sigils (marks
    spaced apart), stripes (every 3rd row). Returns the places it painted."""
    kind, seed, n = cfg["pattern"], cfg["seed"], max(0, cfg["density"])
    before = dict(px)
    cands = sorted(region, key=lambda p: (p[1], p[0]))
    if kind == "stars":
        big = place(cands, region, lambda x, y: GLYPHS["star"], seed, salt, 3, 1 if n >= 2 else 0)
        for (x, y) in big:
            stamp(px, GLYPHS["star"], x, y, ts)
        taken = {(x + 1, y + 1) for x, y in big}
        dots = place([p for p in cands if all(max(abs(p[0] - q[0]), abs(p[1] - q[1])) >= 3 for q in taken)], region,
                     lambda x, y: ["#"], seed, salt + 1, 3, n - len(big))
        for (x, y) in dots:
            px[(x, y)] = ts[3]
    elif kind == "moons":
        for (x, y) in place(cands, region, lambda x, y: GLYPHS["moon"], seed, salt, 4, max(1, n // 2)):
            stamp(px, GLYPHS["moon"], x, y, ts)
    elif kind == "sigils":
        for (x, y) in place(cands, region, lambda x, y: sigil(seed, x, y), seed, salt, 4, max(1, n // 2 + 1)):
            stamp(px, sigil(seed, x, y), x, y, ts)
    elif kind == "stripes":
        for (x, y) in cands:
            if (y + seed) % 3 == 0:
                px[(x, y)] = ts[2]
    return {k for k, c in px.items() if before.get(k) != c}


# ---- hat ----
def cone(cfg, flop):
    """The hat's cone as a set of places (base row y = -1, its middle at x = 0, up is -y): discs along a spine that rises, then bends
    flop x 22.5 degrees toward its side over its upper three fifths, each narrower, to a one-pixel tip. Whole numbers (x 256)."""
    B, T = max(3, cfg["crown"]), max(2, cfg["tip"])
    side = -1 if cfg["flop_dir"] == "back" else 1  # the figure faces right: back is screen left
    bend = max(0, min(7, flop)) * 4  # in 5.625 degree steps
    x, y = 128 + (128 if B % 2 == 0 else 0), -256 + 128
    steps = 2 * T
    s0 = steps * 2 // 5
    out = set()
    for i in range(steps + 1):
        r = 176 + (B * 128 - 176) * (steps - i) * (2 * steps + i) // (2 * steps * steps)
        cx0, cx1 = (x - r) // 256 - 1, (x + r) // 256 + 1
        cy0, cy1 = (y - r) // 256 - 1, (y + r) // 256 + 1
        for py in range(cy0, cy1 + 1):
            for qx in range(cx0, cx1 + 1):
                dx, dy = qx * 256 + 128 - x, py * 256 + 128 - y
                if dx * dx + dy * dy <= r * r and py <= -1:
                    out.add((qx, py))
        a = 0 if i < s0 else bend * (i - s0) // max(1, steps - s0)
        sa = SIN[a] if a <= 16 else SIN[32 - a]
        ca = SIN[16 - a] if a <= 16 else -SIN[a - 16]
        x += side * (sa // 2)
        y -= ca // 2 if ca >= 0 else -((-ca) // 2)
    return out


def hat_px(cfg, pal, flop=None):
    """{(x, y): (r, g, b, 255)} of a hat (brim bottom row y = 0, cone middle x = 0) and {component: set of places}. Swung (another
    flop), it keeps its own flop's pattern where that still lies inside the cone, so the marks hold still as the tip swings."""
    if flop is not None and flop != cfg["flop"]:
        base, bcomp = hat_px(cfg, pal)
        marks = {p: base[p] for p in bcomp["pattern"]}
    else:
        marks = None
    flop = cfg["flop"] if flop is None else flop
    hat, trim, pat = pal["hat"], pal["hat_trim"], pal["hat_pattern"]
    W = max(cfg["crown"] + 2, cfg["brim"])
    lo, hi = -((W - 1) // 2), W // 2
    cn = cone(cfg, flop)
    px, comp = {}, {"hat": set(), "trim": set(), "pattern": set()}
    rows = max(1, cfg["trim_rows"])
    band = {p for p in cn if p[1] >= -rows}
    for (x, y) in sorted(cn, key=lambda p: (p[1], p[0])):
        L, Rt, U, D = (x - 1, y) in cn, (x + 1, y) in cn, (x, y - 1) in cn, (x, y + 1) in cn or y == -1
        if (x, y) in band:
            ts = trim
            t = 3 if not L else (1 if not Rt else 2)
        else:
            ts = hat
            t = 2
            if not L or not U:
                t = 3
            if not Rt or not D:
                t = 1
            if not L and not Rt:
                t = 2 if U else 3
        px[(x, y)] = ts[t] + (255,)
        comp["trim" if (x, y) in band else "hat"].add((x, y))
    for x in range(lo + 1, hi):  # the brim's top: past the cone, lit at its left end
        if (x, -1) not in px:
            px[(x, -1)] = hat[3 if x == lo + 1 else 2] + (255,)
            comp["hat"].add((x, -1))
    for x in range(lo, hi + 1):  # its front edge, in shadow
        px[(x, 0)] = hat[2 if x == lo else 1] + (255,)
        comp["hat"].add((x, 0))
    if cfg["droop"] > 0 and W >= cfg["crown"] + 4:  # drooped: its ends hang a row lower
        for x in (lo, hi):
            px[(x, 1)] = hat[1 if x == lo else 0] + (255,)
            comp["hat"].add((x, 1))
    if cfg["pattern"] != "none":
        inner = {p for p in comp["hat"] if p in cn and all(q in cn and q not in band for q in
                                                            ((p[0] - 1, p[1]), (p[0] + 1, p[1]), (p[0], p[1] - 1), (p[0], p[1] + 1)))}
        if marks is None:
            got = pattern_on(px, inner, cfg, pat, 1)
        else:
            got = set()
            for p in sorted(marks, key=lambda q: (q[1], q[0])):
                if p in cn and p not in band and (p[0] - 1, p[1]) in cn and (p[0] + 1, p[1]) in cn:
                    px[p] = marks[p]
                    got.add(p)
        comp["pattern"] = got
        comp["hat"] -= got
    return px, comp


def hat_pal(cfg):
    return palette([("hat", cfg["color"], "cloth"), ("hat_trim", cfg["trim"], "trim"), ("hat_pattern", cfg["pattern_color"], "trim")], 1)


def crop(px):
    """Pixels {(x, y): colour} as an Image cropped to them, and the place of its top-left."""
    x0, y0 = min(p[0] for p in px), min(p[1] for p in px)
    x1, y1 = max(p[0] for p in px), max(p[1] for p in px)
    img = Image.new("RGBA", (x1 - x0 + 1, y1 - y0 + 1), (0, 0, 0, 0))
    for (x, y), c in sorted(px.items(), key=lambda kv: (kv[0][1], kv[0][0])):
        img.putpixel((x - x0, y - y0), c)
    return img, (x0, y0)


def hat(cfg, flop=None):
    """A hat from its config: (Image, sidecar). The image is cropped to the hat; the sidecar declares its materials and tags."""
    cfg = norm(cfg, HAT)
    pal = hat_pal(cfg)
    px, comp = hat_px(cfg, pal, flop)
    img = crop(px)[0]
    side = {"title": "wizard hat %s ??" % (cfg["id"] or sig(cfg)), "ai": True, "slot": "helmet", "kind": "part", "covers": "none",
            "materials": {m: [hexc(c) for c in pal[m]] for m in ("hat", "hat_trim", "hat_pattern")},
            "material_tags": list(cfg["tags"]),
            "components": {"trim": {"material": "hat_trim", "tags": inherit(cfg["tags"], cfg["trim_tags"]), "own": cfg["trim_tags"]},
                           "pattern": {"material": "hat_pattern", "tags": inherit(cfg["tags"], cfg["pattern_tags"]),
                                       "own": cfg["pattern_tags"]}},
            "garb": cfg, "garb_sig": sig(cfg),
            "_garb": "Util/folk_garb.py hat: made from \"garb\"; its brim is its widest, lowest row (seat_helm); sway: FolkGarb.sway (HOOKS.md)"}
    return img, side


# ---- robe ----
def robe_px(cfg, pal):
    """The robe on the folk texture {(u, v): colour} and its skirt cloth {(u, v): colour} (SKIRT_W x SKIRT_H, the hem the bottom row,
    the skirt's middle column SKIRT_W // 2), and the places of its components on each."""
    import folk
    rb, tr, pt = pal["robe"], pal["robe_trim"], pal["robe_pattern"]
    hd = pal.get("hood", rb)
    bt = pal.get("robe_belt")
    rest = folk.R()["rest"]

    def at(u, v):
        return rest[v][u] if 0 <= v < len(rest) and 0 <= u < len(rest[v]) else "."

    tex, comp = {}, {"robe": set(), "trim": set(), "pattern": set(), "hood": set(), "belt": set()}
    front = 8  # the robe's front opening (the figure faces right: right of the torso's middle)
    rows = max(1, cfg["trim_rows"])
    for v in range(TH):
        for u in range(TW):
            ch = at(u, v)
            c, k = None, "robe"
            if ch in "tbs":
                c = rb[2]
                if u == 5 and v >= 3:  # a fold down the back
                    c = rb[1]
                if u == front:
                    c, k = tr[2], "trim"
                if ch == "t" and v == 1 and 6 <= u <= 9:  # the collar round the neck
                    c, k = tr[3 if u < 8 else 2], "trim"
                if ch == "b" and bt:
                    c, k = bt[2 if u != front else 3], "belt"
            elif ch in "uU" and cfg["sleeves"] in ("short", "long"):
                c = rb[2] if ch == "u" else rb[3 if u == 12 else 2]
                if cfg["sleeves"] == "short" and v == 4:
                    c, k = tr[2], "trim"
            elif ch in "aA" and cfg["sleeves"] == "long":
                c = rb[2] if not (ch == "A" and u == 12) else rb[3]
                if v >= 9 - rows:
                    c, k = tr[2], "trim"
            elif ch in "iIkK":
                deep = {"ankle": 99, "shin": 13, "knee": 11}[cfg["length"]]  # the legs' texels the robe covers (rows from the top)
                if v < deep:
                    c = rb[1] if ch in "iI" else rb[0]
            if c is not None:
                tex[(u, v)] = c + (255,)
                comp[k].add((u, v))
    if cfg["hood"] == "down":  # a cowl: the hood lies over the shoulders, its fold lit along the top
        for u in range(TW):
            if at(u, 1) in "tuU" and (at(u, 1) == "t" or cfg["sleeves"] != "none" or u in (3, 12)):
                tex[(u, 1)] = hd[3 if u < 8 else 2] + (255,)
                comp["hood"].add((u, 1))
                for k in ("robe", "trim", "belt"):
                    comp[k].discard((u, 1))
            if at(u, 2) == "t" and u <= 6:
                tex[(u, 2)] = hd[1] + (255,)
                comp["hood"].add((u, 2))
                for k in ("robe", "trim", "belt"):
                    comp[k].discard((u, 2))
    sk, scomp = {}, {"robe": set(), "trim": set(), "pattern": set()}
    mid = SKIRT_W // 2
    for v in range(SKIRT_H):
        for u in range(SKIRT_W):
            c, k = rb[2], "robe"
            if u in (mid - 3, mid + 3):
                c = rb[1]  # folds
            if u == mid + 1:
                c, k = tr[2], "trim"  # the front opening down to the hem
            if u < mid - 4:
                c = rb[1]  # the back, turned from the light
            if v >= SKIRT_H - rows:
                c, k = tr[2 if v == SKIRT_H - 1 else 3], "trim"
            sk[(u, v)] = c + (255,)
            scomp[k].add((u, v))
    if cfg["pattern"] != "none":
        hem = SKIRT_H - rows
        if cfg["pattern"] == "sigils":  # a band of marks above the hem, every 4 columns from the middle
            for k2 in range(-2, 3):
                x, y = mid - 1 + 5 * k2, hem - 4
                g = sigil(cfg["seed"], x, y)
                stamp(sk, g, x, y, pt, 2)
            for p in [q for q in sk if not (0 <= q[0] < SKIRT_W)]:
                del sk[p]
            got = {p for p, c in sk.items() if p[1] < hem and c[:3] in (pt[2], pt[3])}
        else:
            reg = {p for p in scomp["robe"] if 1 <= p[1] < hem - 1}
            got = pattern_on(sk, reg, dict(cfg, density=cfg["density"] * 2), pt, 3)
        scomp["pattern"] |= got
        for k in ("robe", "trim"):
            scomp[k] -= got
        body = {p for p in comp["robe"] if at(p[0], p[1]) in "tuUaA" and p[1] >= 2}  # a few on the body and sleeves
        if cfg["pattern"] in ("stars", "moons"):
            dots = place(sorted(body, key=lambda p: (p[1], p[0])), body, lambda x, y: ["#"], cfg["seed"], 7, 3, max(1, cfg["density"]))
            for p in dots:
                tex[p] = pt[3] + (255,)
            got = set(dots)
        elif cfg["pattern"] == "stripes":
            got = {p for p in body if (p[0] + cfg["seed"]) % 3 == 0}
            for p in got:
                tex[p] = pt[2] + (255,)
        else:
            got = set()
        comp["pattern"] |= got
        comp["robe"] -= got
        if cfg["pattern"] == "stripes":
            for p in [q for q in sk if q[1] < hem and (q[0] + cfg["seed"]) % 3 == 0]:
                sk[p] = pt[2] + (255,)
                scomp["pattern"].add(p)
                scomp["robe"].discard(p)
    return tex, comp, sk, scomp


def robe_pal(cfg):
    mats = [("robe", cfg["color"], "cloth"), ("robe_trim", cfg["trim"], "trim"), ("robe_pattern", cfg["pattern_color"], "trim")]
    if cfg["hood"] != "none":
        mats.append(("hood", cfg["hood_color"] or cfg["color"], "cloth"))
    if cfg["belt"]:
        mats.append(("robe_belt", cfg["belt"], "leather"))
    return palette(mats)


def robe(cfg):
    """A robe from its config: (texture Image, sidecar, skirt Image). The skirt cloth goes with HOOKS.md's skirt; without the hook the
    texture's own hip rows dress the skirt."""
    cfg = norm(cfg, ROBE)
    pal = robe_pal(cfg)
    tex, comp, sk, scomp = robe_px(cfg, pal)
    img = Image.new("RGBA", (TW, TH), (0, 0, 0, 0))
    for (u, v), c in sorted(tex.items(), key=lambda kv: (kv[0][1], kv[0][0])):
        img.putpixel((u, v), c)
    simg = Image.new("RGBA", (SKIRT_W, SKIRT_H), (0, 0, 0, 0))
    for (u, v), c in sorted(sk.items(), key=lambda kv: (kv[0][1], kv[0][0])):
        simg.putpixel((u, v), c)
    comps = {}
    for k, m in (("trim", "robe_trim"), ("pattern", "robe_pattern"), ("hood", "hood"), ("belt", "robe_belt")):
        if m in pal:
            comps[k] = {"material": m, "tags": inherit(cfg["tags"], cfg[k + "_tags"]), "own": cfg[k + "_tags"]}
    side = {"title": "robe %s ??" % (cfg["id"] or sig(cfg)), "ai": True, "kind": "piece", "rig": "folk", "slot": "over",
            "materials": {m: [hexc(c) for c in pal[m]] for m in pal},
            "material_tags": list(cfg["tags"]),
            "skirt": "short" if cfg["length"] == "knee" else "long", "skirt_len": cfg["length"], "skirt_w": cfg["width"],
            "components": comps, "garb": cfg, "garb_sig": sig(cfg),
            "_garb": "Util/folk_garb.py robe: made from \"garb\"; skirt_len, skirt_w and skirt_tex (its skirt cloth) go with HOOKS.md's skirt"}
    return img, side, simg


# ---- hood (up): a part over the head that frames the face ----
def hood_px(head_px, joint, eye_at, ts):
    """A raised hood around a head drawing: its outline a pixel out over the crown and the back, the hair under it, the face open
    (in front of the eye's column, from the brow down), and a drape over the back of the shoulders. {(x, y): colour} in the head's
    coordinates."""
    hp = set(head_px)
    ex, ey = eye_at
    face = {p for p in hp if p[0] >= ex - 1 and p[1] >= ey - 1}
    cover = set()
    low = max(p[1] for p in hp) - 1
    for (x, y) in hp:
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                q = (x + dx, y + dy)
                if q not in face and q[1] <= low:
                    cover.add(q)
    cover = {q for q in cover if not (q[0] >= ex - 1 and q[1] >= ey - 1 and q in hp)}
    bot = max(p[1] for p in hp)
    back = min(p[0] for p in hp)
    for y in range(bot - 2, bot + 2):  # the drape behind the neck
        for x in range(back - 1, joint[0]):
            cover.add((x, y))
    out = {}
    for (x, y) in sorted(cover, key=lambda p: (p[1], p[0])):
        L, Rt, U = (x - 1, y) in cover, (x + 1, y) in cover, (x, y - 1) in cover
        t = 2
        if not U or not L:
            t = 3
        if not Rt:
            t = 1
        if any((x + dx, y + dy) in face for dx in (-1, 0, 1) for dy in (-1, 0, 1)):
            t = 0  # the shadow inside the rim, round the face
        out[(x, y)] = ts[t] + (255,)
    return out


def hood(cfg, head_path):
    """A raised hood for a robe config, fitted to a head drawing: (Image, sidecar) for the helmet slot (it has a joint: it rides the
    neck as the head does, unseated). covers hair."""
    import uv
    cfg = norm(cfg, ROBE)
    pal = robe_pal(dict(cfg, hood="up"))
    hs = uv.load(uv.side_of(head_path))
    him = Image.open(uv.path(head_path)).convert("RGBA")
    hp = {(x, y) for y in range(him.height) for x in range(him.width) if him.getpixel((x, y))[3]}
    joint = tuple(hs.get("joint", (4, 8)))
    eye = tuple(hs.get("eye_at", (3, 4)))
    px = hood_px(hp, joint, eye, pal["hood"])
    x0, y0 = min(p[0] for p in px), min(p[1] for p in px)
    x1, y1 = max(p[0] for p in px), max(p[1] for p in px)
    img = Image.new("RGBA", (x1 - x0 + 1, y1 - y0 + 1), (0, 0, 0, 0))
    for (x, y), c in px.items():
        img.putpixel((x - x0, y - y0), c)
    side = {"title": "raised hood %s ??" % (cfg["id"] or sig(cfg)), "ai": True, "slot": "helmet", "kind": "part", "covers": "hair",
            "joint": [joint[0] - x0, joint[1] - y0], "materials": {"hood": [hexc(c) for c in pal["hood"]]},
            "material_tags": inherit(cfg["tags"], cfg["hood_tags"]), "garb": cfg, "garb_sig": sig(cfg), "garb_head": head_path,
            "_garb": "Util/folk_garb.py hood: the robe's hood, up, fitted to garb_head; it takes the robe's tags, then its own"}
    return img, side


# ---- expand: a figure's garb into parts, textures and tags ----
def _save(img, side, path):
    img.save(path)
    with open(os.path.splitext(path)[0] + ".json", "w") as f:
        json.dump(side, f, indent=1)
        f.write("\n")


def _target(kind, cfg, folder, extra=""):
    """(path, already made?): the named sample when its sidecar holds this config, else a cache file named by its hash."""
    from tres import ROOT
    if cfg["id"]:
        p = os.path.join(folder, "gen-%s-%s-ai.png" % (kind, cfg["id"]))
        j = os.path.join(ROOT, os.path.splitext(p)[0] + ".json")
        if os.path.exists(j):
            with open(j) as f:
                s = json.load(f)
            if canon(norm(s.get("garb", {}), HAT if kind == "hat" else ROBE)) == canon(cfg) and s.get("garb_head", "") == extra:
                return p, True
    cache = os.path.join(tempfile.gettempdir(), "gambeson-garb")
    os.makedirs(cache, exist_ok=True)
    return os.path.join(cache, "gen-%s-%s%s-ai.png" % (kind, sig(cfg), ("-" + sig({"h": extra})) if extra else "")), False


def expand(fig):
    """A figure with "garb" dressed from it, in place (and returned): helmet (the hat, or a raised hood), the robe last in textures,
    and each component's own tags in material_tags under its colour material. Idempotent: what it added it replaces."""
    g = fig.get("garb")
    if not isinstance(g, dict) or not g:
        return fig
    made = fig.get("_garb_made", {})
    texs = [t for t in fig.get("textures", []) if t != made.get("robe")]
    mt = {k: list(v) for k, v in (fig.get("material_tags") or {}).items()}
    for k, tags in made.get("tags", {}).items():  # take back what an earlier expand added
        mt[k] = [t for t in mt.get(k, []) if t not in tags]
        if not mt[k]:
            del mt[k]
    added = {}

    def add_tags(mat, own):
        if own:
            mt[mat] = list(mt.get(mat, [])) + [t for t in own if t not in mt.get(mat, [])]
            added[mat] = list(own)

    new = {"tags": added}
    if g.get("robe") is not None:
        rc = norm(g["robe"], ROBE)
        p, ok = _target("robe", rc, ROBES)
        if not ok:
            img, side, simg = robe(rc)
            sp = os.path.splitext(p)[0][:-3] + "-skirt-ai.png"
            side["skirt_tex"] = sp
            _save(simg, {"title": "robe skirt ??", "ai": True, "kind": "part", "materials": side["materials"]}, sp)
            _save(img, side, p)
        texs = [t for t in texs if t != p] + [p]
        new["robe"] = p
        for k, m in (("trim", "robe_trim"), ("pattern", "robe_pattern"), ("belt", "robe_belt")):
            add_tags(m, rc[k + "_tags"])
        if rc["hood"] == "up" and not g.get("hat") and fig.get("head"):
            hp, ok = _target("hat-hood", rc, HATS, fig["head"])
            if not ok:
                himg, hside = hood(rc, fig["head"])
                _save(himg, hside, hp)
            fig["helmet"] = hp
            new["helmet"] = hp
    if g.get("hat"):
        hc = norm(g["hat"], HAT)
        p, ok = _target("hat", hc, HATS)
        if not ok:
            img, side = hat(hc)
            _save(img, side, p)
        fig["helmet"] = p
        new["helmet"] = p
        add_tags("hat_trim", hc["trim_tags"])
        add_tags("hat_pattern", hc["pattern_tags"])
    fig["textures"] = texs
    if mt:
        fig["material_tags"] = mt
    elif "material_tags" in fig:
        del fig["material_tags"]
    fig["_garb_made"] = new
    return fig


# ---- the skirt and the sway (HOOKS.md: folk.py calls these) ----
def skirt_of(ctx, side):
    """prepare: a robe's skirt cloth for the hooked skirt (its pixels by (u, v)), its length and flare: ctx skirt_img, skirt_len, skirt_w."""
    import uv
    if side.get("skirt_tex"):
        im = uv.recolored(side["skirt_tex"], ctx["ramps"], ctx["spec"])[0].convert("RGBA")
        ctx["skirt_img"] = im.load()
        ctx["skirt_size"] = im.size
    if side.get("skirt_len"):
        ctx["skirt_len"] = side["skirt_len"]
    ctx["skirt_w"] = int(side.get("skirt_w", 0))


def sway_of(fig, pose, sub):
    """-1, 0 or 1: how far a hat's tip swings from its flop this frame, against the way the body moves (folk.json materials speed by
    animation, a pose's vel over it): moving right it trails left (back)."""
    import folk
    sp = (folk.R().get("materials", {}).get("speed") or {}).get(str((sub or {}).get("a", "")), 0)
    v = float(pose.get("vel", sp))
    if v >= 1.0:
        return 1
    if v <= -1.0:
        return -1
    return 0


def sway_prepare(fig, ctx):
    """prepare: a garb hat's swung drawings (flop -1 and +1, the same brim, recoloured as the hat is): ctx helm_sway {-1, 1: Image}."""
    import uv
    from recolor import ramp_of, recolor_part
    if not fig.get("helmet"):
        return
    side = uv.load(uv.side_of(fig["helmet"]))
    if side.get("slot") != "helmet" or "garb" not in side or "joint" in side:
        return
    cfg = norm(side["garb"], HAT)
    back = 1 if cfg["flop_dir"] == "back" else -1
    chosen = {m: ramp_of(m, n) for m, n in ctx["ramps"].items() if m in side["materials"]}
    pal = {m: [tuple(int(h[q:q + 2], 16) for q in (1, 3, 5)) for h in ts] for m, ts in side["materials"].items()}
    base = hat_px(cfg, pal)[0]
    bx, by = min(p[0] for p in base), min(p[1] for p in base)
    out = {}
    for s in (-1, 1):
        f = cfg["flop"] + s * back
        if f < 0:
            continue
        img, o = crop(hat_px(cfg, pal, f)[0])
        out[s] = (recolor_part(img, side, chosen, side.get("tolerance", ctx["spec"]["tolerance"])), (o[0] - bx, o[1] - by))
    ctx["helm_sway"] = out


# ---- samples, figures, shots ----
def samples(kind):
    """The sample configs by name (Assets/rigs/folk.d/30-garb.json garb hats / robes): what gen-hat-<name> and gen-robe-<name> are."""
    import folk
    return folk.R().get("garb", {}).get(kind, {})


def cmd_samples(a):
    from tres import ROOT, rel
    for k, c in samples("hats").items():
        cfg = norm(c, HAT)
        img, side = hat(cfg)
        p = os.path.join(ROOT, HATS, "gen-hat-%s-ai.png" % k)
        _save(img, side, p)
        print("wrote", rel(p))
    for k, c in samples("robes").items():
        cfg = norm(c, ROBE)
        img, side, simg = robe(cfg)
        p = os.path.join(ROOT, ROBES, "gen-robe-%s-ai.png" % k)
        sp = os.path.join(HATS, "gen-hat-robe-%s-skirt-ai.png" % k)  # parts/folk: a skirt cloth is no texture-sized piece
        side["skirt_tex"] = sp
        _save(simg, {"title": "robe %s skirt ??" % k, "ai": True, "kind": "part", "materials": side["materials"]},
              os.path.join(ROOT, sp))
        _save(img, side, p)
        print("wrote", rel(p))
    hc = norm(samples("robes")["hooded"], ROBE)
    for head in ("Assets/uv/parts/folk/brown-hair-face-ai.png",):
        img, side = hood(hc, head)
        p = os.path.join(ROOT, HATS, "gen-hat-hood-hooded-ai.png")
        _save(img, side, p)
        print("wrote", rel(p))


BASE = ["Assets/uv/pieces/folk/body-bare-ai.png", "Assets/uv/pieces/folk/shirt-tunic-ai.png",
        "Assets/uv/pieces/folk/pants-trousers-ai.png", "Assets/uv/pieces/folk/boots-low-ai.png"]
FIGURES = {
    "g-wizard-gray-ai": {
        "title": "gray wizard ??", "ai": True, "rig": "folk", "style": "steady", "body": "medium", "species": "human",
        "textures": list(BASE), "head": "Assets/uv/parts/folk/dwarf-beard-face-ai.png",
        "hair": "Assets/uv/parts/folk/dwarf-beard-hair-ai.png", "eyes": "open", "weapon": "Assets/parts/weapon/staff-nne-ai.png",
        "ramps": {"skin": "#c8a888", "hair": "#c4c6cc", "eye": "black", "pants": "slate", "boots": "brown", "shirt": "linen"},
        "garb": {"hat": "classic-blue", "robe": "classic-blue"},
        "_want": {"head": "Assets/uv/parts/folk/smooth-face-ai.png", "hair": "Assets/uv/parts/folk/gen-hair-wizard-gray-ai.png", "beard": "Assets/uv/parts/folk/gen-beard-wizard-gray-ai.png"},
    },
    "h-wizard-fire-ai": {
        "title": "fire wizard ??", "ai": True, "rig": "folk", "style": "steady", "body": "medium", "species": "human",
        "textures": list(BASE), "head": "Assets/uv/parts/folk/brown-hair-face-ai.png",
        "hair": "Assets/uv/parts/folk/brown-hair-hair-ai.png", "eyes": "open", "weapon": "Assets/parts/weapon/staff-nne-ai.png",
        "ramps": {"skin": "#b08a6c", "hair": "#5a3420", "eye": "black", "pants": "umber", "boots": "black", "shirt": "linen"},
        "garb": {"hat": "fire", "robe": "fire"},
        "_want": {"hair": "Assets/uv/parts/folk/gen-hair-brunette-wild-ai.png"},
    },
}


def figure(name):
    """A showcase figure expanded from its garb (the parts it wants once they are made: _want, used when they exist)."""
    from tres import ROOT
    f = json.loads(json.dumps(FIGURES[name]))
    f["garb"] = {k: dict(samples(k + "s")[v]) for k, v in f["garb"].items()}  # the sample configs, written out in the figure
    for k, p in f.get("_want", {}).items():
        if os.path.exists(os.path.join(ROOT, p)):
            f[k] = p
    return expand(f)


def cmd_figures(a):
    from tres import ROOT, rel
    for n in FIGURES:
        f = figure(n)
        p = os.path.join(ROOT, FIGS, n + ".json")
        with open(p, "w") as fh:
            json.dump(f, fh, indent=1)
            fh.write("\n")
        print("wrote", rel(p))


def sheet(frames, scale, labels=None):
    from PIL import ImageDraw
    cell = frames[0].width
    out = Image.new("RGBA", (cell * scale * len(frames), cell * scale + (12 if labels else 0)), (40, 40, 44, 255))
    dr = ImageDraw.Draw(out)
    for k, fr in enumerate(frames):
        g = Image.new("RGBA", fr.size, (90, 143, 60, 255) if k % 2 == 0 else (84, 134, 56, 255))
        g.alpha_composite(fr)
        out.paste(g.resize((cell * scale, cell * scale), Image.NEAREST), (k * cell * scale, 12 if labels else 0))
        if labels and labels[k]:
            dr.text((k * cell * scale + 2, 0), labels[k], fill=(230, 230, 230, 255))
    return out


def anim_frames(fig, names):
    import folk, folk_body
    style = fig.get("style", folk.R()["default_style"])
    ctx = folk.prepare(fig)
    st = folk.stand(style)
    A = folk.anims(style)
    out, labels = [], []
    for n in names:
        if n not in A:
            continue
        for k, p in enumerate(A[n]["frames"]):
            pose = folk_body.posed(fig, folk.full(style, p), st, n, k)
            out.append(folk.frame(fig, ctx, pose, {"a": n, "k": k}))
            labels.append(n if k == 0 else "")
    return out, labels


def cmd_shots(a):
    os.makedirs(SHOTS, exist_ok=True)
    for n in FIGURES:
        f = figure(n)
        fr, lab = anim_frames(f, ["idle", "walk", "attack"])
        sheet(fr, 8, lab).save(os.path.join(SHOTS, "garb-%s.png" % n.replace("-ai", "")))
        print("wrote", os.path.join(SHOTS, "garb-%s.png" % n.replace("-ai", "")))
    hats = [hat(norm(c, HAT))[0] for c in samples("hats").values()]
    W = sum(h.width + 2 for h in hats)
    H = max(h.height for h in hats)
    row = Image.new("RGBA", (W, H), (90, 143, 60, 255))
    x = 0
    for h in hats:
        row.alpha_composite(h, (x, H - h.height))
        x += h.width + 2
    row.resize((W * 12, H * 12), Image.NEAREST).save(os.path.join(SHOTS, "garb-hats.png"))
    flops = [hat(norm(dict(samples("hats")["classic-blue"], flop=f, tip=10), HAT))[0] for f in range(0, 7)]
    W = sum(h.width + 2 for h in flops)
    H = max(h.height for h in flops)
    row = Image.new("RGBA", (W, H), (90, 143, 60, 255))
    x = 0
    for h in flops:
        row.alpha_composite(h, (x, H - h.height))
        x += h.width + 2
    row.resize((W * 12, H * 12), Image.NEAREST).save(os.path.join(SHOTS, "garb-hat-flops.png"))
    rows = []
    for k in ("classic-blue", "hooded", "short", "fire"):
        f = figure("g-wizard-gray-ai")
        f["head"], f["hair"] = "Assets/uv/parts/folk/brown-hair-face-ai.png", "Assets/uv/parts/folk/brown-hair-hair-ai.png"
        f["ramps"]["hair"] = "#5a3420"
        f["garb"] = {"robe": dict(samples("robes")[k])}
        f.pop("helmet", None)
        f.pop("weapon", None)
        rows.append(anim_frames(expand(f), ["idle", "walk"])[0])
    n = max(len(r) for r in rows)
    out = Image.new("RGBA", (n * 32 * 6, len(rows) * 32 * 6), (40, 40, 44, 255))
    for i, r in enumerate(rows):
        out.paste(sheet(r, 6), (0, i * 32 * 6))
    out.save(os.path.join(SHOTS, "garb-robes.png"))
    print("wrote samples to", SHOTS)


def main():
    import argparse
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)
    for n in ("samples", "figures", "shots"):
        sub.add_parser(n)
    a = ap.parse_args()
    {"samples": cmd_samples, "figures": cmd_figures, "shots": cmd_shots}[a.cmd](a)


if __name__ == "__main__":
    main()
