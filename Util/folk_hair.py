#!/usr/bin/env python3
"""Procedural hair and beards for folk heads (docs/folk/hair.md). A hair part is drawn for a given face (its sidecar's joint, eye_at and
its silhouette) from a spec: a style (straight, long, curly, coily, wild), a colour ramp and properties (crown roundness, volume, length,
fringe, curl segments, stiffness). Every pixel is one of three layers: the core (firm, held to the scalp: the dome over the head and the
hair behind the ear) and the loose strands, behind the head, neck and torso ("back") or over them ("front"). A beard is drawn the same
way on the jaw: its base on the face, its loose strands below the chin, and the strands sway gently, mostly sideways, with the unit's
motion (sway()). Seeded: the same spec on the same face always gives the same pixels. addons/paperdoll/folk_hair.gd (FolkHair) is the
same, pixel for pixel (Tests/folk_hair_test.gd).

  python3 Util/folk_hair.py gen             # (re)writes every generated part listed in Assets/rigs/folk.d/20-hair.json "hair_gen.parts"
  python3 Util/folk_hair.py sample [--out dir]              # review sheets: hair-heads.png, hair-motion.png, hair-run.gif

All maths is integer: a 32-bit LCG for the seeded choices, an integer ellipse for the crown, rows then columns for every scan.
"""
import json, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PARTS = "Assets/uv/parts/folk"
from folk_tables import DIRS, N4, LENGTHS, BEARDS, STYLES, DROOP, T as _TABLES  # shared with FolkHair (Assets/rigs/tables/folk.json): DIRS 0 east, clockwise on screen (2 is down); LENGTHS rows the loose hair hangs past the jaw; DROOP a lock bending a step down: (on the back side, on the front)


# ---- seeded choices (identical in FolkHair) ----
def fnv(s):
    h = 2166136261
    for b in s.encode("utf-8"):
        h = ((h ^ b) * 16777619) & 0xFFFFFFFF
    return h


class Rng:
    def __init__(self, seed):
        self.s = seed & 0xFFFFFFFF

    def next(self):
        self.s = (self.s * 1664525 + 1013904223) & 0xFFFFFFFF
        return self.s >> 16

    def below(self, n):
        return self.next() % n if n > 0 else 0

    def spread(self, avg, var):
        """avg plus or minus var, whole numbers."""
        return avg - var + self.below(2 * var + 1) if var > 0 else avg


def pct(v, default):
    """A 0..1 (or 0..100) property as a whole percent (1 and under count as fractions: JSON gives Godot floats only)."""
    if v is None:
        return default
    if v <= 1:
        return int(v * 100.0 + 0.5)
    return int(v)


# ---- configuration (Assets/rigs/folk.d/20-hair.json, merged into the folk rig) ----
def conf():
    import rig
    return rig.rig("folk").get("hair_gen", {})


def ramp(name):
    """A hair ramp's 4 tones (RGB, dark to light): a name in hair_gen.ramps, or "#rrggbb" (a dye, recolor.dye_ramp)."""
    if isinstance(name, str) and name.startswith("#"):
        import recolor
        return [tuple(c) for c in recolor.dye_ramp(tuple(int(name[q:q + 2], 16) for q in (1, 3, 5)))]
    r = conf().get("ramps", {}).get(name) or conf().get("ramps", {}).get("brunette")
    return [tuple(int(h[q:q + 2], 16) for q in (1, 3, 5)) for h in r]


def beard_length(spec, tags):
    """A beard's length: the spec's own, else the first tag that names one (hair_gen.beard_tags), else short."""
    if spec.get("length") in BEARDS:
        return spec["length"]
    bt = conf().get("beard_tags", {})
    for t in tags or []:
        if t in bt:
            return bt[t]
    return "short"


# ---- the face ----
def face_of(face_px, side):
    """What the generator needs of a face: its pixels' set, bounds, eye row, joint and nose/mouth spots."""
    F = set(face_px)
    xs, ys = [x for x, _ in F], [y for _, y in F]
    ey = int(side["eye_at"][1])
    ex = int(side["eye_at"][0])
    gap = int(side.get("eye_gap", 3))
    nx = ex + (gap + 1) // 2
    return {"F": F, "lo": min(xs), "hi": max(xs), "top": min(ys), "bot": max(ys), "ey": ey, "nx": nx}


def boundary(M):
    """Pixels of M with a 4-neighbour outside it, rows then columns."""
    return sorted([k for k in M if any((k[0] + d[0], k[1] + d[1]) not in M for d in N4)], key=lambda k: (k[1], k[0]))


def bbox(M):
    xs, ys = [x for x, _ in M], [y for _, y in M]
    return min(xs), min(ys), max(xs), max(ys)


def clean(T, keep):
    """Orphans (no 4-neighbour) dropped, pinholes (all 4 neighbours hair) filled with their upper neighbour's tone. keep: never drop."""
    out = {}
    for k in sorted(T, key=lambda k: (k[1], k[0])):
        if k in keep or any((k[0] + d[0], k[1] + d[1]) in T for d in N4):
            out[k] = T[k]
    x0, y0, x1, y1 = bbox(out) if out else (0, 0, -1, -1)
    fills = {}
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            if (x, y) not in out and all((x + d[0], y + d[1]) in out for d in N4):
                fills[(x, y)] = out[(x, y - 1)]
    out.update(fills)
    return out


# ---- hair ----
CURL = dict(_TABLES["hair"].get("curl", {"loose": 4, "medium": 3, "tight": 2}))


def defaults(spec):
    """The style's defaults under the spec. curl (loose, medium, tight, or 0..100 loose to tight) sets seg_len unless the spec gives one."""
    s = dict(conf().get("styles", {}).get(spec.get("style", "straight"), {}))
    s.update(spec)
    if "curl" in spec and "seg_len" not in spec:
        c = spec["curl"]
        if isinstance(c, str):
            s["seg_len"] = int(CURL.get(c, s.get("seg_len", 3)))
        else:
            v = pct(c, 50)
            s["seg_len"] = int(CURL["loose"]) if v < 34 else (int(CURL["medium"]) if v < 67 else int(CURL["tight"]))
    return s


