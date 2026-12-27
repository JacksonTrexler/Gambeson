#!/usr/bin/env python3
"""Tile artifact gate (docs/tile-qa.md, docs/plans/tileparts.md 2.8): folk_qa's sibling for ground. The user, 2026-12-25: "have
delegates double check work to catch breaks and artifacting". Renders through Util/tileforge.py (never a copy of it) and flags seams,
specks, borders that don't read, tiles too busy for a 24 px figure, visible repeats, colours off every declared ramp, missing tags,
a trap that shows its looks_like wrongly, and (--godot) any pixel where the game's TileCompose differs from the reference.
Every threshold is a named knob below.

  python3 Util/tile_qa.py check [--only <terrain>]       # exit 1 on errors; warnings print
  python3 Util/tile_qa.py check --gate                   # exit 1 only on findings above Util/tile_qa_baseline.json
  python3 Util/tile_qa.py check --godot                  # PARITY: Godot's TileCompose vs the reference, every look (needs godot on PATH)
  python3 Util/tile_qa.py baseline                       # rewrite the baseline from today's findings (counts only go down)
  python3 Util/tile_qa.py sheet <out.png>                # 4x contact sheet: each terrain's 16 transitions, 6x6 field, 1x tile; flagged cells red
  python3 Util/tile_qa.py selftest                       # each check fires on a mutated tile and stays quiet on the clean one
"""
import argparse, glob, json, os, re, subprocess, shutil, sys, tempfile
from collections import Counter

from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import tileforge as tf
from tres import ROOT, read, sections

T = tf.T
MACRO = tf.MACRO

# ---------- knobs ----------
SEAM_MASK_PX = 0          # mask pixels that may differ across a shared edge between compatible neighbours (any is a SEAM)
SEAM_MACRO_ABS = 14.0     # a macro window edge steps by more than this much mean luma across it ...
SEAM_MACRO_RATIO = 2.5    # ... and more than this times the mean step between neighbouring columns inside the tile (SEAM)
SPECK_MIN = 4             # a patch (4-connected, one owner) of fewer px than this, off the field's border, is a SPECK (1-3 px)
FIELD = 6                 # display cells across a terrain's field (the sheet's 6x6)
FIELD_SEEDS = 6           # fields checked per terrain for SPECK (seed 0 is the sheet's)
FIELD_DENSITY = 50        # percent of corners that carry the terrain, the rest its base
CONTRAST_MIN = 14         # two terrains whose mean luma differs by less than this don't read at a border (CONTRAST)
BUSY_STD = 38.0           # luma standard deviation of a 1x tile over this: a 24 px figure vanishes on it (BUSY)
BUSY_GRAD = 22.0          # mean luma step between neighbouring pixels over this: the same (BUSY)
REPEAT_MAX = 0.80         # luma autocorrelation of an 8x8 field at any lag but a whole macro period over this: a visible repeat (REPEAT)
REPEAT_FIELD = 8          # tiles across the repeat field
REPEAT_STEP = 2           # sample every n-th px when correlating
SIGIL_GROUNDS = ("grass", "stone", "astral_void")  # the grounds every power sigil is judged on (busy, dark, light enough)
HEIGHT_FREE = True        # OFFRAMP leaves cliff rim/shadow out: heights aren't drawn by the check
BASELINE = os.path.join(ROOT, "Util/tile_qa_baseline.json")
SHEET_SCALE = 4
DUMP = "Util/tile_qa_dump.gd"

ERRORS = {"SEAM", "SPECK", "OFFRAMP", "TAGS", "PARITY", "TRAP", "SIGIL"}
WARNS = {"CONTRAST", "BUSY", "REPEAT"}
TEXT = {"SEAM": "masks or macro windows step at a shared edge", "SPECK": "a 1-3 px patch in a transition field",
        "CONTRAST": "two terrains too close in luma to read at a border", "BUSY": "too much luma variance for a figure to read on",
        "REPEAT": "the field repeats visibly", "OFFRAMP": "a colour in no declared ramp", "TAGS": "a part's tag or a dresser tag is unmatched",
        "PARITY": "TileCompose differs from the reference", "TRAP": "a concealed terrain draws differently from its looks_like",
        "SIGIL": "a power sigil's word, sign or shape is unmatched (helpful and harmful must differ in shape)"}


# ---------- helpers ----------
def luma(c):
    return (299 * c[0] + 587 * c[1] + 114 * c[2]) // 1000


def top_of(a, b):  # the look that draws over the other where both are present
    return a if tf.order_key(a) >= tf.order_key(b) else b


def finding(code, terrain, msg, cells=(), **kw):
    return dict(dict(code=code, sev="error" if code in ERRORS else "warn", terrain=terrain, msg=msg, cells=list(cells)), **kw)


def corners_of(seed, n, density=FIELD_DENSITY):  # (n+1)x(n+1) world-corner flags: True = the terrain, False = its base
    return [[tf.h32(seed, 31, x, y) % 100 < density for x in range(n + 1)] for y in range(n + 1)]


def field_cells(look, base, seed=0, n=FIELD):
    """[(i, j, corner looks TL TR BL BR)] of the n x n dual-grid field over a corner grid."""
    g = corners_of(seed, n)
    pick = lambda x, y: look if g[y][x] else base
    return [(i, j, [pick(i, j), pick(i + 1, j), pick(i, j + 1), pick(i + 1, j + 1)]) for j in range(n) for i in range(n)]


