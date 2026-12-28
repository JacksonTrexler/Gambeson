#!/usr/bin/env python3
"""Tileforge reference renderer (docs/plans/tileparts.md 2.1, 2.4): tile parts -> pixels. Scripts/Tiles/TileCompose.gd is its
runtime twin, held at 0 px parity by Tests/tilecompose_test.gd against the reference sheets this writes.

  python3 Util/tileforge.py render [terrain ...]     # Tiles/<id>.png (the 1x icon) + Assets/tiles/ref/<id>.png per terrain with art
  python3 Util/tileforge.py check                    # every icon and reference sheet is what the parts draw now; masks seam (exit 1)
  python3 Util/tileforge.py sheet <out.png> [--scale 4]   # contact sheet: masks per edge, each look's 16 transitions, a field, 1x tiles
  python3 Util/tileforge.py field <out.png> [--scale 2]   # a sample map drawn through the dual grid

Data: Assets/tiles/parts/<id>.tres (TilePart), a Terrain's `art` (TileLook, inline), Assets/tiles/tiles.json (+ tiles.d/*.json by
name order) for knobs, Assets/tiles/ramps.json (then Assets/parts/ramps.json) for ramps "family.name". Defaults come from
TilePart.gd / TileLook.gd themselves, so the two sides never disagree on an unset field.

Platform stability: all maths is +, -, *, / on doubles (exact IEEE everywhere) and integer hashes; no trig, no libm, no Python
random. Every noise value that feeds a threshold goes through snap() (1e-6 grid, then 1e-9 toward zero; folk.snap's rule), and
TILE_JITTER=<x> nudges each first: a +-1e-12 run must change no pixel (`check` with the variable set).
"""
import argparse, base64, glob, hashlib, json, math, os, re, sys

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from tres import ROOT, die, read, sections

SNAP = 1e6
INSIDE = 1e-9
JITTER = float(os.environ.get("TILE_JITTER", "0") or 0)
M32 = 0xFFFFFFFF
REF_DIR = "Assets/tiles/ref"


def snap(x):
    q = math.floor((x + JITTER) * SNAP + 0.5) / SNAP
    return q - INSIDE if q > 0 else (q + INSIDE if q < 0 else q)


def h32(*xs):  # FNV-1a over 32-bit words, then a murmur-style finish; TileCompose.h32 is the same, op for op
    h = 2166136261
    for x in xs:
        h = ((h ^ (x & M32)) * 16777619) & M32
    h ^= h >> 15
    h = (h * 0x2C1B3C6D) & M32
    h ^= h >> 12
    h = (h * 0x297A2D39) & M32
    h ^= h >> 15
    return h


def unit(h):
    return h / 4294967296.0


def noise(seed, cells, gx, gy):  # periodic value noise: lattice `cells` wide, gx, gy in lattice units (0..cells), smoothstep blend
    i = int(math.floor(gx))
    j = int(math.floor(gy))
    fx = gx - i
    fy = gy - j
    i0, i1, j0, j1 = i % cells, (i + 1) % cells, j % cells, (j + 1) % cells
    sx = fx * fx * (3.0 - 2.0 * fx)
    sy = fy * fy * (3.0 - 2.0 * fy)
    a = unit(h32(seed, i0, j0))
    b = unit(h32(seed, i1, j0))
    c = unit(h32(seed, i0, j1))
    d = unit(h32(seed, i1, j1))
    return (a * (1.0 - sx) + b * sx) * (1.0 - sy) + (c * (1.0 - sx) + d * sx) * sy


# ---------- data ----------
def _merge(a, b):
    for k, v in b.items():
        a[k] = _merge(a.get(k, {}), v) if isinstance(v, dict) and isinstance(a.get(k), dict) else v
    return a


def knobs():
    d = json.load(open(os.path.join(ROOT, "Assets/tiles/tiles.json")))
    for f in sorted(glob.glob(os.path.join(ROOT, "Assets/tiles/tiles.d/*.json"))):
        _merge(d, json.load(open(f)))
    return d


K = knobs()
T = int(K["tile"])
MACRO = int(K["macro"])


def ramps():
    out = {}
    for f in ("Assets/parts/ramps.json", "Assets/tiles/ramps.json"):  # tile families last, so they win a clash
        for fam, rs in json.load(open(os.path.join(ROOT, f)))["materials"].items():
            for name, tones in rs.items():
                out["%s.%s" % (fam, name)] = [tuple(int(t.lstrip("#")[i:i + 2], 16) for i in (0, 2, 4)) for t in tones]
    return out


RAMPS = ramps()


class Lit:  # a tiny reader for Godot's text values: what .tres files and `@export var x := <value>` hold
    TOK = re.compile(r'\s*(&?"(?:[^"\\]|\\.)*"|-?\d+\.\d*(?:e[-+]?\d+)?|-?\d+(?:e[-+]?\d+)?|[A-Za-z_][\w]*|[\[\](){},:])')

    def __init__(self, s):
        self.t = [m.group(1) for m in self.TOK.finditer(s)]
        self.i = 0

    def peek(self):
        return self.t[self.i] if self.i < len(self.t) else None

    def take(self, want=None):
        tok = self.t[self.i]
        self.i += 1
        if want is not None and tok != want:
            raise ValueError("expected %s, got %s" % (want, tok))
        return tok

    def value(self):
        tok = self.take()
        if tok.startswith('"') or tok.startswith('&"'):
            return json.loads(tok.lstrip("&"))
        if tok == "[":
            out = []
            while self.peek() != "]":
                out.append(self.value())
                if self.peek() == ",":
                    self.take()
            self.take("]")
            return out
        if tok == "{":
            out = {}
            while self.peek() != "}":
                k = self.value()
                self.take(":")
                out[k] = self.value()
                if self.peek() == ",":
                    self.take()
            self.take("}")
            return out
        if tok in ("true", "false"):
            return tok == "true"
        if tok == "null":
            return None
        if re.match(r"-?\d", tok):
            return float(tok) if re.search(r"[.e]", tok) else int(tok)
        if tok in ("Array", "Dictionary") and self.peek() == "[":  # typed: Array[T]([...]), Dictionary[K, V]({...})
            depth = 0
            while True:
                x = self.take()
                depth += x == "["
                depth -= x == "]"
                if depth == 0:
                    break
            self.take("(")
            v = self.value()
            self.take(")")
            return v
        if self.peek() == "(":  # a constructor: Color(...), Vector2i(...), ExtResource("id"), Color8(...)
            self.take("(")
            args = []
            while self.peek() != ")":
                args.append(self.value())
                if self.peek() == ",":
                    self.take()
            self.take(")")
            if tok in ("ExtResource", "SubResource"):
                return (tok, args[0])
            if tok == "Color8":
                return tuple(args) + (255,) * (4 - len(args))
            if tok == "Color":
                return tuple(int(math.floor(c * 255.0 + 0.5)) for c in args) + (255,) * (4 - len(args))
            return tuple(args)
        return tok


def lit(s):
    return Lit(s).value()


