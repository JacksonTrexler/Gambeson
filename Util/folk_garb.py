#!/usr/bin/env python3
"""Folk garb (docs/folk/garb.md): wizard, cleric and warlock garb generated from a config, seeded, with patterns and inherited component
tags: hats (wizard cone, mitre, cap), raised hoods (plain, coif, cowl, horns), circlets (gem, horns), robes (vestments, cord belt, tattered
hem, mantle, cloth folds).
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
  python3 Util/folk_garb.py shots2       # the clerics' and warlocks' (garb2-*.png, a GIF per figure)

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
from folk_tables import PATTERNS, SIN, GLYPHS, HAT, ROBE  # shared with FolkGarb (Assets/rigs/tables/folk.json): SIN is sin of k * 5.625 degrees x 256, k = 0..16 (a quarter turn), the hat's bend in whole numbers; GLYPHS are 3x3 marks, "#" its light tone, "+" its base tone


def _overlay():
    """The garb overlay (Assets/rigs/folk.d/30-garb.json): the keys it adds to the tables' hat and robe defaults, the circlet's
    defaults, its glyphs (holy symbols, eldritch eyes and runes). Read here directly (folk.R() imports this module)."""
    with open(os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "Assets", "rigs", "folk.d", "30-garb.json")) as f:
        return json.load(f)["garb"]


_G = _overlay()
HAT = dict(HAT, **_G["keys"]["hat"])  # + kind (wizard, mitre, cap), orphrey, lappets
ROBE = dict(ROBE, **_G["keys"]["robe"])  # + hood_style, hood_depth, hood_peak, horns, stole, symbol, belt_style, hem, mantle, folds
CIRCLET = dict(_G["keys"]["circlet"])
SYMBOLS = _G["glyphs"]["symbols"]  # {name: {big, small}}: "#" light, "+" base, "o" shadow, "-" deep
RUNES = _G["glyphs"]["runes"]
BIG_SIGILS = _G["glyphs"]["big_sigils"]  # a robe's sigil band: two big marks
TIPS = _G["glyphs"]["tips"]  # a wizard hat's tip by flop, drawn over the cone's 3-wide top row (cone)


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
            elif ch == "o":
                px[(x + i, y + j)] = ts[1]
            elif ch == "-":
                px[(x + i, y + j)] = ts[0]


def rune(seed, x, y):
    return RUNES[h3(seed * 23 + 9, x + 64, y + 64) % len(RUNES)]


def isqrt(n):
    """The whole square root of n >= 0 (FolkGarb.isqrt: the same steps)."""
    if n <= 0:
        return 0
    r = 1
    while (r + 1) * (r + 1) <= n:
        r += 1
    return r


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
    elif kind in SYMBOLS:  # a holy symbol or an eldritch eye: one big where it fits (else small), the rest small, spaced apart
        big = place(cands, region, lambda x, y: SYMBOLS[kind]["big"], seed, salt, 5, 1)
        for (x, y) in big:
            stamp(px, SYMBOLS[kind]["big"], x, y, ts)
        g = SYMBOLS[kind]["small"]
        taken = [(x + len(SYMBOLS[kind]["big"][0]) // 2 - 1, y + len(SYMBOLS[kind]["big"]) // 2 - 1) for x, y in big]
        rest = [p for p in cands if all(max(abs(p[0] - q[0]), abs(p[1] - q[1])) >= 4 for q in taken)]
        for (x, y) in place(rest, region, lambda x, y: g, seed, salt + 1, 4, max(0, n // 2 - len(big))):
            stamp(px, g, x, y, ts)
    elif kind == "runes":
        for (x, y) in place(cands, region, lambda x, y: rune(seed, x, y), seed, salt, 4, max(1, n // 2 + 1)):
            stamp(px, rune(seed, x, y), x, y, ts)
    elif kind == "mail":  # rings: a light dot every 4th place along a row, the rows staggered, a shadow between
        for (x, y) in cands:
            m = (x + 2 * y) % 4
            if m == 0:
                px[(x, y)] = ts[3]
            elif m == 2:
                px[(x, y)] = ts[1]
    return {k for k, c in px.items() if before.get(k) != c}


# ---- hat ----
def tip_of(cfg, flop):
    """The tip a hat draws and its height: (flop 0..7, rows). A tip taller than the hat's room (rows over its brim; the 32 px cell) curls
    instead of clipping: each row over the room adds a flop, the height held at the room."""
    T, f, room = max(2, cfg["tip"]), max(0, flop), max(4, cfg["room"])
    if T > room:
        f, T = f + (T - room), room
    return min(f, len(TIPS) - 1), T


def cone(cfg, flop):
    """The hat's cone as a set of places (base row y = -1, its middle at x = 0, up is -y): whole rows narrowing evenly from the crown to
    three pixels, then the tip drawn by hand for its flop (30-garb.json glyphs.tips: straight, bent back, flopped over with a round crown,
    curled down behind; always a one-pixel tip), mirrored for a tip that flops to the front."""
    B = max(3, cfg["crown"])
    f, T = tip_of(cfg, flop)
    rows = TIPS[f]
    by = [j for j, r in enumerate(rows) if "=" in r][0]
    bx = rows[by].index("=")
    pts = [(i - bx, j - by) for j, r in enumerate(rows) for i, ch in enumerate(r) if ch == "#"]
    nb = max(1, T + min(p[1] for p in pts))  # the cone's rows under the tip
    out = set()
    x0b = -((B - 1) // 2)
    top = (x0b, -1)
    for j in range(nb):
        w = B - (B - 3) * j // (nb - 1) if nb > 1 else 3
        x0 = x0b + (B - w) // 2
        for x in range(x0, x0 + w):
            out.add((x, -1 - j))
        top = (x0, -1 - j)
    for (dx, dy) in pts:
        out.add((top[0] + dx, top[1] + dy))
    if cfg["flop_dir"] != "back":  # the figure faces right: back is screen left; a front flop is the mirror image
        out = {((1 if B % 2 == 0 else 0) - x, y) for (x, y) in out}
    return out


def hat_px(cfg, pal, flop=None):
    """{(x, y): (r, g, b, 255)} of a hat (brim bottom row y = 0, cone middle x = 0) and {component: set of places}. Swung (another
    flop), it keeps its own flop's pattern where that still lies inside the cone, so the marks hold still as the tip swings."""
    if cfg["kind"] == "mitre":
        return mitre_px(cfg, pal)
    if cfg["kind"] == "cap":
        return cap_px(cfg, pal)
    if cfg["kind"] == "cowboy":
        return cowboy_px(cfg, pal)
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


