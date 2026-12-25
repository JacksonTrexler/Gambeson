#!/usr/bin/env python3
"""Gambeson folk figures (docs/sprite-components.md section 14): people posed from a skeleton, Assets/rigs/folk.json. A frame is a pose
(limb angles, a lean, a bob); skin() turns it into UV pixels (R = u, G = v, B = region and flags) on the rig's texture layout, so every
piece, colour and body wears every animation. addons/paperdoll/uv_folk.gd does the same in Godot, pixel for pixel (Tests/folk_test.gd).
Live effects (a wince, a lean away from a hit) are pose changes laid over a frame: skin(pose_plus(pose, fx)).

  python3 Util/folk.py bake                       # every style x body -> Assets/uv/folk/<style>-<body>-ai.png + .json (UV strips, anchors)
  python3 Util/folk.py compose Assets/uv/folk/figures/<f>.json [out.png]   # a figure's frames in a strip (default: next to the spec)
  python3 Util/folk.py sheet [--out docs/sprite-ref/folk.png]             # every style's animations on every body, 1x and 4x
  python3 Util/folk.py check                      # (uv.py check runs it too)
  python3 Util/folk.py harvest-torso <unit art.png> --id <id> --box x,y,w,h --materials armor,armor2   # a torso piece from unit art
  python3 Util/folk.py harvest-head <unit art.png> --id <id> [--box x,y,w,h]                       # a head (hair and face) from unit art
  python3 Util/folk.py split-head <id>            # that head as <id>-face and <id>-hair, which together are the head again

A figure spec (Assets/uv/folk/figures/*.json): rig "folk", style, body, textures (bottom to top, on the folk layout), ramps (material ->
ramp name, or "#rrggbb" for a dye), head, eyes, hair, helmet, weapon, as UV figures have; fx (optional) {frame index: pose change} to
compose those frames with a live effect over them.
"""
import argparse, glob, json, math, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from tres import ROOT, die, rel
from PIL import Image
import rig
import folk_body  # builds, species, idioms and the secondary response (docs/folk/body.md)
import folk_materials as FM
import folk_face
import folk_tables  # constant tables shared with the GDScript runtime (Assets/rigs/tables/folk.json)
import folk_compose  # composed animations: magic casts, variants, weapon tweaks, energy (docs/folk/magic.md)
import folk_hair  # generated hair layers and beards (Util/folk_hair.py)
import folk_garb  # wizard hats, robes and hoods made from a figure's "garb" (docs/folk/garb.md)

RIG = "folk"
OUT = "Assets/uv/folk"
from folk_tables import UPPER, SHADE, TORSO, SKIRT, REST_W, ADD, LIMBS, CAPPED, GLEAM, JOSTLE, LEGS, TRUNK, ARMS  # shared with UvFolk (Assets/rigs/tables/folk.json): UPPER, SHADE, TORSO, SKIRT are flag bits over the region id in a pixel's blue channel (SKIRT: a robe's skirt hanging from the hips over the legs, dressed only by the piece that has one: prepare skirt_i); REST_W the angle a weapon drawing rests at (nne), grip turns count 22.5 degree steps from it; ADD the pose numbers a live effect adds to; CAPPED limb bones run half a pixel past each joint, so a bent elbow or knee stays whole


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


# libm (sin, cos, atan2) may differ in the last bit between machines (macOS vs glibc), and a pixel edge an ulp away then floors the
# other way; +, -, *, / and sqrt are exact IEEE everywhere. So every trig result goes onto a 1e-6 grid before use (UvFolk.snap alike).
SNAP = 1e6
INSIDE = 1e-9
JITTER = float(os.environ.get("FOLK_JITTER") or 0)  # a test hook: every trig result nudged by this much first (folk.py bake --jitter)


def snap(x):
    """A trig result on the 1e-6 grid, then 1e-9 toward zero (an exact 0.5 or 1 lands just inside, the side folk_qa likes best), so
    last-bit noise (or JITTER) can't move it."""
    q = math.floor((x + JITTER) * SNAP + 0.5) / SNAP
    return q - INSIDE if q > 0 else (q + INSIDE if q < 0 else q)


def sin(r):
    return snap(math.sin(r))


def cos(r):
    return snap(math.cos(r))