def field_image(look, base, seed=0, n=FIELD):
    out = Image.new("RGBA", (n * T, n * T))
    for i, j, cs in field_cells(look, base, seed, n):
        out.paste(tf.image(tf.compose(cs, (i % MACRO, j % MACRO), tf.h32(7, i, j) % 16)), (i * T, j * T))
    return out


def owner_field(look, base, seed=0, n=FIELD):
    """n*T square of 0/1: 1 where `look` is what's drawn, from the edge masks directly (never the colours)."""
    f = [[0] * (n * T) for _ in range(n * T)]
    for i, j, cs in field_cells(look, base, seed, n):
        present = {c["key"]: c for c in cs}.values()
        mine = 1 if look in present else 0
        if len(present) == 1:
            val = [[mine] * T for _ in range(T)]
        else:
            top = top_of(look, base)
            bits = sum(1 << k for k in range(4) if tf.order_key(cs[k]) >= tf.order_key(top))
            m = tf.masks(top["edge"])[bits]
            val = [[(m[y][x] if top is look else 1 - m[y][x]) for x in range(T)] for y in range(T)]
        for y in range(T):
            f[j * T + y][i * T:(i + 1) * T] = val[y]
    return f


def patches(f, least):
    """[(size, (x, y))] of 4-connected same-value patches under `least` px that don't touch the grid's border."""
    H, W = len(f), len(f[0])
    seen = [[False] * W for _ in range(H)]
    out = []
    for y0 in range(H):
        for x0 in range(W):
            if seen[y0][x0]:
                continue
            v = f[y0][x0]
            stack, patch, edge = [(x0, y0)], [], False
            seen[y0][x0] = True
            while stack:
                x, y = stack.pop()
                patch.append((x, y))
                edge = edge or x in (0, W - 1) or y in (0, H - 1)
                for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                    if 0 <= nx < W and 0 <= ny < H and not seen[ny][nx] and f[ny][nx] == v:
                        seen[ny][nx] = True
                        stack.append((nx, ny))
            if not edge and len(patch) < least:
                out.append((len(patch), patch[0]))
    return out


# ---------- the checks (each takes what it judges, so selftest can hand it a mutation) ----------
def seam_masks(ms):
    return tf.seam_steps(ms)


def macro_steps(look):
    """[(window a, window b, boundary step, inside step)] for every horizontal and vertical neighbour pair of macro windows (the macro texture is periodic: the wrap too)."""
    win = {}
    for wy in range(MACRO):
        for wx in range(MACRO):
            px = tf.full(look, (wx, wy), 0, 0)
            win[(wx, wy)] = [[luma(c) for c in row] for row in px]
    out = []
    for (wx, wy), a in win.items():
        for dx, dy in ((1, 0), (0, 1)):
            b = win[((wx + dx) % MACRO, (wy + dy) % MACRO)]
            if dx:
                edge = sum(abs(a[y][T - 1] - b[y][0]) for y in range(T)) / T
                inside = sum(abs(a[y][x] - a[y][x + 1]) for y in range(T) for x in range(T - 1)) / (T * (T - 1))
            else:
                edge = sum(abs(a[T - 1][x] - b[0][x]) for x in range(T)) / T
                inside = sum(abs(a[y][x] - a[y + 1][x]) for y in range(T - 1) for x in range(T)) / (T * (T - 1))
            out.append(((wx, wy), ((wx + dx) % MACRO, (wy + dy) % MACRO), edge, inside))
    return out


def check_seam(tid, look, ms=None, steps=None):
    out = []
    n = seam_masks(ms or tf.masks(look["edge"]))
    if n > SEAM_MASK_PX:
        out.append(finding("SEAM", tid, "%s: its masks step at %d shared edge px" % (look["edge"]["id"], n)))
    bad = [(a, b, e, i) for a, b, e, i in (steps if steps is not None else macro_steps(look)) if e > SEAM_MACRO_ABS and e > SEAM_MACRO_RATIO * i]
    if bad:
        a, b, e, i = max(bad, key=lambda s: s[2])
        out.append(finding("SEAM", tid, "macro windows %s|%s step %.1f luma at their edge (%.1f inside); %d such pairs" % (a, b, e, i, len(bad)),
                           [("win", a[0] + a[1] * MACRO), ("win", b[0] + b[1] * MACRO)]))
    return out