def _rounded(rows_of):
    """Drop top rows as wide as the row under them, so the top is always narrower than the next (round or pointed, never flat)."""
    while len(rows_of) > 1:
        top = min(rows_of)
        a, b = rows_of[top], rows_of.get(top + 1)
        if b is None or a[1] - a[0] < b[1] - b[0]:
            break
        del rows_of[top]
    return rows_of


def _shell(rows_of, pal, rows, top_lit=True):
    """A hat body from its rows {y: (x0, x1)} (y 0 the bottom, up is -y): trim band the lowest `rows` rows, the rest the hat's colour,
    lit from the upper left (left edge and top light, right edge shadow), the band's lowest row a tone darker. -> px, comp, the body."""
    hat, trim = pal["hat"], pal["hat_trim"]
    body = {(x, y) for y, (x0, x1) in rows_of.items() for x in range(x0, x1 + 1)}
    px, comp = {}, {"hat": set(), "trim": set(), "pattern": set()}
    for (x, y) in sorted(body, key=lambda p: (p[1], p[0])):
        L, Rt, U = (x - 1, y) in body, (x + 1, y) in body, (x, y - 1) in body
        if y > -rows:
            t = 3 if not L else (1 if not Rt else 2)
            if y == 0:
                t = 2 if not L else 1
            px[(x, y)] = trim[t] + (255,)
            comp["trim"].add((x, y))
        else:
            t = 2
            if not L or (top_lit and not U):
                t = 3
            if not Rt:
                t = 1
            if not L and not Rt:
                t = 3
            px[(x, y)] = hat[t] + (255,)
            comp["hat"].add((x, y))
    return px, comp, body


def _symbol_on(px, comp, cfg, pal, inner, cx, cy):
    """A hat's holy symbol (pattern sun, cross, circle, eye): its big glyph centred on (cx, cy) if it lies inside, else the small one;
    any other pattern scattered over the inside as a wizard hat's is."""
    kind = cfg["pattern"]
    if kind == "none":
        return
    if kind in SYMBOLS:
        got = set()
        for size in ("big", "small"):
            g = SYMBOLS[kind][size]
            x, y = cx - len(g[0]) // 2, cy - len(g) // 2
            if all((x + i, y + j) in inner for j, row in enumerate(g) for i, ch in enumerate(row) if ch != "."):
                before = dict(px)
                stamp(px, g, x, y, pal["hat_pattern"])
                got = {k for k, c in px.items() if before.get(k) != c}
                break
    else:
        got = pattern_on(px, inner, cfg, pal["hat_pattern"], 1)
    comp["pattern"] = got
    comp["hat"] -= got
    comp["trim"] -= got