def defaults(script):  # @export var x := value / : Type = value, as the class itself sets them
    out = {}
    for name, val in re.findall(r"^@export(?:_\w+\([^)]*\))? var (\w+)\s*(?::[^=\n]*)?:?=\s*(.+?)(?:\s+#.*)?$", read(script), re.M):
        try:
            out[name] = lit(val)
        except (ValueError, IndexError):
            pass
    return out


PART_DEF = defaults("Scripts/Tiles/TilePart.gd")
LOOK_DEF = defaults("Scripts/Tiles/TileLook.gd")


def _props(sec):
    return {k: lit(v) for k, v in sec["props"].items() if k != "script" and k != "metadata/_custom_type_script"}


_PARTS = {}


def _canvas(ref, sub):  # a part's canvas (an embedded Image: RGBA8 `data`) as (width, bytes), or (0, b"") when it has none
    if not isinstance(ref, tuple) or ref[0] != "SubResource" or ref[1] not in sub:
        return 0, b""
    d = lit(sub[ref[1]]["props"]["data"])
    d["format"] == "RGBA8" or die("canvas: format %s (RGBA8 only)" % d["format"])
    return int(d["width"]), base64.b64decode(d["data"][0])


def _refs(p, ext, sub=None):  # a part's texture refs (sprite, sprites) as res:// paths, from its file's ext_resources; its canvas bytes
    p["pixels_w"], p["pixels"] = _canvas(p.get("pixels"), sub or {})
    if isinstance(p.get("sprite"), tuple):
        p["sprite"] = ext[p["sprite"][1]]
    elif not isinstance(p.get("sprite"), str):
        p["sprite"] = ""
    p["sprites"] = [ext[r[1]] if isinstance(r, tuple) else r for r in (p.get("sprites") or [])]
    p["strokes"] = list(p.get("strokes") or [])
    p["offset"] = p["offset"] if isinstance(p.get("offset"), tuple) else (0, 0)
    return p


def token(p):  # TilePart.token(): its id, plus its tune when any differs from the defaults, plus a hash of its canvas
    t = p["id"]
    if not (p["density"] == 0 and p["size"] == 1 and p["shift"] == 0 and p["alpha"] == 1.0 and tuple(p["offset"]) == (0, 0)):
        t = "%s~%d,%d,%d.%d,%d,%d" % (p["id"], p["density"], p["size"], p["offset"][0], p["offset"][1], p["shift"], int(p["alpha"] * 100.0 + 0.5))
    return "%s#%s" % (t, hashlib.md5(p["pixels"].hex().encode()).hexdigest()[:8]) if p.get("pixels") else t


def look_key(parts, edge, ramps):  # TileLook.key()
    return "%s|%s|%s" % (",".join(token(p) for p in parts), edge["id"], ",".join("%s=%s" % (s, ramps[s]) for s in sorted(ramps)))


def weight(p):  # TilePart.weight(): alpha as a blend weight out of 256
    return min(max(int(p["alpha"] * 256.0 + 0.5), 0), 256)


def load_part(path):  # res:// path -> dict of every setting
    if path not in _PARTS:
        secs = sections(read(path.replace("res://", "")))
        ext = {s["attrs"]["id"]: s["attrs"].get("path") for s in secs if s["kind"] == "ext_resource"}
        res = next(s for s in secs if s["kind"] == "resource")
        sub = {s["attrs"]["id"]: s for s in secs if s["kind"] == "sub_resource"}
        p = dict(PART_DEF)
        p.update(_props(res))
        _PARTS[path] = _refs(p, ext, sub)
    return _PARTS[path]


def load_look(terrain_path):  # Terrain/<id>.tres -> its art as a dict (parts resolved), or None
    secs = sections(read(terrain_path))
    ext = {s["attrs"]["id"]: s["attrs"].get("path") for s in secs if s["kind"] == "ext_resource"}
    sub = {s["attrs"]["id"]: s for s in secs if s["kind"] == "sub_resource"}
    res = next(s for s in secs if s["kind"] == "resource")
    if "art" not in res["props"]:
        return None

    def deref(ref):
        kind, rid = ref
        if kind == "ExtResource":
            return load_part(ext[rid])
        p = dict(PART_DEF)
        p.update(_props(sub[rid]))
        return _refs(p, ext, sub)

    art = lit(res["props"]["art"])
    look = dict(LOOK_DEF)
    look.update(_props(sub[art[1]]) if art[0] == "SubResource" else {})
    look["parts"] = [deref(r) for r in look.get("parts", [])]
    look["edge"] = deref(look["edge"]) if look.get("edge") else load_part("res://Assets/tiles/parts/edge_soft.tres")
    look["ramps"] = look.get("ramps") or {}
    look["key"] = look_key(look["parts"], look["edge"], look["ramps"])
    look["terrain"] = os.path.basename(terrain_path)[:-5]
    return look


def looks():
    out = {}
    for p in sorted(glob.glob(os.path.join(ROOT, "Terrain/*.tres"))):
        lk = load_look(os.path.relpath(p, ROOT))
        if lk:
            out[lk["terrain"]] = lk
    return out


def ramp(part, slot, look):
    name = look["ramps"].get(slot, part["slots"].get(slot, ""))
    if name.startswith("#") and len(name) == 7:  # a hex said as a tint (TileOps): a dye, as TileCompose.ramp
        from recolor import dye_ramp
        return dye_ramp(tuple(int(name[i:i + 2], 16) for i in (1, 3, 5)))
    name in RAMPS or die("part %s: slot %s names ramp %r, in no ramps file" % (part["id"], slot, name))
    return RAMPS[name]


# ---------- parts ----------
_MACRO = {}


def macro_tones(g):  # the ground part's periodic macro texture: tone index per px, P x P (P = T * MACRO)
    key = (g["id"], g["noise_seed"], g["scale"], g["octaves"], g["gain"], tuple(g["cuts"]))
    if key in _MACRO:
        return _MACRO[key]
    P = T * MACRO
    out = [[0] * P for _ in range(P)]
    for y in range(P):
        for x in range(P):
            v = 0.0
            amp = 1.0
            tot = 0.0
            cells = g["scale"]
            for o in range(g["octaves"]):
                v += amp * noise(g["noise_seed"] + o * 101, cells, (x + 0.5) * cells / P, (y + 0.5) * cells / P)
                tot += amp
                amp *= g["gain"]
                cells *= 2
            v = snap(v / tot)
            k = 0
            for c in g["cuts"]:
                if v >= c:
                    k += 1
            out[y][x] = k
    _MACRO[key] = out
    return out


_MASKS = {}


