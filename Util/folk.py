#!/usr/bin/env python3
"""Gambeson folk figures (docs/sprite-components.md section 14): people posed from a skeleton, Assets/rigs/folk.json. A frame is a pose
(limb angles, a lean, a bob); skin() turns it into UV pixels (R = u, G = v, B = region and flags) on the rig's texture layout, so every
piece, colour and body wears every animation. addons/paperdoll/uv_folk.gd does the same in Godot, pixel for pixel (Tests/folk_test.gd).
Live effects (a wince, a lean away from a hit) are pose changes laid over a frame: skin(pose_plus(pose, fx)).

  python3 Util/folk.py bake                       # every style x body -> Assets/uv/folk/<style>-<body>-ai.png + .json (UV strips, anchors)
  python3 Util/folk.py compose Assets/uv/folk/figures/<f>.json [out.png]   # a figure's frames in a strip (default: next to the spec)
  python3 Util/folk.py sheet [--out docs/sprite-ref/folk.png]             # every style's animations on every body, 1x and 4x
  python3 Util/folk.py check                      # (uv.py check runs it too)

A figure spec (Assets/uv/folk/figures/*.json): rig "folk", style, body, textures (bottom to top, on the folk layout), ramps (material ->
ramp name, or "#rrggbb" for a dye), head, eyes, hair, helmet, weapon, as UV figures have; fx (optional) {frame index: pose change} to
compose those frames with a live effect over them.
"""
import argparse, glob, json, math, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from tres import ROOT, die, rel
from PIL import Image
import rig

RIG = "folk"
OUT = "Assets/uv/folk"
UPPER, SHADE, TORSO = 16, 32, 64  # flag bits over the region id in a pixel's blue channel
REST_W = 67.5  # the angle a weapon drawing rests at (nne): grip turns count 22.5 degree steps from it
ADD = ("x", "air", "lean", "turn")  # pose numbers a live effect adds to
LIMBS = ("al", "ar", "ll", "lr")


def R():
    return rig.rig(RIG)


def rects():
    """letter -> (u0, v0, w, h): its texels' box in the rest layout."""
    out = {}
    for ch, pts in rig.rest_px(RIG).items():
        us = [p[0] for p in pts]
        vs = [p[1] for p in pts]
        out[ch] = (min(us), min(vs), max(us) - min(us) + 1, max(vs) - min(vs) + 1)
    return out


def flags(ch):
    L = R()["letters"][ch]
    return int(L["region"]) | (UPPER if L.get("upper") else 0) | (TORSO if L.get("torso") else 0)


def rad(a):
    return a * math.pi / 180.0  # written out, as UvFolk does: the two runtimes round alike


def d(a):
    r = rad(a)
    return (math.sin(r), math.cos(r))


def add(p, q, k=1.0):
    return (p[0] + q[0] * k, p[1] + q[1] * k)


def rnd(x):
    return int(math.floor(x + 0.5))


# ---- poses ----
def stand(style):
    return dict(R()["styles"][style]["stand"])


def full(style, pose):
    """A pose with what it leaves out taken from the style's stand pose."""
    out = stand(style)
    out.update(pose)
    return out


def pose_plus(pose, fx):
    """A live effect over a pose: numbers add (x, air, lean, turn; each limb angle; head offsets), the rest (look, eyes) replace."""
    out = dict(pose)
    for k, v in (fx or {}).items():
        if k in ADD:
            out[k] = out.get(k, 0) + v
        elif k in LIMBS:
            base = list(out.get(k, [0, 0]))
            for i, dv in enumerate(v):
                if i < len(base):
                    base[i] = base[i] + dv
            out[k] = base
        elif k == "head":
            h = out.get("head", [0, 0])
            out[k] = [h[0] + v[0], h[1] + v[1]]
        else:
            out[k] = v
    return out


def anims(style):
    """name -> {fps, loop, frames: [pose]}: the style's own, then what it takes from the style it is `like` (amp scales the motion)."""
    S = R()["styles"][style]
    out = {}
    if S.get("like"):
        base = anims(S["like"])
        amp = float(S.get("amp", 1.0))
        st0, st1 = stand(S["like"]), stand(style)
        for n, a in base.items():
            out[n] = dict(a, frames=[scaled(p, st0, st1, amp) for p in a["frames"]])
    for n, a in S.get("anims", {}).items():
        out[n] = a
    return out