def d(a):
    r = rad(a)
    return (sin(r), cos(r))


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
    return folk_compose.composed(style, out)  # the rig's composed animations after them (docs/folk/magic.md)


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
    rig's origin: feet stand on its row). body: a bodies name, or a body dict (folk_body.body_of: a figure's build over it)."""
    B = body if isinstance(body, dict) else R()["bodies"][body]
    O = R()["origin"]
    nl, nw = B["neck"][0], B["neck"][1]
    tuck = B["neck"][2] if len(B["neck"]) > 2 else 0  # the head rests this many rows down over the neck
    tl, tw0, tw1 = B["torso"]
    bl = B["belt"]
    hl, hw = B["hips"]
    au, af, ah, aw = B["arm"]
    lt, ls, lw, gap = B["leg"]
    fl, fh = B["foot"][0], B["foot"][1]
    drop = float(B.get("shoulder_drop", 1))
    lean = float(pose.get("lean", 0))
    up = (sin(rad(lean)), -cos(rad(lean)))
    rt = (cos(rad(lean)), sin(rad(lean)))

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
        sh = add(add(T, rt, side * (tw0 / 2.0 + aw / 2.0 - 1)), up, -0.5 - drop)  # the arm's root below the shoulder row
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
        lf = SHADE if k in set(pose.get("shade", [])) else 0  # the far leg a step darker, so the legs read as they cross
        legs[k] = [(th, hip, knee, lw, lw, flags(th) | lf), (sh, knee, ankle, lw, lw, flags(sh) | lf), (ft, heel, toe, fh, fh, flags(ft) | lf)]
    back = set(pose.get("back", []))
    arms = {}
    for side, k, ua, fa, hd in ((-1, "al", "u", "a", "h"), (1, "ar", "U", "A", "H")):
        sh, el, wr, tip = arm(side, pose[k])
        f = SHADE if k in back or k in set(pose.get("shade", [])) else 0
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
    sk = []
    if pose.get("skirt") in ("short", "long"):  # a robe hangs straight down from the hips: short past the knees, long to the feet
        lg = pose["skirt"] == "long"
        shin = lg and pose.get("skirt_len") == "shin"  # a garb robe's middle length: halfway down the shins (folk_garb)
        ends = [add(legs[k][1][1], (legs[k][1][2][0] - legs[k][1][1][0], legs[k][1][2][1] - legs[k][1][1][1]), 0.5) if shin
                else (legs[k][1][2] if lg else legs[k][0][2]) for k in ("ll", "lr")]
        by = max(ends[0][1], ends[1][1]) + (0.5 if shin else (-0.5 if lg else 1.5))
        mx = (ends[0][0] + ends[1][0]) / 2.0
        spread = abs(ends[0][0] - ends[1][0]) + lw
        ex = float(pose.get("skirt_w", 0))  # a garb robe's flare: wider at the hem
        w1 = min(max(hw + (2.0 if lg else 1.0) + ex, spread), hw + (4.0 if lg else 3.0) + ex)
        sk = [("s", P, (mx, by), hw, w1, flags("s") | SKIRT)]
    out += [("s", P, add(P, up, -hl), hw, hw, flags("s"))] + sk + [("b", belt_top, P, tw1, tw1, flags("b")),
            ("t", T, belt_top, tw0, tw1, flags("t")), ("n", N, T, nw, nw, flags("n") | SHADE)]
    for k in ("al", "ar"):
        if k not in back:
            out += arms[k]
    hx, hy = pose.get("head", [0, 0])
    an["neck"] = [rnd(N[0]) - O[0] + int(hx), rnd(N[1]) - O[1] + int(hy) + int(tuck)]
    if pose.get("over"):
        an["weapon"] = "over"
    return out, an


def skin(body, pose):
    """{(x, y): (u, v, b)} in cell pixels: each bone's pixels, later bones over earlier ones, and the frame's anchors."""
    rc = rects()
    turn = int(pose.get("turn", 0))
    out = {}
    bl, an = bones(body, pose)
    Bd = body if isinstance(body, dict) else R()["bodies"][body]
    sk_tex = pose.get("skirt_tex")  # a garb robe's skirt cloth [w, h]: its pixels by whole rows up from the hem, columns from the middle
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
            if fl & SKIRT and sk_tex:
                W, H = int(sk_tex[0]), int(sk_tex[1])
                u = min(max(W // 2 + int(math.floor(dd)), 0), W - 1)
                v = H - 1 - min(int(math.floor((1.0 - tt) * abs(dy))), H - 1)
            return (u, v, fl)

        # pixel-art skinning: a steep bone keeps whole rows (each row its width, shifted), a flat one whole columns; never rotated texels
        steep = abs(dy) >= abs(dx)
        cap = 0.5 / L if ch in CAPPED and L > 1e-9 else 0.0
        corner = float(Bd.get("shoulder_slope", 0)) if ch == "t" else 0.0  # the torso's top row narrower: soft shoulders
        sg = (1.0 if n[0] >= 0 else -1.0) if steep else (1.0 if n[1] >= 0 else -1.0)
        mine = {}
        if L <= 1e-9:
            mine[(int(math.floor(A[0])), int(math.floor(A[1])))] = texel(0.0, 0.0)
        elif steep:
            for y in range(y0, y1 + 1):
                tt = (y + 0.5 - A[1]) / dy
                if tt < -cap or tt > 1 + cap:
                    continue
                cx = A[0] + tt * dx
                w = w0 + (w1 - w0) * min(tt, 0.9999)
                lim = w / 2.0 - (corner if tt * L < 1.0 else 0.0)
                for x in range(x0, x1 + 1):
                    off = x + 0.5 - cx
                    if abs(off) <= lim:
                        mine[(x, y)] = texel(tt * L, off * sg)
        else:
            for x in range(x0, x1 + 1):
                tt = (x + 0.5 - A[0]) / dx
                if tt < -cap or tt > 1 + cap:
                    continue
                cy = A[1] + tt * dy
                w = w0 + (w1 - w0) * min(tt, 0.9999)
                for y in range(y0, y1 + 1):
                    off = y + 0.5 - cy
                    if abs(off) <= w / 2.0:
                        mine[(x, y)] = texel(tt * L, off * sg)
        s = 0.0
        while s < L:  # the centre line: a thin bone stays joined however it turns
            p = add(A, di, s)
            k = (int(math.floor(p[0])), int(math.floor(p[1])))
            if k not in mine:
                mine[k] = texel(s, 0.0)
            s += 0.5
        rr = int(Bd.get("shoulder_round", 0)) if ch in "uU" else 0
        if rr > 0:  # a rounded shoulder: the upper arm's outer top texels left off (r on its top row, r - 1 on the next)
            for k in list(mine):
                u, v, _ = mine[k]
                edge = u - u0 if ch == "u" else u0 + tw - 1 - u
                if (v == v0 and edge < min(rr, tw - 1)) or (v == v0 + 1 and edge < min(rr - 1, tw - 1)):
                    del mine[k]
        if ch == "n":  # the neck sits between the torso's back and its front: the collar (the torso's top texel row) stays over it
            tv = rc["t"][1]
            mine = {k: t3 for k, t3 in mine.items() if not (k in out and letter_at(out[k][0], out[k][1]) == "t" and out[k][1] == tv)}
        if axis != "y" and len(Bd["foot"]) > 2:  # a shaped foot: its top row only over the heel and instep, the toe one row (no flat slabs)
            keep = int(math.ceil(tw * float(Bd["foot"][2]) / float(Bd["foot"][0])))
            for k in list(mine):
                u, v, _ = mine[k]
                if v == v0 and (u - u0 if axis == "x" else u0 + tw - 1 - u) >= keep:
                    del mine[k]
        out.update(mine)
    gy = R()["origin"][1]  # nothing below the ground row (a capped shin past a one-row foot)
    return {k: v for k, v in out.items() if k[1] < gy}, an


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
    folk_garb.expand(fig)  # a figure's garb: its hat or hood, robe and component tags (in place)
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
           "eye_at": parts.table("bodies")["bodies"]["medium"]["eyes"]["at"][0], "weapon": {}, "head_at": (-4, -8), "gap": 3,
           "darker": darker(fig.get("textures", []), ramps, spec), "hair_at": (-6, -10), "helm_at": (-6, -10), "skirt": None, "skirt_i": -1}
    for i, t in enumerate(fig.get("textures", [])):  # a robe's skirt: the last piece that has one
        sl = uv.load(uv.side_of(t)).get("skirt")
        if sl in ("short", "long"):
            ctx["skirt"], ctx["skirt_i"] = sl, i
    if ctx["skirt_i"] >= 0:
        folk_garb.skirt_of(ctx, uv.load(uv.side_of(fig["textures"][ctx["skirt_i"]])))
    for k, key in (("hair", "hair_at"), ("helmet", "helm_at")):  # a hair or helmet split from a unit's head sits by the head's own joint
        if fig.get(k):
            js = uv.load(uv.side_of(fig[k])).get("joint")
            if js:
                ctx[key] = (-js[0], -js[1])
    if head is not None:  # a head harvested from unit art says where the neck meets it and where its eyes sit
        hs = uv.load(uv.side_of(fig["head"]))
        if hs.get("joint"):
            ctx["head_at"] = (-hs["joint"][0], -hs["joint"][1])
        if hs.get("eye_at"):
            ctx["eye_at"] = hs["eye_at"]
        ctx["gap"] = int(hs.get("eye_gap", 3))
        ctx["hair_mask"] = hair_mask(fig["head"], spec)
        hpx = img_px(head)
        ctx["head_still"] = {k for k in ctx["hair_mask"] if any((k[0], y) in hpx and (k[0], y) not in ctx["hair_mask"] for y in range(k[1]))}
    if head is not None and ctx["hair"] is not None and uv.load(uv.side_of(fig["hair"])).get("joint"):
        ctx["hair_split"] = True  # a hair split from this unit's head (split-head): it holds firm where the face is under it
        ha, hd = ctx["hair_at"], ctx["head_at"]
        ctx["hair_still"] = held_still(img_px(ctx["hair"]), img_px(head), (ha[0] - hd[0], ha[1] - hd[1]))
        ctx["hair_parts"] = hair_parts(img_px(ctx["hair"]), img_px(head), (ha[0] - hd[0], ha[1] - hd[1]), ctx["eye_at"][1], -hd[0],
                                       ctx["hair_still"])
    if head is not None and ctx["helm"] is not None and not uv.load(uv.side_of(fig["helmet"])).get("joint"):
        seat_helm(ctx)
    folk_hair.prepare(fig, ctx)  # a generated hair's own layers, a beard (Util/folk_hair.py)
    folk_face.prepare(fig, ctx)  # the nose and mouth shaded on the head (Util/folk_face.py)
    folk_garb.sway_prepare(fig, ctx)  # a garb hat's tip swung either way (helm_sway)
    return ctx


def hair_mask(png, spec):
    """The head drawing's hair pixels: its raw colours within tolerance of its declared hair tones, and among the colours of its top two
    rows (a harvested head's hair tones also catch the jaw's outline and a collar; the hair is what crowns it). UvFolk.hair_mask."""
    import uv
    side = uv.load(uv.side_of(png))
    tones = [tuple(int(t[q:q + 2], 16) for q in (1, 3, 5)) for t in side.get("materials", {}).get("hair", []) if t]
    tol = int(side.get("tolerance", spec["tolerance"]))
    img = Image.open(uv.path(png)).convert("RGBA")
    px = img.load()
    rows = [y for y in range(img.height) if any(px[x, y][3] for x in range(img.width))]
    crown = {px[x, y][:3] for y in rows[:2] for x in range(img.width) if px[x, y][3]}
    out = set()
    for y in range(img.height):
        for x in range(img.width):
            c = px[x, y]
            if c[3] and c[:3] in crown and any(max(abs(c[i] - t[i]) for i in range(3)) <= tol for t in tones):
                out.add((x, y))
    return out




def jostle(px, mask, j, eye_row, fixed=None):
    """Hair pixels {(x, y): colour} jostled j = [direction, 1 or 2]. Hair that hangs past the eyes (rows from eye_row down) swings from
    there, the lower the more; hair that stops above them moves at its top, the higher the more (a tuft bouncing). Each moves that way by
    degree x its depth over the furthest's, rounded; a gap left inside along the way is closed. mask: which pixels are hair (None: all).
    fixed: hair that holds still (a beard under the face, hair over the scalp). A tuft never drops over the eyes. UvFolk.jostle."""
    if not j or int(j[1]) <= 0 or j[0] not in JOSTLE:
        return px
    deg = int(j[1])
    dx, dy = JOSTLE[j[0]]
    hair = sorted([k for k in px if (mask is None or k in mask) and not (fixed and k in fixed)], key=lambda k: (k[1], k[0]))
    if not hair:
        return px
    hang = [k for k in hair if k[1] >= eye_row]
    if hang:
        depth = {k: k[1] - eye_row + 1 for k in hang}
    else:
        top = min(k[1] for k in hair)
        depth = {k: eye_row - k[1] for k in hair}
    far = max(max(depth.values()), 1)
    moving = [k for k in hair if k in depth]
    ms = set(moving)
    out = {k: c for k, c in px.items() if k not in ms}
    moved = set()
    for k in moving:
        m = (2 * deg * depth[k] + far) // (2 * far)
        t = (k[0] + dx * m, k[1] + dy * m)
        if not hang and t[1] >= eye_row - 1:
            t = k  # a tuft stays off the eyes
        out[t] = px[k]
        moved.add(t)
    fills = {}
    for k in moving:  # a gap closed with the hair beside it
        a, b = (k[0] - dx, k[1] - dy), (k[0] + dx, k[1] + dy)
        if k not in out and a in out and b in out:
            fills[k] = out[b] if b in moved else out[a]
    out.update(fills)
    return out


def tilt_offset(d):
    """A tilt's 1 px nudge of the whole head (UvFolk._tilt_offset)."""
    d = d % 16
    if d % 2 == 1:
        d = d + 1 if (d + 1) % 4 == 0 else d - 1
    a = rad(d * 22.5)
    return (rnd(cos(a)), -rnd(sin(a)))