def masks(e):  # 16 masks, bits TL=1 TR=2 BL=4 BR=8; px sampled at x / (T - 1) so a mask's edge column IS its neighbour's
    key = (e["id"], e["noise_seed"], e["rough"], e["lumps"], e["min_island"], e["bleed"])
    if key in _MASKS:
        return _MASKS[key]
    out = []
    n = e["lumps"]
    for bits in range(16):
        tl, tr, bl, br = [(bits >> i) & 1 for i in range(4)]
        m = [[0] * T for _ in range(T)]
        for y in range(T):
            v = y / (T - 1)
            for x in range(T):
                u = x / (T - 1)
                f = (tl * (1.0 - u) + tr * u) * (1.0 - v) + (bl * (1.0 - u) + br * u) * v
                f += e["bleed"]
                f += (noise(e["noise_seed"], n, u * n, v * n) - 0.5) * e["rough"] * 2.0
                m[y][x] = 1 if snap(f) >= 0.5 else 0
        out.append(despeckle(m, e["min_island"]))
    _MASKS[key] = out
    return out


def masks_v(e, mv):  # mask variant mv (0: masks()): a second noise inside, weighted by a bump 0 on the border; TileCompose.masks_v
    if mv <= 0:
        return masks(e)
    key = (e["id"], e["noise_seed"], e["rough"], e["lumps"], e["min_island"], e["bleed"], "v", mv)
    if key in _MASKS:
        return _MASKS[key]
    vary = float(K.get("mask_vary", 0.2))
    n = e["lumps"]
    vs = e["noise_seed"] + 7919 * mv
    out = []
    for bits in range(16):
        tl, tr, bl, br = [(bits >> i) & 1 for i in range(4)]
        m = [[0] * T for _ in range(T)]
        for y in range(T):
            v = y / (T - 1)
            for x in range(T):
                u = x / (T - 1)
                f = (tl * (1.0 - u) + tr * u) * (1.0 - v) + (bl * (1.0 - u) + br * u) * v
                f += e["bleed"]
                f += (noise(e["noise_seed"], n, u * n, v * n) - 0.5) * e["rough"] * 2.0
                f += (noise(vs, n, u * n, v * n) - 0.5) * vary * 2.0 * (16.0 * u * (1.0 - u) * v * (1.0 - v))
                m[y][x] = 1 if snap(f) >= 0.5 else 0
        out.append(despeckle(m, max(e["min_island"], int(K.get("mask_min_island", 0)))))
    _MASKS[key] = out
    return out


def square_mask(bits):  # the quadrants of the set corners, whole: a grid edge's own cells, square at the grid line
    h = T // 2
    return [[(bits >> ((1 if x >= h else 0) + (2 if y >= h else 0))) & 1 for x in range(T)] for y in range(T)]


def bleed_bits(present, ck, n):  # corners of looks below present[n] on a ground its grid edge bleeds into; -1: not a grid edge
    e = present[n]["edge"]
    if not e["grid"]:
        return -1
    bb = 0
    for k in range(4):
        if 0 <= ck[k] < n:
            g = next((p for p in present[ck[k]]["parts"] if p["kind"] == "ground"), None)
            if g and g["id"] in e["bleeds"]:
                bb |= 1 << k
    return bb


def look_mask(e, bits, bb, mv):  # its edge's mask, or a grid edge's own quadrants whole plus its rough mask over the corners in bb; TileCompose.look_mask
    if bb < 0:
        return masks_v(e, mv)[bits]
    m = square_mask(bits)
    if bb > 0:
        r, q = masks_v(e, mv)[bits], square_mask(bb)
        m = [[1 if m[y][x] or (r[y][x] and q[y][x]) else 0 for x in range(T)] for y in range(T)]
    return m


def mask_variants():
    return max(1, int(K.get("mask_variants", 1)))


def dress(look, tags):  # the tag dresser (tiles.d/20-dress.json "dress"): TileCompose.dress, op for op
    table = K.get("dress", {})
    have = {t for p in look["parts"] + [look["edge"]] for t in p["tags"]}
    ids = {p["id"] for p in look["parts"]}
    shown = K.get("sigil_shown", {})  # word -> parts that already say it (a board-game tile's own symbol): no sigil over them
    add = []
    for t in tags:
        if t not in table or t in have or any(pid in ids for pid in shown.get(t, [])):
            continue
        for pid in table[t]:
            p = load_part("res://Assets/tiles/parts/%s.tres" % pid)
            if p["id"] not in ids:
                ids.add(p["id"])
                add.append(p)
    if not add:
        return look
    parts = list(look["parts"]) + [p for p in add if p["kind"] != "glow"]
    glows = [p for p in parts if p["kind"] == "glow"]
    parts = [p for p in parts if p["kind"] != "glow"] + glows + [p for p in add if p["kind"] == "glow"]
    d = dict(look)
    d["parts"] = parts
    d["key"] = look_key(parts, look["edge"], look["ramps"])
    return d


def despeckle(m, least):  # flip every 4-connected patch under `least` px that doesn't touch the border (the border is shared)
    seen = [[False] * T for _ in range(T)]
    flips = []
    for y0 in range(T):
        for x0 in range(T):
            if seen[y0][x0]:
                continue
            val = m[y0][x0]
            stack = [(x0, y0)]
            seen[y0][x0] = True
            patch = []
            edge = False
            while stack:
                x, y = stack.pop()
                patch.append((x, y))
                edge = edge or x == 0 or y == 0 or x == T - 1 or y == T - 1
                for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                    if 0 <= nx < T and 0 <= ny < T and not seen[ny][nx] and m[ny][nx] == val:
                        seen[ny][nx] = True
                        stack.append((nx, ny))
            if not edge and len(patch) < least:
                flips += patch
    for x, y in flips:
        m[y][x] ^= 1
    return m


def streak_dir(angle):  # integer steps across streaks: no trig
    return {0: (0, 1), 45: (1, 1), 90: (1, 0), 135: (1, -1)}.get(angle % 180) or die("streak angle %s: a multiple of 45" % angle)


def streaks(tones, part, window, frame, top, lift):  # sheen / liquid: raise tones along diagonal streaks, in world px (periodic)
    dx, dy = streak_dir(part["angle"])
    per = part["period"]
    P = T * MACRO
    shift = frame * per // part["frames"] if part["kind"] == "liquid" else 0
    cells = part["scale"]
    for y in range(T):
        Y = window[1] * T + y
        for x in range(T):
            X = window[0] * T + x
            s = (X * dx + Y * dy + shift) % per
            if s >= part["width"]:
                continue
            gx = ((X + shift) % P + 0.5) * cells / P
            n = snap(noise(part["noise_seed"], cells, gx, (Y + 0.5) * cells / P))
            if n < 1.0 - part["strength"]:
                continue
            k = tones[y][x] + (lift if s == 0 else 1)
            tones[y][x] = k if k < top else top