def scaled(p, st0, st1, amp):
    """A pose of one style moved onto another: its difference from the first stand pose, times amp, over the second stand pose."""
    out = dict(p)
    for k in LIMBS:
        if k in p:
            s0, s1 = st0.get(k, [0, 0]), st1.get(k, [0, 0])
            out[k] = [s1[i] + (p[k][i] - s0[i]) * amp if i < 2 else p[k][i] for i in range(len(p[k]))]
    for k in ("lean", "air"):
        if k in p:
            out[k] = st1.get(k, 0) + (p[k] - st0.get(k, 0)) * amp
    return out


def order(style):
    """The animation names in strip order: as the style file lists them."""
    return list(anims(style))


# ---- the skeleton ----
def bones(body, pose):
    """The pose on a body: [(letter, A, B, w0, w1, flags)] in draw order, and the anchors. Coordinates in cell pixels (origin at the
    rig's origin: feet stand on its row)."""
    B = R()["bodies"][body]
    O = R()["origin"]
    nl, nw = B["neck"]
    tl, tw0, tw1 = B["torso"]
    bl = B["belt"]
    hl, hw = B["hips"]
    au, af, ah, aw = B["arm"]
    lt, ls, lw, gap = B["leg"]
    fl, fh = B["foot"]
    lean = float(pose.get("lean", 0))
    up = (math.sin(rad(lean)), -math.cos(rad(lean)))
    rt = (math.cos(rad(lean)), math.sin(rad(lean)))

    def leg(P, side, spec):
        a1, a2 = spec[0], spec[1]
        s1 = spec[2] if len(spec) > 2 else 1.0
        s2 = spec[3] if len(spec) > 3 else 1.0
        hip = add(add(P, up, -1.0), rt, side * (lw / 2.0 + gap / 2.0))
        knee = add(hip, d(a1), lt * s1)
        ankle = add(knee, d(a2), ls * s2)
        return hip, knee, ankle

    # stand the lowest foot on the ground: place with the pelvis at 0, then shift
    P0 = (0.0, 0.0)
    lo = max(leg(P0, s, pose[k])[2][1] for s, k in ((-1, "ll"), (1, "lr")))
    ground = O[1] - fh + 1  # an ankle's y when its foot's bottom row is the ground row above the origin
    P = (O[0] + float(pose.get("x", 0)), ground - lo - float(pose.get("air", 0)))
    belt_top = add(P, up, bl)
    T = add(belt_top, up, tl)
    N = add(T, up, nl)
    out = []
    an = {}

    def arm(side, spec):
        a1, a2 = spec[0], spec[1]
        s1 = spec[2] if len(spec) > 2 else 1.0
        s2 = spec[3] if len(spec) > 3 else 1.0
        sh = add(add(T, rt, side * (tw0 / 2.0 + aw / 2.0 - 1)), up, -0.5)
        el = add(sh, d(a1), au * s1)
        wr = add(el, d(a2), af * s2)
        tip = add(wr, d(a2), ah)
        return sh, el, wr, tip

    legs = {}
    for side, k, th, sh, ft in ((-1, "ll", "i", "k", "f"), (1, "lr", "I", "K", "F")):
        hip, knee, ankle = leg(P, side, pose[k])
        legs[k] = (hip, knee, ankle)
        td = int(R().get("toes", side))  # 3/4 view: both feet point the way the figure faces
        heel = (ankle[0] - td * 0.5, ankle[1] + fh / 2.0 - 1)
        toe = (heel[0] + td * fl, heel[1])
        an["foot_" + ("l" if side < 0 else "r")] = [rnd(ankle[0] - 0.5) - O[0], rnd(heel[1] + fh / 2.0 - 0.5) - O[1]]
        legs[k] = [(th, hip, knee, lw, lw, flags(th)), (sh, knee, ankle, lw, lw, flags(sh)), (ft, heel, toe, fh, fh, flags(ft))]
    back = set(pose.get("back", []))
    arms = {}
    for side, k, ua, fa, hd in ((-1, "al", "u", "a", "h"), (1, "ar", "U", "A", "H")):
        sh, el, wr, tip = arm(side, pose[k])
        f = SHADE if k in back else 0
        arms[k] = [(ua, sh, el, aw, aw, flags(ua) | f), (fa, el, wr, aw, aw, flags(fa) | f), (hd, wr, tip, aw, aw, flags(hd) | f)]
        mid = add(wr, d(pose[k][1]), ah / 2.0)
        an["hand_" + ("l" if side < 0 else "r")] = [int(math.floor(mid[0])) - O[0], int(math.floor(mid[1])) - O[1], 0]
    w = pose.get("w")
    if w is not None:
        an["hand_r"][2] = rnd((float(w) - REST_W) / 22.5) % 16
        an["hand_l"][2] = an["hand_r"][2]
    for k in ("al", "ar"):
        if k in back:
            out += arms[k]
    out += legs["ll"] + legs["lr"]
    out += [("s", P, add(P, up, -hl), hw, hw, flags("s")), ("b", belt_top, P, tw1, tw1, flags("b")),
            ("t", T, belt_top, tw0, tw1, flags("t")), ("n", N, T, nw, nw, flags("n"))]
    for k in ("al", "ar"):
        if k not in back:
            out += arms[k]
    hx, hy = pose.get("head", [0, 0])
    an["neck"] = [rnd(N[0]) - O[0] + int(hx), rnd(N[1]) - O[1] + int(hy)]
    if pose.get("over"):
        an["weapon"] = "over"
    return out, an