def seat_helm(ctx):
    """A helmet (one not split from this head) seated on the head: its widest, lowest row (the brim) 1 row above the eyes, its middle
    over the head's, and the head under it cut off above the brim (the user, 2026-12-24: helmets breaking; the crown goes under the
    helm, a bald head under it). UvFolk._seat_helm alike."""
    hp = img_px(ctx["helm"])
    rows = {}
    for (x, y) in hp:
        rows.setdefault(y, []).append(x)
    brim = max(sorted(rows), key=lambda y: (len(rows[y]), y))
    cx = (min(rows[brim]) + max(rows[brim])) // 2
    ey = ctx["head_at"][1] + ctx["eye_at"][1]
    ctx["helm_at"] = (-cx, ey - 1 - brim)
    ctx["helm_cut"] = ey - 1


def squashed(px, at, neck, tilt):
    """A head layer's pixels placed absolutely. No longer squashed toward a tilt: folding rows together lost them and broke heads apart
    (the user, 2026-12-24: "heads are deconstructing"), so a tilt only nudges the whole head 1 px (tilt_offset) (UvFolk._squashed)."""
    return {(kx + at[0], ky + at[1]): c for (kx, ky), c in px.items()}


def gaze(pose):
    """The eyes' offsets [left, right] for the pose's gaze and gaze_add (UvFolk._gaze)."""
    ex = pose.get("gaze_add") or (0, 0)
    ex = (int(ex[0]), int(ex[1]))
    g = pose.get("gaze")
    if g is None:
        return [ex, ex]
    d = int(g) % 16

    def off(e):
        a = rad((e % 16) * 22.5)
        return (rnd(cos(a)) + ex[0], -rnd(sin(a)) + ex[1])
    return [off(d), off(d)] if d % 2 == 0 else [off(d - 1), off(d + 1)]


