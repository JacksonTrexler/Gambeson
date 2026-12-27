#!/usr/bin/env python3
"""Gambeson UV-mapped animation (docs/sprite-components.md section 10, docs/plans/animation-direction.md): one hand-drawn base per animation
and body, whose pixels are texture coordinates (R = u, G = v, B = region id), dressed by small flat outfit textures, with the head, eyes,
hair or helmet and weapon placed on the base's per-frame anchors. The reference composer: addons/paperdoll/uv_figure.gd does the same in
Godot, pixel for pixel (Tests/uv_walk_test.gd).

  python3 Util/uv.py bake Assets/uv/walk-medium-ai.txt          # the lettered drawing -> walk-medium-ai.png + .json (anchors)
  python3 Util/uv.py derive Assets/uv/walk-medium-ai.png --body lanky   # another body by the seam tool (parts.seam_px); anchors move along
  python3 Util/uv.py compose Assets/uv/figures/<f>.json [out.png]       # a figure's frames in a strip (default: next to the spec)
  python3 Util/uv.py sheet [--out docs/sprite-ref/uv-walk.png] [--gifs docs/sprite-ref/uv-walk]   # every figure: 1x and 4x rows, a GIF each
  python3 Util/uv.py refs                                         # docs/sprite-ref/dye.png, tilt.png, monster-eyes.png (section 11)
  python3 Util/uv.py check                                        # (parts.py check runs it too)

A figure spec (Assets/uv/figures/*.json): base, textures (bottom to top; the topmost opaque texel wins, so boots or gloves can lie over an
outfit), ramps (material -> ramp name in Assets/parts/ramps.json: skin colour is a ramp, not a texture), head, eyes (open, half, closed),
hair, helmet (its sidecar `covers`: hair hides the hair, full hides head, eyes and hair), weapon (its class picks the hand), tags (sprite
tags, Assets/parts/sprite_tags.json: a monster gets the monster eyes unless it names its own), look (n, ne, ... nw, or a list per frame:
the head layers shift 1 px on the neck anchor). A ramp named "#rrggbb" is a dye (recolor.dye_ramp): any colour at all. Plain PIL.
"""
import argparse, glob, json, math, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from tres import ROOT, die, rel
from PIL import Image, ImageDraw, ImageFont
import parts, rig
from recolor import ramp_of, recolor_part

UV = "Assets/uv"
# the humanoid rig (Assets/rigs/humanoid.json): its regions, and a drawing's letters with the region each letter's pixels carry
REGIONS = rig.regions_of("humanoid")
GLOVES = 5
LETTERS = rig.letters_of("humanoid")
NAMES = parts.ORIENTS  # compass, 22.5 degrees apart from east, counter-clockwise (PartOps.NAMES)
GRIP = (12, 12)
GROUND = (90, 143, 60, 255)
# a head's 1 px look (section 11): the head, eyes, hair and helmet shift so on the neck anchor (PartOps.LOOK)
LOOK = {"n": (0, -1), "ne": (1, -1), "e": (1, 0), "se": (1, 1), "s": (0, 1), "sw": (-1, 1), "w": (-1, 0), "nw": (-1, -1)}  # the grass tile, behind the review sheet and GIFs


def path(p):
    return p if os.path.isabs(p) else os.path.join(ROOT, p)


def load(p):
    with open(path(p)) as f:
        return json.load(f)


def side_of(png):
    return os.path.splitext(path(png))[0] + ".json"


def rnd(x):
    return int(math.floor(x + 0.5))  # Godot's roundi for the halves we meet (non-negative)


def spread(i, n, m):
    """Index i of n spread over m: the same index when they agree, the ends kept, middles dropped or repeated."""
    if n == m:
        return i
    if n <= 1:
        return (m - 1) // 2
    return min(m - 1, rnd(i * (m - 1) / (n - 1)))


# ---- bake: a lettered drawing -> the UV base and its anchors ----
def parse_drawing(txt):
    blocks, cur = [], None
    for line in open(path(txt)).read().splitlines():
        if line.startswith("#") or not line.strip():
            continue
        if line == "rest" or line.startswith("frame "):
            words = line.split()
            cur = {"name": words[1] if len(words) > 1 else "rest", "rows": [],
                   "opts": dict(w.split("=", 1) for w in words[2:])}  # grip=N (both hands), grip_l=, grip_r=, weapon=over
            blocks.append(cur)
        else:
            cur["rows"].append(line)
    return blocks[0], blocks[1:]


def letters(rows, y0):
    out = {}
    for r, line in enumerate(rows):
        for c, ch in enumerate(line):
            if ch != ".":
                if ch not in LETTERS:
                    die("unknown letter %r at row %d col %d" % (ch, r, c))
                out.setdefault(ch, []).append((c - 8, r + y0))
    return out