def skin(body, pose):
    """{(x, y): (u, v, b)} in cell pixels: each bone's pixels, later bones over earlier ones, and the frame's anchors."""
    rc = rects()
    turn = int(pose.get("turn", 0))
    out = {}
    bl, an = bones(body, pose)
    for ch, A, B, w0, w1, fl in bl:
        u0, v0, tw, th = rc[ch]
        axis = R()["letters"][ch].get("axis", "y")
        dx, dy = B[0] - A[0], B[1] - A[1]
        L = math.sqrt(dx * dx + dy * dy)
        di = (dx / L, dy / L) if L > 1e-9 else (0.0, 1.0)
        n = (di[1], -di[0])
        wm = max(w0, w1) / 2.0 + 1
        x0, x1 = int(math.floor(min(A[0], B[0]) - wm)), int(math.ceil(max(A[0], B[0]) + wm))
        y0, y1 = int(math.floor(min(A[1], B[1]) - wm)), int(math.ceil(max(A[1], B[1]) + wm))

        def texel(t, dd):
            tt = min(max(t / L if L > 1e-9 else 0.0, 0.0), 0.9999)
            w = w0 + (w1 - w0) * tt
            fr = min(max((dd + w / 2.0) / w, 0.0), 0.9999)
            if axis == "y":
                u, v = u0 + int(math.floor(fr * tw)), v0 + int(math.floor(tt * th))
            else:  # a foot: along its length runs u (toe at the far end), across it v (top row first)
                k = int(math.floor(tt * tw))
                u = u0 + k if axis == "x" else u0 + tw - 1 - k
                v = v0 + int(math.floor((1.0 - fr if di[0] > 0 else fr) * th * 0.9999))
            if fl & TORSO and turn:
                u = min(max(u + turn, u0), u0 + tw - 1)
            return (u, v, fl)

        # pixel-art skinning: a steep bone keeps whole rows (each row its width, shifted), a flat one whole columns; never rotated texels
        steep = abs(dy) >= abs(dx)
        sg = (1.0 if n[0] >= 0 else -1.0) if steep else (1.0 if n[1] >= 0 else -1.0)
        mine = {}
        if L <= 1e-9:
            mine[(int(math.floor(A[0])), int(math.floor(A[1])))] = texel(0.0, 0.0)
        elif steep:
            for y in range(y0, y1 + 1):
                tt = (y + 0.5 - A[1]) / dy
                if tt < 0 or tt > 1:
                    continue
                cx = A[0] + tt * dx
                w = w0 + (w1 - w0) * min(tt, 0.9999)
                for x in range(x0, x1 + 1):
                    off = x + 0.5 - cx
                    if abs(off) <= w / 2.0:
                        mine[(x, y)] = texel(tt * L, off * sg)
        else:
            for x in range(x0, x1 + 1):
                tt = (x + 0.5 - A[0]) / dx
                if tt < 0 or tt > 1:
                    continue
                cy = A[1] + tt * dy
                w = w0 + (w1 - w0) * min(tt, 0.9999)
                for y in range(y0, y1 + 1):
                    off = y + 0.5 - cy
                    if abs(off) <= w / 2.0:
                        mine[(x, y)] = texel(tt * L, off * sg)
        s = 0.0
        while s <= L:  # the centre line: a thin bone stays joined however it turns
            p = add(A, di, s)
            k = (int(math.floor(p[0])), int(math.floor(p[1])))
            if k not in mine:
                mine[k] = texel(s, 0.0)
            s += 0.5
        out.update(mine)
    return out, an