def held_still(hair_px, face_px, shift):
    """Hair that holds still as the rest jostles: each hair pixel with a face pixel above it in its column (a beard under the face,
    hair over the scalp). shift: the hair's place in the face's coordinates. UvFolk.held_still."""
    cols = {}
    for (x, y) in face_px:
        cols[x] = min(cols.get(x, y), y)
    return {(x, y) for (x, y) in hair_px if (x + shift[0]) in cols and cols[x + shift[0]] < y + shift[1]}


def hair_parts(hair, face, shift, eye_row, mid, still):
    """A split hair as (core, back, front), each {(x, y): colour} in the hair's coordinates: the core (over the scalp, above the eyes
    and within the face's width, or held still) stays firm under the eyes; the loose strands jostle, those behind the neck's column
    drawn under the body, the rest over the eyes (the user, 2026-12-24: "give hair core and dangly components"). UvFolk.hair_parts."""
    xs = [x for x, _ in face]
    lo, hi = (min(xs), max(xs)) if xs else (0, -1)
    core, back, front = {}, {}, {}
    for (x, y), c in hair.items():
        fx, fy = x + shift[0], y + shift[1]
        if (x, y) in still or (fy < eye_row and lo <= fx <= hi):
            core[(x, y)] = c
        elif fx < mid:
            back[(x, y)] = c
        else:
            front[(x, y)] = c
    return core, back, front




def letter_at(u, v):
    rest = R()["rest"]
    return rest[v][u] if 0 <= v < len(rest) and 0 <= u < len(rest[v]) else "."


def rank_of(ch, b):
    """How near the viewer a body pixel's part is: a far arm -1, legs 0, the trunk (and a robe's skirt) 1, a near arm 2."""
    if ch in LEGS:
        return 0
    if ch in TRUNK:
        return 1
    if ch in ARMS:
        return -1 if b & SHADE else 2
    return None


def dim(c):
    return ((c[0] * 192) >> 8, (c[1] * 192) >> 8, (c[2] * 192) >> 8, c[3])


def shaded(img, ctx, rank, trunk):
    """Shading over the dressed body (the user, 2026-12-24: "torsos need more shading", "slight shadow shading to components right
    underneath"): the torso's edge columns a tone down, and a faint dark line under each part on the part beneath it. UvFolk.shaded."""
    cur = {k: img.getpixel(k) for k in rank}
    out = {}
    for (x, y) in sorted(trunk, key=lambda k: (k[1], k[0])):
        if (x - 1, y) not in trunk or (x + 1, y) not in trunk:
            out[(x, y)] = shade(ctx, cur[(x, y)])
    for (x, y) in sorted(rank, key=lambda k: (k[1], k[0])):
        r = rank[(x, y)]
        if r < 3 and rank.get((x, y - 1), -9) > r:
            out[(x, y)] = dim(out.get((x, y), cur[(x, y)]))
    for (x, y) in sorted(rank, key=lambda k: (k[1], k[0])):  # under the chin: a gap beside the body below takes the chin's shadow,
        q = (x, y + 1)                                       # so the head sits on the torso (the user, 2026-12-25: "rough on right side")
        if rank[(x, y)] == 3 and q not in rank and q[1] < img.height and any(rank.get((x + d, y + 1), 9) < 3 for d in (-1, 1)):
            out[q] = dim(dim(cur[(x, y)]))
    for k, c in out.items():
        img.putpixel(k, c)


def img_px(img):
    p = img.load()
    return {(x, y): p[x, y] for y in range(img.height) for x in range(img.width) if p[x, y][3]}


def put_px(dst, px, at):
    for (x, y), c in px.items():
        X, Y = at[0] + x, at[1] + y
        if 0 <= X < dst.width and 0 <= Y < dst.height:
            dst.putpixel((X, Y), c)


def eyes_img(fig, ctx, which):
    import uv
    if which not in ctx["lids"]:
        ctx["lids"][which] = uv.recolored("%s/eyes/eyes-%s-ai.png" % (uv.UV, which), ctx["ramps"], ctx["spec"])[0]
    return ctx["lids"][which]


def darker(texs_paths, ramps, spec):
    """colour -> the next tone down of its material, as the figure's textures are recoloured (deep stays deep): a far limb's shade
    stays on the palette. UvFolk.darker is the same."""
    import uv
    from recolor import ramp_of, recolor_part
    out = {}
    for t in texs_paths:
        side = uv.load(uv.side_of(t))
        mats = side.get("materials", {})
        chosen = {m: ramp_of(m, n) for m, n in ramps.items() if m in mats}
        for m in sorted(mats):
            ts = mats[m]
            idx = [i for i, c in enumerate(ts) if c]
            if not idx:
                continue
            img = Image.new("RGBA", (len(idx), 1), (0, 0, 0, 0))
            for k, i in enumerate(idx):
                img.putpixel((k, 0), tuple(int(ts[i][q:q + 2], 16) for q in (1, 3, 5)) + (255,))
            got = recolor_part(img, side, chosen, side.get("tolerance", spec["tolerance"])).load()
            final = [got[k, 0] for k in range(len(idx))]
            for k in range(len(idx)):
                out[final[k]] = final[max(k - 1, 0)]
    return out