def map_part(fpx, rpx):
    """A part's frame pixels -> its rest pixels' (u, v): row for row, pixel for pixel, spread."""
    out = {}
    fy = sorted({y for _, y in fpx})
    ry = sorted({y for _, y in rpx})
    for i, y in enumerate(fy):
        fx = sorted(x for x, yy in fpx if yy == y)
        rv = ry[spread(i, len(fy), len(ry))]
        rx = sorted(x for x, yy in rpx if yy == rv)
        for k, x in enumerate(fx):
            out[(x, y)] = (rx[spread(k, len(fx), len(rx))] + 8, rv)
    return out


def anchors(L):
    def grip(ch, outer):  # the hand's outer top pixel: a weapon held there rises beside the arm, not across it
        y = min(y for _, y in L[ch])
        return [outer(x for x, yy in L[ch] if yy == y), y, 0]

    def bottom(ch):
        y = max(y for _, y in L[ch])
        xs = [x for x, yy in L[ch] if yy == y]
        return [(min(xs) + max(xs)) // 2, y]

    ny = min(y for _, y in L["n"])
    nx = [x for x, y in L["n"] if y == ny]
    return {"neck": [(min(nx) + max(nx) + 1) // 2, ny], "hand_l": grip("h", min), "hand_r": grip("H", max),
            "foot_l": bottom("f"), "foot_r": bottom("F"),
            "seams": {"leg": min(y for ch in "lr" for _, y in L[ch]), "torso": min(y for _, y in L["t"]) + 3}}


def cmd_bake(a):
    if rig.is_rig_drawing(a.txt):  # another body plan (`rig canine`): Util/rig.py bakes it by its rig file
        return rig.bake(a.txt)
    rest, frames = parse_drawing(a.txt)
    R = letters(rest["rows"], 0)  # rest rows are texture rows v
    cell, origin = 32, (16, 30)
    img = Image.new("RGBA", (cell * len(frames), cell), (0, 0, 0, 0))
    out = []
    for f, fr in enumerate(frames):
        if len(fr["rows"]) != 18:
            die("frame %s: 18 rows (y -17..0), not %d" % (fr["name"], len(fr["rows"])))
        L = letters(fr["rows"], -17)
        for ch, fpx in L.items():
            if ch not in R:
                die("frame %s: %r is not in rest" % (fr["name"], ch))
            for (x, y), (u, v) in map_part(fpx, R[ch]).items():
                img.putpixel((f * cell + origin[0] + x, origin[1] + y), (u, v, LETTERS[ch], 255))
        an = anchors(L)
        o = fr["opts"]
        for h in ("l", "r"):
            an["hand_" + h][2] = int(o.get("grip_" + h, o.get("grip", 0)))  # the held weapon's turn on this frame (22.5 degree steps)
        if o.get("weapon"):
            an["weapon"] = o["weapon"]
        out.append(dict(name=fr["name"], **an))
    png = os.path.splitext(path(a.txt))[0] + ".png"
    img.save(png)
    stem = os.path.basename(png)[:-4]
    side = {"title": "%s ??" % stem.replace("-ai", "").replace("-", " "), "ai": True, "uv": True, "anim": stem.split("-")[0],
            "body": stem.split("-")[1], "drawn": rel(path(a.txt)), "cell": cell, "origin": list(origin), "texture": [16, 24],
            "regions": {str(k): v for k, v in REGIONS.items()}, "fps": 6,
            "rest": rest["rows"], "frames": out}  # rest: the texture's part letters (v rows, u columns): derive reads a pixel's part from its texel
    with open(side_of(png), "w") as f:
        json.dump(side, f, indent=1)
        f.write("\n")
    print("wrote", rel(png), "and its sidecar:", len(frames), "frames")


# ---- derive: another body type by the seam tool ----
def frame_px(img, f, cell, origin):
    px = img.load()
    return {(x - origin[0], y - origin[1]): px[f * cell + x, y] for y in range(cell) for x in range(cell) if px[f * cell + x, y][3]}


GROUP = {"n": "neck", "t": "chest", "b": "waist", "s": "hips", "L": "arm_l", "h": "arm_l", "R": "arm_r", "H": "arm_r",
         "l": "leg_l", "k": "leg_l", "f": "leg_l", "r": "leg_r", "K": "leg_r", "F": "leg_r"}
MERGE = ("leg_l", "leg_r", "neck", "hips", "waist", "chest", "arm_l", "arm_r")  # later groups draw over earlier ones
FEET = "fF"


def letter(rest, c):
    """A UV pixel's body part: its texel's letter in the base's rest drawing ('.' off it)."""
    u, v = c[0], c[1]
    return rest[v][u] if v < len(rest) and u < len(rest[v]) else "."


def widen(D, n):
    """|n| middle columns of a part repeated (n > 0) or cut (n < 0) at its own middle: floor(n/2) to the left, the rest to the right."""
    if not n or not D:
        return D, 0, 0
    xs = [k[0] for k in D]
    c = (min(xs) + max(xs)) // 2
    wl = n // 2
    D = parts.seam_px(D, "x", c, wl, -1)
    return parts.seam_px(D, "x", c + 1, n - wl, 1), wl, n - wl


def moved(D, dx, dy):
    return {(x + dx, y + dy): c for (x, y), c in D.items()} if dx or dy else D


def thicken(D, n, side, only=None):
    """Each row's outer pixel (side -1: leftmost, 1: rightmost) repeated outward n times, or n < 0 cut (a row keeps one pixel). `only`:
    a test on a pixel's colour picking the rows' pixels this applies to (the rest stay)."""
    if not n:
        return D
    pick = {k: c for k, c in D.items() if only is None or only(c)}
    out = {k: c for k, c in D.items() if k not in pick}
    for y in sorted({y for _, y in pick}):
        xs = sorted(x for x, yy in pick if yy == y)
        if side > 0:
            xs.reverse()  # outermost first
        row = {(x, y): pick[(x, y)] for x in xs}
        if n > 0:
            for i in range(1, n + 1):
                row[(xs[0] + side * i, y)] = pick[(xs[0], y)]
        else:
            for x in xs[:min(-n, len(xs) - 1)]:
                del row[(x, y)]
        out.update(row)
    return out


def outer(D, y, side):
    xs = [x for x, yy in D if yy == y]
    return (max(xs) if side > 0 else min(xs)) if xs else None


def shear(D, n, sign):
    """A limb turned: each row shifted sideways by n * sign at its bottom row, 0 at its top, rounded half up (integers in both runtimes).
    Returns (pixels, the shift by row)."""
    if not n or not sign or not D:
        return D, lambda y: 0
    top, bot = min(y for _, y in D), max(y for _, y in D)
    span = max(1, bot - top)
    m = abs(n)

    def at(y):
        q = (m * max(0, y - top) * 2 + span) // (2 * span)
        return sign * (q if n > 0 else -q)

    return {(x + at(y), y): c for (x, y), c in D.items()}, at


def sgn(v):
    return (v > 0) - (v < 0)


def derive_frame(px, fr, P, rest, anim=""):
    """A frame on a figure's composed body parameters (Util/body.py compose; docs/sprite-components.md section 12): pixels relative to O
    and its anchors. Global row seams (bottom up: shin, thigh, chest, neck: rows repeated or cut, everything above moves); then each
    part (a pixel's part is its texel's letter in `rest`) on its own: arm row seams, widths at a part's middle (arms ride the chest and
    shoulders, legs the hips), the arm joint dropped, the shoulder's ends cut, limbs and feet thickened outward, arms and legs sheared
    (`<anim>.arm_turn`, `<anim>.stride`, the way the frame already swings); anchor offsets last. UvFigure.derive_frame is the same."""
    g = lambda k: P.get(k, 0) or 0
    an = {k: list(v) for k, v in fr.items() if k not in ("name", "seams") and isinstance(v, list)}
    leg, torso = fr["seams"]["leg"], fr["seams"]["torso"]
    ll, lu, ch, nh = g("leg_lower_h"), g("leg_upper_h"), g("chest_h"), g("neck_h")
    shift = 0
    for at0, n in ((leg + 2, ll), (leg, lu), (torso, ch), (fr["neck"][1], nh)):
        at = at0 - shift
        if n:
            px = parts.seam_px(px, "y", at, n, -1)
            for a in an.values():
                if a[1] <= at:
                    a[1] -= n
        shift += n
    G = {m: {} for m in MERGE}
    for k, c in px.items():
        G[GROUP.get(letter(rest, c), "chest")][k] = c
    rh = parts.table("body_params")
    for side, s in (("l", -1), ("r", 1)):
        A, hand = G["arm_" + side], an.get("hand_" + side)
        if A:
            top = min(y for _, y in A)
            for at, n in ((top + 4, g("arm_lower_h")), (top + 1, g("arm_upper_h"))):
                if n:
                    A = parts.seam_px(A, "y", at, n, 1)
                    if hand and hand[1] > at:
                        hand[1] += n
        G["arm_" + side] = A
    G["chest"], cl, cr = widen(G["chest"], g("chest_w"))
    G["waist"], _, _ = widen(G["waist"], g("waist_w"))
    G["hips"], hl, hr = widen(G["hips"], g("hips_w"))
    sw = g("shoulder_w")
    for side, s, dx, lx in (("l", -1, -(cl + sw // 2), -hl), ("r", 1, cr + sw - sw // 2, hr)):
        G["arm_" + side] = moved(G["arm_" + side], dx, g("shoulder_drop"))
        G["leg_" + side] = moved(G["leg_" + side], lx, 0)
        for k, d in (("hand_" + side, (dx, g("shoulder_drop"))), ("foot_" + side, (lx, 0))):
            if k in an:
                an[k][0] += d[0]
                an[k][1] += d[1]
    cut = g("shoulder_slope")
    if cut > 0 and G["chest"]:
        y0 = min(y for _, y in G["chest"])
        xs = sorted(x for x, y in G["chest"] if y == y0)
        cut = min(cut, max(0, (len(xs) - 2) // 2))
        for x in xs[:cut] + xs[len(xs) - cut:]:
            del G["chest"][(x, y0)]
    for side, s in (("l", -1), ("r", 1)):
        hand, foot = an.get("hand_" + side), an.get("foot_" + side)
        A = G["arm_" + side]
        if hand:
            before = outer(A, hand[1], s)
        A = thicken(A, g("limb_w"), s)
        if hand and before is not None:
            hand[0] += outer(A, hand[1], s) - before
        L = thicken(G["leg_" + side], g("limb_w"), s, lambda c: letter(rest, c) not in FEET)
        L = thicken(L, g("feet_w"), s, lambda c: letter(rest, c) in FEET)
        if hand:
            A, at = shear(A, g(anim + ".arm_turn"), sgn(fr["hand_" + side][0] - rh["rest_hands"]["hand_" + side]))
            hand[0] += at(hand[1])
        if foot:
            L, at = shear(L, g(anim + ".stride"), sgn(fr["foot_" + side][0] - rh["rest_feet"]["foot_" + side]))
            foot[0] += at(foot[1])
        G["arm_" + side], G["leg_" + side] = A, L
    out = {}
    for m in MERGE:
        out.update(G[m])
    for k, a in an.items():
        o = P.get("anchor." + k)
        if o:
            a[0] += o[0]
            a[1] += o[1]
    nf = {k: (an[k] if k in an else v) for k, v in fr.items()}
    nf["seams"] = {"leg": leg - ll, "torso": torso - ll - lu}
    return out, nf


def params_of(body="medium", tags=(), override=None):
    import body as bodyp
    return bodyp.compose(body, tags, override)


def derived(base, body="medium", tags=(), override=None):
    """A base on a figure's body parameters: (Image, frames, pixels lost, sidecar). As drawn when nothing it reads differs."""
    import body as bodyp
    side = load(side_of(base))
    img = Image.open(path(base)).convert("RGBA")
    R = bodyp.relevant(params_of(body, tags, override), side.get("anim", ""))
    if not R:
        return img, side["frames"], 0, side
    cell, o = side["cell"], side["origin"]
    out = Image.new("RGBA", img.size, (0, 0, 0, 0))
    frames, lost = [], 0
    for f, fr in enumerate(side["frames"]):
        px, nf = derive_frame(frame_px(img, f, cell, o), fr, R, side["rest"], side.get("anim", ""))
        for (x, y), c in px.items():
            if 0 <= x + o[0] < cell and 0 <= y + o[1] < cell:
                out.putpixel((f * cell + x + o[0], y + o[1]), c)
            else:
                lost += 1
        frames.append(nf)
    return out, frames, lost, side


def cmd_derive(a):
    for body in a.body:
        img, frames, lost, side = derived(a.base, body)
        if lost:
            die("%s on %s: %d pixels leave the cell" % (a.base, body, lost))
        out = path(a.base).replace("-medium", "-" + body, 1)
        img.save(out)
        v = dict(side, body=body, frames=frames, derived_from=rel(path(a.base)), title=side["title"].replace(" ??", "") + " %s ??" % body)
        v.pop("drawn", None)
        with open(side_of(out), "w") as f:
            json.dump(v, f, indent=1)
            f.write("\n")
        print("derived", rel(out))


# ---- compose ----
def recolored(png, ramps, spec):
    side = load(side_of(png))
    chosen = {m: ramp_of(m, n) for m, n in ramps.items() if m in side.get("materials", {})}
    return recolor_part(Image.open(path(png)), side, chosen, side.get("tolerance", spec["tolerance"])), side


def _after(a, op):
    return {"h": (180 - a) % 360, "v": (-a) % 360, "rot": (a + 180) % 360, "t": (-90 - a) % 360}.get(op, a)


def orient_ops(rest):
    out = {}
    for ops in parts.OPS:
        a = NAMES.index(rest) * 22.5
        for op in ops:
            a = _after(a, op)
        out.setdefault(NAMES[rnd(a / 22.5) % 16], ops)
    return out


def orient_source(bases, want):
    """PartOps.orient_source: the drawing and flips that make `want` (the nearest reachable one if none does)."""
    for b in bases:
        if want in orient_ops(b):
            return b, orient_ops(b)[want]
    best, gap = (bases[0], []), 999
    for b in bases:
        for n, ops in orient_ops(b).items():
            d = abs((NAMES.index(n) * 22.5 - NAMES.index(want) * 22.5 + 180) % 360 - 180)
            if d < gap - 0.001:
                gap, best = d, (b, ops)
    return best


def turn(p, op):
    x, y = p[0] - GRIP[0], p[1] - GRIP[1]
    x, y = {"h": (-x, y), "v": (x, -y), "rot": (-x, -y), "t": (y, x)}.get(op, (x, y))
    return x + GRIP[0], y + GRIP[1]


def put(dst, img, at):
    """Opaque pixels of img onto dst with img's (0, 0) at `at`; what falls off the cell is dropped."""
    px = img.load()
    for y in range(img.height):
        for x in range(img.width):
            if px[x, y][3]:
                X, Y = at[0] + x, at[1] + y
                if 0 <= X < dst.width and 0 <= Y < dst.height:
                    dst.putpixel((X, Y), px[x, y])


def weapon_pixels(png, grip, ramps, spec):
    """The weapon's pixels, relative to its grip, at the orientation its class's rest + the anchor's grip index names."""
    side = load(side_of(png))
    wc = parts.table("weapons")["classes"][side["class"]]
    rest = wc["rest"]
    want = NAMES[(NAMES.index(rest) + grip) % 16]
    bases = [rest] + [o for o in wc.get("drawn", []) if os.path.exists(path(png).replace("-%s-" % rest, "-%s-" % o))]
    src, ops = orient_source(bases, want)
    img, _ = recolored(png if src == rest else path(png).replace("-%s-" % rest, "-%s-" % src), ramps, spec)
    px = img.load()
    out = {}
    for y in range(img.height):
        for x in range(img.width):
            if px[x, y][3]:
                p = (x, y)
                for op in ops:
                    p = turn(p, op)
                out[(p[0] - GRIP[0], p[1] - GRIP[1])] = px[x, y]
    return out, wc["hand"]


def look_at(fig, fr, f, look=None):
    """The head's look on frame f: the caller's, else the figure's (one for all frames, or a list per frame), else the frame's own."""
    want = look or fig.get("look")
    if isinstance(want, list):
        want = want[f % len(want)]
    return LOOK.get(want or fr.get("look") or "", (0, 0))


def compose(fig, look=None):
    """A figure's frames: [Image (cell x cell)]. `look` (n, ne, ... nw) turns every frame's head 1 px that way (UvFigure.compose)."""
    if rig.is_rig(fig):  # another body plan: Util/rig.py composes it (UvRig)
        return rig.compose(fig, look)
    spec = parts.table("spec")
    base, frames, _, side = derived(fig["base"], fig.get("body", "medium"), fig.get("tags", []), fig.get("params"))  # its body parameters
    side = dict(side, frames=frames)
    cell, O = side["cell"], side["origin"]
    ramps = fig.get("ramps", {})
    texs = [recolored(t, ramps, spec)[0].load() for t in fig["textures"]]
    tw, th = side["texture"]
    eye_at = parts.table("bodies")["bodies"]["medium"]["eyes"]["at"][0]
    helmet = load(side_of(fig["helmet"])) if fig.get("helmet") else {}
    covers = helmet.get("covers", "none")
    head = recolored(fig["head"], ramps, spec)[0] if fig.get("head") and covers != "full" else None
    eye = fig.get("eyes") or parts.tag_default(fig.get("tags", []), "eyes")  # a monster's glowing eyes unless it names its own
    eyes = recolored("%s/eyes/eyes-%s-ai.png" % (UV, eye), ramps, spec)[0] if head and eye else None
    hair = recolored(fig["hair"], ramps, spec)[0] if fig.get("hair") and covers == "none" else None
    helm = recolored(fig["helmet"], ramps, spec)[0] if fig.get("helmet") else None
    weapon = weapon_pixels(fig["weapon"], 0, ramps, spec) if fig.get("weapon") else None
    bp = base.load()
    out = []
    for f, fr in enumerate(side["frames"]):
        img = Image.new("RGBA", (cell, cell), (0, 0, 0, 0))
        hands = []

        def held(img, fr):
            wpx, hand = weapon
            hx, hy, grip = fr["hand_" + hand]
            if grip:
                wpx, _ = weapon_pixels(fig["weapon"], grip, ramps, spec)
            for (x, y), c in wpx.items():
                X, Y = O[0] + hx + x, O[1] + hy + y
                if 0 <= X < cell and 0 <= Y < cell:
                    img.putpixel((X, Y), c)

        if weapon and fr.get("weapon") != "over":  # under the body (the default): the arm and fist cover the blade's root and grip
            held(img, fr)
        for y in range(cell):
            for x in range(cell):
                u, v, reg, al = bp[f * cell + x, y]
                if not al:
                    continue
                for t in reversed(texs):
                    if u < tw and v < th and t[u, v][3]:
                        img.putpixel((x, y), t[u, v])
                        if reg == GLOVES:
                            hands.append((x, y, t[u, v]))
                        break
        lx, ly = look_at(fig, fr, f, look)
        nx, ny = O[0] + fr["neck"][0] + lx, O[1] + fr["neck"][1] + ly
        if head:
            put(img, head, (nx - 4, ny - 8))
            if eyes:
                put(img, eyes, (nx - 4 + eye_at[0], ny - 8 + eye_at[1]))
        if hair:
            put(img, hair, (nx - 6, ny - 10))
        if helm:
            put(img, helm, (nx - 6, ny - 10))
        if weapon and fr.get("weapon") == "over":
            held(img, fr)
            for x, y, c in hands:  # the hand closes over the grip
                img.putpixel((x, y), c)
        out.append(img)
    return out


def strip(frames):
    s = Image.new("RGBA", (sum(f.width for f in frames), frames[0].height), (0, 0, 0, 0))
    for i, f in enumerate(frames):
        s.paste(f, (i * f.width, 0))
    return s


def cmd_compose(a):
    for p in a.figures:
        out = a.out or os.path.splitext(path(p))[0] + ".png"
        strip(compose(load(p))).save(out)
        print("wrote", rel(out))


def figures():
    return sorted(glob.glob(os.path.join(ROOT, UV, "figures", "*.json")))


def cmd_sheet(a):
    rows = []
    for b in ("walk-medium-ai", "walk-lanky-ai"):  # the bases themselves, false colour: u -> red, v -> green, region -> blue
        side = load("%s/%s.json" % (UV, b))
        img = Image.open(path("%s/%s.png" % (UV, b))).convert("RGBA")
        img.putdata([(c[0] * 16, c[1] * 10, c[2] * 50, c[3]) if c[3] else c for c in img.getdata()])
        rows.append(("%s (u red, v green)" % b, None, [img.crop((f * 32, 0, f * 32 + 32, 32)) for f in range(len(side["frames"]))]))
    for p in figures():
        fig = load(p)
        rows.append((fig.get("title", os.path.basename(p)), os.path.basename(p)[:-5], compose(fig)))
    render(rows, a.out, a.gifs)
    print("wrote", a.out, "and", len(rows), "GIF pairs in", a.gifs)


def render(rows, out, gifs=None):
    """A labelled sheet: a row per (title, gif name or None, frames), each frame at 1x then 4x on the grass; a GIF pair per named row."""
    cell, sc, pad, lw = 32, 4, 6, 150
    W = lw + 4 * (cell + pad) + 4 * (cell * sc + pad) + pad
    H = len(rows) * (cell * sc + pad) + pad
    sheet = Image.new("RGBA", (W, H), (40, 40, 44, 255))
    d = ImageDraw.Draw(sheet)
    try:
        font = ImageFont.load_default(size=12)
    except TypeError:
        font = ImageFont.load_default()
    for i, (title, name, frames) in enumerate(rows):
        y = pad + i * (cell * sc + pad)
        for j, line in enumerate(title.replace(", ", ",\n").split("\n")):
            d.text((pad, y + 4 + 14 * j), line, fill=(230, 230, 230, 255), font=font)
        for k, fr in enumerate(frames):
            g = Image.new("RGBA", fr.size, GROUND)
            g.alpha_composite(fr)
            sheet.paste(g, (lw + k * (cell + pad), y))
            sheet.paste(g.resize((cell * sc, cell * sc), Image.NEAREST), (lw + 4 * (cell + pad) + k * (cell * sc + pad), y))
        if gifs and name:
            gd = path(gifs)
            os.makedirs(gd, exist_ok=True)
            for scale, suffix in ((1, ""), (sc, "-4x")):
                gs = []
                for fr in frames:
                    g = Image.new("RGBA", fr.size, GROUND)
                    g.alpha_composite(fr)
                    gs.append(g.resize((cell * scale, cell * scale), Image.NEAREST).convert("RGB"))
                gs[0].save(os.path.join(gd, name.replace("-ai", "") + suffix + "-ai.gif"), save_all=True, append_images=gs[1:],
                           duration=1000 // 6, loop=0, disposal=1)
    sheet.save(path(out))


REF = "docs/sprite-ref"
DYES = ["#b03a2e", "#d68910", "#2e86c1", "#7d3c98", "#1e8449", "#f4f6f7"]  # six arbitrary picks for the dye sheet
TINT = "#2f6bff"  # an effect-style tint: every material dyed one colour (the Ring of Blue Blazes' kind of recolor)


def cmd_refs(a):
    """The section 11 reference sheets: dye.png (the Journeyer's cloth in six dyes, and one tint over everything), tilt.png (the 8 looks),
    monster-eyes.png (the monster tag's default eyes, and Olent's by inheritance)."""
    j = load("%s/figures/a-journeyer-ai.json" % UV)
    rows = [("Journeyer", None, compose(j))]
    for c in DYES:
        rows.append(("cloth dyed %s" % c, None, compose(dict(j, ramps={"cloth": c}))))
    rows.append(("tint %s, all" % TINT, None, compose(dict(j, ramps={m: TINT for m in ("skin", "cloth", "leather", "trim", "hair")}))))
    render(rows, "%s/dye.png" % REF)
    rows = [("look: none", None, compose(j))] + [("look %s" % w, None, compose(j, w)) for w in LOOK]
    render(rows, "%s/tilt.png" % REF)
    d = load("%s/figures/c2-skin-pale-ai.json" % UV)
    rows = [("eyes open", None, compose(j)), ("tag monster", None, compose(dict(j, tags=["monster"], eyes=None))),
            ("tag olent (Olent)", None, compose(dict(j, tags=["olent"], eyes=None))), ("monster, pale", None, compose(dict(d, tags=["monster"], eyes=None)))]
    render(rows, "%s/monster-eyes.png" % REF)
    print("wrote %s/dye.png, tilt.png and monster-eyes.png" % REF)


# ---- check (parts.py check calls it): a base names only u, v and regions its textures cover ----
def check(rep):
    spec = parts.table("spec")
    bases = [p for p in glob.glob(os.path.join(ROOT, UV, "*.png")) if os.path.exists(side_of(p))]
    outfits = sorted(glob.glob(os.path.join(ROOT, UV, "outfit", "*.png")))
    for png in outfits + sorted(glob.glob(os.path.join(ROOT, UV, "eyes", "*.png"))):
        who = rel(png)
        if not os.path.exists(side_of(png)):
            rep.err(who, "no sidecar")
            continue
        side = load(side_of(png))
        if ("-ai" in os.path.basename(png)) != bool(side.get("ai")):
            rep.err(who, "-ai in the name if and only if the sidecar says ai")
        tones = [parts.rgb(t) for ts in side.get("materials", {}).values() for t in ts if t]
        tol = side.get("tolerance", spec["tolerance"])
        img = Image.open(png).convert("RGBA")
        for c in set(img.getdata()):
            if c[3] not in (0, 255):
                rep.err(who, "alpha %d (0 or 255 only)" % c[3])
            elif c[3] and not any(max(abs(p - q) for p, q in zip(c[:3], t)) <= tol for t in tones):
                rep.err(who, "%s is no tone of a declared material" % parts.hexc(c))
    for png in sorted(bases):
        who = rel(png)
        side = load(side_of(png))
        tw, th = side["texture"]
        cell = side["cell"]
        img = Image.open(png).convert("RGBA")
        if img.size != (cell * len(side["frames"]), cell):
            rep.err(who, "%s, not %d frames of %d" % (img.size, len(side["frames"]), cell))
        used = {}
        for c in img.getdata():
            if c[3] not in (0, 255):
                rep.err(who, "alpha %d" % c[3])
            elif c[3]:
                if c[0] >= tw or c[1] >= th:
                    rep.err(who, "uv (%d, %d) is off the %dx%d texture" % (c[0], c[1], tw, th))
                if str(c[2]) not in side["regions"]:
                    rep.err(who, "region %d is not one of %s" % (c[2], sorted(side["regions"])))
                used[(c[0], c[1])] = c[2]
        regs = {}
        for uv, r in used.items():
            regs.setdefault(uv, set()).add(r)
        for uv, r in regs.items():
            if len(r) > 1:
                rep.err(who, "uv %s carries regions %s (one texel, one region)" % (uv, sorted(r)))
        for t in outfits:
            ts = load(side_of(t)) if os.path.exists(side_of(t)) else {}
            only = ts.get("regions")  # an overlay (boots, gloves) covers its own regions; an outfit covers everything
            tp = Image.open(t).convert("RGBA").load()
            miss = [uv for uv, r in used.items() if (only is None or REGIONS[r] in only) and not tp[uv[0], uv[1]][3]]
            if miss:
                rep.err(rel(t), "leaves %d texels %s uses bare, e.g. %s" % (len(miss), who, sorted(miss)[:4]))
        for t in side.get("tags", []):
            if t not in parts.table("sprite_tags")["tags"]:
                rep.err(who, "tag %s is not in sprite_tags.json" % t)
        for k, fr in enumerate(side["frames"]):
            opaque = [(x, y) for (x, y) in frame_px(img, k, cell, side["origin"])]
            parts.check_shoulders(rep, "%s frame %d" % (who, k), opaque, side.get("tags", []), side.get("body"), side.get("params"))
            for a in ("neck", "hand_l", "hand_r", "foot_l", "foot_r"):
                if a not in fr:
                    rep.err(who, "frame %d has no %s anchor" % (k, a))
            for h in ("hand_l", "hand_r"):
                p = fr.get(h, [0, 0])
                X, Y = k * cell + side["origin"][0] + p[0], side["origin"][1] + p[1]
                if not (0 <= X < img.width and 0 <= Y < img.height) or img.getpixel((X, Y))[2] != GLOVES:
                    rep.err(who, "frame %d: %s is not on a hand pixel" % (k, h))
        if side.get("derived_from") and not side.get("retouched"):
            want, frames, lost, _ = derived(side["derived_from"], side["body"])
            if lost or list(want.getdata()) != list(img.getdata()) or frames != side["frames"]:
                rep.err(who, "differs from the seam derivation of %s (python3 Util/uv.py derive, or mark it \"retouched\": true)" % side["derived_from"])
    n_rig = rig.check(rep)
    for png in sorted(glob.glob(os.path.join(ROOT, UV, "pieces", "*", "*.png"))):
        if not os.path.exists(side_of(png)):
            rep.err(rel(png), "no sidecar")
            continue
        side = load(side_of(png))
        if ("-ai" in os.path.basename(png)) != bool(side.get("ai")):
            rep.err(rel(png), "-ai in the name if and only if the sidecar says ai")
        rig.check_piece(rep, png, side)
        check_tones(rep, png, side, spec)
    for png in sorted(glob.glob(os.path.join(ROOT, UV, "parts", "*", "*.png"))):
        if not os.path.exists(side_of(png)):
            rep.err(rel(png), "no sidecar")
            continue
        side = load(side_of(png))
        rig.check_ridden(rep, png, side)
        check_tones(rep, png, side, spec)
    for p in figures():
        fig = load(p)
        is_rig = rig.is_rig(fig)
        for k in ("base", "head", "hair", "beard", "helmet", "weapon", "tail", "horns"):
            if fig.get(k) and not os.path.exists(path(fig[k])):
                rep.err(rel(p), "%s %s is missing" % (k, fig[k]))
        for t in fig.get("textures", []):
            if not os.path.exists(path(t)):
                rep.err(rel(p), "texture %s is missing" % t)
        eye = None if is_rig else fig.get("eyes") or parts.tag_default(fig.get("tags", []), "eyes")
        if eye and not os.path.exists(path("%s/eyes/eyes-%s-ai.png" % (UV, eye))):
            rep.err(rel(p), "no eyes %s" % eye)
        for t in fig.get("tags", []):
            if t not in parts.table("sprite_tags")["tags"]:
                rep.err(rel(p), "tag %s is not in sprite_tags.json" % t)
        for w in (fig.get("look") if isinstance(fig.get("look"), list) else [fig.get("look")]):
            if w and w not in LOOK:
                rep.err(rel(p), "look %s is not one of %s" % (w, " ".join(LOOK)))
        for m, n in fig.get("ramps", {}).items():
            if not n.startswith("#") and n not in parts.table("ramps")["materials"].get(m, {}):
                rep.err(rel(p), "no ramp %s:%s" % (m, n))
        ref = os.path.splitext(p)[0] + ".png"
        if os.path.exists(ref) and list(strip(compose(fig)).getdata()) != list(Image.open(ref).convert("RGBA").getdata()):
            rep.err(rel(ref), "is stale: python3 Util/uv.py compose %s" % rel(p))
        if is_rig:
            name = rig.rig_of_fig(fig)
            if fig.get("body", "medium") not in rig.rig(name).get("bodies", {}):
                rep.err(rel(p), "body %s is not one of %s's (%s)" % (fig.get("body"), name, ", ".join(rig.rig(name).get("bodies", {}))))
            _, _, lost, _ = rig.derived(fig["base"], fig.get("body", "medium"), fig.get("params"))
            if lost:
                rep.err(rel(p), "%d pixels leave the cell on its body" % lost)
        else:
            check_height(rep, rel(p), fig.get("body", "medium"), fig.get("tags", []), fig.get("params"))
    for b, v in parts.table("bodies")["bodies"].items():
        if v["cell"] == 32:
            check_height(rep, "body " + b, b, [], None)
    return len(bases) + n_rig


def check_tones(rep, png, side, spec):
    """Every opaque pixel is a tone of a material the sidecar declares (so ramps and dyes recolor it), alpha 0 or 255."""
    who = rel(png)
    tones = [parts.rgb(t) for ts in side.get("materials", {}).values() for t in ts if t]
    tol = side.get("tolerance", spec["tolerance"])
    img = Image.open(png).convert("RGBA")
    for c in set(img.get_flattened_data() if hasattr(img, "get_flattened_data") else img.getdata()):
        if c[3] not in (0, 255):
            rep.err(who, "alpha %d (0 or 255 only)" % c[3])
        elif c[3] and not any(max(abs(p - q) for p, q in zip(c[:3], t)) <= tol for t in tones):
            rep.err(who, "%s is no tone of a declared material" % parts.hexc(c))


HEAD_H = {"std": 8, "small": 6}


def check_height(rep, who, body, tags, override):
    """The figure-height band (body parameter limit.figure_h, section 12): feet to the head's top on the stand base's first frame."""
    import body as bodyp
    P = bodyp.compose(body, tags, override)
    band = P.get("limit.figure_h")
    if not band:
        return
    _, frames, _, _ = derived("%s/stand-medium-ai.png" % UV, body, tags, override)
    h = 1 - frames[0]["neck"][1] + HEAD_H.get(P.get("head"), 8)
    if not band[0] <= h <= band[1]:
        rep.err(who, "figure height = %d px, limit.figure_h = %s (python3 Util/body.py show %s)" % (h, band, body))


def cmd_check(a):
    rep = parts.Report()
    n = check(rep)
    for w in rep.warns:
        print("warn ", w)
    for e in rep.errors:
        print("ERROR", e)
    print("uv.py check: %d bases, %d errors" % (n, len(rep.errors)))
    sys.exit(1 if rep.errors else 0)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)
    b = sub.add_parser("bake")
    b.add_argument("txt")
    d = sub.add_parser("derive")
    d.add_argument("base")
    d.add_argument("--body", nargs="+", required=True)
    c = sub.add_parser("compose")
    c.add_argument("figures", nargs="+")
    c.add_argument("--out")
    s = sub.add_parser("sheet")
    s.add_argument("--out", default="docs/sprite-ref/uv-walk.png")
    s.add_argument("--gifs", default="docs/sprite-ref/uv-walk")
    sub.add_parser("refs")
    sub.add_parser("check")
    a = ap.parse_args()
    {"bake": cmd_bake, "derive": cmd_derive, "compose": cmd_compose, "sheet": cmd_sheet, "refs": cmd_refs, "check": cmd_check}[a.cmd](a)


if __name__ == "__main__":
    main()