def check_speck(tid, look, base, fields=None):
    out = []
    for s in range(FIELD_SEEDS):
        f = fields[s] if fields else owner_field(look, base, s)
        for size, (x, y) in patches(f, SPECK_MIN):
            out.append(finding("SPECK", tid, "field %d: a %d px patch at (%d, %d)" % (s, size, x, y), [("field", s, x // T, y // T)]))
    return out


def mean_luma(look):
    ls = [luma(c) for w in range(MACRO * MACRO) for row in tf.full(look, (w % MACRO, w // MACRO), w, 0) for c in row]
    return sum(ls) / len(ls)


def check_contrast(pairs):
    """pairs: [(terrain a, mean luma a, terrain b, mean luma b)]"""
    return [finding("CONTRAST", "%s+%s" % tuple(sorted((a, b))), "mean luma %.1f vs %.1f (delta %.1f under %d)" % (la, lb, abs(la - lb), CONTRAST_MIN), [("tile",)])
            for a, la, b, lb in pairs if abs(la - lb) < CONTRAST_MIN]


def busy_of(px):  # luma std and mean neighbour step of rows of RGBA
    L = [[luma(c) for c in row] for row in px]
    H, W = len(L), len(L[0])
    flat = [v for r in L for v in r]
    m = sum(flat) / len(flat)
    std = (sum((v - m) ** 2 for v in flat) / len(flat)) ** 0.5
    steps = [abs(L[y][x] - L[y][x + 1]) for y in range(H) for x in range(W - 1)] + [abs(L[y][x] - L[y + 1][x]) for y in range(H - 1) for x in range(W)]
    return std, sum(steps) / len(steps)


def check_busy(tid, px):
    std, grad = busy_of(px)
    if std > BUSY_STD or grad > BUSY_GRAD:
        return [finding("BUSY", tid, "1x tile: luma std %.1f (max %.0f), neighbour step %.1f (max %.0f)" % (std, BUSY_STD, grad, BUSY_GRAD), [("tile",)])]
    return []


def lag_corr(L, dx, dy):
    H, W = len(L), len(L[0])
    pairs = [(L[y][x], L[y + dy][x + dx]) for y in range(0, H - dy, REPEAT_STEP) for x in range(0, W - dx, REPEAT_STEP)]
    n = len(pairs)
    ma = sum(p for p, _ in pairs) / n
    mb = sum(q for _, q in pairs) / n
    va = sum((p - ma) ** 2 for p, _ in pairs)
    vb = sum((q - mb) ** 2 for _, q in pairs)
    if va == 0 or vb == 0:
        return 1.0
    return sum((p - ma) * (q - mb) for p, q in pairs) / (va * vb) ** 0.5


def repeat_worst(look):
    """(correlation, (dx, dy) in px) worst over lags of half tiles up to the macro period, not a whole macro period (that repeats by design)."""
    N = REPEAT_FIELD
    L = [[0] * (N * T) for _ in range(N * T)]
    for j in range(N):
        for i in range(N):
            px = tf.full(look, (i % MACRO, j % MACRO), tf.h32(7, i, j) % 16, 0)
            for y in range(T):
                L[j * T + y][i * T:(i + 1) * T] = [luma(c) for c in px[y]]
    worst = (-1.0, (0, 0))
    step = T // 2
    for ay in range(0, 2 * MACRO):
        for ax in range(0, 2 * MACRO):
            if (ax, ay) == (0, 0) or (ax % (2 * MACRO) == 0 and ay % (2 * MACRO) == 0):
                continue
            c = lag_corr(L, ax * step, ay * step)
            if c > worst[0]:
                worst = (c, (ax * step, ay * step))
    return worst


def check_repeat(tid, look, worst=None):
    c, lag = worst or repeat_worst(look)
    if c > REPEAT_MAX:
        return [finding("REPEAT", tid, "the %dx%d field correlates %.2f with itself shifted %s px (max %.2f)" % (REPEAT_FIELD, REPEAT_FIELD, c, lag, REPEAT_MAX))]
    return []


def declared(look):
    """Every colour the look's ramps (and a glow's blends, a see-through mark's blends over them) may show."""
    cols = set()
    for p in look["parts"] + [look["edge"]]:
        for slot in p["slots"]:
            cols |= {tuple(c[:3]) for c in tf.ramp(p, slot, look)}
    for p in look["parts"]:  # a see-through mark (alpha < 1: decal, prop, drawn) blends its ramp over what is beneath, up to 3 deep (overlaps, a stroke's joints)
        wt = tf.weight(p)
        if wt < 256 and p["kind"] in ("decal", "prop", "drawn") and p["slots"]:
            mine = {tuple(c[:3]) for c in tf.ramp(p, next(iter(p["slots"])), look)}
            edge = set(cols)
            for _ in range(3):
                edge = {tf.blend(c, m, wt)[:3] for c in edge for m in mine} - cols
                cols |= edge
    g = [p for p in look["parts"] if p["kind"] == "glow"]
    base = set(cols)
    for p in g:
        for c in base:
            for w in range(0, 257):
                cols.add(tf.blend(c, p["colour"], w)[:3])
    return cols


GLOW_SLACK = 4  # per channel: a glow's wash then its halos (and overlapping halos) blend a pixel more than once, each blend rounding down


def glow_mix(look, c):
    """Whether c is a declared colour blended toward a glow's colour more than once (TileCompose.glow: the wash, then each halo over
    it): on the line from a ramp tone to the glow colour, within GLOW_SLACK a channel of rounding."""
    g = [p for p in look["parts"] if p["kind"] == "glow"]
    if not g:
        return False
    base = set()
    for p in look["parts"] + [look["edge"]]:
        for slot in p["slots"]:
            r = [tuple(t[:3]) for t in tf.ramp(p, slot, look)]
            base |= set(r)
            for a, b in zip(r, r[1:]):  # (a sheen's lift lands between a ramp's tones before the glow blends over it)
                base |= {tuple(a[i] + (b[i] - a[i]) * k // 8 for i in range(3)) for k in range(1, 8)}
    for p in g:
        col = p["colour"][:3]
        for b in base:
            span = [col[i] - b[i] for i in range(3)]
            big = max(range(3), key=lambda i: abs(span[i]))
            if span[big] == 0:
                continue
            a = (c[big] - b[big]) / span[big]
            if -0.02 <= a <= 1.02 and all(abs(b[i] + span[i] * a - c[i]) <= GLOW_SLACK for i in range(3)):
                return True
    return False


def colours_of(look, windows=MACRO * MACRO, variants=4):
    seen = {}
    frames = max([p["frames"] for p in look["parts"] if p["kind"] == "liquid"] + [p["pulse_frames"] for p in look["parts"] if p["kind"] == "glow"] + [1])
    for w in range(windows):
        for v in range(variants):
            for f in range(frames):
                for row in tf.full(look, (w % MACRO, w // MACRO), v, f):
                    for c in row:
                        seen.setdefault(tuple(c[:3]), (w, v, f))
    return seen


def check_offramp(tid, look, seen=None):
    seen = seen if seen is not None else colours_of(look)
    ok = declared(look)
    bad = {c: wh for c, wh in seen.items() if c not in ok}
    bad = {c: wh for c, wh in bad.items() if not glow_mix(look, c)}
    if bad:
        c, (w, v, f) = next(iter(bad.items()))
        return [finding("OFFRAMP", tid, "%d colours in no declared ramp, e.g. #%02x%02x%02x in window %d variant %d" % (len(bad), c[0], c[1], c[2], w, v), [("tile",)])]
    return []


def terrain_tags(tid):
    m = re.search(r"^tags = Array\[StringName\]\(\[(.*)\]\)$", read("Terrain/%s.tres" % tid), re.M)
    return re.findall(r'&"([^"]+)"', m.group(1)) if m else []


def dresser():  # {tag: [part ids]}: the merged knobs' `dress` table (tiles.d/20-dress.json, wt2-dress: "dress": {tag: [part ids]}); `dresser` also read
    d = tf.K.get("dresser") or tf.K.get("dress") or {}
    d = d.get("tags", d) if isinstance(d, dict) else {}
    return {t: ([v] if isinstance(v, str) else list(v)) for t, v in d.items() if not t.startswith("_") and isinstance(v, (str, list))}


def check_tags(tid, look, have, dress=None):
    out = []
    for p in look["parts"] + [look["edge"]]:
        for t in p["tags"]:
            if t not in have:
                out.append(finding("TAGS", tid, "part %s implies tag %s, missing from the terrain's tags" % (p["id"], t)))
    return out


def check_dresser(dress, part_ids):
    return [finding("TAGS", "dresser", "dresser tag %s -> part %s: no such part" % (t, p)) for t, ps in dress.items() for p in ps if p not in part_ids]


def sigil_table():  # (sigils {key: word}, helpful words, harmful words, dresser): tiles.d/25-sigils.json (wt5-powerlook)
    return tf.K.get("sigils", {}), list(tf.K.get("sigil_helpful", [])), list(tf.K.get("sigil_harmful", [])), dresser()


def check_sigil_words(sigils, helpful, harmful, dress):
    """SIGIL: every word has a dresser entry, a '+' key maps to a helpful word and a '-' key to a harmful one, and no part or
    pattern serves both sides (shape, not only colour, tells them apart)."""
    out = []
    for k, w in sigils.items():
        side = helpful if k.endswith("+") else harmful
        w in side or out.append(finding("SIGIL", "sigils", "%s -> %s: not a %s word" % (k, w, "helpful" if k.endswith("+") else "harmful")))
    for w in helpful + harmful:
        w in dress or out.append(finding("SIGIL", "sigils", "word %s has no dresser part" % w))
    shape = lambda ws: {(pid, tf.load_part("res://Assets/tiles/parts/%s.tres" % pid)["pattern"]) for w in ws for pid in dress.get(w, [])
                        if os.path.exists(os.path.join(ROOT, "Assets/tiles/parts/%s.tres" % pid))}
    good, bad = shape(helpful), shape(harmful)
    for g in good:
        for b in bad:
            if g[0] == b[0] or g[1] == b[1] or tf.K.get("props", {}).get(g[1]) == tf.K.get("props", {}).get(b[1]):
                out.append(finding("SIGIL", "sigils", "helpful %s and harmful %s share a shape" % (g[0], b[0])))
    return out


def check_sigil_look(word, rows, ground, plain, dressed):
    """A sigil prop's pattern (rows) has no stray 1-3 px patch (SPECK); dressed over `ground` it stays under BUSY and its px
    differ from the ground beneath by CONTRAST_MIN mean luma (CONTRAST: it must read)."""
    tid = "%s+%s" % (ground, word)
    pad = [[0] * (max(map(len, rows)) + 2)] + [[0] + [1 if ch in "0123" else 0 for ch in r.ljust(max(map(len, rows)), ".")] + [0] for r in rows] + [[0] * (max(map(len, rows)) + 2)]
    out = [finding("SPECK", tid, "sigil pattern: a %d px patch at %s" % (n, at)) for n, at in patches(pad, SPECK_MIN)]
    out += check_busy(tid, dressed) or []
    diff = [(luma(plain[y][x]), luma(dressed[y][x])) for y in range(T) for x in range(T) if plain[y][x] != dressed[y][x]]
    if diff:
        d = abs(sum(b for _, b in diff) / len(diff) - sum(a for a, _ in diff) / len(diff))
        if d < CONTRAST_MIN:
            out.append(finding("CONTRAST", tid, "sigil px differ from the ground by %.1f mean luma (under %d)" % (d, CONTRAST_MIN), [("tile",)]))
    else:
        out.append(finding("SIGIL", tid, "draws nothing over %s" % ground))
    return out


def check_sigils(L):
    sigils, helpful, harmful, dress = sigil_table()
    out = check_sigil_words(sigils, helpful, harmful, dress)
    for w in helpful + harmful:
        for pid in dress.get(w, []):
            rows = tf.K.get("props", {}).get(tf.load_part("res://Assets/tiles/parts/%s.tres" % pid)["pattern"], [])
            for g in SIGIL_GROUNDS:
                if g in L:
                    out += check_sigil_look(w, rows, g, tf.icon(L[g]), tf.icon(tf.dress(L[g], [w])))
    return out


def concealed():  # [(terrain id, looks_like word)] for every terrain that hides as another
    out = []
    for p in sorted(glob.glob(os.path.join(ROOT, "Terrain/*.tres"))):
        res = next(s for s in sections(read(os.path.relpath(p, ROOT))) if s["kind"] == "resource")
        ll = str(res["props"].get("looks_like", "")).strip('&"')
        if ll and int(res["props"].get("concealment", "0")) > 0:
            out.append((os.path.basename(p)[:-5], ll))
    return out


def names():  # shown Terrain.name -> terrain id
    out = {}
    for p in sorted(glob.glob(os.path.join(ROOT, "Terrain/*.tres"))):
        res = next(s for s in sections(read(os.path.relpath(p, ROOT))) if s["kind"] == "resource")
        out[str(res["props"].get("name", "")).strip('"')] = os.path.basename(p)[:-5]
    return out


def check_trap(tid, word, L, nm):
    target = nm.get(word)
    if target is None:
        return [finding("TRAP", tid, "looks_like %s names no terrain" % word)]
    a, b = L.get(tid), L.get(target)
    if a is None:
        return []  # no art of its own: GroundLayer draws the looks_like terrain, so the edges can't give it away
    if b is None:
        return [finding("TRAP", tid, "draws its own art but looks_like %s has none" % word)]
    if a["key"] != b["key"] or a["priority"] != b["priority"] or tf.full(a) != tf.full(b):
        return [finding("TRAP", tid, "its art (%s) is not %s's (%s): it would show through the cover" % (a["key"], target, b["key"]))]
    return []


# ---------- run ----------
def run(only=None):
    L = tf.looks()
    found = []
    ids = [t for t in L if not only or t in only]
    means = {t: mean_luma(L[t]) for t in L}
    for tid in ids:
        lk = L[tid]
        base = tf.base_for(lk, L)
        found += check_seam(tid, lk)
        found += check_speck(tid, lk, base)
        found += check_busy(tid, tf.full(lk))
        found += check_repeat(tid, lk)
        found += check_offramp(tid, lk)
        found += check_tags(tid, lk, terrain_tags(tid))
    ts = sorted(L)
    found += check_contrast([(a, means[a], b, means[b]) for i, a in enumerate(ts) for b in ts[i + 1:] if not only or a in only or b in only])
    if not only:
        found += check_dresser(dresser(), {os.path.basename(p)[:-5] for p in glob.glob(os.path.join(ROOT, "Assets/tiles/parts/*.tres"))})
        found += check_sigils(L)
        nm = names()
        for tid, word in concealed():
            found += check_trap(tid, word, L, nm)
    return found


def godot_dump(out):
    exe = shutil.which("godot")
    if not exe:
        sys.exit("tile_qa --godot: no `godot` on the PATH")
    r = subprocess.run([exe, "--headless", "--path", ROOT, "-s", DUMP, "--", out], capture_output=True, text=True)
    if not os.path.exists(os.path.join(out, "done.json")):
        sys.exit("tile_qa --godot: the dump failed (run `godot --headless --path . --import` after adding scripts)\n" + (r.stdout + r.stderr)[-1500:])
    return json.load(open(os.path.join(out, "done.json")))


def parity_cells(a, b):
    """[(window i, kind)] of the tiles of two sheets (ref_sheet's layout) that differ, and the px count."""
    out = []
    W = MACRO * T
    if a.size != b.size:
        return [("size", a.size, b.size)], 0
    px = 0
    da, db = a.load(), b.load()
    for part, x0 in (("full", 0), ("trans", W), ("heights", 2 * W)):
        for i in range(16):
            n = 0
            ox, oy = x0 + (i % 4) * T, (i // 4) * T
            for y in range(T):
                for x in range(T):
                    n += da[ox + x, oy + y] != db[ox + x, oy + y]
            if n:
                out.append((part, i, n))
                px += n
    for f in range((a.width - 3 * W) // T):
        n = sum(da[3 * W + f * T + x, y] != db[3 * W + f * T + x, y] for y in range(T) for x in range(T))
        if n:
            out.append(("frame", f, n))
            px += n
    return out, px


def run_godot():
    L = tf.looks()
    out = tempfile.mkdtemp(prefix="tile_qa_")
    try:
        done = godot_dump(out)
        found = []
        for tid, lk in L.items():
            if tid not in done:
                found.append(finding("PARITY", tid, "the game loaded no art for it"))
                continue
            gd = Image.open(os.path.join(out, "%s.png" % tid)).convert("RGBA")
            ref = tf.ref_sheet(lk, tf.base_for(lk, L)).convert("RGBA")
            cells, px = parity_cells(ref, gd)
            if cells:
                found.append(finding("PARITY", tid, "%d px differ (%s)" % (px, ", ".join("%s %s" % (c[0], c[1]) for c in cells[:6])),
                                     [("trans", c[1]) if c[0] == "trans" else ("tile",) for c in cells if c[0] in ("trans", "full")]))
        return found
    finally:
        shutil.rmtree(out, ignore_errors=True)


# ---------- reporting, baseline, gate ----------
def rel(p):
    return os.path.relpath(p, ROOT)


def report(found, out=sys.stdout):
    for code in sorted({f["code"] for f in found}):
        fs = [f for f in found if f["code"] == code]
        print("%s %s (%d): %s" % ("ERROR" if code in ERRORS else "warn ", code, len(fs), TEXT[code]), file=out)
        for f in fs[:8]:
            print("    %s: %s" % (f["terrain"], f["msg"]), file=out)
        if len(fs) > 8:
            print("    ... %d more" % (len(fs) - 8), file=out)


def summary(found):
    e = sum(1 for f in found if f["sev"] == "error")
    return e, len(found) - e, Counter(f["code"] for f in found)


def baseline_of(found):  # {"terrain": {"CODE": n}}: counts, no cells
    out = {}
    for f in found:
        out.setdefault(f["terrain"], Counter())[f["code"]] += 1
    return {k: dict(sorted(v.items())) for k, v in sorted(out.items())}


def cmd_baseline(a):
    found = run()
    b = baseline_of(found)
    doc = {"_note": "Counts of tile_qa findings per terrain (or pair) at the last `tile_qa.py baseline`. `tile_qa.py check --gate` fails only on counts above "
           "these (docs/tile-qa.md). Rewrite with it after fixing art (the counts only go down; never raise one to make a gate pass).", "findings": b}
    with open(BASELINE, "w") as fh:
        fh.write("{\n \"_note\": %s,\n \"findings\": {\n" % json.dumps(doc["_note"]))
        fh.write(",\n".join("  %s: %s" % (json.dumps(k), json.dumps(v, separators=(",", ":"))) for k, v in b.items()))
        fh.write("\n }\n}\n")
    e, w, _ = summary(found)
    print("tile_qa baseline: %s written (%d errors, %d warnings, %d terrains)" % (rel(BASELINE), e, w, len(b)))


def gate(found, strict=False, base=None):
    """The findings above the baseline's count for their terrain and code (errors; warnings too when strict)."""
    if base is None:
        try:
            base = json.load(open(BASELINE))["findings"]
        except OSError:
            sys.exit("tile_qa: no %s; run `tile_qa.py baseline` first" % rel(BASELINE))
    seen, new = Counter(), []
    for f in found:
        if f["sev"] != "error" and not strict:
            continue
        seen[(f["terrain"], f["code"])] += 1
        if seen[(f["terrain"], f["code"])] > base.get(f["terrain"], {}).get(f["code"], 0):
            new.append(f)
    return new


def cmd_check(a):
    if a.godot and (a.gate or a.only):
        sys.exit("tile_qa: --godot runs every look; it doesn't mix with --gate or --only")
    found = run_godot() if a.godot else run(set(a.only) if a.only else None)
    e, w, c = summary(found)
    if a.gate:
        new = gate(found, a.strict)
        report(new)
        ne = sum(1 for f in new if f["sev"] == "error")
        print("tile_qa check --gate: %d new errors, %d new warnings%s vs the baseline (%d errors, %d warnings now)" %
              (ne, len(new) - ne, "" if a.strict else " (warnings not gated: --strict)", e, w))
        sys.exit(1 if new else 0)
    report(found)
    print("tile_qa check%s: %d errors, %d warnings (%s)" % (" --godot" if a.godot else "", e, w, ", ".join("%s %d" % kv for kv in sorted(c.items())) or "clean"))
    sys.exit(1 if e else 0)


# ---------- the sheet ----------
def sheet(found, out, only=None):
    L = tf.looks()
    sc = SHEET_SCALE
    flags = {}
    for f in found:
        for t in f["terrain"].split("+"):  # a pair finding boxes both terrains' cells
            for c in f["cells"]:
                flags.setdefault((t, c), []).append(f["code"])
    rows = []
    for tid, lk in L.items():
        if only and tid not in only:
            continue
        base = tf.base_for(lk, L)
        W = max(16 * (T + 2), (FIELD * T + 2 * T + 8 + T * 3))
        im = Image.new("RGBA", (W, T + 14 + FIELD * T + 12), (24, 24, 24, 255))
        d = ImageDraw.Draw(im)
        boxes = []
        for i in range(16):  # 16 transitions over the base, bit order = index
            x = i * (T + 2)
            im.paste(tf.image(tf.compose([lk if i >> k & 1 else base for k in range(4)], (i % 4, i // 4), i)), (x, 0))
            boxes.append((x, 0, T, T, ("trans", i)))
        fy = T + 14
        im.paste(field_image(lk, base, 0), (0, fy))
        for j in range(FIELD):
            for i in range(FIELD):
                boxes.append((i * T, fy + j * T, T, T, ("field", 0, i, j)))
        tx = FIELD * T + 8
        full = tf.image(tf.full(lk))
        im.paste(full, (tx, fy))
        boxes.append((tx, fy, T, T, ("tile",)))
        im = im.resize((im.width * sc, im.height * sc), Image.NEAREST)
        for k in range(3):  # the readability tile at true 1x size, three of it side by side (what a figure stands on)
            im.paste(full, ((tx + 2 * T) * sc + k * T, fy * sc))
        d = ImageDraw.Draw(im)
        codes = sorted({c for (t, _), cs in flags.items() if t == tid for c in cs})
        d.text((2 * sc, (T + 2) * sc), "%s  %s" % (tid, " ".join(codes) or "clean"), fill=(255, 255, 255, 255))
        for x, y, w, h, key in boxes:
            if (tid, key) in flags:
                d.rectangle((x * sc, y * sc, (x + w) * sc - 1, (y + h) * sc - 1), outline=(255, 40, 40, 255), width=2)
                d.text((x * sc + 3, y * sc + 3), ",".join(sorted(set(flags[(tid, key)]))), fill=(255, 255, 80, 255))
        rows.append(im)
    Wd = max(r.width for r in rows)
    sh = Image.new("RGBA", (Wd, sum(r.height + 8 for r in rows)), (12, 12, 12, 255))
    y = 0
    for r in rows:
        sh.paste(r, (0, y))
        y += r.height + 8
    sh.save(out)
    print("wrote", out, sh.size, "x%d" % sc)


def cmd_sheet(a):
    found = run(set(a.only) if a.only else None)
    sheet(found, a.out, set(a.only) if a.only else None)
    report(found)
    e, w, _ = summary(found)
    print("tile_qa sheet: %d errors, %d warnings" % (e, w))


# ---------- selftest ----------
def noisy(px, every=2):  # a look drawn as TV static: BUSY must fire
    out = [row[:] for row in px]
    for y in range(len(out)):
        for x in range(len(out[0])):
            if (x * 7 + y * 13) % every == 0:
                v = 20 if (x + y) % 3 else 235
                out[y][x] = (v, v, v, 255)
    return out


def selftest_cases(L):
    """[(name, code, fires: callable -> findings, clean: callable -> findings)]: the clean call is the same check on the unmutated tile."""
    lk = L["grass"]
    base = L["water"]
    ms = tf.masks(lk["edge"])
    cases = []

    def seam_mask():  # one mask pixel flipped on a shared edge column
        m = [[row[:] for row in mm] for mm in ms]
        m[3][4][T - 1] ^= 1
        return check_seam("grass", lk, ms=m, steps=[])
    cases.append(("a mask pixel flipped on a shared edge", "SEAM", seam_mask, lambda: check_seam("grass", lk, ms=ms, steps=[])))

    def seam_macro():  # one window's right column pushed 80 luma
        st = macro_steps(lk)
        return check_seam("grass", lk, ms=ms, steps=[(a, b, e + 80, i) for a, b, e, i in st][:1])
    cases.append(("a macro window steps 80 luma at its edge", "SEAM", seam_macro, lambda: check_seam("grass", lk, ms=ms, steps=macro_steps(lk))))

    f0 = owner_field(lk, base, 0)
    clean_f = [f0] * FIELD_SEEDS

    def speck():  # a 1 px island dropped inside the field
        f = [r[:] for r in f0]
        x, y = next((x, y) for y in range(T, T * 3) for x in range(T, T * 3) if f[y][x] == 0 and all(f[y + dy][x + dx] == 0 for dx in (-2, -1, 0, 1, 2) for dy in (-2, -1, 0, 1, 2)))
        f[y][x] = 1
        return check_speck("grass", lk, base, [f] * FIELD_SEEDS)
    cases.append(("a 1 px island in the field", "SPECK", speck, lambda: check_speck("grass", lk, base, clean_f)))

    m = mean_luma(lk)
    cases.append(("two terrains of the same luma", "CONTRAST", lambda: check_contrast([("a", m, "b", m + 3)]), lambda: check_contrast([("a", m, "b", m + 3 * CONTRAST_MIN)])))
    full = tf.full(lk)
    cases.append(("a tile of static", "BUSY", lambda: check_busy("grass", noisy(full)), lambda: check_busy("grass", full)))

    def rep():  # one window only: every cell is the same
        one = dict(lk, variation=1)
        return check_repeat("grass", one)
    clean_rep = repeat_worst(lk)
    cases.append(("variation 1: every cell the same", "REPEAT", rep, lambda: check_repeat("grass", lk, clean_rep)))

    seen = colours_of(lk, 4, 1)

    def off():
        s = dict(seen)
        s[(1, 2, 3)] = (0, 0, 0)
        return check_offramp("grass", lk, s)
    cases.append(("a colour in no ramp", "OFFRAMP", off, lambda: check_offramp("grass", lk, seen)))
    cases.append(("a part tag the terrain lacks", "TAGS", lambda: check_tags("wet_rock", L["wet_rock"], []), lambda: check_tags("wet_rock", L["wet_rock"], terrain_tags("wet_rock"))))
    cases.append(("a dresser tag with no part", "TAGS", lambda: check_dresser({"wet": ["no_such_part"]}, {"sheen"}), lambda: check_dresser({"wet": ["sheen"]}, {"sheen"})))
    sg, hp, hm, dr = sigil_table()
    cases.append(("a helpful sigil shaped like a harmful one", "SIGIL", lambda: check_sigil_words(sg, hp, hm, dict(dr, heal=dr["damage"])), lambda: check_sigil_words(sg, hp, hm, dr)))
    cases.append(("a '+' key naming a harmful word", "SIGIL", lambda: check_sigil_words(dict(sg, **{"regen+": "damage"}), hp, hm, dr), lambda: check_sigil_words(sg, hp, hm, dr)))
    plain = tf.icon(lk)
    heal = tf.icon(tf.dress(lk, ["heal"]))
    rows = tf.K["props"]["sigil_plus"]
    cases.append(("a sigil pattern with a stray pixel", "SPECK", lambda: check_sigil_look("heal", rows + ["", "...3..."], "grass", plain, heal), lambda: check_sigil_look("heal", rows, "grass", plain, heal)))
    faint = [[(tuple(min(255, v + 2) for v in plain[y][x][:3]) + (255,)) if plain[y][x] != heal[y][x] else c for x, c in enumerate(r)] for y, r in enumerate(plain)]
    cases.append(("a sigil the ground's own tone", "CONTRAST", lambda: check_sigil_look("heal", rows, "grass", plain, faint), lambda: check_sigil_look("heal", rows, "grass", plain, heal)))
    nm = {"Grass": "grass", "Stone": "stone"}
    cases.append(("a trap whose art isn't its looks_like's", "TRAP", lambda: check_trap("water", "Grass", L, nm), lambda: check_trap("grass", "Grass", L, nm)))
    cases.append(("a looks_like naming nothing", "TRAP", lambda: check_trap("trap", "Nothing", L, nm), lambda: check_trap("trap", "Grass", L, nm)))
    return cases


def cmd_selftest(a):
    L = tf.looks()
    fails = 0
    cases = selftest_cases(L)
    for name, code, fires, clean in cases:
        got, quiet = [f for f in fires() if f["code"] == code], [f for f in clean() if f["code"] == code]
        ok = bool(got) and not quiet
        fails += not ok
        print("%s %-40s -> %s fires: %s, clean: %s" % ("ok  " if ok else "FAIL", name, code, "yes" if got else "NO", "quiet" if not quiet else "FIRES"))
    # PARITY: two sheets that differ by one px
    ref = tf.ref_sheet(L["grass"], L["water"]).convert("RGBA")
    mut = ref.copy()
    mut.putpixel((MACRO * T + 5, 5), (255, 0, 255, 255))
    cells, px = parity_cells(ref, mut)
    ok = px == 1 and parity_cells(ref, ref.copy())[1] == 0
    fails += not ok
    print("%s %-40s -> PARITY fires: %s" % ("ok  " if ok else "FAIL", "one pixel differs from the reference", "yes" if px == 1 else "NO"))
    # gate
    f = lambda code, t, n=1: [finding(code, t, "") for _ in range(n)]
    was = f("SPECK", "grass", 2) + f("CONTRAST", "a+b")
    base = baseline_of(was)
    gcases = [("gate: same findings pass", was, 0), ("gate: one more error", was + f("SPECK", "grass"), 1), ("gate: a new terrain's error", was + f("SEAM", "stone"), 1),
              ("gate: fewer pass", f("SPECK", "grass"), 0), ("gate: a new warning isn't gated", was + f("CONTRAST", "a+b"), 0)]
    for name, got, want in gcases:
        n = len(gate(got, False, base))
        ok = n == want
        fails += not ok
        print("%s %-40s -> %d new (want %d)" % ("ok  " if ok else "FAIL", name, n, want))
    ok = len(gate(was + f("CONTRAST", "a+b"), True, base)) == 1
    fails += not ok
    print("%s %-40s" % ("ok  " if ok else "FAIL", "gate: --strict counts warnings"))
    n = len(cases) + 1 + len(gcases) + 1
    print("tile_qa selftest: %d of %d mutations caught" % (n - fails, n))
    sys.exit(1 if fails else 0)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sp = ap.add_subparsers(dest="cmd", required=True)
    c = sp.add_parser("check")
    c.add_argument("--only", nargs="*")
    c.add_argument("--gate", action="store_true", help="fail only on findings above Util/tile_qa_baseline.json")
    c.add_argument("--strict", action="store_true", help="with --gate: warnings count too")
    c.add_argument("--godot", action="store_true", help="PARITY: dump every look through Godot's TileCompose and compare with the reference")
    c.set_defaults(fn=cmd_check)
    sp.add_parser("baseline").set_defaults(fn=cmd_baseline)
    s = sp.add_parser("sheet")
    s.add_argument("out")
    s.add_argument("--only", nargs="*")
    s.set_defaults(fn=cmd_sheet)
    sp.add_parser("selftest").set_defaults(fn=cmd_selftest)
    a = ap.parse_args()
    a.fn(a)


if __name__ == "__main__":
    main()