DECAL = {  # generator -> [(dx, dy, tone)]: tone indexes the decal's own ramp (0 darkest)
    "dot": [(0, 0, 2), (1, 0, 3), (0, 1, 2), (1, 1, 1), (0, 2, 0), (1, 2, 0)],
    "tuft": [(0, 0, 3), (-1, 1, 2), (1, 1, 2), (0, 1, 2), (-2, 0, 3), (2, 0, 3), (0, 2, 1)],
    "crack": [(0, 0, 0), (1, 1, 0), (2, 1, 0), (3, 2, 0), (1, 0, 2), (3, 1, 2)],
    "flake": [(1, 0, 2), (0, 1, 2), (1, 1, 3), (2, 1, 2), (1, 2, 2), (3, 3, 1), (-1, -1, 1)],  # frost: a small rime star (wt2-dress)
    # wt2b-art (dx -2..3, dy -3..5 keep every mark inside the tile)
    "blade": [(0, -3, 3), (0, -2, 3), (0, -1, 2), (0, 0, 2), (0, 1, 2), (0, 2, 1), (0, 3, 1), (-1, -1, 3), (-1, 0, 2), (-2, -2, 3),
              (-1, 2, 1), (1, 0, 3), (1, 1, 2), (2, -1, 3), (1, 3, 1), (-1, 3, 0), (1, 4, 0), (0, 4, 0)],  # tall grass: three leaning blades
    "reed": [(0, -3, 0), (0, -2, 0), (0, -1, 2), (0, 0, 2), (0, 1, 1), (0, 2, 1), (0, 3, 1), (2, -2, 0), (2, -1, 0), (2, 0, 3),
             (2, 1, 2), (2, 2, 1), (2, 3, 1), (1, 4, 1), (-1, 1, 3), (-1, 2, 2), (-2, 0, 3), (3, 4, 1)],  # two stalks with dark heads, a leaf
    "leaf": [(1, -1, 2), (0, 0, 2), (1, 0, 3), (2, 0, 2), (0, 1, 3), (1, 1, 2), (2, 1, 1), (-1, 1, 2), (0, 2, 1), (1, 2, 0)],  # a fallen leaf
    "thorn": [(-2, 0, 0), (-1, 0, 1), (0, 1, 1), (1, 1, 0), (2, 2, 1), (3, 2, 0), (0, -1, 0), (1, -2, 1), (1, -3, 0), (0, 2, 0),
              (-1, 3, 1), (-2, 4, 0), (-1, -1, 3), (2, 1, 3), (0, 3, 3), (1, -1, 2)],  # a tangle of stems, pale thorns
    "star": [(0, 0, 3), (1, 0, 2), (-1, 0, 2), (0, 1, 2), (0, -1, 2), (2, 0, 1), (-2, 0, 1), (0, 2, 1), (0, -2, 1)],  # a four-point sparkle
    "pin": [(0, 0, 2)],  # wt9-starsky: one px, a faint star (a shape no wider than a px scatters over the whole tile)
    "glint": [(0, 0, 3), (-1, -1, 1), (1, -1, 1), (-1, 1, 1), (1, 1, 1)],  # a star that twinkles: a diagonal cross, never a plus (the heal sigil's shape)
    "bubble": [(0, -1, 3), (1, -1, 3), (-1, 0, 3), (2, 0, 1), (-1, 1, 2), (2, 1, 0), (0, 2, 1), (1, 2, 0)],  # a ring lit top-left
}


def mark(px, x, y, c, w, s):  # TileCompose._mark: one mark px at weight w (256: set) as an s x s block, off the tile skipped
    for by in range(s):
        for bx in range(s):
            X, Y = x + bx, y + by
            if 0 <= X < T and 0 <= Y < T:
                px[Y][X] = c[:3] + (255,) if w >= 256 else blend(px[Y][X], c, w)


_SPRITES = {}