def length_of(s):
    """Rows the loose hair hangs past the jaw: a length name (hair.lengths) or a number of rows (0..12)."""
    v = s.get("length", "short")
    if isinstance(v, (int, float)) and not isinstance(v, bool):
        return max(0, min(12, int(v)))
    return int(LENGTHS.get(v, 0))


def crown(f, s):
    """The dome over the scalp: an integer ellipse from `crown` rows over the face's top down to the row over the eyes, `volume` px
    wider than the face each side. Never flat: the ellipse rounds its top. Then the hairline: a window over the forehead at the front."""
    vol = int(s.get("volume", 1))
    up = max(1, int(s.get("crown", 1)))
    lo, hi, top, ey = f["lo"], f["hi"], f["top"], f["ey"]
    cy = ey - 1
    t0 = min(top - up, cy - 2, f["bot"] - (hi - lo) - 1 - up)  # a head about as tall as it is wide: the crown rounds over it
    A = hi - lo + 2 * vol + 1
    B = 2 * (cy - t0) + 1
    cx2 = lo + hi
    D = set()
    for y in range(t0, cy + 1):
        for x in range(lo - vol - 1, hi + vol + 2):
            if (2 * x - cx2) ** 2 * B * B + (2 * y - 2 * cy) ** 2 * A * A <= A * A * B * B:
                D.add((x, y))
    for (x, y) in sorted(f["F"]):  # the scalp is covered whatever its shape
        if y <= cy:
            D.add((x, y))
    fr = int(s.get("fringe", 1))  # 0 high hairline, 1 one row of brow, 2 down to the eyes
    cx = (lo + hi + 1) // 2
    win = set()
    if fr < 2:
        for y in range(t0, cy + 1):
            for x in range(cx, hi + 1):
                if (x, y) in f["F"]:
                    rows_down = cy - y  # 0: the brow row
                    reach = 1 if fr == 1 else 2
                    if x >= hi - 1 and fr == 0:
                        reach += 1  # the temple at the front climbs a row
                    if rows_down < reach and not (x == cx and rows_down == reach - 1 and reach > 1):
                        win.add((x, y))
    for (x, y) in sorted(D):  # nothing juts before the brow (no brim): past the face's front only over its top
        if x > hi and y >= top:
            win.add((x, y))
    return D - win, t0, cy