def shade(ctx, c):
    return ctx["darker"].get(c, c)


def frame(fig, ctx, pose, sub=None, pad=0):
    """One pose dressed: [cell + 2 pad x cell] Image. sub: look, eyes, grip (more weapon turns), gleam (anims.json sub-frame keys)."""
    import uv
    sub = sub or {}
    cell, O = R()["cell"], R()["origin"]
    tw, th = R()["texture"]
    if ctx.get("skirt") and not pose.get("skirt"):
        pose = dict(pose, skirt=ctx["skirt"], skirt_len=ctx.get("skirt_len", ""), skirt_w=ctx.get("skirt_w", 0))  # a robe's skirt over the legs
        if "skirt_size" in ctx:
            pose["skirt_tex"] = list(ctx["skirt_size"])
    px, fr = skin(folk_body.body_of(fig), pose)  # its body with its build (folk_body)
    img = Image.new("RGBA", (cell + 2 * pad, cell), (0, 0, 0, 0))
    o = (O[0] + pad, O[1])
    over = pose.get("over", False) or sub.get("weapon") == "over"
    grip = int(sub.get("grip", 0))
    hands = []
    own = FM.owners(fig, ctx)  # material tags (Util/folk_materials.py): which part drew each pixel; None (nothing kept) untagged
    hown = {}
    rank, trunk = {}, set()  # shading (shaded): how near each body pixel's part is, and the torso's pixels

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
                if own is not None:
                    own[(X, Y)] = (FM.WEAPON, X, Y)

    prop = offhand_of(fig, ctx, pose) if fig.get("offhand") else None  # the off-hand prop: [pixels, hand, behind]

    def prop_put():
        hx, hy, _ = fr["hand_" + prop[1]]
        put_px(img, prop[0], (o[0] + hx, o[1] + hy))
        FM.claim(own, img, prop[0], (o[0] + hx, o[1] + hy), FM.OFFHAND, (0, 0))

    look = sub.get("look") or pose.get("look") or ""
    lx, ly = uv.LOOK.get(look, (0, 0))
    nx, ny = o[0] + fr["neck"][0] + lx, o[1] + fr["neck"][1] + ly
    tilt = pose.get("tilt")  # 0 to 15 (22.5 degrees each, 0 to screen right, counterclockwise): the head turns that way
    if tilt is not None:
        t0 = tilt_offset(int(tilt))
        nx, ny = nx + t0[0], ny + t0[1]
    turn = max(-2, min(2, int(pose.get("turn", 0))))  # -2 to 2: the head turned toward screen left or right; at 2 the far eye is hidden
    nx += (turn > 0) - (turn < 0)
    hparts = None  # a split hair's firm core and its loose strands, behind and in front, jostled (prepare: hair_parts)
    if ctx["hair"] and ctx.get("hair_parts"):
        ha = ctx["hair_at"]
        hj = FM.hair_of(fig, ctx, pose, FM.HAIR)
        if ctx.get("hair_side"):
            hj = folk_hair.motion(hj, ctx["hair_side"])  # its own stiffness
        eh = ctx["head_at"][1] + ctx["eye_at"][1] - ha[1]
        core, back, front = ctx["hair_parts"]
        hparts = (dict(core), jostle(dict(back), None, hj, eh), jostle(dict(front), None, hj, eh), (nx + ha[0], ny + ha[1]))
        sq = squashed(hparts[1], hparts[3], (nx, ny), tilt)  # the strands behind: under the body and the head
        put_px(img, sq, (0, 0))
        FM.claim(own, img, sq, (0, 0), FM.HAIR, (nx, ny))
    if fig.get("weapon") and not over:
        held()
    if prop and prop[2]:  # its arm behind the body: the prop too
        prop_put()
    for (x, y), (u, v, b) in sorted(px.items(), key=lambda kv: (kv[0][1], kv[0][0])):
        X, Y = x + pad, y
        if not (0 <= X < img.width and 0 <= Y < img.height):
            continue
        for ti in range(len(ctx["texs"]) - 1, -1, -1):
            if b & SKIRT and ti != ctx.get("skirt_i", -1):
                continue
            t = ctx["skirt_img"] if b & SKIRT and "skirt_img" in ctx else ctx["texs"][ti]
            if u < tw and v < th and t[u, v][3]:
                c = t[u, v]
                if b & SHADE:
                    c = shade(ctx, c)
                img.putpixel((X, Y), c)
                ch = "s" if b & SKIRT else letter_at(u, v)
                rk = rank_of(ch, b)
                if rk is not None:
                    rank[(X, Y)] = rk
                    if ch in "tb":
                        trunk.add((X, Y))
                    else:
                        trunk.discard((X, Y))
                if own is not None:
                    own[(X, Y)] = hown[(X, Y)] = (ti, u, v)
                if b & 15 == 5 and not (prop and not prop[2] and ch == ("h" if prop[1] == "l" else "H")):  # the hand holding a prop in front stays behind it
                    hands.append((X, Y, c))
                break
    stack = []  # the head's layers (pixels, top-left, owner), squashed together toward the way it tilts
    eyes_layer = None
    if ctx["head"]:
        at = (nx + ctx["head_at"][0], ny + ctx["head_at"][1])
        hp = jostle(img_px(ctx["head"]), ctx.get("hair_mask", set()), FM.hair_of(fig, ctx, pose, FM.HEAD), ctx["eye_at"][1],
                    ctx.get("head_still"))
        stack.append((hp, at, FM.HEAD))
        stack.append((folk_face.pixels(ctx, pose, hp), at, FM.HEAD))  # the face's shading (Util/folk_face.py)
        if ctx.get("beard"):
            stack.append(folk_hair.beard_layer(ctx, pose, (nx, ny)))  # a beard on the jaw, its strands swaying
        which = sub.get("eyes") or pose.get("eyes") or ctx["eye"]
        if which:  # the eye layer: placed on the face by the gaze and turn, its lids softened (Util/folk_face.py)
            moved = folk_face.eyes(ctx, which, pose, turn, hp)
            eyes_layer = (moved, (at[0] + ctx["eye_at"][0], at[1] + ctx["eye_at"][1]), FM.EYES)
    if hparts:  # the hair's core under the eyes, its loose strands in front over them
        stack.append((hparts[0], hparts[3], FM.HAIR))
        if eyes_layer:
            stack.append(eyes_layer)
        stack.append((hparts[2], hparts[3], FM.HAIR))
    elif eyes_layer:
        stack.append(eyes_layer)
    if ctx["hair"] and not hparts:
        ha = ctx["hair_at"]
        hp = jostle(img_px(ctx["hair"]), None, FM.hair_of(fig, ctx, pose, FM.HAIR), ctx["head_at"][1] + ctx["eye_at"][1] - ha[1],
                    ctx.get("hair_still"))
        stack.append((hp, (nx + ha[0], ny + ha[1]), FM.HAIR))
    if ctx["helm"]:
        hat = pose.get("hat") or (0, 0)  # a jolt of the helmet or hat, [dx, dy] (a spooked jump)
        hm, ho = ctx.get("helm_sway", {}).get(folk_garb.sway_of(fig, pose, sub), (ctx["helm"], (0, 0)))  # a garb hat's tip swings
        stack.append((img_px(hm), (nx + ctx["helm_at"][0] + ho[0] + int(hat[0]), ny + ctx["helm_at"][1] + ho[1] + int(hat[1])), FM.HELM))
    for lpx, at, src in stack:
        if "helm_cut" in ctx and src != FM.HELM:  # under a seated helmet: the head, hair and eyes stop at its brim
            cut = ny + ctx["helm_cut"]
            lpx = {k: c for k, c in lpx.items() if k[1] + at[1] >= cut}
        sq = squashed(lpx, at, (nx, ny), tilt)
        put_px(img, sq, (0, 0))
        FM.claim(own, img, sq, (0, 0), src, (nx, ny))
        for k in sq:
            if k in rank or (0 <= k[0] < img.width and 0 <= k[1] < img.height):
                rank[k] = 3
                trunk.discard(k)
    shaded(img, ctx, {k: r for k, r in rank.items() if 0 <= k[0] < img.width and 0 <= k[1] < img.height}, trunk)
    if prop and not prop[2]:  # its arm in front: the prop over the body and head (a shield raised before the face), under an over weapon
        prop_put()
    if fig.get("weapon") and over:
        held()
        for X, Y, c in hands:
            img.putpixel((X, Y), c)
            if own is not None:
                own[(X, Y)] = hown[(X, Y)]
    if own is not None:  # material tags change their parts' pixels (Util/folk_materials.py)
        FM.apply(img, fig, ctx, pose, sub, own)
    if sub.get("gleam") or pose.get("gleam"):
        gleam(img, fig, ctx, fr, o, grip)
    folk_compose.energy(img, fig, ctx, fr, o, pose)  # a pose's magic energy over it (docs/folk/magic.md)
    return img