def mitre_px(cfg, pal):
    """A mitre: a band (trim_rows) as wide as the brim, straight sides to two fifths up, then curving in to a point (an ogive: the
    half width falls as 1 - t^2, so the shoulders round and the top comes to a tip, never flat), an orphrey (a trim stripe up the
    middle), a holy symbol on its front, and lappets (two ribbons hanging behind) under the band at the back. Row 0 the widest lowest."""
    W, H = max(5, cfg["brim"]), max(4, cfg["tip"])
    lo, hi = -((W - 1) // 2), W // 2
    rows = max(1, cfg["trim_rows"])
    C2, HW2 = lo + hi, hi - lo
    h0 = max(rows, H * 2 // 5)
    D = max(1, H - 1 - h0)
    rows_of = {}
    for h in range(H):
        hw2 = HW2 if h <= h0 else HW2 * (D * D - (h - h0) * (h - h0)) // (D * D)
        hw2 = max(hw2, C2)  # an even brim's point is 2 wide
        x0, x1 = -((hw2 - C2) // 2), (C2 + hw2) // 2  # 2x >= C2 - hw2, 2x <= C2 + hw2
        if x0 <= x1:
            rows_of[-h] = (x0, x1)
    px, comp, body = _shell(_rounded(rows_of), pal, rows)
    cx = C2 // 2 if C2 >= 0 else -((-C2 + 1) // 2)
    top = min(rows_of)
    tip = (rows_of[top][0] + rows_of[top][1]) // 2
    px[(tip, top)] = pal["hat"][3] + (255,)  # the point catches the light
    if cfg["orphrey"]:
        for y in range(-rows, top - 1, -1):
            if (cx, y) in body and (cx, y - 1) in body:
                px[(cx, y)] = pal["hat_trim"][3 if (cx, y - 1) not in body else 2] + (255,)
                comp["hat"].discard((cx, y))
                comp["trim"].add((cx, y))
    for k in range(1, max(0, cfg["lappets"]) + 1):  # the lappets: two ribbons down the back, the far one in shadow
        for x, t in ((lo, 2), (lo + 1, 1)):
            px[(x, k)] = pal["hat_trim"][t if k < cfg["lappets"] else t - 1] + (255,)
            comp["trim"].add((x, k))
    inner = {p for p in body if p[1] <= -rows and all(q in body for q in ((p[0] - 1, p[1]), (p[0] + 1, p[1]), (p[0], p[1] - 1)))}
    mid = -rows - (H - rows) // 2 + 1
    _symbol_on(px, comp, cfg, pal, inner, cx, mid)
    return px, comp


def cap_px(cfg, pal):
    """A skullcap (coif cap): a dome brim wide and tip high over a band (trim_rows), an integer ellipse whose top row is narrower than
    the next (round, never flat). The pattern over its inside (mail: rings)."""
    W, H = max(5, cfg["brim"]), max(2, cfg["tip"])
    lo, hi = -((W - 1) // 2), W // 2
    rows = max(1, cfg["trim_rows"])
    C2, HW2 = lo + hi, hi - lo
    K = H + rows
    rows_of = {}
    for h in range(H + rows):
        hw2 = HW2 if h < rows else isqrt(HW2 * HW2 * (K * K - (h - rows + 1) * (h - rows + 1)) // (K * K))
        if h >= rows and h == H + rows - 1:
            hw2 = min(hw2, HW2 - 4)
        hw2 = max(hw2, C2)
        x0, x1 = -((hw2 - C2) // 2), (C2 + hw2) // 2
        if x0 <= x1:
            rows_of[-h] = (x0, x1)
    px, comp, body = _shell(_rounded(rows_of), pal, rows)
    cx = C2 // 2 if C2 >= 0 else -((-C2 + 1) // 2)
    inner = {p for p in body if p[1] <= -rows and all(q in body for q in ((p[0] - 1, p[1]), (p[0] + 1, p[1]), (p[0], p[1] - 1)))}
    _symbol_on(px, comp, cfg, pal, inner, cx, -rows - H // 2)
    return px, comp


def cowboy_px(cfg, pal):
    """A cowboy hat: a brim `brim` wide (its bottom row, the widest and lowest: seat_helm), its two ends turned up a row, a band
    trim_rows high as wide as `crown`, a crown `tip` rows over it a column narrower each side at the top, the top pinched down in the
    middle (the crease). Lit from the upper left; a band studded with pattern_color every other pixel unless the pattern is none."""
    hat, trim, pc = pal["hat"], pal["hat_trim"], pal["hat_pattern"]
    W, CW, H = max(7, cfg["brim"]), max(3, min(cfg["crown"], cfg["brim"] - 2)), max(2, cfg["tip"])
    rows = max(1, cfg["trim_rows"])
    lo, hi = -((W - 1) // 2), W // 2
    c0, c1 = -((CW - 1) // 2), CW // 2
    px, comp = {}, {"hat": set(), "trim": set(), "pattern": set()}

    def put(p, c, k):
        px[p] = c + (255,)
        comp[k].add(p)
    for x in range(lo, hi + 1):  # the brim: lit on its left end, its front (right) end and the underside under the crown in shadow
        t = 3 if x == lo else (1 if x == hi else (1 if c0 <= x <= c1 else 2))
        put((x, 0), hat[t], "hat")
    put((lo, -1), hat[3], "hat")  # the ends turned up
    put((hi, -1), hat[2], "hat")
    for r in range(rows):
        y = -1 - r
        for x in range(c0, c1 + 1):
            t = 3 if x == c0 else (1 if x == c1 else 2)
            if cfg["pattern"] != "none" and r == rows - 1 and (x - c0) % 2 == 1 and c0 < x < c1:
                put((x, y), pc[3], "pattern")
            else:
                put((x, y), trim[t], "trim")
    top = -rows - H
    mid = (c0 + c1) // 2 if (c0 + c1) >= 0 else -((-(c0 + c1) + 1) // 2)
    for y in range(-rows - 1, top - 1, -1):
        a, b = (c0 + 1, c1 - 1) if y == top else (c0, c1)
        for x in range(a, b + 1):
            if y == top and x == mid and b - a >= 2:
                continue  # the crease pinches the top down
            t = 2
            if x == a or (y == top):
                t = 3
            if x == b:
                t = 1
            if y == top + 1 and x == mid and b - a >= 2:
                t = 1  # the crease's shadow
            put((x, y), hat[t], "hat")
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
def _tatters(seed, u):
    """How deep a tattered hem is torn at column u: 0, 1 or 2 rows (seeded). Neighbours differ by a row at most, so the tears are
    notches with stepped sides: no lone strand of cloth, no deep slot."""
    return tatters(seed)[u]


def tatters(seed):
    """Each skirt column's tear depth (0 to 2), seeded: runs of two or three columns, each run a row deeper or shallower than the one
    before (turning at 0 and 2), so the torn edge reads as ragged cloth in stepped notches: no lone tooth, slot or orphan pixel."""
    out = []
    d = h3(seed * 7 + 3, 64, 11) % 3
    up = d == 0 or (d == 1 and h3(seed * 7 + 3, 65, 11) % 2 == 0)
    k = 0
    while len(out) < SKIRT_W:
        n = 2 + h3(seed * 7 + 3, k + 70, 11) % 2
        out += [d] * n
        if d == 2 or (d == 1 and not up and h3(seed * 7 + 3, k + 90, 11) % 3 == 0):
            up = False
        if d == 0 or (d == 1 and up and h3(seed * 7 + 3, k + 90, 11) % 3 == 0):
            up = True
        d += 1 if up else -1
        k += 1
    return out[:SKIRT_W]


def _mantled(side, u, v, ch):
    """Is texel (u, v) under an asymmetric mantle (side near: over the near shoulder, U, down across the chest to the front; far: over
    the far shoulder, u, down to the back)?"""
    if side == "near":
        return (ch == "U" and v <= 4) or (ch == "t" and u + (8 - v) >= 14)
    if side == "far":
        return (ch == "u" and v <= 4) or (ch == "t" and u + v <= 9)
    return False


def robe_px(cfg, pal):
    """The robe on the folk texture {(u, v): colour} and its skirt cloth {(u, v): colour} (SKIRT_W x SKIRT_H, the hem the bottom row,
    the skirt's middle column SKIRT_W // 2), and the places of its components on each. Cloth detail (Jackson: "robe and detail shading
    for pelvis components"): a shaded band under the belt, folds down the skirt (folds: the creases either side, a third opening toward
    the hem, a light beside it), a shadow over the hem band and a darker last row. Vestments: a stole (two bands down the front) or a
    tabard (a panel) with a holy symbol on the chest; a cord belt with its end hanging; a tattered hem; an asymmetric mantle."""
    import folk
    rb, tr, pt = pal["robe"], pal["robe_trim"], pal["robe_pattern"]
    hd = pal.get("hood", rb)
    bt = pal.get("robe_belt")
    st = pal.get("stole")
    sy = pal.get("symbol")
    mn = pal.get("mantle")
    rest = folk.R()["rest"]
    cord = cfg["belt_style"] == "cord"
    tattered = cfg["hem"] == "tattered"

    def at(u, v):
        return rest[v][u] if 0 <= v < len(rest) and 0 <= u < len(rest[v]) else "."

    tex, comp = {}, {"robe": set(), "trim": set(), "pattern": set(), "hood": set(), "belt": set(), "stole": set(), "symbol": set(),
                     "mantle": set()}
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
                if ch == "s" and v == 9:  # the cloth gathered under the belt, in shadow
                    c = rb[1]
                if u == front:
                    c, k = tr[2], "trim"
                if ch == "t" and v == 1 and 6 <= u <= 9:  # the collar round the neck
                    c, k = tr[3 if u < 8 else 2], "trim"
                if ch == "b" and bt:
                    c, k = bt[2 if u != front else 3], "belt"
                    if cord:  # a twisted cord: its strands catch the light every other texel, the knot in front
                        c = bt[3 if u % 2 == 0 or u == front + 1 else 1]
                if ch == "s" and cord and bt and u == front + 1:  # the cord's ends hang from the knot
                    c, k = bt[2 if v == 9 else 1], "belt"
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

    def take(p, c, k):
        tex[p] = c + (255,)
        for kk in comp:
            comp[kk].discard(p)
        comp[k].add(p)

    if cfg["hood"] == "down":  # a cowl: the hood lies over the shoulders, its fold lit along the top
        for u in range(TW):
            if at(u, 1) in "tuU" and (at(u, 1) == "t" or cfg["sleeves"] != "none" or u in (3, 12)):
                take((u, 1), hd[3 if u < 8 else 2], "hood")
            if at(u, 2) == "t" and u <= 6:
                take((u, 2), hd[1], "hood")
    if st and cfg["stole"] == "stole":  # two bands from the collar down the front, under the belt
        for v in range(2, 11):
            for u, t in ((7, 3 if v == 2 else 2), (10, 2 if v == 2 else 1)):
                if at(u, v) in "ts" or (at(u, v) == "b" and not bt):
                    take((u, v), st[t], "stole")
    elif st and cfg["stole"] == "tabard":  # a panel over the chest and hips, its back edge lit, its front edge shadowed
        for v in range(2, 11):
            for u in range(6, 11):
                if at(u, v) in "ts" or (at(u, v) == "b" and not bt):
                    take((u, v), st[3 if u == 6 else (1 if u == 10 else 2)], "stole")
    if sy and cfg["symbol"] in SYMBOLS:  # the holy symbol on the chest
        g = SYMBOLS[cfg["symbol"]]["small"]
        x0, y0 = front - len(g[0]) // 2, 4 - len(g) // 2
        for j, row in enumerate(g):
            for i, chh in enumerate(row):
                if chh != ".":
                    take((x0 + i, y0 + j), sy[{"#": 3, "+": 2, "o": 1, "-": 0}[chh]], "symbol")
    if mn and cfg["mantle"] in ("near", "far"):  # a drape over one shoulder, torn along its lower edge
        cells = {(u, v) for v in range(1, 9) for u in range(TW) if _mantled(cfg["mantle"], u, v, at(u, v))}
        for (u, v) in sorted(cells, key=lambda p: (p[1], p[0])):
            if at(u, v) == "t" and (u, v + 1) not in cells and (u + cfg["seed"]) % 3 == 0 and at(u, v + 1) == "t":
                cells.add((u, v + 1))  # a tatter hangs a texel lower
        for (u, v) in sorted(cells, key=lambda p: (p[1], p[0])):
            low = (u, v + 1) not in cells
            t = 3 if v == 1 else 2
            if low:
                t = 0 if (u + v) % 2 == 0 else 1
            take((u, v), mn[t], "mantle")
    sk, scomp = {}, {"robe": set(), "trim": set(), "pattern": set(), "stole": set(), "belt": set()}
    mid = SKIRT_W // 2
    hem = SKIRT_H - rows
    nf = max(0, cfg["folds"])
    for v in range(SKIRT_H):
        for u in range(SKIRT_W):
            c, k = rb[2], "robe"
            if (u == mid - 3 and nf >= 1) or (u == mid + 3 and nf >= 2):
                c = rb[1]  # folds
            if nf >= 3 and u == mid - 1 and v >= SKIRT_H // 2:
                c = rb[1]  # a crease opening toward the hem
            if nf >= 3 and u == mid - 2 and hem - 3 <= v < hem - 1:
                c = rb[3]  # the light beside it
            if u == mid + 1:
                c, k = tr[2], "trim"  # the front opening down to the hem
            if u < mid - 4:
                c = rb[1]  # the back, turned from the light
            if v == hem - 1 and k == "robe" and nf >= 1:
                c = rb[1]  # the cloth's shadow over the hem band
            if v >= hem:
                c, k = tr[1 if v == SKIRT_H - 1 else 3], "trim"
                if tattered:
                    c, k = rb[1], "robe"
            sk[(u, v)] = c + (255,)
            scomp[k].add((u, v))

    def stake(p, c, k):
        sk[p] = c + (255,)
        for kk in scomp:
            scomp[kk].discard(p)
        scomp[k].add(p)

    if st and cfg["stole"] == "stole":  # the stole's ends down the skirt, a fringe at their foot
        for u in (mid - 1, mid + 2):
            for v in range(0, hem - 2):
                stake((u, v), st[(3 if v == hem - 3 else (2 if u < mid else 1))], "stole")
    elif st and cfg["stole"] == "tabard":
        for u in range(mid - 2, mid + 3):
            for v in range(0, hem - 3):
                t = 3 if u == mid - 2 else (1 if u == mid + 2 else 2)
                stake((u, v), st[0 if v == hem - 4 else t], "stole")
    if cord and bt:  # the cord's end down the skirt, a tassel at its foot
        for v in range(0, 5):
            stake((mid + 3, v), bt[3 if v == 4 else 2], "belt")
    torn = set()
    if tattered:  # torn: each column's last rows torn away (0 to 2: skirt_cut, HOOKS.md), the torn edge in shadow; the torn texels stay
        for u, d in enumerate(tatters(cfg["seed"])):  # in the cloth in its deepest tone (the underside), so without the hook nothing
            for v in range(SKIRT_H - 1 - d, SKIRT_H):  # shows through; with it the skirt leaves them out and the legs behind (the robe's
                stake((u, v), rb[1 if v == SKIRT_H - 1 - d else 0], "robe")  # deep tone too) or the ground show in the notches
                torn.add((u, v))
    if cfg["pattern"] != "none":
        fixed = scomp["stole"] | scomp["belt"] | torn
        band = {"sigils": lambda x, y: sigil(cfg["seed"], x, y), "runes": lambda x, y: rune(cfg["seed"], x, y)}
        for k2 in SYMBOLS:
            if k2 != "eye":
                band[k2] = (lambda g: (lambda x, y: g))(SYMBOLS[k2]["small"])
        if cfg["pattern"] in band:  # a band of marks above the hem, every 5 columns from the middle
            tmp = {}
            if cfg["pattern"] == "sigils":  # sigils: the same big mark either side of the front opening, six apart, calm (no light tone)
                g = BIG_SIGILS[h3(cfg["seed"] * 17 + 5, 64, 9) % len(BIG_SIGILS)]
                for x in (mid - 4, mid + 2):
                    stamp(tmp, g, x, hem - 5, pt, 2)
            else:
                for k2 in range(-2, 3):
                    x, y = mid - 1 + 5 * k2, hem - 4
                    stamp(tmp, band[cfg["pattern"]](x, y), x, y, pt, 2)
            for p in sorted(tmp, key=lambda q: (q[1], q[0])):
                if p in sk and p not in fixed:
                    sk[p] = tmp[p]
            got = {p for p, c in sk.items() if p[1] < hem and c[:3] in (pt[2], pt[3])}
        else:
            reg = {p for p in scomp["robe"] if 1 <= p[1] < hem - 1 and p not in fixed}
            got = pattern_on(sk, reg, dict(cfg, density=cfg["density"] * 2), pt, 3)
        scomp["pattern"] |= got
        for k in ("robe", "trim", "stole", "belt"):
            scomp[k] -= got
        body = {p for p in comp["robe"] if at(p[0], p[1]) in "tuUaA" and p[1] >= 2}  # a few on the body and sleeves
        if cfg["pattern"] in ("stars", "moons", "eyes"):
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
            for p in [q for q in sk if q[1] < hem and (q[0] + cfg["seed"]) % 3 == 0 and q not in fixed]:
                sk[p] = pt[2] + (255,)
                scomp["pattern"].add(p)
                scomp["robe"].discard(p)
                scomp["trim"].discard(p)
    worn(cfg, rb, tex, comp, sk, scomp)
    return tex, comp, sk, scomp


def worn(cfg, rb, tex, comp, sk, scomp):
    """Wear and tear (cfg wear 0..3; Jackson, 2027-01-02: "robes with heavy wear-and-tear"): patches on the skirt cloth (2 a level,
    2 x 2 of the cloth's shadow or its light, their top-left corner a deep stitch; at 3 every third one 3 x 2) and moth holes (3 a level,
    a lone pixel of the cloth's deepest tone) on the robe's body and skirt, seeded; only over plain cloth (not the trim, pattern,
    stole ...), so they recolour with the robe."""
    w = max(0, min(3, int(cfg.get("wear", 0))))
    if not w:
        return
    seed = int(cfg["seed"])
    cands = sorted(scomp["robe"])
    for i in range(2 * w if cands else 0):
        p = cands[h3(seed * 13 + 5, i, 17) % len(cands)]
        tone = rb[1] if i % 2 == 0 else rb[3]
        wide = 3 if w >= 3 and i % 3 == 2 else 2
        for dy in range(2):
            for dx in range(wide):
                q = (p[0] + dx, p[1] + dy)
                if q in scomp["robe"]:
                    sk[q] = tone + (255,)
        sk[p] = rb[0] + (255,)
    for where, pool in ((tex, sorted(comp["robe"])), (sk, sorted(scomp["robe"]))):
        for i in range(3 * w if pool else 0):
            p = pool[h3(seed * 13 + 7, i, 19 if where is sk else 23) % len(pool)]
            where[p] = rb[0] + (255,)


def robe_pal(cfg):
    mats = [("robe", cfg["color"], "cloth"), ("robe_trim", cfg["trim"], "trim"), ("robe_pattern", cfg["pattern_color"], "trim")]
    if cfg["hood"] != "none":
        mats.append(("hood", cfg["hood_color"] or cfg["color"], "cloth"))
    if cfg["belt"]:
        mats.append(("robe_belt", cfg["belt"], "leather"))
    if cfg["stole"] != "none":
        mats.append(("stole", cfg["stole_color"] or cfg["trim"], "cloth"))
    if cfg["symbol"] != "none":
        mats.append(("symbol", cfg["symbol_color"] or cfg["pattern_color"], "trim"))
    if cfg["mantle"] != "none":
        mats.append(("mantle", cfg["mantle_color"] or cfg["color"], "cloth"))
    if cfg["hood"] == "up" and cfg["horns"] > 0:
        mats.append(("horn", cfg["horn_color"], "leather"))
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
    for k, m in (("trim", "robe_trim"), ("pattern", "robe_pattern"), ("hood", "hood"), ("belt", "robe_belt"), ("stole", "stole"),
                 ("symbol", "symbol"), ("mantle", "mantle")):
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
def hood_px(head_px, joint, eye_at, ts, cfg=None):
    """A raised hood around a head drawing: its outline a pixel out over the crown and the back, the hair under it, the face open
    (in front of the eye's column, from the brow down), and a drape over the back of the shoulders. {(x, y): colour} in the head's
    coordinates. cfg's hood_style: plain (that), coif (snug mail: rings in the cloth, no drape behind but a collar round the neck),
    cowl (deep: two pixels out over the crown and back, hood_depth pixels of lip over the brow and the opening's top in deep shadow,
    hood_peak pixels of point at the back of the crown, a drape that wraps the neck in front)."""
    style = cfg["hood_style"] if cfg else "plain"
    depth = max(0, cfg["hood_depth"]) if cfg and style == "cowl" else 0
    peak = max(0, cfg["hood_peak"]) if cfg else 0
    hp = set(head_px)
    ex, ey = eye_at
    face = {p for p in hp if p[0] >= ex - 1 and p[1] >= ey - 1}
    cover = set()
    low = max(p[1] for p in hp) - 1
    out_d = 2 if style == "cowl" else 1
    for (x, y) in sorted(hp, key=lambda p: (p[1], p[0])):
        for dx in range(-out_d, 2):
            for dy in range(-out_d, 2):
                q = (x + dx, y + dy)
                if q not in face and q[1] <= low:
                    cover.add(q)
    cover = {q for q in cover if not (q[0] >= ex - 1 and q[1] >= ey - 1 and q in hp)}
    bot = max(p[1] for p in hp)
    back = min(p[0] for p in hp)
    front = max(p[0] for p in hp)
    if style == "coif":  # a mail collar under the chin and round the nape
        for x in range(back - 1, front + 1):
            cover.add((x, bot + 1))
        for x in range(back - 1, front):
            cover.add((x, bot + 2))
    else:
        for y in range(bot - 2, bot + (3 if style == "cowl" else 2)):  # the drape behind the neck
            for x in range(back - out_d, joint[0]):
                cover.add((x, y))
        if style == "cowl":  # it wraps the neck in front, under the chin
            for y in (bot + 1, bot + 2):
                for x in range(joint[0], front + (1 if y == bot + 1 else 0)):
                    cover.add((x, y))
    shade = set()  # the opening's shadow: the brow row under the lip, then the cheek beside the rim
    if depth >= 1:
        shade |= {p for p in face if p[1] == ey - 1}
    if depth >= 2:
        shade |= {p for p in face if p[0] == ex - 1 and ey <= p[1] <= ey + 1}
    if depth:
        row = [q[0] for q in cover if q[1] == ey - 2]
        if row:
            for k in range(1, depth + 1):  # the lip juts over the brow
                cover.add((max(row) + k, ey - 2))
            if depth >= 2:
                row3 = [q[0] for q in cover if q[1] == ey - 3]
                if row3:
                    cover.add((max(row3) + 1, ey - 3))
    if peak:
        ty = min(q[1] for q in cover)
        x0 = min(q[0] for q in cover if q[1] == ty)
        for i in range(1, peak + 1):  # a point at the back of the crown, rising back: each row narrower and further back, 2 at its tip
            for x in range(x0 - i, x0 - i + (2 * (peak - i) + 2 if i < peak else 2)):
                cover.add((x, ty - i))
    out = {}
    for (x, y) in sorted(cover, key=lambda p: (p[1], p[0])):
        L, Rt, U = (x - 1, y) in cover, (x + 1, y) in cover, (x, y - 1) in cover
        t = 2
        if style == "coif":
            m = (x + 2 * y) % 4
            t = 3 if m == 0 else (1 if m == 2 else 2)
        if not U or not L:
            t = 3 if style != "coif" or (x + y) % 2 == 0 else 2
        if not Rt:
            t = 1
        if any((x + dx, y + dy) in face for dx in (-1, 0, 1) for dy in (-1, 0, 1)):
            t = 0  # the shadow inside the rim, round the face
        if depth and y == ey - 2 and not (x, y + 1) in cover and x >= ex - 1:
            t = 1  # the lip's underside
        out[(x, y)] = ts[t] + (255,)
    for p in sorted(shade, key=lambda p: (p[1], p[0])):
        out[p] = ts[0] + (255,)
    return out


def horns_px(base, at, length, curl, ts):
    """Two horns rooted on the top of base (a set of places: a hood or a head) by column at[0]: the near one a column in front, the far one 3 back and
    a tone darker, drawn first. Each rises `length` rows, 2 wide for its lower half, curving back (curl back) or up and a little forward
    (up), each row joined to the one below (no gaps), lit on the left and top, its tip pale. {(x, y): colour}."""
    out = {}
    L = max(1, length)
    for side, (rx, dk) in ((0, (at[0] - 3, 1)), (1, (at[0] + 1, 0))):
        col = [q[1] for q in base if q[0] == rx]
        while not col and rx < at[0]:  # the far root steps forward onto the base
            rx += 1
            col = [q[1] for q in base if q[0] == rx]
        if not col:
            continue
        ry = min(col)
        pts, px0 = set(), rx
        for i in range(1, L + 1):
            dx = -((i * i) // (L + 1)) if curl == "back" else (i * i) // (2 * L + 2)
            x, y = rx + dx, ry - i
            for xx in range(min(px0, x), max(px0, x) + 1):
                pts.add((xx, y))
            if i <= (L + 1) // 2:
                pts.add((x + 1, y))
            px0 = x
        tip = (px0, ry - L)
        for (x, y) in sorted(pts, key=lambda p: (p[1], p[0])):
            L_, R_, U_ = (x - 1, y) in pts, (x + 1, y) in pts, (x, y - 1) in pts
            t = 2
            if not L_ or not U_:
                t = 3
            if not R_:
                t = 1
            if (x, y) == tip:
                t = 3
            if y == ry - 1:
                t = 1 if R_ or not L_ else 2  # the root, in the shade of the brow
            out[(x, y)] = ts[max(1, t - dk) if t > 1 else t] + (255,)
    return out


def _fit(head_path):
    import uv
    hs = uv.load(uv.side_of(head_path))
    him = Image.open(uv.path(head_path)).convert("RGBA")
    hp = {(x, y) for y in range(him.height) for x in range(him.width) if him.getpixel((x, y))[3]}
    return hp, tuple(hs.get("joint", (4, 8))), tuple(hs.get("eye_at", (3, 4)))


def hood(cfg, head_path):
    """A raised hood for a robe config, fitted to a head drawing: (Image, sidecar) for the helmet slot (it has a joint: it rides the
    neck as the head does, unseated). covers hair. Horns (cfg horns) come through its crown."""
    cfg = norm(cfg, ROBE)
    pal = robe_pal(dict(cfg, hood="up"))
    hp, joint, eye = _fit(head_path)
    px = hood_px(hp, joint, eye, pal["hood"], cfg)
    comps = {}
    if cfg["horns"] > 0:
        hn = horns_px(set(px), (eye[0], 0), cfg["horns"], cfg["horn_curl"], pal["horn"])
        px.update(hn)
        comps["horn"] = {"material": "horn", "tags": inherit(inherit(cfg["tags"], cfg["hood_tags"]), cfg["horn_tags"]), "own": cfg["horn_tags"]}
    img, (x0, y0) = crop(px)
    mats = ["hood"] + (["horn"] if cfg["horns"] > 0 else [])
    side = {"title": "raised hood %s ??" % (cfg["id"] or sig(cfg)), "ai": True, "slot": "helmet", "kind": "part", "covers": "hair",
            "joint": [joint[0] - x0, joint[1] - y0], "materials": {m: [hexc(c) for c in pal[m]] for m in mats},
            "material_tags": inherit(cfg["tags"], cfg["hood_tags"]), "garb": cfg, "garb_sig": sig(cfg), "garb_head": head_path,
            "_garb": "Util/folk_garb.py hood: the robe's hood, up, fitted to garb_head; it takes the robe's tags, then its own"}
    if comps:
        side["components"] = comps
    return img, side


# ---- circlet: a band round the brow, fitted to the head, a gem at the front, horns ----
def circlet_pal(cfg):
    mats = [("circlet", cfg["color"], "metal")]
    if cfg["gem"]:
        mats.append(("circlet_gem", cfg["gem"], "trim"))
    if cfg["horns"] > 0:
        mats.append(("horn", cfg["horn_color"], "leather"))
    return palette(mats, 1)


def circlet_px(head_px, eye_at, cfg, pal):
    """A circlet on a head drawing: the row two over the eyes across the head and a pixel out either side (over the hair), lit at its
    back end, shadowed at its front, a glint two in from the front; the gem a pixel in from the front with its setting a row up;
    horns rooted behind it. {(x, y): colour}, {component: set of places}."""
    ex, ey = eye_at
    cy = ey - 2
    xs = sorted(p[0] for p in head_px if p[1] == cy)
    out, comp = {}, {"circlet": set(), "gem": set(), "horn": set()}
    if cfg["horns"] > 0:
        base = set(head_px) | {(x, cy) for x in range(xs[0] - 1, xs[-1] + 2)} if xs else set(head_px)
        hn = horns_px(base, (ex, 0), cfg["horns"], cfg["horn_curl"], pal["horn"])
        out.update(hn)
        comp["horn"] = set(hn)
    if not xs:
        return out, comp
    x0, x1 = xs[0] - 1, xs[-1] + 1
    ts = pal["circlet"]
    for x in range(x0, x1 + 1):
        t = 3 if x == x0 else (1 if x == x1 else 2)
        if x == x1 - 2:
            t = 3  # the glint
        out[(x, cy)] = ts[t] + (255,)
        comp["circlet"].add((x, cy))
        comp["horn"].discard((x, cy))
    pk = int(cfg.get("peak", 0))  # a tiara's peak (docs/folk/runtime.md): a raised point over the brow's middle, its gem set in it
    cx = (x0 + x1) // 2
    if pk > 0:
        pts = [((cx - 1, cy - 1), 2), ((cx, cy - 1), 3), ((cx + 1, cy - 1), 1)]
        if pk >= 2:
            pts.append(((cx, cy - 2), 3))
        if pk >= 3:
            pts += [((cx, cy - 3), 3), ((cx - 3, cy - 1), 2), ((cx + 3, cy - 1), 1)]
        for p, t in pts:
            out[p] = ts[t] + (255,)
            comp["circlet"].add(p)
            comp["horn"].discard(p)
    if cfg["gem"]:
        g = pal["circlet_gem"]
        for p, t in ((((cx, cy - 1), 2), ((cx, cy), 3)) if pk > 0 else (((x1 - 1, cy), 2), ((x1 - 1, cy - 1), 3))):
            out[p] = g[t] + (255,)
            comp["gem"].add(p)
            comp["circlet"].discard(p)
            comp["horn"].discard(p)
    return out, comp


def circlet(cfg, head_path):
    """A circlet for a figure's head: (Image, sidecar) for the helmet slot with a joint (unseated, covers none: the hair shows)."""
    cfg = norm(cfg, CIRCLET)
    pal = circlet_pal(cfg)
    hp, joint, eye = _fit(head_path)
    px, comp = circlet_px(hp, eye, cfg, pal)
    img, (x0, y0) = crop(px)
    comps = {}
    for k, m in (("gem", "circlet_gem"), ("horn", "horn")):
        if m in pal:
            comps[k] = {"material": m, "tags": inherit(cfg["tags"], cfg[k + "_tags"]), "own": cfg[k + "_tags"]}
    side = {"title": "circlet %s ??" % (cfg["id"] or sig(cfg)), "ai": True, "slot": "helmet", "kind": "part", "covers": "none",
            "joint": [joint[0] - x0, joint[1] - y0], "materials": {m: [hexc(c) for c in pal[m]] for m in pal},
            "material_tags": list(cfg["tags"]), "components": comps, "garb": cfg, "garb_sig": sig(cfg), "garb_head": head_path,
            "_garb": "Util/folk_garb.py circlet: fitted to garb_head; its gem and horns take its tags, then their own"}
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
            base = HAT if kind == "hat" else (CIRCLET if kind == "hat-circlet" else ROBE)
            if canon(norm(s.get("garb", {}), base)) == canon(cfg) and s.get("garb_head", "") == extra:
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
        for k, m in (("trim", "robe_trim"), ("pattern", "robe_pattern"), ("belt", "robe_belt"), ("stole", "stole"), ("symbol", "symbol"),
                     ("mantle", "mantle")):
            add_tags(m, rc[k + "_tags"])
        if rc["hood"] == "up" and not g.get("hat") and fig.get("head"):
            hp, ok = _target("hat-hood", rc, HATS, fig["head"])
            if not ok:
                himg, hside = hood(rc, fig["head"])
                _save(himg, hside, hp)
            fig["helmet"] = hp
            new["helmet"] = hp
            if rc["horns"] > 0:
                add_tags("horn", rc["horn_tags"])
    if g.get("circlet") and not g.get("hat") and "helmet" not in new and fig.get("head"):
        cc = norm(g["circlet"], CIRCLET)
        p, ok = _target("hat-circlet", cc, HATS, fig["head"])
        if not ok:
            img, side = circlet(cc, fig["head"])
            _save(img, side, p)
        fig["helmet"] = p
        new["helmet"] = p
        add_tags("circlet_gem", cc["gem_tags"])
        if cc["horns"] > 0:
            add_tags("horn", cc["horn_tags"])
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
    if side.get("skirt_cut"):  # a skirt's own cut (folk_armor: a fauld stops above the knee, a tabard tail's sides): rows left out per column
        ctx["skirt_cut"] = [int(c) for c in side["skirt_cut"]]
    g = side.get("garb")
    if isinstance(g, dict) and g.get("hem") == "tattered" and side.get("skirt_tex"):  # a torn hem: each cloth column's torn rows
        ctx["skirt_cut"] = tatters(int(g.get("seed", 1)))  # (HOOKS.md: the skirt leaves them out, so what hangs behind shows)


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
    if cfg["kind"] != "wizard":  # a mitre, a cap or a cowboy hat stands firm: no tip to swing
        return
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
    heads = samples("sample_heads")
    for k, c in samples("robes").items():  # each robe with a raised hood: its hood fitted to the head its sample_heads names
        hc = norm(c, ROBE)
        if hc["hood"] != "up" or k not in heads:
            continue
        img, side = hood(hc, heads[k])
        p = os.path.join(ROOT, HATS, "gen-hat-hood-%s-ai.png" % k)
        _save(img, side, p)
        print("wrote", rel(p))
    for k, c in samples("circlets").items():
        img, side = circlet(norm(c, CIRCLET), heads[k])
        p = os.path.join(ROOT, HATS, "gen-hat-circlet-%s-ai.png" % k)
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
        "element": "arcane", "tags": ["wizard"],
        "garb": {"hat": "classic-blue", "robe": "classic-blue"},
        "_want": {"head": "Assets/uv/parts/folk/smooth-face-ai.png", "hair": "Assets/uv/parts/folk/gen-hair-wizard-gray-ai.png", "beard": "Assets/uv/parts/folk/gen-beard-wizard-gray-ai.png"},
    },
    "h-wizard-fire-ai": {
        "title": "fire wizard ??", "ai": True, "rig": "folk", "style": "steady", "body": "medium", "species": "human",
        "textures": list(BASE), "head": "Assets/uv/parts/folk/brown-hair-face-ai.png",
        "hair": "Assets/uv/parts/folk/brown-hair-hair-ai.png", "eyes": "open", "weapon": "Assets/parts/weapon/staff-nne-ai.png",
        "ramps": {"skin": "#b08a6c", "hair": "#5a3420", "eye": "black", "pants": "umber", "boots": "black", "shirt": "linen"},
        "element": "fire", "tags": ["wizard"],
        "garb": {"hat": "fire", "robe": "fire"},
        "_want": {"hair": "Assets/uv/parts/folk/gen-hair-brunette-wild-ai.png"},
    },
    "j-cleric-sun-ai": {
        "title": "sun cleric ??", "ai": True, "rig": "folk", "style": "steady", "body": "medium", "species": "human",
        "textures": list(BASE), "head": "Assets/uv/parts/folk/smooth-face-ai.png", "eyes": "open", "element": "holy",
        "weapon": "Assets/parts/weapon/staff-nne-ai.png", "tags": ["cleric", "beard"],
        "hair_spec": {"style": "straight", "ramp": "white", "length": "shoulder", "seed": 4},
        "beard_spec": {"length": "short", "ramp": "white"},
        "ramps": {"skin": "#d0a888", "hair": "#e8e8ec", "eye": "black", "pants": "umber", "boots": "brown", "shirt": "linen"},
        "garb": {"hat": "mitre-white-gold", "robe": "cleric-white"},
    },
    "j-cleric-battle-ai": {
        "title": "battle cleric ??", "ai": True, "rig": "folk", "style": "steady", "body": "medium", "species": "human",
        "textures": list(BASE), "head": "Assets/uv/parts/folk/brown-hair-face-ai.png", "eyes": "open", "element": "holy",
        "weapon": "Assets/parts/weapon/warhammer-nne-ai.png", "tags": ["cleric", "beard-short"],
        "beard_spec": {"length": "short", "ramp": "brunette"},
        "ramps": {"skin": "#b08a6c", "hair": "#5a3420", "eye": "black", "pants": "slate", "boots": "black", "shirt": "linen"},
        "garb": {"robe": "cleric-battle"},
    },
    "k-warlock-violet-ai": {
        "title": "violet warlock ??", "ai": True, "rig": "folk", "style": "steady", "body": "medium", "species": "human",
        "textures": list(BASE), "head": "Assets/uv/parts/folk/smooth-face-ai.png", "eyes": "open", "element": "shadow",
        "weapon": "Assets/parts/weapon/staff-nne-ai.png", "tags": ["warlock"],
        "ramps": {"skin": "#c8b8b4", "hair": "#2a2030", "eye": "black", "pants": "slate", "boots": "black", "shirt": "linen"},
        "garb": {"robe": "warlock-violet"},
    },
    "k-warlock-horned-ai": {
        "title": "horned warlock ??", "ai": True, "rig": "folk", "style": "steady", "body": "medium", "species": "human",
        "textures": list(BASE), "head": "Assets/uv/parts/folk/smooth-face-ai.png", "eyes": "open", "element": "curse",
        "weapon": "Assets/parts/weapon/staff-nne-ai.png", "tags": ["warlock"],
        "hair_spec": {"style": "long", "ramp": "black", "seed": 8},
        "ramps": {"skin": "#e4dcd8", "hair": "#1e1a22", "eye": "black", "pants": "slate", "boots": "black", "shirt": "linen"},
        "garb": {"robe": "warlock-horned", "circlet": "iron-horned"},
    },
}


def figure(name):
    """A showcase figure expanded from its garb (the parts it wants once they are made: _want, used when they exist)."""
    from tres import ROOT
    f = json.loads(json.dumps(FIGURES[name]))
    f["garb"] = {k: dict(samples(k + "s")[v]) for k, v in f["garb"].items()}  # the sample configs, written out in the figure (garb hats, robes, circlets)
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


CASTS = {"j-cleric-sun-ai": "invoke_raise", "j-cleric-battle-ai": "invoke_blast", "k-warlock-violet-ai": "invoke_coalesce",
         "k-warlock-horned-ai": "invoke_blast"}


def _row(imgs, scale, gap=2):
    W = sum(i.width + gap for i in imgs) + gap
    H = max(i.height for i in imgs) + 2 * gap
    out = Image.new("RGBA", (W, H), (90, 143, 60, 255))
    x = gap
    for i in imgs:
        out.alpha_composite(i, (x, H - gap - i.height))
        x += i.width + gap
    return out.resize((W * scale, H * scale), Image.NEAREST)


def cmd_shots2(a):
    """Cleric and warlock review images (garb2-*): the new hats, hoods and circlets, the new robes, each figure through idle, walk,
    staff_attack and a cast (8x), and a GIF per figure."""
    import folk
    os.makedirs(SHOTS, exist_ok=True)
    new_hats = [k for k, c in samples("hats").items() if norm(c, HAT)["kind"] != "wizard"]
    _row([hat(norm(samples("hats")[k], HAT))[0] for k in new_hats], 12).save(os.path.join(SHOTS, "garb2-hats.png"))
    heads = samples("sample_heads")
    worn = []
    for k, c in list(samples("robes").items()) + list(samples("circlets").items()):  # each hood and circlet on a figure's head
        f = json.loads(json.dumps(FIGURES["k-warlock-violet-ai"]))
        f["head"] = heads.get(k, f["head"])
        f.pop("weapon", None)
        if k in samples("circlets"):
            f["garb"] = {"robe": dict(samples("robes")["warlock-horned"], hood="none"), "circlet": dict(c)}
            f["hair_spec"] = {"style": "straight", "ramp": "black", "seed": 2}
        elif norm(c, ROBE)["hood"] == "up":
            f["garb"] = {"robe": dict(c)}
        else:
            continue
        ctx = None
        expand(f)
        worn.append(anim_frames(f, ["idle"])[0][0].crop((6, 0, 26, 18)))
    _row(worn, 10).save(os.path.join(SHOTS, "garb2-hoods-circlets.png"))
    rows = []
    for k in [k for k in samples("robes") if k.startswith(("cleric", "warlock"))]:
        f = json.loads(json.dumps(FIGURES["j-cleric-battle-ai"]))
        f["garb"] = {"robe": dict(samples("robes")[k], hood="none" if norm(samples("robes")[k], ROBE)["hood"] == "up" else samples("robes")[k].get("hood", "none"))}
        f.pop("weapon", None)
        rows.append(anim_frames(expand(f), ["idle", "walk"])[0])
    n = max(len(r) for r in rows)
    out = Image.new("RGBA", (n * 32 * 8, len(rows) * 32 * 8), (40, 40, 44, 255))
    for i, r in enumerate(rows):
        out.paste(sheet(r, 8), (0, i * 32 * 8))
    out.save(os.path.join(SHOTS, "garb2-robes.png"))
    A = folk.anims("steady")
    for nme in [n for n in FIGURES if n[0] in "jk"]:
        f = figure(nme)
        names = ["idle", "walk", "staff_attack", CASTS[nme]]
        fr, lab = anim_frames(f, names)
        tag = nme.replace("-ai", "")
        sheet(fr, 8, lab).save(os.path.join(SHOTS, "garb2-%s.png" % tag))
        gif, durs = [], []
        k = 0
        for nm in names:
            m = len(A[nm]["frames"])
            for j in range(m):
                g = Image.new("RGBA", (32, 32), (90, 143, 60, 255))
                g.alpha_composite(fr[k + j])
                gif.append(g.resize((256, 256), Image.NEAREST).convert("P", palette=Image.ADAPTIVE))
                durs.append(1000 // int(A[nm].get("fps", 8)))
            if nm == "idle" or nm == "walk":  # the loops twice
                gif += gif[-m:]
                durs += durs[-m:]
            k += m
        gif[0].save(os.path.join(SHOTS, "garb2-%s.gif" % tag), save_all=True, append_images=gif[1:], duration=durs, loop=0, disposal=2)
        print("wrote", os.path.join(SHOTS, "garb2-%s.png/.gif" % tag))


def main():
    import argparse
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)
    for n in ("samples", "figures", "shots", "shots2"):
        sub.add_parser(n)
    a = ap.parse_args()
    {"samples": cmd_samples, "figures": cmd_figures, "shots": cmd_shots, "shots2": cmd_shots2}[a.cmd](a)


if __name__ == "__main__":
    main()