def sprite_cells(path, n):  # TileCompose.sprite_cells: a sprite as [dx, dy, tone] from its centre, tone by luma into n tones, alpha < 128 clear
    if (path, n) not in _SPRITES:
        im = Image.open(os.path.join(ROOT, path.replace("res://", ""))).convert("RGBA")
        w, h = im.size
        d = list(im.getdata())
        _SPRITES[(path, n)] = [(x - w // 2, y - h // 2, (r * 299 + g * 587 + b * 114) * n // 256000)
                               for y in range(h) for x in range(w) for r, g, b, a in [d[y * w + x]] if a >= 128]
    return _SPRITES[(path, n)]


def decals(px, part, look, window, variant, frame=0):  # in its own (first) slot's ramp, so a look's "ground" tint leaves pebbles grey; density 0: one at the centre
    part["slots"] or die("decal %s: no slot" % part["id"])
    r = ramp(part, next(iter(part["slots"])), look)
    top = len(r) - 1
    part["sprites"] or part["generator"] in DECAL or die("decal %s: generator %r (%s)" % (part["id"], part["generator"], ", ".join(DECAL)))
    w = window[0] + window[1] * MACRO
    n = 1 if part["density"] <= 0 else h32(part["noise_seed"], variant, w, 0) % (part["density"] + 1)
    s = min(max(part["size"], 1), 3)
    wt = weight(part)
    pf = max(1, part["pulse_frames"])
    for k in range(n):
        h = h32(part["noise_seed"], variant, w, k + 1)
        shape = sprite_cells(part["sprites"][h % len(part["sprites"])], len(r)) if part["sprites"] else DECAL[part["generator"]]
        ext = max([max(abs(dx), abs(dy)) for dx, dy, _ in shape] + [0])  # how far the shape reaches: under 2 scatters nearer the tile's edge
        m = 3 if ext >= 2 else 1 + ext * s
        ox = 3 + h % (T - 8) if ext >= 2 else m + h % (T - 2 * m)
        oy = 3 + (h >> 8) % (T - 8) if ext >= 2 else m + (h >> 8) % (T - 2 * m)
        flip = (h >> 16) & 1
        if part["density"] <= 0:
            ox, oy, flip = T // 2, T // 2, 0
        ox += part["offset"][0]
        oy += part["offset"][1]
        tw = 0  # a twinkler's tone this frame: -1, 0, +1, 0 round its loop, at the mark's own phase
        if k < part["twinkle"] and pf > 1:
            t = (frame + (h >> 20)) % pf
            tw = min(t, pf - t) - 1
        for dx, dy, tone in shape:
            x = ox + (-dx if flip else dx) * s + (3 if flip and ext >= 2 else 0)
            mark(px, x, oy + dy * s, r[min(max(tone + part["shift"] + tw, 0), top)], wt, s)


def canvas(px, part, look):  # TileCompose.canvas: the part's canvas px (alpha 128+) in its first slot's ramp by luma, + offset, shifted, at its alpha
    if not part["pixels"]:
        return
    part["slots"] or die("drawn %s: no slot" % part["id"])
    r = ramp(part, next(iter(part["slots"])), look)
    top = len(r) - 1
    w = part["pixels_w"]
    d = part["pixels"]
    wt = weight(part)
    for i in range(len(d) // 4):
        if d[i * 4 + 3] >= 128:
            tone = (d[i * 4] * 299 + d[i * 4 + 1] * 587 + d[i * 4 + 2] * 114) * len(r) // 256000
            mark(px, i % w + part["offset"][0], i // w + part["offset"][1], r[min(max(tone + part["shift"], 0), top)], wt, 1)


def strokes(px, part, look, window, variant):  # TileCompose.strokes: polylines "tone x,y x,y ..." (+ offset), a pen `size` wide; density n: n of them by hash
    n = len(part["strokes"])
    if not n:
        return
    part["slots"] or die("drawn %s: no slot" % part["id"])
    r = ramp(part, next(iter(part["slots"])), look)
    top = len(r) - 1
    w = window[0] + window[1] * MACRO
    count = n if part["density"] <= 0 else min(part["density"], n)
    start = 0 if part["density"] <= 0 else h32(part["noise_seed"], variant, w, 200) % n
    s = min(max(part["size"], 1), 3)
    wt = weight(part)
    for j in range(count):
        ws = part["strokes"][(start + j) % n].split()
        c = r[min(max(int(ws[0]) + part["shift"], 0), top)]
        pts = [(int(q.split(",")[0]) + part["offset"][0], int(q.split(",")[1]) + part["offset"][1]) for q in ws[1:]]
        if len(pts) == 1:
            mark(px, pts[0][0] - (s - 1) // 2, pts[0][1] - (s - 1) // 2, c, wt, s)
        for q in range(1, len(pts)):
            line(px, pts[q - 1], pts[q], c, wt, s)


def line(px, a, b, c, wt, s):  # Bresenham, both ends drawn (TileCompose._line)
    dx, dy = abs(b[0] - a[0]), -abs(b[1] - a[1])
    sx, sy = (1 if a[0] < b[0] else -1), (1 if a[1] < b[1] else -1)
    err = dx + dy
    x, y = a
    while True:
        mark(px, x - (s - 1) // 2, y - (s - 1) // 2, c, wt, s)
        if x == b[0] and y == b[1]:
            break
        e2 = 2 * err
        if e2 >= dy:
            err += dy
            x += sx
        if e2 <= dx:
            err += dx
            y += sy


def blend(c, g, w):
    return tuple((c[i] * (256 - w) + g[i] * w) >> 8 for i in range(3)) + (255,)


def glow(px, part, window, variant, frame):
    col = part["colour"]
    pf = max(1, part["pulse_frames"])
    f = frame % pf
    w = 48 + 32 * part["glow_level"] + 24 * min(f, pf - f)
    w = 256 if w > 256 else w
    wi = window[0] + window[1] * MACRO
    wash = 24 * part["glow_level"] + (w - 48 - 32 * part["glow_level"]) // 6  # the whole tile a touch lighter, so it reads at 1x
    for y in range(T):
        for x in range(T):
            px[y][x] = blend(px[y][x], col, wash)
    for k in range(2 * part["glow_level"]):
        h = h32(part["noise_seed"], variant, wi, 100 + k)
        x = 2 + h % (T - 4)
        y = 2 + (h >> 8) % (T - 4)
        glow_halo(px, x, y, col, w)


def glow_halo(px, x, y, col, w):  # one speck's halo (it has to read at 1x): a diamond four px out, each ring weaker (4/5 down to 1/5 of w), the speck brightest
    for dy in range(-4, 5):
        for dx in range(-4, 5):
            d = abs(dx) + abs(dy)
            if d == 0 or d > 4 or not (0 <= x + dx < T and 0 <= y + dy < T):
                continue
            px[y + dy][x + dx] = blend(px[y + dy][x + dx], col, w * (5 - d) // 5)
    px[y][x] = blend(px[y][x], col, min(w + 64, 256))


# ---------- compose ----------
def win_of(look, window):  # variation < 16 folds the macro windows onto fewer
    i = (window[0] % MACRO + (window[1] % MACRO) * MACRO) % max(1, min(look["variation"], MACRO * MACRO))
    return (i % MACRO, i // MACRO)


def look_frames(look):  # TileCompose.frames: frames in the look's loop (1: still); a liquid's, a glow's pulse, a twinkling decal's
    return max([p["frames"] for p in look["parts"] if p["kind"] == "liquid"] +
               [p["pulse_frames"] for p in look["parts"] if p["kind"] == "glow" or p["kind"] == "decal" and p["twinkle"] > 0] + [1])


def full(look, window=(0, 0), variant=0, frame=0):  # one look over a whole tile -> rows of RGBA
    window = win_of(look, window)
    g = next((p for p in look["parts"] if p["kind"] == "ground"), None) or die("look %s: no ground part" % look["key"])
    r = ramp(g, "ground", look)
    mt = macro_tones(g)
    tones = [[mt[window[1] * T + y][window[0] * T + x] for x in range(T)] for y in range(T)]
    top = len(r) - 1
    for p in look["parts"]:
        if p["kind"] in ("sheen", "liquid"):
            streaks(tones, p, window, frame, top, 2 if p["kind"] == "liquid" else 1)
    sh = g["shift"]
    px = [[r[min(max(k + sh, 0), top)] + (255,) for k in row] for row in tones]
    for p in look["parts"]:
        if p["kind"] == "decal":
            decals(px, p, look, window, variant, frame)
        elif p["kind"] == "drawn":
            canvas(px, p, look)
            strokes(px, p, look, window, variant)
        elif p["kind"] == "glow":
            glow(px, p, window, variant, frame)
    return px


def prop_cells(part, look):  # TileCompose.prop_cells: [dx, dy, rgba] from its centre: tiles.json "props" rows or its sprite by luma; size blocks, tones shifted
    part["slots"] or die("prop %s: no slot" % part["id"])
    r = ramp(part, next(iter(part["slots"])), look)
    top = len(r) - 1
    if part["sprite"]:
        cells = sprite_cells(part["sprite"], len(r))
    else:
        rows = K.get("props", {}).get(part["pattern"]) or die("prop %s: pattern %r not in tiles.json props" % (part["id"], part["pattern"]))
        W, H = max(len(row) for row in rows), len(rows)
        cells = [(x - W // 2, y - H // 2, int(ch)) for y, row in enumerate(rows) for x, ch in enumerate(row) if ch in "0123"]
    s = min(max(part["size"], 1), 3)
    return [(dx * s + bx, dy * s + by, r[min(max(t + part["shift"], 0), top)] + (255,)) for dx, dy, t in cells for by in range(s) for bx in range(s)]


def prop_px(part, look, k, variant, window=(0, 0)):  # TileCompose.prop_px: a prop's px in corner k's quarter; density 0 centred on its world cell, n: copies by hash inside it
    h = T // 2
    x0, y0 = (k & 1) * h, (k >> 1) * h
    cells = prop_cells(part, look)
    if part["density"] <= 0:
        cx, cy = (k & 1) * T + part["offset"][0], (k >> 1) * T + part["offset"][1]
        return [(cx + dx, cy + dy, c) for dx, dy, c in cells if x0 <= cx + dx < x0 + h and y0 <= cy + dy < y0 + h]
    if not cells:
        return []
    lo = (min(c[0] for c in cells), min(c[1] for c in cells))
    hi = (max(c[0] for c in cells), max(c[1] for c in cells))
    room = (h - (hi[0] - lo[0] + 1), h - (hi[1] - lo[1] + 1))
    if room[0] < 0 or room[1] < 0:
        return []
    out = []
    at = (window[0] % MACRO + (window[1] % MACRO) * MACRO) * 4 + k
    skip = int(K.get("prop_skip", 0))
    for i in range(max(0, h32(part["noise_seed"], variant, at, 0) % (part["density"] + 1 + skip) - skip)):
        hh = h32(part["noise_seed"], variant, at, i + 1)
        px0 = x0 - lo[0] + hh % (room[0] + 1)
        py0 = y0 - lo[1] + (hh >> 8) % (room[1] + 1)
        out += [(px0 + dx, py0 + dy, c) for dx, dy, c in cells]
    return out


def props(px, corners, variant=0, pre=None, window=(0, 0)):  # each corner's props in its own quarter (never past it), blended at alpha against `pre` (the tile before marks)
    pre = pre or [row[:] for row in px]
    for k, lk in enumerate(corners):
        if not lk:
            continue
        for p in lk["parts"]:
            if p["kind"] == "prop":
                wt = weight(p)
                for x, y, c in prop_px(p, lk, k, variant, window):
                    px[y][x] = c if wt >= 256 else blend(pre[y][x], c, wt)


def icon(look):  # its 1x tile (Terrain.look): the full tile at window 0 with its props, each quarter of the cell as its display tile draws it at variant 0
    px = [row[:] for row in full(look)]
    src = [row[:] for row in px]
    for k in range(4):
        ox, oy = T // 2 - (k & 1) * T, T // 2 - (k >> 1) * T
        for p in look["parts"]:
            if p["kind"] == "prop":
                wt = weight(p)
                for x, y, c in prop_px(p, look, k, 0):
                    px[y + oy][x + ox] = c if wt >= 256 else blend(src[y + oy][x + ox], c, wt)
    return px


def halo(px, owner, present):  # a look whose edge has a halo glows on its own px touching a higher look's (8 neighbours, clamped: seamless)
    src = [row[:] for row in px]
    for y in range(T):
        for x in range(T):
            o = owner[y][x]
            if o < 0 or not present[o]["edge"]["halo"]:
                continue
            e = present[o]["edge"]
            if any(owner[min(max(y + dy, 0), T - 1)][min(max(x + dx, 0), T - 1)] > o for dy in (-1, 0, 1) for dx in (-1, 0, 1)):
                px[y][x] = blend(src[y][x], e["colour"], e["halo"])


def order_key(look):
    return (look["priority"], look["key"])


def compose(corners, window=(0, 0), variant=0, heights=0, frame=0, mv=0):  # dual-grid display tile; corners TL, TR, BL, BR (None: nothing)
    present = sorted({lk["key"]: lk for lk in corners if lk}.values(), key=order_key)
    out = [[(0, 0, 0, 0)] * T for _ in range(T)]
    owner = [[-1] * T for _ in range(T)]
    ck = [next(i for i, p in enumerate(present) if p["key"] == c["key"]) if c else -1 for c in corners]
    for n, lk in enumerate(present):
        bits = 15 if n == 0 else sum(1 << k for k in range(4) if corners[k] and order_key(corners[k]) >= order_key(lk))
        src = full(lk, window, variant, frame)
        m = masks_v(lk["edge"], mv)[bits] if n == 0 else look_mask(lk["edge"], bits, bleed_bits(present, ck, n), mv)
        for y in range(T):
            for x in range(T):
                if m[y][x]:
                    out[y][x] = src[y][x]
                    owner[y][x] = n
    pre = [row[:] for row in out]
    if any(lk["edge"]["halo"] for lk in present[:-1]):
        halo(out, owner, present)
    props(out, corners, variant, pre, window)
    if present and heights not in (0, 15):
        top = present[-1]
        cliff(out, top["edge"], next((p for p in top["parts"] if p["kind"] == "cliff"), PART_DEF), heights, mv)
    return out


def cliff(px, edge, c, hb, mv=0):  # a lit rim on the high side, a shadow on the low side below the drop (the prototype's, top-down)
    hm = masks_v(edge, mv)[hb]
    rim, sh, face = c["rim"], c["shadow"], c["face"]
    src = [row[:] for row in px]
    for y in range(T):
        for x in range(T):
            r, g, b, a = src[y][x]
            if hm[y][x] and (y + 1 < T and not hm[y + 1][x] or x + 1 < T and not hm[y][x + 1]):
                px[y][x] = (min(r + rim, 255), min(g + rim, 255), min(b + rim, 255), a)
            elif not hm[y][x] and any(y - d >= 0 and hm[y - d][x] for d in range(1, face + 2)):
                px[y][x] = (int(r * sh), int(g * sh), int(b * sh), a)


def image(px):
    im = Image.new("RGBA", (len(px[0]), len(px)))
    im.putdata([c for row in px for c in row])
    return im


# ---------- reference sheets ----------
def ref_sheet(look, base):  # 4x4 full windows | 16 transitions over base (bits = index) | 16 height masks | animation frames
    frames = look_frames(look)
    W = MACRO * T
    sheet = Image.new("RGBA", (3 * W + frames * T, W))
    for i in range(16):
        w = (i % 4, i // 4)
        sheet.paste(image(full(look, w, i)), (w[0] * T, w[1] * T))
        sheet.paste(image(compose([look if i >> k & 1 else base for k in range(4)], w, i)), (W + w[0] * T, w[1] * T))
        sheet.paste(image(compose([look] * 4, w, i, heights=i)), (2 * W + w[0] * T, w[1] * T))
    for f in range(frames):
        sheet.paste(image(full(look, (0, 0), 0, f)), (3 * W + f * T, 0))
    return sheet


def masks_sheet():  # every edge part's 16 masks per variant (rows), white inside: Assets/tiles/ref/_masks.png
    edges = [load_part("res://" + os.path.relpath(p, ROOT)) for p in sorted(glob.glob(os.path.join(ROOT, "Assets/tiles/parts/*.tres")))]
    edges = [e for e in edges if e["kind"] == "edge"]
    V = mask_variants()
    sh = Image.new("RGBA", (16 * T, len(edges) * V * T))
    for i, e in enumerate(edges):
        for v in range(V):
            for b, m in enumerate(masks_v(e, v)):
                sh.paste(image([[(255, 255, 255, 255) if q else (0, 0, 0, 255) for q in row] for row in m]), (b * T, (i * V + v) * T))
    return sh


DRESS_BASE = "grass"


def dress_sheet(L):  # the dresser on grass, one row per dressed tag: its frames (Assets/tiles/ref/_dress.png); TileCompose.dress
    base = L.get(DRESS_BASE)
    tags = sorted(K.get("dress", {}))
    rows = []
    for t in tags:
        d = dress(base, [t])
        n = look_frames(d)
        rows.append([image(full(d, (1, 2), 1, f)) for f in range(n)])
    W = max([len(r) for r in rows] + [1])
    sh = Image.new("RGBA", (W * T, max(len(rows), 1) * T))
    for j, r in enumerate(rows):
        for f, im in enumerate(r):
            sh.paste(im, (f * T, j * T))
    return sh


def base_for(lk, all_looks):  # what a look's transitions sit over in its sheet: grass, or water for grass itself
    return all_looks.get("water" if lk["terrain"] == "grass" else "grass") or lk


def glow_probe(L):  # no shipped look glows: a loam look with Glow at levels 1-3 (frames 0-2, then level 1 over grass at bits 5) is the reference for the glow draw
    look = dict(LOOK_DEF)
    look["edge"] = load_part("res://Assets/tiles/parts/edge_soft.tres")
    look["ramps"] = {}
    sheet = Image.new("RGBA", (10 * T, T))
    for lv in (1, 2, 3):
        g = dict(load_part("res://Assets/tiles/parts/glow.tres"))
        g["glow_level"] = lv
        look["parts"] = [load_part("res://Assets/tiles/parts/loam.tres"), g]
        look["key"] = "glow_probe"
        for f in range(3):
            sheet.paste(image(full(look, (0, 0), 0, f)), (((lv - 1) * 3 + f) * T, 0))
        if lv == 1:
            sheet.paste(image(compose([look if 5 >> k & 1 else L["grass"] for k in range(4)], (0, 0), 0)), (9 * T, 0))
    return sheet


# The part tunes (wt7-tileparts): shipped parts with their sliders moved, one row each, over loam (Tests/tilecompose_test.gd builds the same rows):
# [part id, {field: value}]; a "ground" row tunes loam itself. Columns: full tile (window 1,2, variant 1), the four corners its own, its icon.
PROBE = [
    ("pebbles", {"density": 0, "offset": (3, -4), "size": 2, "shift": 1}),
    ("cracks", {"alpha": 0.5, "size": 3}),
    ("foam", {"density": 0, "size": 2, "shift": -1, "offset": (1, 1)}),
    ("lilypads", {"density": 3, "size": 2, "alpha": 0.6}),
    ("riverstones", {"density": 0, "shift": -1}),
    ("lilypads", {"sprite": "res://Assets/tiles/sprites/riverstone.png", "pattern": "", "density": 0, "size": 3}),
    ("loam", {"shift": -1}),
    ("foam", {"pixels": "canvas", "offset": (2, -3), "shift": -1, "alpha": 0.8}),
]


def canvas_probe():  # the probe's canvas, bytes (Tests/tilecompose_test.gd builds the same formula): diagonal bars, tone by x, one half-clear px, one clear
    out = bytearray()
    for y in range(T):
        for x in range(T):
            on = (x * 3 + y * 5) % 11 < 4
            g = (x * 8 + y * 3) % 256
            out += bytes((g, g, g, 255 if on and (x + y) % 9 else (100 if on else 0)))
    return bytes(out)


def probe_look(row):
    pid, tune = row
    p = dict(load_part("res://Assets/tiles/parts/%s.tres" % pid))
    p.update(tune)
    if p.get("pixels") == "canvas":
        p["pixels"], p["pixels_w"] = canvas_probe(), T
    look = dict(LOOK_DEF)
    look["edge"] = load_part("res://Assets/tiles/parts/edge_soft.tres")
    look["ramps"] = {}
    look["parts"] = [p] if p["kind"] == "ground" else [load_part("res://Assets/tiles/parts/loam.tres"), p]
    look["key"] = look_key(look["parts"], look["edge"], look["ramps"])
    return look


def parts_probe():
    sheet = Image.new("RGBA", (3 * T, len(PROBE) * T))
    for j, row in enumerate(PROBE):
        lk = probe_look(row)
        sheet.paste(image(full(lk, (1, 2), 1)), (0, j * T))
        sheet.paste(image(compose([lk] * 4, (1, 2), 1)), (T, j * T))
        sheet.paste(image(icon(lk)), (2 * T, j * T))
    return sheet


def render(only=()):
    L = looks()
    os.makedirs(os.path.join(ROOT, REF_DIR), exist_ok=True)
    if not only or "glow" in only:
        glow_probe(L).save(os.path.join(ROOT, REF_DIR, "glow.png"))
        print("wrote %s/glow.png" % REF_DIR)
    if not only or "parts" in only:
        parts_probe().save(os.path.join(ROOT, REF_DIR, "parts.png"))
        print("wrote %s/parts.png" % REF_DIR)
    for tid, lk in L.items():
        if only and tid not in only:
            continue
        image(icon(lk)).save(os.path.join(ROOT, "Tiles/%s.png" % tid))
        ref_sheet(lk, base_for(lk, L)).save(os.path.join(ROOT, REF_DIR, "%s.png" % tid))
        print("wrote Tiles/%s.png, %s/%s.png" % (tid, REF_DIR, tid))
    if not only:
        masks_sheet().save(os.path.join(ROOT, REF_DIR, "_masks.png"))
        dress_sheet(L).save(os.path.join(ROOT, REF_DIR, "_dress.png"))
        print("wrote %s/_masks.png, %s/_dress.png" % (REF_DIR, REF_DIR))
    return 0


def seam_steps(ms):  # compatible neighbours (shared corners equal) whose shared edge px differ
    bad = 0
    for a in range(16):
        for b in range(16):
            if (a >> 1 & 1) == (b & 1) and (a >> 3 & 1) == (b >> 2 & 1):  # a's right corners are b's left
                bad += sum(ms[a][y][T - 1] != ms[b][y][0] for y in range(T))
            if (a >> 2 & 1) == (b & 1) and (a >> 3 & 1) == (b >> 1 & 1):  # a's bottom corners are b's top
                bad += sum(ms[a][T - 1][x] != ms[b][0][x] for x in range(T))
    return bad


def same(a, b):
    return a.size == b.size and list(a.convert("RGBA").getdata()) == list(b.convert("RGBA").getdata())


def check(quiet=False):
    problems = []
    L = looks()
    for tid, lk in L.items():
        grounds = [p for p in lk["parts"] if p["kind"] == "ground"]
        if len(grounds) != 1:
            problems.append("Terrain/%s.tres: art has %d ground parts (exactly one)" % (tid, len(grounds)))
            continue
        if lk["edge"]["kind"] != "edge":
            problems.append("Terrain/%s.tres: art's edge %s is a %s part" % (tid, lk["edge"]["id"], lk["edge"]["kind"]))
        for p in lk["parts"]:
            (p["kind"] in ("ground", "edge", "decal", "sheen", "glow", "liquid") or p["kind"] == "prop" and (p["pattern"] or p["sprite"])
             or p["kind"] == "drawn" and (p["strokes"] or p["pixels"])) or problems.append(
                "Terrain/%s.tres: part %s: kind %s isn't drawn by the reference yet" % (tid, p["id"], p["kind"]))
        try:
            icon_ok = same(Image.open(os.path.join(ROOT, "Tiles/%s.png" % tid)), image(icon(lk)))
            ref_ok = same(Image.open(os.path.join(ROOT, REF_DIR, "%s.png" % tid)), ref_sheet(lk, base_for(lk, L)))
        except FileNotFoundError as e:
            problems.append("Terrain/%s.tres: %s missing (python3 Util/tileforge.py render %s)" % (tid, os.path.relpath(e.filename, ROOT), tid))
            continue
        icon_ok or problems.append("Tiles/%s.png: not what its art draws (python3 Util/tileforge.py render %s)" % (tid, tid))
        ref_ok or problems.append("%s/%s.png: stale (python3 Util/tileforge.py render %s)" % (REF_DIR, tid, tid))
    for name, make in (("_masks", masks_sheet), ("_dress", lambda: dress_sheet(L)), ("parts", parts_probe)):
        f = os.path.join(ROOT, REF_DIR, name + ".png")
        if not os.path.exists(f) or not same(Image.open(f), make()):
            problems.append("%s/%s.png: stale (python3 Util/tileforge.py render)" % (REF_DIR, name))
    for t, pids in K.get("dress", {}).items():
        for pid in pids:
            os.path.exists(os.path.join(ROOT, "Assets/tiles/parts/%s.tres" % pid)) or problems.append(
                "tiles.d dress: %s -> part %s has no Assets/tiles/parts file" % (t, pid))
    for p in sorted(glob.glob(os.path.join(ROOT, "Assets/tiles/parts/*.tres"))):
        part = load_part("res://" + os.path.relpath(p, ROOT))
        part["id"] == os.path.basename(p)[:-5] or problems.append("%s: id %r isn't its file name" % (os.path.relpath(p, ROOT), part["id"]))
        part["kind"] in PART_KINDS or problems.append("%s: kind %r (%s)" % (os.path.relpath(p, ROOT), part["kind"], ", ".join(PART_KINDS)))
        for slot in part["slots"]:
            part["slots"][slot] in RAMPS or problems.append("%s: slot %s ramp %r in no ramps file" % (os.path.relpath(p, ROOT), slot, part["slots"][slot]))
        if part["kind"] == "edge":
            n = seam_steps(masks(part))
            n == 0 or problems.append("%s: masks step at %d shared edge px (want 0)" % (os.path.relpath(p, ROOT), n))
            for v in range(1, mask_variants()):  # a variant's border is variant 0's: any two meet with no step
                ms0, mv = masks(part), masks_v(part, v)
                n = sum(ms0[b][y][x] != mv[b][y][x] for b in range(16) for y in range(T) for x in range(T) if x in (0, T - 1) or y in (0, T - 1))
                n == 0 or problems.append("%s: mask variant %d differs from variant 0 at %d border px (want 0)" % (os.path.relpath(p, ROOT), v, n))
    for p in problems:
        print(p)
    if not quiet:
        print("tileforge check: %s (%d looks)" % ("%d problem(s)" % len(problems) if problems else "ok", len(L)))
    return 1 if problems else 0


PART_KINDS = ("ground", "edge", "decal", "prop", "sheen", "glow", "liquid", "cliff", "drawn")


# ---------- sheets for eyes ----------
def field_map():  # a sample field: grass, a rough path, a pond ringed by shallows, stone and wet rock outcrops, heights on stone
    W, H = 18, 12
    g = [["grass"] * W for _ in range(H)]
    h = [[0] * W for _ in range(H)]
    for y in range(H):
        for x in range(W):
            d = (x - 4) ** 2 + (y - 7) ** 2
            if d < 6:
                g[y][x] = "water"
            elif d < 12:
                g[y][x] = "shallows"
            elif abs(y - (x * 0.45 + 1)) < 0.8:
                g[y][x] = "rough"
            elif (x - 13) ** 2 * 0.6 + (y - 3) ** 2 < 6:
                g[y][x] = "stone"
                h[y][x] = 1
            elif (x - 14) ** 2 + (y - 9) ** 2 < 4:
                g[y][x] = "wet_rock"
    return g, h


def draw_field(L, g, h):
    H, W = len(g), len(g[0])
    out = Image.new("RGBA", ((W + 1) * T, (H + 1) * T))
    at = lambda grid, x, y: grid[min(max(y, 0), H - 1)][min(max(x, 0), W - 1)]
    for j in range(H + 1):
        for i in range(W + 1):
            cs = [(i - 1, j - 1), (i, j - 1), (i - 1, j), (i, j)]
            ters = [L.get(at(g, x, y)) or L["grass"] for x, y in cs]
            hs = [at(h, x, y) for x, y in cs]
            hb = sum(1 << k for k in range(4) if hs[k] > min(hs))
            variant = h32(7, i, j) % 16
            out.paste(image(compose(ters, (i % MACRO, j % MACRO), variant, hb)), (i * T, j * T))
    return out.crop((T // 2, T // 2, W * T + T // 2, H * T + T // 2))


def sheet(out, scale):
    L = looks()
    edges = sorted({p for p in glob.glob(os.path.join(ROOT, "Assets/tiles/parts/*.tres"))})
    edges = [load_part("res://" + os.path.relpath(p, ROOT)) for p in edges]
    edges = [e for e in edges if e["kind"] == "edge"]
    rows = []
    for e in edges:  # the 16 masks of each edge profile
        r = Image.new("RGBA", (16 * (T + 2), T), (40, 40, 40, 255))
        for b, m in enumerate(masks(e)):
            r.paste(image([[(230, 210, 170, 255) if v else (70, 100, 60, 255) for v in row] for row in m]), (b * (T + 2), 0))
        rows.append(r)
    for tid, lk in L.items():  # each look: its 16 transitions over its base, its 4x4 windows, its 1x icon
        ref = ref_sheet(lk, base_for(lk, L))
        r = Image.new("RGBA", (ref.width + 2 * T, ref.height), (40, 40, 40, 255))
        r.paste(ref, (0, 0))
        r.paste(image(full(lk)), (ref.width + T // 2, 0))
        rows.append(r)
    g, h = field_map()
    rows.append(draw_field(L, g, h))
    W = max(r.width for r in rows)
    sh = Image.new("RGBA", (W, sum(r.height + 4 for r in rows)), (24, 24, 24, 255))
    y = 0
    for r in rows:
        sh.paste(r, (0, y))
        y += r.height + 4
    sh.resize((sh.width * scale, sh.height * scale), Image.NEAREST).save(out)
    print("wrote", out, sh.size, "x%d" % scale)
    return 0


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)
    r = sub.add_parser("render")
    r.add_argument("only", nargs="*")
    sub.add_parser("check")
    s = sub.add_parser("sheet")
    s.add_argument("out")
    s.add_argument("--scale", type=int, default=4)
    f = sub.add_parser("field")
    f.add_argument("out")
    f.add_argument("--scale", type=int, default=2)
    a = ap.parse_args()
    if a.cmd == "render":
        sys.exit(render(set(a.only)))
    if a.cmd == "check":
        sys.exit(check())
    if a.cmd == "sheet":
        sys.exit(sheet(a.out, a.scale))
    L = looks()
    g, h = field_map()
    im = draw_field(L, g, h)
    im.resize((im.width * a.scale, im.height * a.scale), Image.NEAREST).save(a.out)
    print("wrote", a.out)


if __name__ == "__main__":
    main()