def prop_pixels(png, g, ramps, spec):
    """An off-hand prop's pixels relative to its grip (its sidecar's grip, else the weapon canvas's), turned g 22.5-degree steps from
    its class's rest (UvFolk.prop_pixels alike)."""
    import uv, parts
    side = uv.load(uv.side_of(png))
    wc = parts.table("weapons")
    rest = wc["classes"].get(side.get("class", ""), {}).get("rest", "n")
    gx, gy = side.get("grip") or wc["grip"]
    _, ops = uv.orient_source([rest], uv.NAMES[(uv.NAMES.index(rest) + g) % 16])
    img = uv.recolored(png, ramps, spec)[0]
    px = img.load()
    out = {}
    for y in range(img.height):
        for x in range(img.width):
            if px[x, y][3]:
                dx, dy = x - gx, y - gy
                for op in ops:
                    dx, dy = {"h": (-dx, dy), "v": (dx, -dy), "rot": (-dx, -dy), "t": (dy, dx)}.get(op, (dx, dy))
                out[(dx, dy)] = px[x, y]
    return out


def offhand_of(fig, ctx, pose):
    """The off-hand prop on this pose (rig anchored.offhand): [pixels from the hand point, hand "l" or "r", behind]. It takes the hand
    the weapon doesn't (l without one), lies behind the body when that arm is in the frame's back, and turns with the forearm only
    when its sidecar says turns: "forearm" (from arm_rest, the forearm angle it is drawn at)."""
    import uv, parts
    c = ctx.setdefault("offhand", {})
    if "hand" not in c:
        whand = parts.table("weapons")["classes"].get(uv.load(uv.side_of(fig["weapon"])).get("class", "blade"), {}).get("hand", "r") if fig.get("weapon") else "r"
        c["hand"] = "r" if whand == "l" else "l"
        c["side"] = uv.load(uv.side_of(fig["offhand"]))
    arm = "al" if c["hand"] == "l" else "ar"
    g = 0
    if c["side"].get("turns") == "forearm":
        g = rnd((float(pose[arm][1]) - float(c["side"].get("arm_rest", 90))) / 22.5) % 16
    if g not in c:
        c[g] = prop_pixels(fig["offhand"], g, ctx["ramps"], ctx["spec"])
    return [c[g], c["hand"], arm in set(pose.get("back", []))]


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


def armed(A, wset):
    """A style's animations as the game plays them for a weapon set (UvFolk.armed): composed casts tweaked for it
    (folk_compose.tweaked), then the set's own animations (frames: a bow's draw) or its arms over the style's, frame for frame."""
    A = folk_compose.tweaked(A, wset)
    out = dict(A)
    for n, w in R().get("weapons", {}).get(wset, {}).get("anims", {}).items():
        if "frames" in w:
            out[n] = w
        elif "arms" in w and n in out:
            out[n] = dict(out[n], frames=[dict(f, **w["arms"][i % len(w["arms"])]) for i, f in enumerate(out[n]["frames"])])
    return out


def compose(fig, pad=0):
    """Every frame of the figure's style armed for its weapon (armed), in strip order; a frame named in fig['fx'] with that live effect over it. pad: columns each side past the cell (the game keeps 8: UvDoll.PAD)."""
    style = fig.get("style", R()["default_style"])
    ctx = prepare(fig)
    out = []
    fx = {int(k): v for k, v in fig.get("fx", {}).items()}
    i = 0
    st = stand(style)
    for n, a in armed(anims(style), folk_compose.weapon_set(fig)).items():
        for k, p in enumerate(a["frames"]):
            pose = folk_body.posed(fig, full(style, p), st, n, k)  # its species and the response to the frame's motion (folk_body)
            out.append(frame(fig, ctx, pose_plus(pose, fx[i]) if i in fx else pose, {"a": n, "k": k}, pad))  # a, k: the animation and frame (material tags' motion)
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
        strip(compose(rig.load(p), a.pad)).save(out)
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