def frame_image(px, cell):
    img = Image.new("RGBA", (cell, cell), (0, 0, 0, 0))
    for (x, y), (u, v, b) in px.items():
        if 0 <= x < cell and 0 <= y < cell:
            img.putpixel((x, y), (u, v, b, 255))
    return img


# ---- bake: every style on every body -> a UV strip and its sidecar ----
def strip_of(style, body):
    cell = R()["cell"]
    frames, table = [], {}
    for n, a in anims(style).items():
        idx = []
        for p in a["frames"]:
            idx.append(len(frames))
            frames.append(full(style, p))
        table[n] = {"fps": a.get("fps", 8), "loop": a.get("loop", False), "frames": idx}
    img = Image.new("RGBA", (cell * len(frames), cell), (0, 0, 0, 0))
    anchors = []
    for f, p in enumerate(frames):
        px, an = skin(body, p)
        img.paste(frame_image(px, cell), (f * cell, 0))
        anchors.append(an)
    return img, anchors, table, frames


def cmd_bake(a):
    os.makedirs(os.path.join(ROOT, OUT), exist_ok=True)
    for style in R()["styles"]:
        for body in R()["bodies"]:
            img, anchors, table, frames = strip_of(style, body)
            png = os.path.join(ROOT, OUT, "%s-%s-ai.png" % (style, body))
            img.save(png)
            side = {"title": "folk %s %s ??" % (style, body), "ai": True, "uv": True, "rig": RIG, "style": style, "body": body,
                    "cell": R()["cell"], "origin": R()["origin"], "texture": R()["texture"], "animations": table, "frames": anchors}
            with open(png[:-4] + ".json", "w") as f:
                json.dump(side, f, indent=1)
                f.write("\n")
            print("wrote", rel(png), len(anchors), "frames")


# ---- compose: a figure dressed (UvFolk.frame) ----
def prepare(fig):
    import uv, parts
    spec = parts.table("spec")
    ramps = fig.get("ramps", {})
    helmet = uv.load(uv.side_of(fig["helmet"])) if fig.get("helmet") else {}
    covers = helmet.get("covers", "none")
    head = uv.recolored(fig["head"], ramps, spec)[0] if fig.get("head") and covers != "full" else None
    if head is not None and head.getbbox() is None:
        head = None  # a blank drawing is no head (UvFolk: an empty one), and wears no eyes
    eye = fig.get("eyes") or parts.tag_default(fig.get("tags", []), "eyes")
    ctx = {"ramps": ramps, "spec": spec, "covers": covers,
           "texs": [uv.recolored(t, ramps, spec)[0].load() for t in fig.get("textures", [])],
           "head": head, "eye": eye if head else None, "lids": {},
           "hair": uv.recolored(fig["hair"], ramps, spec)[0] if fig.get("hair") and covers == "none" else None,
           "helm": uv.recolored(fig["helmet"], ramps, spec)[0] if fig.get("helmet") else None,
           "eye_at": parts.table("bodies")["bodies"]["medium"]["eyes"]["at"][0], "weapon": {}}
    return ctx


def eyes_img(fig, ctx, which):
    import uv
    if which not in ctx["lids"]:
        ctx["lids"][which] = uv.recolored("%s/eyes/eyes-%s-ai.png" % (uv.UV, which), ctx["ramps"], ctx["spec"])[0]
    return ctx["lids"][which]