def hang(f, s, rng):
    """The loose hair below the dome: the back of the head down past the ear (short), the curtain down past the jaw (shoulder, long).
    Each column's end is its own, the outermost shorter (a rounded fall), and long hair waves a pixel every few rows."""
    vol = int(s.get("volume", 1))
    L = length_of(s)
    lo, hi, ey, bot = f["lo"], f["hi"], f["ey"], f["bot"]
    cx = (lo + hi) // 2
    H = {}
    back = lo + 1 if L == 0 else cx  # how far toward the face the hanging hair reaches (behind the face)
    end = ey + 1 if L == 0 else bot + L
    x0 = lo - vol
    wave = int(s.get("wave", 1 if s.get("style") == "long" else 0))
    wl = max(1, int(s.get("wave_len", 3)))
    jit = int(s.get("ends", 1))
    for x in range(x0, back + 1):
        e = end
        if x == x0 or x == back:
            e -= 1 + (1 if L >= 6 else 0)
        if L > 0 and jit:
            e -= rng.below(jit + 1)
        if L == 0 and x > lo:
            e = ey  # behind the ear, a row above the jaw
        for y in range(ey - 1, e + 1):
            if (x, y) in f["F"] and x > lo + 1:
                continue  # never over the face: the head is drawn over what hangs behind it
            sx = 0
            if wave == 1 and y > bot:
                sx = -1 if ((y - bot) // 3) % 2 == 1 else 0
            elif wave >= 2 and y > bot:
                sx = [0, -1, -2, -1][((y - bot) // wl) % 4]  # wavy: the curtain swings two columns and back
            H[(x + sx, y)] = True
    return H


def clump(s):
    """A curl's pixels at size s (2..5): an integer disc, so 2 is a square, 3 a plus, 4 and 5 rounded squares; each pixel's tone: its
    first row's left half lit (3), its last row and right edge in shadow (1), the rest 2."""
    out = []
    for dy in range(s):
        for dx in range(s):
            if (2 * dx - (s - 1)) ** 2 + (2 * dy - (s - 1)) ** 2 <= s * s - 2 + (2 if s == 2 else 0):
                t = 2
                if dy == s - 1 or (dx == s - 1 and dy >= 1):
                    t = 1
                elif dy == 0 and dx <= (s - 1) // 2 and s >= 3:
                    t = 3
                elif dy == 1 and dx == 0 and s >= 4:
                    t = 3
                out.append((dx, dy, t))
    return out


def curls(f, s, rng, D):
    """Curly and coily hair as strands of curls: a strand from every `seg_len` columns across the crown runs down, one curl per
    segment (size seg_len, plus its thickness), each segment drifting by its bias. A strand over the face stops at the brow; one at the
    back runs its count (seg_count, or as far as the length asks). -> [(top-left x, y, size, strand, seg)] in drawing order (by their
    lower edge, then column: a lower curl overlaps the one above it, so each shows its lit top)."""
    st = s.get("style")
    segl = max(2, int(s.get("seg_len", 3 if st == "curly" else 2)))
    var = int(s.get("seg_var", 1))
    segs_spec = s.get("segments") or []
    lo, hi, ey, bot = f["lo"], f["hi"], f["ey"], f["bot"]
    cy = ey - 1
    L = length_of(s)
    tops = {}
    for (x, y) in sorted(D, key=lambda k: (k[1], k[0])):
        tops.setdefault(x, y)
    pitch = max(2, segl - 1)
    out = []
    xs = sorted(tops)
    i = 0
    for x in range(xs[0], xs[-1] + 1, pitch):
        ps = segs_spec[i % len(segs_spec)] if segs_spec else {}
        r2 = Rng(fnv("%d:%d:%s" % (int(ps.get("seed", s.get("seed", 0))), i, st)))
        bias = int(ps.get("bias", 0))
        th = int(ps.get("thickness", 1)) - 1
        back = x <= lo + 1
        stop = cy if not back else (ey + 1 if L == 0 else bot + L)
        if "seg_count" in s and back and L == 0:
            stop = max(stop, tops[x] + int(s["seg_count"]) * (segl - 1))
        n = 0
        cx = x - (segl - 1) // 2 + r2.below(2) - (1 if back else 0)
        ccy = tops[x] - (segl - 1) // 2 + (i % 2 if st == "coily" else r2.below(2))  # coils sit staggered, brick-wise
        while True:
            sz = max(2, min(5, r2.spread(segl, var if n else 0) + th))
            out.append((cx, ccy, sz, i, n))
            n += 1
            ccy += max(1, sz - 1)
            if back and L > 0:
                cx += -1 if r2.below(3) == 0 else 0
            cx += bias if n % 2 == 0 else 0
            if ccy + sz - 1 > stop:
                break
        i += 1
    return sorted(out, key=lambda c: (c[1] + c[2], c[0], c[3], c[4]))


def arc_key(k, cx2, cy):
    """Where a pixel of the crown's upper outline lies along it, back (-1024) over the top (0) to front (1024): a diamond angle in whole
    numbers (non-negative division, so both runtimes agree)."""
    dx, dy = 2 * k[0] - cx2, 2 * cy - 2 * k[1]
    q = (abs(dx) * 1024) // max(abs(dx) + abs(dy), 1)
    return q if dx >= 0 else -q




def spikes(f, s, rng, D):
    """Wild hair: `spikes` tapered locks (3 px wide at the root, down to 1 at the tip) rooted along the crown's upper outline, pointing
    out from it (back, up-back, up, up-front), each bent a step down for every 100 of (100 - stiffness) it walks: stiff hair stands,
    limp hair droops. -> {(x, y): tone}: a lock's upper or back edge lit (3), its other edge in shadow (1)."""
    stiff = pct(s.get("stiffness"), 60)
    n = max(1, int(s.get("spikes", 5)))
    cx2, cy = f["lo"] + f["hi"], f["ey"] - 1
    edge = [k for k in boundary(set(D)) if k[1] <= cy - 1 and (k[0], k[1] - 1) not in D]
    edge.sort(key=lambda k: (arc_key(k, cx2, cy), k[1], k[0]))
    out = {}
    for i in range(n):
        root = edge[(2 * i + 1) * len(edge) // (2 * n)]
        t = arc_key(root, cx2, cy)
        d = 4 if t < -700 else 5 if t < -250 else 6 if t <= 300 else 7
        side = -1 if t < 0 else 1
        ln = max(1, rng.spread(int(s.get("spike_len", 3)), 1))
        path = [(root, d)]
        bend = 0
        c = root
        for j in range(ln):
            bend += 100 - stiff
            if bend >= 100 and d in DROOP:
                bend -= 100
                d = DROOP[d][0 if side < 0 else 1]
            c = (c[0] + DIRS[d][0], c[1] + DIRS[d][1])
            path.append((c, d))
        for j, (c, dj) in enumerate(path):
            w = 3 if j <= 1 else (2 if ln == 1 else 1 + (2 * (ln - j) + ln - 2) // (ln - 1))  # 3 wide out of the crown, 1 at the tip
            if w == 1 and j > 0 and DIRS[dj][0] != 0 and DIRS[dj][1] != 0:
                c = (path[j - 1][0][0], c[1])  # a diagonal lock's tip steps straight, so it stays joined
            offs = [-1, 0, 1] if w >= 3 else ([-1, 0] if side < 0 else [0, 1]) if w == 2 else [0]
            across = dj in (0, 4)  # a sideways lock spans rows, the others columns
            for o in offs:
                q = (c[0], c[1] + o) if across else (c[0] + o, c[1])
                tn = 2
                if j > 0 and w >= 3 and o == offs[0]:
                    tn = 3
                elif j > 0 and w >= 2 and o == offs[-1]:
                    tn = 1
                if j == len(path) - 1 and j > 0:
                    tn = 2 if w > 1 else (3 if side < 0 else 2)
                if j > 0 or q not in D:
                    out[q] = tn
    return out


def hair(face_px, side, spec):
    """A hair part for this face: {"tones": {(x, y): 0..3}, "layer": {(x, y): "core"|"back"|"front"}} in the face's coordinates."""
    s = defaults(spec)
    st = s.get("style", "straight")
    if st == "bald":
        return {"tones": {}, "layer": {}}
    f = face_of(face_px, side)
    rng = Rng(fnv("%s:%s:%d" % ("hair", st, int(s.get("seed", 0)))))
    D, t0, cy = crown(f, s)
    F, lo, hi, ey, bot = f["F"], f["lo"], f["hi"], f["ey"], f["bot"]
    L = length_of(s)
    curly = st in ("curly", "coily")
    if st == "buzz":
        return buzz(f, D, cy)
    H = hang(f, s, rng) if not curly else {}
    M = set(D) | set(H)
    layer = {}
    for k in sorted(M, key=lambda k: (k[1], k[0])):
        x, y = k
        if y <= ey or (y <= ey + 1 and x <= lo + 1):
            layer[k] = "core"
        elif x <= lo - 1 and y <= bot + 2 and L >= 6:
            layer[k] = "front"  # long hair falls over the near shoulder
        else:
            layer[k] = "back"
    T = shade_base(f, s, M, D, layer)
    if curly:
        for (x0, y0, sz, _, _) in curls(f, s, rng, D):
            for dx, dy, t in clump(sz):
                k = (x0 + dx, y0 + dy)
                T[k] = t
                if k not in layer:
                    layer[k] = "core" if k[1] <= ey or (k[1] <= ey + 1 and k[0] <= lo + 1) else "back"
    elif st == "wild":  # the locks are firm (a jostled tuft would come apart); stiffness shapes them and damps the loose hair's motion
        for k, t in sorted(spikes(f, s, rng, D).items(), key=lambda kv: (kv[0][1], kv[0][0])):
            T[k] = t
            if k not in layer:
                layer[k] = "core"
    framed = set()
    if int(s.get("frame", 0)) > 0:
        for k, (t, ly) in sorted(frame(f, s, rng, curly).items(), key=lambda kv: (kv[0][1], kv[0][0])):
            if k not in T or ly == "front":
                T[k] = t
                layer[k] = ly
                framed.add(k)
    if int(s.get("tail", 0)) > 0:  # a ponytail behind the head, loose (back): it swings as the hair's dangle throws it
        for k, t in sorted(tail(f, s, D).items(), key=lambda kv: (kv[0][1], kv[0][0])):
            if k not in T:
                T[k] = t
                layer[k] = "back"
    win = {k for k in F if k[1] <= cy and k not in D and k[0] > (lo + hi) // 2 - 1}  # the forehead stays bare
    fr = int(s.get("fringe", 1))
    out = {}
    for k in sorted(T, key=lambda k: (k[1], k[0])):
        x, y = k
        if k in win and k not in framed:
            continue
        if k in F and y > cy and x > lo + 1 and k not in framed:
            if not (fr >= 2 and y == cy + 1 and st == "wild" and x < hi):
                continue  # the face below the brow stays bare (a wild fringe may lick the brow)
            layer[k] = "front"
        out[k] = T[k] - (1 if layer.get(k) == "back" and T[k] > 0 else 0)
    if fr >= 2 and st == "wild":  # wild bangs: the brow row's edge notched every other column
        for x in range((lo + hi + 1) // 2 + 1, hi + 1, 2):
            if (x, cy) in out and (x, cy) in F and (x, cy + 1) not in out:
                del out[(x, cy)]
    if fr >= 2:
        for k in sorted(out):
            if k[1] == cy and lo + 1 < k[0] and k in F:
                layer[k] = "front"  # bangs swing over the brow
    out = clean(out, set())
    return {"tones": out, "layer": {k: layer.get(k) or layer.get((k[0], k[1] - 1), "core") for k in out}}


def frame(f, s, rng, curly):
    """Locks that frame the face (spec frame 1 or 2, their width): one past the face's front edge, behind it (back), from the top of the
    face down to the hair's length, and one over the near cheek (front) from two rows under the eyes down as far. Curly hair draws them
    as chains of curls. -> {(x, y): (tone, layer)}."""
    fw = max(1, min(2, int(s.get("frame", 1))))
    L = length_of(s)
    lo, hi, top, ey, bot = f["lo"], f["hi"], f["top"], f["ey"], f["bot"]
    end = bot + max(1, L)
    out = {}
    locks = [(hi + 1, top, "back"), (lo + 2, ey + 2, "front")]
    if curly:
        segl = max(2, int(s.get("seg_len", 3)))
        for x0, y0, ly in locks:
            sz = segl if ly == "back" else min(segl, 3)  # over the cheek a curl is 3 at most (the face stays in view)
            y = y0 - (sz - 1) // 2
            n = 0
            while y + sz - 1 <= end + 1:
                cx = x0 - (sz - 1) // 2 + (n % 2 if ly == "back" else -(n % 2))
                if ly == "front":
                    cx = max(lo + 1, cx)
                for dx, dy, t in clump(sz):
                    if ly == "back" and cx + dx <= hi:
                        continue  # behind the face: only what shows past its edge
                    out[(cx + dx, y + dy)] = (t, ly)
                y += sz - 1
                n += 1
        return out
    for x0, y0, ly in locks:
        for w in range(fw):
            x = x0 + w
            e = end - (1 if w == fw - 1 and fw > 1 else 0) - rng.below(2)
            for y in range(y0, e + 1):
                t = 2
                if y == e:
                    t = 1
                elif ly == "back" and w == fw - 1:
                    t = 1  # the outer edge in shadow
                elif ly == "front" and w == 0 and y <= ey + 3:
                    t = 3  # the lock catches the light where it leaves the temple
                out[(x, y)] = (t, ly)
    return out


def tail(f, s, D):
    """A ponytail (Jackson, 2027-01-02: "medium-short blonde/platinum hair styles with tassel physics"): tied at the back of the crown
    a row over the eyes (a dark band, tone 0), two columns wide hanging `tail` rows (1..10) down behind the head and neck, a column back
    every fourth row, its last row one pixel (a tassel's tip), lit down its near column. -> {(x, y): tone}."""
    n = max(1, min(10, int(s.get("tail", 0))))
    lo, ey = f["lo"], f["ey"]
    back = min((x for (x, y) in D if y == ey - 1), default=lo) - 1  # behind the crown's back edge, at the tie's row
    out = {}
    y0 = ey - 1
    out[(back, y0)] = 0
    out[(back - 1, y0)] = 0
    for i in range(1, n + 1):
        x = back - i // 4
        y = y0 + i
        if i == n:
            out[(x - 1, y)] = 1
            continue
        out[(x - 1, y)] = 2 if i % 3 else 1
        out[(x, y)] = 3 if i <= 2 else 2
    return out


def buzz(f, D, cy):
    """Very short hair: the dome pressed to the scalp, its outline a shaded row and the scalp under it stippled (every other pixel a
    tone lighter), a high hairline, the face below the brow bare."""
    F, lo, hi = f["F"], f["lo"], f["hi"]
    cx = (lo + hi + 1) // 2
    out = {}
    for (x, y) in sorted(D, key=lambda k: (k[1], k[0])):
        on_scalp = (x, y) in F or (x, y + 1) in F or (x - 1, y) in F or (x + 1, y) in F
        if not on_scalp or y > cy:
            continue
        if x >= cx and y >= cy - 1 and (x, y) in F:
            continue  # a high hairline
        edge = (x, y) not in F
        out[(x, y)] = 1 if edge else (2 if (x + y) % 2 == 0 else 1)
    out = clean(out, set())
    return {"tones": out, "layer": {k: "core" for k in out}}


def shade_base(f, s, M, D, layer):
    """The base's tones: 2; a highlight (3) a row inside the crown's top, left of centre; 1 a row over the hair's underside and the back
    edge of hanging hair, a strand's parting every third column; 0 the underside of loose hair."""
    T = {}
    lo, hi, ey = f["lo"], f["hi"], f["ey"]
    cx = (lo + hi) // 2
    tops = {}
    for (x, y) in sorted(M, key=lambda k: (k[1], k[0])):
        tops.setdefault(x, y)
    st = s.get("style", "straight")
    streak = int(s.get("seed", 0)) % 3
    for (x, y) in sorted(M, key=lambda k: (k[1], k[0])):
        t = 2
        below = (x, y + 1) in M or (x, y + 1) in f["F"]
        if not below:
            t = 1 if layer.get((x, y)) == "core" else 0
        elif (x - 1, y) not in M and (x - 1, y) not in f["F"] and y > ey:
            t = 1
        if y - tops[x] == 1 and cx - 2 <= x <= cx + 1 and (x, y) in D and t == 2 and st != "wild":
            t = 3
        if st in ("straight", "long", "wavy") and y > ey + 1 and (x + streak) % 3 == 0 and t == 2:
            t = 1
        T[(x, y)] = t
    return T


# ---- beards ----
def beard(face_px, side, spec, tags=None):
    """A beard for this face: its base on the jaw (from the mouth's row down, behind the mouth and round the chin, a sideburn up to
    the ear), a moustache by the mouth, and loose strands below the chin (long and flowing), tapering. Layers: base 'core', strands
    'front' (over the torso)."""
    s = dict(conf().get("beard", {}))
    s.update(spec)
    L = beard_length(s, tags)
    f = face_of(face_px, side)
    F, lo, hi, ey, bot, nx = f["F"], f["lo"], f["hi"], f["ey"], f["bot"], f["nx"]
    my = ey + 2  # the mouth's row
    mouth = {(nx - 1, my), (nx, my)}
    T, layer = {}, {}
    if L == "none":
        return {"tones": T, "layer": layer}
    jaw0 = lo + 1  # the sideburn's column
    for (x, y) in sorted(F, key=lambda k: (k[1], k[0])):
        if L == "mustache":
            continue  # the moustache alone (below)
        if L == "stubble":
            if (y == bot or (y == bot - 1 and x >= nx)) and x > jaw0:
                T[(x, y)] = 1
            continue
        if y >= my and x >= jaw0 and (x, y) not in mouth:
            T[(x, y)] = 2
        elif y >= ey + 1 and x == jaw0:
            T[(x, y)] = 1  # the sideburn
    if L != "stubble":
        T[(nx - 2, my)] = T.get((nx - 2, my), 2)  # the moustache flanking the mouth
        if (nx + 1, my) in F:
            T[(nx + 1, my)] = 2
        if L == "flowing":
            T[(nx, my)] = 1  # a drooping moustache over half the mouth
        if L == "mustache":  # the moustache alone: over the mouth's corners and a row over them, its ends a pixel down
            for x in range(nx - 2, nx + 2):
                if (x, my - 1) in F:
                    T[(x, my - 1)] = 2
            for x in (nx - 2, nx + 1):
                if (x, my) in F:
                    T[(x, my)] = 2
    drop = {"stubble": 0, "mustache": 0, "short": 1, "medium": 3, "long": 4, "flowing": 7}[L]
    if drop:
        w0, w1 = nx - 3 + (1 if L == "short" else 0), hi - (1 if L in ("short", "medium") else 0)  # the chin's width under the mouth
        if L == "flowing":
            w0 = nx - 4
        for y in range(bot + 1, bot + drop + 1):
            dep = y - bot
            a, b = w0, w1
            if L == "medium":  # squared: a column in off the front from the second row
                b -= 1 if dep >= 2 else 0
            if L in ("long", "flowing"):
                a += (dep * 2) // 3 if L == "long" else (dep * 1) // 2  # tapering to a point
                b -= dep // 3 if L == "long" else dep // 3
            for x in range(a, b + 1):
                if dep == drop and (x == a or x == b) and b - a >= 2:
                    continue  # rounded tip
                T[(x, y)] = 2
    # shading: 2, the moustache's top and a strand down the middle lit, the back edge and the underside in shadow, one parting line
    out = {}
    mid = nx - 1
    for (x, y) in sorted(T, key=lambda k: (k[1], k[0])):
        t = T[(x, y)]
        if t == 2:
            if (x, y + 1) not in T and y >= bot:
                t = 1
            elif y > bot and (x - 1, y) not in T:
                t = 1
            elif y == my and x >= nx + 1:
                t = 3  # the moustache catches the light
            elif bot <= y <= bot + drop - 2 and x == mid:
                t = 3
            elif L == "flowing" and bot + 3 <= y <= bot + drop - 2 and x == mid + 2:
                t = 1  # a parting
        out[(x, y)] = t
        layer[(x, y)] = "core" if y <= bot + (1 if L in ("short", "medium", "long", "flowing") else 0) else "front"
    out = clean(out, {k for k in out if k in F})
    return {"tones": out, "layer": {k: layer.get(k, "core") for k in out}}


# ---- motion: the beard's loose strands sway mostly sideways (a renderer hook) ----
def sway_amount(pose, side):
    """How far (px, signed: + screen right) the loose strands' tips trail this frame: against the motion (a run's lean, a sideways
    jostle), up and down mostly ignored, capped by the part's own "sway" (default 1). Calm: never more than 2."""
    cap = max(0, min(2, int(side.get("sway", 1))))
    if cap == 0:
        return 0
    a = 0
    lean = pose.get("lean", 0) or 0
    if lean >= 6:
        a -= 1  # running forward: the beard trails back
    elif lean <= -6:
        a += 1
    j = pose.get("hair")
    if isinstance(j, (list, tuple)) and len(j) >= 2:
        if j[0] == "left":
            a -= 1 if int(j[1]) >= 2 else 0
        elif j[0] == "right":
            a += 1 if int(j[1]) >= 2 else 0
    w = pose.get("sway")  # a pose may set it (a wind)
    if w is not None:
        a = int(w)
    return max(-cap, min(cap, a))


def sway(px, pose, ctx):
    """The renderer hook: a beard's (or hair's) pixels {(x, y): colour} with its loose ones (ctx["loose"]: their set, ctx["root"]: the
    row they hang from) trailed sideways: each by round(amount x depth / deepest), so the root holds and the tip moves most (a shape that
    shears, never slides). A gap left inside a row is closed with the pixel beside it. Returns the moved pixels."""
    loose = ctx.get("loose") or set()
    a = sway_amount(pose, ctx.get("side", {}))
    if not a or not loose:
        return px
    root = int(ctx.get("root", 0))
    ks = sorted([k for k in px if k in loose], key=lambda k: (k[1], k[0]))
    if not ks:
        return px
    far = max(max(k[1] - root for k in ks), 1)
    out = {k: c for k, c in px.items() if k not in loose}
    for k in ks:
        dep = max(k[1] - root, 0)
        m = (2 * abs(a) * dep + far) // (2 * far)
        out[(k[0] + (m if a > 0 else -m), k[1])] = px[k]
    fills = {}
    for k in ks:  # a gap inside a row closed with its neighbour
        if k not in out and (k[0] - 1, k[1]) in out and (k[0] + 1, k[1]) in out:
            fills[k] = out[(k[0] + 1, k[1])] if a < 0 else out[(k[0] - 1, k[1])]
    out.update(fills)
    return out


def motion(j, side):
    """A hair part's jostle [dir, degree] bent by its own stiffness (sidecar "stiff", 0..100): stiff hair (>= 70) moves a degree less,
    limp hair (<= 30) a degree more, never past 2."""
    if not isinstance(j, (list, tuple)) or len(j) < 2:
        return j
    st = int(side.get("stiff", 50))
    deg = int(j[1]) - (1 if st >= 70 else 0) + (1 if st <= 30 else 0)
    return [j[0], max(0, min(2, deg))]


def parts(hair_px, side):
    """The renderer hook for hair_parts(): a generated hair's (core, back, front) by its sidecar's own layers ("loose": {"back": [[x, y],
    ...], "front": [...]}), not guessed. Each {(x, y): colour} in the hair's coordinates."""
    lz = side.get("loose") or {}
    back = {tuple(p) for p in lz.get("back", [])}
    front = {tuple(p) for p in lz.get("front", [])}
    core, b, fr = {}, {}, {}
    for k, c in hair_px.items():
        (b if k in back else fr if k in front else core)[k] = c
    return core, b, fr


# ---- a part: pixels and sidecar ----
def placed(res, joint):
    """The part's pixels moved to a canvas of their own (its top-left at 0, 0 or the face's, whichever is further up and left):
    (size, joint, tones, layer)."""
    T = res["tones"]
    if not T:
        return (1, 1), tuple(joint), {}, {}
    x0, y0, x1, y1 = bbox(T)
    sx, sy = -min(x0, 0), -min(y0, 0)
    tn = {(k[0] + sx, k[1] + sy): t for k, t in T.items()}
    ly = {(k[0] + sx, k[1] + sy): v for k, v in res["layer"].items()}
    return (x1 + sx + 1, y1 + sy + 1), (int(joint[0]) + sx, int(joint[1]) + sy), tn, ly


def make_part(face_px, face_side, kind, spec, tags=None):
    """A generated hair or beard for this face -> (size, {(x, y): (r, g, b, 255)}, sidecar). The sidecar carries the joint (the face's,
    moved with the canvas), the materials (the spec's ramp as the hair material, so a figure's hair ramp recolours it), the loose layers
    and, for a beard, the row its strands hang from and its sway; for a hair, its stiffness. FolkHair.make_part is the same."""
    res = beard(face_px, face_side, spec, tags) if kind == "beard" else hair(face_px, face_side, spec)
    tones = ramp(spec.get("ramp", "brunette"))
    size, joint, tn, ly = placed(res, face_side["joint"])
    px = {k: tones[tn[k]] + (255,) for k in sorted(tn, key=lambda k: (k[1], k[0]))}
    yx = sorted(ly, key=lambda k: (k[1], k[0]))
    sd = {"ai": True, "slot": kind, "rig": "folk", "kind": kind, "generated": "Util/folk_hair.py", "spec": spec, "joint": list(joint),
          "tolerance": 0, "materials": {"hair": ["#%02x%02x%02x" % t for t in tones]},
          "loose": {"back": [list(k) for k in yx if ly[k] == "back"], "front": [list(k) for k in yx if ly[k] == "front"]}}
    if kind == "beard":
        sd["sway"] = int(spec.get("sway", conf().get("beard", {}).get("sway", 1)))
        sd["root"] = joint[1] - int(face_side["joint"][1]) + face_of(face_px, face_side)["bot"] + 1
        sd["length"] = beard_length(dict(conf().get("beard", {}), **spec), tags)
    else:
        sd["stiff"] = pct(defaults(spec).get("stiffness"), 50)
    return size, px, sd


def image_of(size, px):
    from PIL import Image
    img = Image.new("RGBA", size, (0, 0, 0, 0))
    for k, c in px.items():
        img.putpixel(k, c)
    return img


# ---- the renderer's side (HOOKS.md: folk.py prepare() and frame() call these) ----
def parts(hair_px, side):
    """The renderer hook for hair_parts(): a generated hair's (core, back, front) by its sidecar's own layers ("loose": {"back": [[x, y],
    ...], "front": [...]}), not guessed. Each {(x, y): colour} in the hair's coordinates."""
    lz = side.get("loose") or {}
    back = {tuple(p) for p in lz.get("back", [])}
    front = {tuple(p) for p in lz.get("front", [])}
    core, b, fr = {}, {}, {}
    for k, c in hair_px.items():
        (b if k in back else fr if k in front else core)[k] = c
    return core, b, fr


def _generated(fig, ctx, key, kind):
    """A part made on the spot from the figure's "hair_spec" or "beard_spec" for its own face, recoloured by its ramps: (Image, sidecar)."""
    import uv, recolor
    from PIL import Image
    img = Image.open(uv.path(fig["head"])).convert("RGBA")
    p = img.load()
    fpx = {(x, y): p[x, y] for y in range(img.height) for x in range(img.width) if p[x, y][3]}
    size, px, sd = make_part(fpx, uv.load(uv.side_of(fig["head"])), kind, fig[key], fig.get("tags"))
    chosen = {m: recolor.ramp_of(m, n) for m, n in ctx["ramps"].items() if m in sd["materials"]}
    return recolor.recolor_part(image_of(size, px), sd, chosen, 0), sd


def prepare(fig, ctx):
    """After folk.prepare's split-hair block: a generated hair (a part whose sidecar has "loose", or the figure's "hair_spec" made for its
    face) layers by its sidecar (ctx["hair_parts"], ctx["hair_side"]); a figure's "beard" (a part with a joint) or "beard_spec" goes into
    ctx["beard"] (its pixels, sidecar, loose set, root row and place by the neck)."""
    import uv
    from folk import img_px
    if ctx.get("head") is None:
        return
    hs = None
    if fig.get("hair") and ctx.get("hair") is not None:
        hs = uv.load(uv.side_of(fig["hair"]))
    elif fig.get("hair_spec") and not fig.get("hair") and ctx.get("covers", "none") == "none":
        ctx["hair"], hs = _generated(fig, ctx, "hair_spec", "hair")
        ctx["hair_at"] = (-int(hs["joint"][0]), -int(hs["joint"][1]))
    if hs is not None and hs.get("loose") is not None and hs.get("joint"):
        ctx["hair_split"] = True
        ctx["hair_side"] = hs
        ctx["hair_parts"] = parts(img_px(ctx["hair"]), hs)
    bs = None
    if fig.get("beard"):
        bs = uv.load(uv.side_of(fig["beard"]))
        bimg = uv.recolored(fig["beard"], ctx["ramps"], ctx["spec"])[0]
    elif fig.get("beard_spec"):
        bimg, bs = _generated(fig, ctx, "beard_spec", "beard")
    if bs is not None:
        lz = bs.get("loose") or {}
        js = bs.get("joint", [0, 0])
        ctx["beard"] = {"px": img_px(bimg), "side": bs, "loose": {tuple(p) for p in lz.get("back", []) + lz.get("front", [])},
                        "root": int(bs.get("root", 0)), "at": (-int(js[0]), -int(js[1]))}


def beard_layer(ctx, pose, neck):
    """The beard's layer for folk.frame's head stack: (pixels swayed for this pose, top-left, owner)."""
    import folk_materials as FM
    b = ctx["beard"]
    return (sway(b["px"], pose, b), (neck[0] + b["at"][0], neck[1] + b["at"][1]), FM.HAIR)


# ---- the generated set ----
def face_px_of(face_id):
    import uv
    from PIL import Image
    png = "%s/%s-face-ai.png" % (PARTS, face_id)
    img = Image.open(os.path.join(ROOT, png)).convert("RGBA")
    p = img.load()
    return {(x, y): p[x, y] for y in range(img.height) for x in range(img.width) if p[x, y][3]}, uv.load(uv.side_of(png))


def make(entry):
    """One generated part (a hair_gen.parts entry: id, face, kind, spec, tags, title) -> (image, sidecar)."""
    fpx, side = face_px_of(entry["face"])
    size, px, sd = make_part(fpx, side, entry.get("kind", "hair"), entry["spec"], entry.get("tags"))
    sd = dict({"title": entry.get("title", entry["id"].replace("-", " ")) + " ??", "face": entry["face"]}, **sd)
    if entry.get("tags"):
        sd["tags_in"] = entry["tags"]
    return image_of(size, px), sd


def dumps(sd):
    """A sidecar as JSON, one key a line, its pixel lists kept on one line each."""
    rows = []
    for k, v in sd.items():
        if k == "loose":
            v = "{" + ", ".join('"%s": %s' % (n, json.dumps(v[n], separators=(",", ":"))) for n in ("back", "front")) + "}"
        else:
            v = json.dumps(v)
        rows.append(' "%s": %s' % (k, v))
    return "{\n" + ",\n".join(rows) + "\n}\n"


def cmd_gen(a):
    import figure
    for e in conf().get("parts", []):
        img, sd = make(e)
        png = os.path.join(ROOT, PARTS, e["id"] + "-ai.png")
        img.save(png)
        with open(os.path.splitext(png)[0] + ".json", "w") as fh:
            fh.write(dumps(sd))
        figure.tres_for(png, sd)  # a SpritePart beside it (the Tavern's lists)
        print("wrote", os.path.relpath(png, ROOT), img.size)


# ---- review sheets ----
HOOK_PY = [  # HOOKS.md's folk.py patch as (find, replace): the sample sheets lay it over folk.py in memory until it is applied
    ("import folk_face\n", "import folk_face\nimport folk_hair  # generated hair layers and beards (Util/folk_hair.py)\n"),
    ("    folk_face.prepare(fig, ctx)  # the nose and mouth",
     "    folk_hair.prepare(fig, ctx)  # a generated hair's own layers, a beard (Util/folk_hair.py)\n    folk_face.prepare(fig, ctx)  # the nose and mouth"),
    ("        hj = FM.hair_of(fig, ctx, pose, FM.HAIR)\n",
     "        hj = FM.hair_of(fig, ctx, pose, FM.HAIR)\n        if ctx.get(\"hair_side\"):\n            hj = folk_hair.motion(hj, ctx[\"hair_side\"])  # its own stiffness\n"),
    ("        stack.append((folk_face.pixels(ctx, pose, hp), at, FM.HEAD))  # the face's shading (Util/folk_face.py)\n",
     "        stack.append((folk_face.pixels(ctx, pose, hp), at, FM.HEAD))  # the face's shading (Util/folk_face.py)\n"
     "        if ctx.get(\"beard\"):\n            stack.append(folk_hair.beard_layer(ctx, pose, (nx, ny)))  # a beard on the jaw, its strands swaying\n"),
]


def hooked_folk():
    """Util/folk.py with the hooks: itself once they are applied, else its source with HOOK_PY laid over it, loaded as "folk"."""
    import folk
    if hasattr(folk, "folk_hair"):
        return folk
    import types
    src = open(folk.__file__).read()
    for a, b in HOOK_PY:
        if src.count(a) != 1:
            raise SystemExit("folk.py changed: the hook's anchor %r is not there once" % a.strip()[:60])
        src = src.replace(a, b)
    m = types.ModuleType("folk")
    m.__file__ = folk.__file__
    sys.modules["folk"] = m
    exec(compile(src, folk.__file__, "exec"), m.__dict__)
    return m


SHOTS = "/mnt/project-files/screenshots/tavern"
LOOKS = [  # (face, hair, beard, skin) on the hedge mage's body
    ("smooth", "gen-hair-wizard-gray", "gen-beard-wizard-gray", "#c8a070"),
    ("brown-hair", "gen-hair-brunette-wild", None, None),
    ("purple-hair", "gen-hair-long-chestnut", "gen-beard-sage-white", None),
    ("messy", "gen-hair-curly-shoulder-blond", "gen-beard-short-chestnut", None),
    ("spiky-brown", "gen-hair-wild-ginger", "gen-beard-long-ginger", None),
    ("halfling", "gen-hair-curly-auburn", None, None),
]


def cmd_sample(a):
    """hair-heads.png: every generated part on its face at 8x, over its layer map (grey core, blue behind, orange in front);
    hair-motion.png: walk and run strips at 6x on the hedge mage (loose hair jostling, beards swaying); hair-run.gif."""
    from PIL import Image
    import rig
    os.makedirs(a.out, exist_ok=True)
    es = conf().get("parts", [])
    Z, W, H = 8, 20, 24
    per = 8
    sheet = Image.new("RGBA", (W * per * Z, H * 2 * Z * ((len(es) + per - 1) // per)), (70, 74, 86, 255))
    for i, e in enumerate(es):
        fpx, side = face_px_of(e["face"])
        png = os.path.join(ROOT, PARTS, e["id"] + "-ai.png")
        img = Image.open(png).convert("RGBA")
        sd = json.load(open(os.path.splitext(png)[0] + ".json"))
        j, fj = sd["joint"], side["joint"]
        back = {tuple(p) for p in sd["loose"]["back"]}
        front = {tuple(p) for p in sd["loose"]["front"]}
        for row in range(2):
            tile = Image.new("RGBA", (W, H), (0, 0, 0, 0))
            for (x, y), c in fpx.items():
                if 0 <= x + 5 < W and 0 <= y + 5 < H:
                    tile.putpixel((x + 5, y + 5), c)
            px = img.load()
            for y in range(img.height):
                for x in range(img.width):
                    if px[x, y][3]:
                        c = px[x, y]
                        if row:
                            c = (230, 130, 60, 255) if (x, y) in front else (70, 130, 230, 255) if (x, y) in back else (200, 200, 205, 255)
                        X, Y = x + 5 + fj[0] - j[0], y + 5 + fj[1] - j[1]
                        if 0 <= X < W and 0 <= Y < H:
                            tile.putpixel((X, Y), c)
            sheet.alpha_composite(tile.resize((W * Z, H * Z), Image.NEAREST), ((i % per) * W * Z, ((i // per) * 2 + row) * H * Z))
    sheet.save(os.path.join(a.out, "hair-heads.png"))
    print("wrote", os.path.join(a.out, "hair-heads.png"))
    folk = hooked_folk()
    base = rig.load("Assets/uv/folk/presets/mage-ai.json")
    rows, gif = [], []
    for face, hp, bp, skin in LOOKS:
        f = dict(base)
        f["head"] = "%s/%s-face-ai.png" % (PARTS, face)
        f["hair"] = "%s/%s-ai.png" % (PARTS, hp)
        if bp:
            f["beard"] = "%s/%s-ai.png" % (PARTS, bp)
        if skin:
            f["ramps"] = dict(base["ramps"], skin=skin)
        ctx = folk.prepare(f)
        st = folk.stand(f["style"])
        A = folk.anims(f["style"])
        fr = []
        for n in ("walk", "run"):
            for k, p in enumerate(A[n]["frames"]):
                pose = folk.folk_body.posed(f, folk.full(f["style"], p), st, n, k)
                fr.append(folk.frame(f, ctx, pose, {"a": n, "k": k}).crop((4, 0, 28, 30)))
        rows.append(fr)
        gif.append(fr[8:])
    Z = 6
    W, H = 24, 30
    s2 = Image.new("RGBA", (W * len(rows[0]), H * len(rows)), (70, 74, 86, 255))
    for r, fr in enumerate(rows):
        for c, im in enumerate(fr):
            s2.alpha_composite(im, (c * W, r * H))
    s2.resize((s2.width * Z, s2.height * Z), Image.NEAREST).save(os.path.join(a.out, "hair-motion.png"))
    print("wrote", os.path.join(a.out, "hair-motion.png"))
    frames = []
    for k in range(8):
        im = Image.new("RGBA", (W * len(gif), H), (70, 74, 86, 255))
        for r, fr in enumerate(gif):
            im.alpha_composite(fr[k], (r * W, 0))
        frames.append(im.resize((im.width * Z, H * Z), Image.NEAREST).convert("P", palette=Image.ADAPTIVE))
    frames[0].save(os.path.join(a.out, "hair-run.gif"), save_all=True, append_images=frames[1:], duration=90, loop=0)
    print("wrote", os.path.join(a.out, "hair-run.gif"))


def main():
    import argparse
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = p.add_subparsers(dest="cmd", required=True)
    sub.add_parser("gen").set_defaults(fn=cmd_gen)
    sm = sub.add_parser("sample")
    sm.add_argument("--out", default=SHOTS)
    sm.set_defaults(fn=cmd_sample)
    a = p.parse_args()
    a.fn(a)


if __name__ == "__main__":
    main()