# ---- harvest: pieces and heads from the existing unit art (Assets/sorted/*/unit-*.png), on the folk layout and materials ----
def _lum(c):
    return 0.299 * c[0] + 0.587 * c[1] + 0.114 * c[2]


def _tones(cols, n=4):
    """colour -> tone index 0..n-1 by brightness rank (one colour: the base tone)."""
    cs = sorted(set(cols), key=_lum)
    if len(cs) == 1:
        return {cs[0]: 2}
    return {c: round(i * (n - 1) / (len(cs) - 1)) for i, c in enumerate(cs)}


def _clusters(cols, k):
    """k colour groups (k-means on RGB, seeded by brightness): [set of colours], largest first."""
    cs = sorted(set(cols), key=_lum)
    if k <= 1 or len(cs) <= 1:
        return [set(cs)]
    cent = [cs[round(i * (len(cs) - 1) / (k - 1))][:3] for i in range(k)]
    for _ in range(12):
        groups = [set() for _ in range(k)]
        for c in cs:
            j = min(range(k), key=lambda j: sum((c[i] - cent[j][i]) ** 2 for i in range(3)))
            groups[j].add(c)
        cent = [tuple(sum(c[i] for c in g) / len(g) for i in range(3)) if g else cent[j] for j, g in enumerate(groups)]
    weight = {c: cols.count(c) for c in cs}
    return sorted([g for g in groups if g], key=lambda g: -sum(weight[c] for c in g))


def _four(cols):
    """At most four colours (deep to light): merged by brightness if there are more. [tones], {colour: its tone}."""
    cs = sorted(set(cols), key=_lum)
    if len(cs) > 4:
        cs4 = [cs[round(i * (len(cs) - 1) / 3)] for i in range(4)]
        return cs4, {c: min(cs4, key=lambda t: abs(_lum(t) - _lum(c))) for c in cs}
    return cs, {c: c for c in cs}


def _slots(ts):
    """Four tone places (deep, shadow, base, light) with the colours spread over them; one colour is the base."""
    if len(ts) == 1:
        return [None, None, ts[0], None]
    out = [None] * 4
    for i, c in enumerate(ts):
        out[round(i * 3 / (len(ts) - 1))] = c
    return out


def _hexes(ts):
    return [("#%02x%02x%02x" % c[:3]) if c else None for c in ts]


def _ramp(m):
    import parts
    ramps = json.load(open(os.path.join(ROOT, "Assets/parts/ramps.json")))["materials"][m]
    t = ramps[next(iter(ramps))]
    return [tuple(int(c[k:k + 2], 16) for k in (1, 3, 5)) + (255,) for c in t]


def _write_part(png, img, side):
    import figure
    os.makedirs(os.path.dirname(png), exist_ok=True)
    img.save(png)
    with open(png[:-4] + ".json", "w") as f:
        json.dump(side, f, indent=1)
        f.write("\n")
    figure.tres_for(png, side)
    print("wrote", rel(png))