def shade(c):
    return ((c[0] * 4) // 5, (c[1] * 4) // 5, (c[2] * 4) // 5, c[3])


def frame(fig, ctx, pose, sub=None, pad=0):
    """One pose dressed: [cell + 2 pad x cell] Image. sub: look, eyes, grip (more weapon turns), gleam (anims.json sub-frame keys)."""
    import uv
    sub = sub or {}
    cell, O = R()["cell"], R()["origin"]
    tw, th = R()["texture"]
    px, fr = skin(fig.get("body", "medium"), pose)
    img = Image.new("RGBA", (cell + 2 * pad, cell), (0, 0, 0, 0))
    o = (O[0] + pad, O[1])
    over = pose.get("over", False) or sub.get("weapon") == "over"
    grip = int(sub.get("grip", 0))
    hands = []

    def held():
        if "hand" not in ctx["weapon"]:
            ctx["weapon"]["hand"] = uv.weapon_pixels(fig["weapon"], 0, ctx["ramps"], ctx["spec"])[1]
        hx, hy, g = fr["hand_" + ctx["weapon"]["hand"]]
        g = (g + grip) % 16
        if g not in ctx["weapon"]:
            ctx["weapon"][g] = uv.weapon_pixels(fig["weapon"], g, ctx["ramps"], ctx["spec"])[0]
        for (x, y), c in ctx["weapon"][g].items():
            X, Y = o[0] + hx + x, o[1] + hy + y
            if 0 <= X < img.width and 0 <= Y < img.height:
                img.putpixel((X, Y), c)

    if fig.get("weapon") and not over:
        held()
    for (x, y), (u, v, b) in sorted(px.items(), key=lambda kv: (kv[0][1], kv[0][0])):
        X, Y = x + pad, y
        if not (0 <= X < img.width and 0 <= Y < img.height):
            continue
        for t in reversed(ctx["texs"]):
            if u < tw and v < th and t[u, v][3]:
                c = t[u, v]
                if b & SHADE:
                    c = shade(c)
                img.putpixel((X, Y), c)
                if b & 15 == 5:
                    hands.append((X, Y, c))
                break
    look = sub.get("look") or pose.get("look") or ""
    lx, ly = uv.LOOK.get(look, (0, 0))
    nx, ny = o[0] + fr["neck"][0] + lx, o[1] + fr["neck"][1] + ly
    if ctx["head"]:
        uv.put(img, ctx["head"], (nx - 4, ny - 8))
        which = sub.get("eyes") or pose.get("eyes") or ctx["eye"]
        if which:
            uv.put(img, eyes_img(fig, ctx, which), (nx - 4 + ctx["eye_at"][0], ny - 8 + ctx["eye_at"][1]))
    if ctx["hair"]:
        uv.put(img, ctx["hair"], (nx - 6, ny - 10))
    if ctx["helm"]:
        uv.put(img, ctx["helm"], (nx - 6, ny - 10))
    if fig.get("weapon") and over:
        held()
        for X, Y, c in hands:
            img.putpixel((X, Y), c)
    if sub.get("gleam") or pose.get("gleam"):
        gleam(img, fig, ctx, fr, o, grip)
    return img


GLEAM = [(0xf4, 0xf6, 0xf7, 255), (0xcf, 0xe0, 0xff, 255)]


def gleam(img, fig, ctx, fr, o, more):
    tip = (o[0] + fr["hand_r"][0], o[1] + fr["hand_r"][1])
    if fig.get("weapon"):
        hand = fr["hand_" + ctx["weapon"]["hand"]]
        wpx = ctx["weapon"][(hand[2] + more) % 16]
        far = max(wpx, key=lambda k: (k[0] * k[0] + k[1] * k[1], k[0], k[1]))  # ties: the rightmost, then the lowest (UvFolk alike)
        tip = (o[0] + hand[0] + far[0], o[1] + hand[1] + far[1])
    for (dx, dy), c in (((0, 0), GLEAM[0]), ((-1, 0), GLEAM[1]), ((1, 0), GLEAM[1]), ((0, -1), GLEAM[1]), ((0, 1), GLEAM[1])):
        X, Y = tip[0] + dx, tip[1] + dy
        if 0 <= X < img.width and 0 <= Y < img.height:
            img.putpixel((X, Y), c)


def compose(fig):
    """Every frame of the figure's style, in strip order; a frame named in fig['fx'] with that live effect over it."""
    style = fig.get("style", R()["default_style"])
    ctx = prepare(fig)
    out = []
    fx = {int(k): v for k, v in fig.get("fx", {}).items()}
    i = 0
    for n, a in anims(style).items():
        for p in a["frames"]:
            pose = full(style, p)
            out.append(frame(fig, ctx, pose_plus(pose, fx[i]) if i in fx else pose))
            i += 1
    return out


def strip(frames):
    s = Image.new("RGBA", (sum(f.width for f in frames), frames[0].height), (0, 0, 0, 0))
    for i, f in enumerate(frames):
        s.paste(f, (i * f.width, 0))
    return s


def cmd_compose(a):
    for p in a.figures:
        out = a.out or os.path.splitext(rig.path(p))[0] + ".png"
        strip(compose(rig.load(p))).save(out)
        print("wrote", rel(out))


def figures():
    return sorted(glob.glob(os.path.join(ROOT, OUT, "figures", "*.json")))


# ---- the review sheet ----
def cmd_sheet(a):
    from PIL import ImageDraw
    fig = rig.load(a.fig) if a.fig else (rig.load(figures()[0]) if figures() else {"textures": []})
    rows = []
    for style in R()["styles"]:
        for body in (a.bodies.split(",") if a.bodies else R()["bodies"]):
            f = dict(fig, style=style, body=body)
            rows.append(("%s %s" % (style, body), compose(f)))
    names = []
    for n, an in anims(list(R()["styles"])[0]).items():
        names += [n] * len(an["frames"])
    sc, cell = a.scale, R()["cell"]
    W = 90 + max(len(fr) for _, fr in rows) * cell * sc
    H = 14 + len(rows) * cell * sc
    sheet = Image.new("RGBA", (W, H), (40, 40, 44, 255))
    dr = ImageDraw.Draw(sheet)
    for k, n in enumerate(names):
        if k == 0 or names[k - 1] != n:
            dr.text((90 + k * cell * sc + 2, 1), n, fill=(230, 230, 230, 255))
    for i, (title, frames) in enumerate(rows):
        y = 14 + i * cell * sc
        dr.text((4, y + 4), title, fill=(230, 230, 230, 255))
        for k, fr in enumerate(frames):
            g = Image.new("RGBA", fr.size, (90, 143, 60, 255) if k % 2 == 0 else (84, 134, 56, 255))
            g.alpha_composite(fr)
            sheet.paste(g.resize((cell * sc, cell * sc), Image.NEAREST), (90 + k * cell * sc, y))
    out = a.out or os.path.join(ROOT, "docs/sprite-ref/folk.png")
    sheet.save(out)
    print("wrote", rel(out))


# ---- check ----
def px_list(img):
    return list(img.get_flattened_data() if hasattr(img, "get_flattened_data") else img.getdata())



def check(rep):
    """The rig's styles pose every animation on every body inside the cell; baked strips match the poses; figures compose."""
    Rg = R()
    cell = Rg["cell"]
    for style, S in Rg["styles"].items():
        if "stand" not in S:
            rep("error", "folk style %s: no stand pose" % style)
            continue
        for k in LIMBS:
            if k not in S["stand"]:
                rep("error", "folk style %s: its stand pose lacks %s" % (style, k))
        if S.get("like") and S["like"] not in Rg["styles"]:
            rep("error", "folk style %s: like %s, no such style" % (style, S["like"]))
            continue
        for body in Rg["bodies"]:
            png = os.path.join(ROOT, OUT, "%s-%s-ai.png" % (style, body))
            if not os.path.exists(png):
                rep("error", "%s: not baked (python3 Util/folk.py bake)" % rel(png))
                continue
            img, anchors, table, _ = strip_of(style, body)
            have = Image.open(png).convert("RGBA")
            if have.size != img.size or px_list(have) != px_list(img):
                rep("error", "%s: differs from its poses (python3 Util/folk.py bake)" % rel(png))
            for f in range(len(anchors)):
                box = img.crop((f * cell, 0, f * cell + cell, cell)).getbbox()
                full_px = sum(1 for c in px_list(img.crop((f * cell, 0, f * cell + cell, cell))) if c[3])
                if box and (box[0] == 0 or box[2] == cell):
                    rep("warn", "%s frame %d: the body touches the cell's edge" % (rel(png), f))
                if not full_px:
                    rep("error", "%s frame %d: empty" % (rel(png), f))
    for p in figures():
        try:
            compose(rig.load(p))
        except Exception as e:  # noqa: BLE001 - a broken figure is a check finding, not a crash
            rep("error", "%s: %s" % (rel(p), e))


def cmd_check(a):
    n = {"error": 0, "warn": 0}

    def rep(kind, msg):
        n[kind] += 1
        print("%s: %s" % (kind, msg))
    check(rep)
    print("folk check: %d errors, %d warnings" % (n["error"], n["warn"]))
    sys.exit(1 if n["error"] else 0)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sp = ap.add_subparsers(dest="cmd", required=True)
    sp.add_parser("bake").set_defaults(fn=cmd_bake)
    c = sp.add_parser("compose")
    c.add_argument("figures", nargs="+")
    c.add_argument("--out")
    c.set_defaults(fn=cmd_compose)
    s = sp.add_parser("sheet")
    s.add_argument("--out")
    s.add_argument("--fig")
    s.add_argument("--bodies")
    s.add_argument("--scale", type=int, default=4)
    s.set_defaults(fn=cmd_sheet)
    sp.add_parser("check").set_defaults(fn=cmd_check)
    a = ap.parse_args()
    a.fn(a)


if __name__ == "__main__":
    main()