def cmd_harvest_torso(a):
    src = Image.open(rig.path(a.png)).convert("RGBA")
    x, y, w, h = [int(v) for v in a.box.split(",")]
    crop = src.crop((x, y, x + w, y + h))
    u0, v0, tw, th = rects()["t"]
    mats = a.materials.split(",")
    px = [crop.getpixel((int(i * w / tw), int(j * h / th))) for j in range(th) for i in range(tw)]
    cols = [c for c in px if c[3]]
    groups = _clusters(cols, len(mats))
    out = Image.new("RGBA", tuple(R()["texture"]), (0, 0, 0, 0))
    used = {}
    for g, m in zip(groups, mats):  # its own colours kept, declared as that material's tones (a dye still recolours them)
        ts, rep = _four(list(g))
        for k, c in enumerate(px):
            if c[3] and c in g:
                out.putpixel((u0 + k % tw, v0 + k // tw), rep[c])
        used[m] = _hexes(_slots(ts))
    if a.sleeves:  # the upper arms in the torso's own edge colours
        for ch, col in (("u", 0), ("U", tw - 1)):
            su0, sv0, sw, sh = rects()[ch]
            for j in range(min(sh, 2)):
                c = out.getpixel((u0 + col, v0 + j))
                for i in range(sw):
                    if c[3]:
                        out.putpixel((su0 + i, sv0 + j), c)
    png = os.path.join(ROOT, "Assets/uv/pieces/folk/%s-ai.png" % a.id)
    _write_part(png, out, {"title": (a.title or a.id.replace("-", " ")) + " ??", "ai": True, "kind": "piece", "rig": RIG,
                            "slot": a.slot, "harvested": rel(rig.path(a.png)), "tolerance": 2, "materials": used})


def cmd_harvest_head(a):
    src = Image.open(rig.path(a.png)).convert("RGBA")
    if a.box:
        x, y, w, h = [int(v) for v in a.box.split(",")]
        src = src.crop((x, y, x + w, y + h))
    W, H = src.size
    pix = {(i, j): src.getpixel((i, j)) for j in range(H) for i in range(W) if src.getpixel((i, j))[3]}
    # the eyes: the two darkest pixels on one row, 2 to 4 apart, in the middle of the face
    best = None
    for (i, j), c in pix.items():
        for d in (3, 2, 4):
            q = pix.get((i + d, j))
            mids = [pix.get((i + k, j)) for k in range(1, d)]
            if q and 0 < i and i + d < W - 1 and j >= H // 3 and all(mids) and \
                    min(_lum(m) for m in mids) - max(_lum(c), _lum(q)) > 20:  # dark eyes with lighter skin between them
                score = _lum(c) + _lum(q)
                if best is None or score < best[0]:
                    best = (score, i, j, d)
    if a.eyes:  # where they are, when the finder can't tell eyes from dark hair: x,y of the left eye, and the gap to the right one
        ex, ey, ed = [int(v) for v in a.eyes.split(",")]
    elif not best:
        die("%s: no eyes found (give --eyes x,y,gap)" % a.png)
    else:
        _, ex, ey, ed = best
    eyes = {(ex, ey), (ex + ed, ey)}
    face = [pix[(i, ey)] for i in range(ex + 1, ex + ed) if (i, ey) in pix] + [pix[(i, ey + 1)] for i in range(ex, ex + ed + 1) if (i, ey + 1) in pix]
    skin_seed = face if face else ([pix[(ex, ey + 1)]] if (ex, ey + 1) in pix else [])
    skin = set()
    for c in set(pix.values()):
        if any(max(abs(c[k] - s[k]) for k in range(3)) <= a.tol for s in skin_seed):
            skin.add(c)
    # its own colours kept (a preset looks as the unit art did), declared as the skin and hair tones so a dye still recolours them
    skin_cols = [c for k, c in pix.items() if c in skin and k not in eyes]
    hair_cols = [c for k, c in pix.items() if c not in skin and k not in eyes]
    st, srep = _four(skin_cols or [(150, 120, 100, 255)])
    ht, hrep = _four(hair_cols or [(60, 40, 30, 255)])
    base = st[len(st) // 2]
    out = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    for k, c in pix.items():
        out.putpixel(k, base if k in eyes else (srep[c] if c in skin else hrep[c]))
    hx = (min(i for i, _ in pix) + max(i for i, _ in pix) + 1) // 2
    side = {"title": (a.title or a.id.replace("-", " ")) + " ??", "ai": True, "slot": "head", "rig": RIG, "kind": "head",
            "harvested": rel(rig.path(a.png)), "joint": [hx, H], "eye_at": [ex, ey], "eye_gap": ed,
            "tolerance": 2, "skin": "#%02x%02x%02x" % base[:3], "materials": {"skin": _hexes(_slots(st)), "hair": _hexes(_slots(ht))}}
    _write_part(os.path.join(ROOT, "Assets/uv/parts/folk/%s-head-ai.png" % a.id), out, side)


def cmd_split_head(a):
    """A harvested head split in two that put back together are the head again, pixel for pixel: <id>-face (skin, eyes, the scalp in the
    skin's own tone where hair covered it) and <id>-hair (what crowns it, hair_mask), both by the head's joint, so another unit's hair
    or a helmet goes on as the original sat (the user, 2026-12-23: "unit heads should be 1 to 1 with originals when you add head, hair,
    hat/helm")."""
    import uv, parts
    src_png = os.path.join(ROOT, "Assets/uv/parts/folk/%s-head-ai.png" % a.id)
    side = uv.load(uv.side_of(src_png))
    img = Image.open(src_png).convert("RGBA")
    W, H = img.size
    px = img.load()
    mask = hair_mask(rel(src_png), parts.table("spec"))
    skin_base = tuple(int(side["skin"][q:q + 2], 16) for q in (1, 3, 5)) + (255,)
    face = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    hair = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    for y in range(H):
        for x in range(W):
            c = px[x, y]
            if not c[3]:
                continue
            if (x, y) in mask:
                hair.putpixel((x, y), c)
                left = any(px[i, y][3] and (i, y) not in mask for i in range(0, x))
                right = any(px[i, y][3] and (i, y) not in mask for i in range(x + 1, W))
                below = any(px[x, j][3] and (x, j) not in mask for j in range(y + 1, H))
                if left and right and below:  # the scalp under the hair
                    face.putpixel((x, y), skin_base)
            else:
                face.putpixel((x, y), c)
    mats = side.get("materials", {})
    base = {k: v for k, v in side.items() if k not in ("title", "materials")}
    _write_part(os.path.join(ROOT, "Assets/uv/parts/folk/%s-face-ai.png" % a.id), face,
                dict(base, title=side["title"].replace(" ??", "").replace("head", "face") + " ??", materials=mats))
    _write_part(os.path.join(ROOT, "Assets/uv/parts/folk/%s-hair-ai.png" % a.id), hair,
                {"title": side["title"].replace(" ??", "").replace("head", "hair") + " ??", "ai": True, "slot": "hair", "rig": RIG,
                 "kind": "hair", "harvested": side.get("harvested"), "joint": side["joint"], "tolerance": side.get("tolerance", 2),
                 "materials": {"hair": mats.get("hair", [])}})


# ---- check ----
def px_list(img):
    return list(img.get_flattened_data() if hasattr(img, "get_flattened_data") else img.getdata())



def check(rep):
    """The rig's styles pose every animation on every body inside the cell; baked strips match the poses; figures compose."""
    Rg = R()
    cell = Rg["cell"]
    for e in folk_tables.check():  # the literal GDScript enums against Assets/rigs/tables/folk.json
        rep("error", e)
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
    global JITTER
    for style in ("heavy", "nimble"):  # the bake is machine-proof: trig nudged by +-1e-12 (last-bit libm noise and more) moves nothing
        want = strip_of(style, "medium")[:2]
        for j in (1e-12, -1e-12):
            JITTER = j
            try:
                got = strip_of(style, "medium")[:2]
            finally:
                JITTER = 0.0
            if got[1] != want[1] or px_list(got[0]) != px_list(want[0]):
                rep("error", "folk %s medium: trig nudged by %g changes the bake (a float lands on a pixel edge: snap it)" % (style, j))
    folk_body.check(rep)
    folk_compose.check(rep)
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
    c.add_argument("--pad", type=int, default=0, help="columns each side past the 32 px cell (the game keeps 8)")
    c.set_defaults(fn=cmd_compose)
    s = sp.add_parser("sheet")
    s.add_argument("--out")
    s.add_argument("--fig")
    s.add_argument("--bodies")
    s.add_argument("--scale", type=int, default=4)
    s.set_defaults(fn=cmd_sheet)
    sp.add_parser("check").set_defaults(fn=cmd_check)
    h = sp.add_parser("harvest-torso")
    h.add_argument("png")
    h.add_argument("--id", required=True)
    h.add_argument("--box", required=True)
    h.add_argument("--materials", default="armor")
    h.add_argument("--slot", default="torso")
    h.add_argument("--title")
    h.add_argument("--sleeves", action="store_true")
    h.set_defaults(fn=cmd_harvest_torso)
    g = sp.add_parser("harvest-head")
    g.add_argument("png")
    g.add_argument("--id", required=True)
    g.add_argument("--box")
    g.add_argument("--title")
    g.add_argument("--tol", type=int, default=24)
    g.add_argument("--eyes", help="x,y,gap: the left eye and the gap to the right one")
    g.set_defaults(fn=cmd_harvest_head)
    sh = sp.add_parser("split-head")
    sh.add_argument("id")
    sh.set_defaults(fn=cmd_split_head)
    folk_body.add_commands(sp)
    a = ap.parse_args()
    a.fn(a)


if __name__ == "__main__":
    main()
