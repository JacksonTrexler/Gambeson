"""Faces on folk heads (docs/folk/face.md): face accessories (a nose and a mouth) drawn as shading on the head's own skin, a pixel or
two each, a tone down from the skin under them, and the eye layer placed on the face with its lids softened into shading.

Kinds are data (Assets/rigs/folk.d/40-face.json "face": noses, mouths). A figure spec's "nose" and "mouth" pick the kinds; a head
sidecar's (or the overlay's "heads") "nose" / "mouth" {"at": [x, y], "kind": ..., "state": ...} place them and set the head's own.
Placed from the head's eyes (its sidecar's eye_at and eye_gap): the nose on the eyes' lower row between them, the mouth a row below and
a pixel behind. A pose's "mouth" (closed, open, gasp, smile, grin, frown, exhale, grimace) and "nose" (wrinkle) change them for a frame;
both turn with the eyes. Only skin takes them (an old eye pixel's cover counts); a mouth never lands on a cheek's outline.

A harvested face keeps its unit's old eye pixels under the eye layer (ghosts): they are painted with the skin beside them, so an eye
that moves (gaze, turn) leaves no trace. eyes() places the eye layer: both eyes by the gaze and turn, never under the hair's core or
below their own rows, falling back toward rest when they would leave the face; an eye set's skin-toned pixels (lids, creases) become
shading of the face under them. addons/paperdoll/folk_face.gd is the same, pixel for pixel.
"""
from PIL import Image

from folk_tables import DEPTH, LIFT, MOUTHS  # fallbacks for 40-face.json's depth and lift; the mouth states (Assets/rigs/tables/folk.json, shared with FolkFace)


def conf():
    import folk
    return folk.R().get("face", {})


def shaded(c, depth, table=None):
    """c darkened by depth 1 or 2 (channels x depth / 256), kept (0), or lifted toward white (-1). Integer maths, as Godot does it.
    table: a feature's own depths (nose_depth, mouth_depth), else depth."""
    d = int(depth)
    C = conf()
    if table and d > 0 and table in C:
        tb = C[table]
        kk = int(tb.get(str(d), tb.get(str(len(tb)), 188)))
        return (c[0] * kk // 256, c[1] * kk // 256, c[2] * kk // 256, c[3])
    if d == 0:
        return (c[0], c[1], c[2], c[3])
    if d < 0:
        k = int(C.get("lift", LIFT))
        return (c[0] + (255 - c[0]) * k // 256, c[1] + (255 - c[1]) * k // 256, c[2] + (255 - c[2]) * k // 256, c[3])
    dp = C.get("depth", {})
    k = int(dp.get(str(d), dp.get("2", DEPTH[2]))) if dp else DEPTH.get(d, DEPTH[2])
    return (c[0] * k // 256, c[1] * k // 256, c[2] * k // 256, c[3])


def luma(c):
    return (c[0] * 299 + c[1] * 587 + c[2] * 114) // 1000


def hexc(t):
    return tuple(int(t[q:q + 2], 16) for q in (1, 3, 5))


def near(c, tones, tol):
    for i, t in enumerate(tones):
        if max(abs(c[0] - t[0]), abs(c[1] - t[1]), abs(c[2] - t[2])) <= tol:
            return i
    return -1


def raw(png):
    import uv
    img = Image.open(uv.path(png)).convert("RGBA")
    p = img.load()
    return {(x, y): p[x, y] for y in range(img.height) for x in range(img.width) if p[x, y][3]}


def skin_mask(png, spec):
    """The head drawing's skin pixels: raw colours within tolerance of its declared skin tones. UvFolkFace.skin_mask."""
    import uv
    side = uv.load(uv.side_of(png))
    tones = [hexc(t) for t in side.get("materials", {}).get("skin", []) if t]
    tol = int(side.get("tolerance", spec["tolerance"]))
    return {k for k, c in raw(png).items() if near(c, tones, tol) >= 0}


def ghosts(png, mask, eye_at, spec):
    """{place: the place whose colour covers it}: a head drawing's own eye pixels under the eye layer (the eye's columns, from the row
    above to the row below): pixels in its "eye" tones, and on a harvested face (sidecar eye_at) pixels darker than its skin by the
    "ghost" luma (in the row above, only with skin on both sides), each painted with the skin beside it (light skin first; toward the other
    eye, then away, above, below), so a moved or closed eye leaves no trace. UvFolkFace.ghosts."""
    import uv
    side = uv.load(uv.side_of(png))
    mats = side.get("materials", {})
    skins = [hexc(t) for t in mats.get("skin", []) if t]
    eyes_c = [hexc(t) for t in mats.get("eye", []) if t]
    if not skins:
        return {}
    px = raw(png)
    ex, ey = [int(v) for v in (side.get("eye_at") or eye_at)]
    gap = int(side.get("eye_gap", 3))
    tol = int(side.get("tolerance", spec["tolerance"]))
    lim = luma(hexc(side["skin"]) if side.get("skin") else max(skins, key=luma)) - int(conf().get("ghost", 28))
    found = set()
    for x in (ex, ex + gap):
        for y in (ey - 1, ey, ey + 1):
            c = px.get((x, y))
            if c is None:
                continue
            if near(c, eyes_c, tol) >= 0:  # a drawn eye
                found.add((x, y))
            elif side.get("eye_at") and luma(c) <= lim and (x, y - 1) in px and \
                    (y >= ey or all(q in mask and luma(px[q]) > lim for q in ((x - 1, y), (x + 1, y)))):  # a harvested eye's dark
                found.add((x, y))  # pixel (in the row above, only between light skin)
    out = {}
    for (x, y) in sorted(found):
        inward = 1 if x == ex else -1
        near_q = [q for q in ((x + inward, y), (x - inward, y), (x, y - 1), (x, y + 1)) if q in mask and q not in found]
        light = [q for q in near_q if luma(px[q]) > lim]  # light skin first: an outline beside it is no cover
        if light or near_q:
            out[(x, y)] = (light or near_q)[0]
    return out


def prepare(fig, ctx):
    """ctx["face"]: where the nose and mouth sit on the head, what kinds they are, its skin and its old eye pixels (None: no head, or
    no skin on it)."""
    import os
    import uv
    ctx["face"] = None
    if ctx.get("head") is None or not fig.get("head"):
        return
    mask = skin_mask(fig["head"], ctx["spec"])
    if not mask:
        return
    C = conf()
    side = uv.load(uv.side_of(fig["head"]))
    over = C.get("heads", {}).get(os.path.splitext(os.path.basename(fig["head"]))[0], {})
    nose, mouth = dict(over.get("nose") or {}), dict(over.get("mouth") or {})
    nose.update(side.get("nose") or {})
    mouth.update(side.get("mouth") or {})
    ex, ey = int(ctx["eye_at"][0]), int(ctx["eye_at"][1])
    nx = ex + (int(ctx["gap"]) + 1) // 2
    p = ctx["head"].load()
    covered = set()
    if ctx.get("hair_parts"):  # the hair's core (it holds still) in the head's own coordinates: no eye goes under it
        sx, sy = ctx["hair_at"][0] - ctx["head_at"][0], ctx["hair_at"][1] - ctx["head_at"][1]
        covered = {(x + sx, y + sy) for (x, y) in ctx["hair_parts"][0]}
    ctx["face"] = {"mask": mask, "px": {(x, y): p[x, y] for y in range(ctx["head"].height) for x in range(ctx["head"].width) if p[x, y][3]},
                   "ghost": ghosts(fig["head"], mask, ctx["eye_at"], ctx["spec"]), "covered": covered, "lids": {},
                   "nose_at": tuple(int(v) for v in nose.get("at", [nx, ey + 1])),
                   "mouth_at": tuple(int(v) for v in mouth.get("at", [nx - 1, ey + 2])),
                   "nose": fig.get("nose") or nose.get("kind") or C.get("nose", "button"),
                   "mouth": fig.get("mouth") or mouth.get("kind") or C.get("mouth", "line"),
                   "state": mouth.get("state") or C.get("state", "closed")}


def sign(v):
    return (v > 0) - (v < 0)


def skin_at(f, k):
    """The skin colour at a place of the head drawing: its own, an old eye pixel's cover, or None (not skin)."""
    if k in f["ghost"]:
        return f["px"][f["ghost"][k]]
    if k in f["mask"]:
        return f["px"][k]
    return None


def marks(f, pose):
    """{place: depth} of the nose's and the mouth's marks for this pose, and the set of the mouth's places."""
    C = conf()
    noses, mouths = C.get("noses", {}), C.get("mouths", {})
    state = pose.get("mouth") or f["state"]
    kind = noses.get(f["nose"], noses.get("button", {}))
    nstate = pose.get("nose") or ("wrinkle" if state in kind.get("lively", []) else "rest")
    mk = mouths.get(f["mouth"], mouths.get("line", {}))
    sh = sign(max(-2, min(2, int(pose.get("turn", 0)))))  # turned: the face's features 1 px that way, as the eyes go
    depth, mouth = {}, set()
    for at, ms, is_mouth in ((f["nose_at"], kind.get(nstate, kind.get("rest", [])), False),
                             (f["mouth_at"], [] if state == "none" else mk.get(state, mk.get("closed", [])), True)):
        for dx, dy, dd in ms:
            k = (at[0] + dx + sh, at[1] + dy)
            depth[k] = max(depth.get(k, -9), int(dd))
            if is_mouth:
                mouth.add(k)
    return depth, mouth


def pixels(ctx, pose, head_px=None):
    """The face's pixels {(x, y): colour} in the head drawing's own coordinates, for this pose: old eye pixels painted over, then the
    nose and mouth. head_px: the head as it is drawn this frame (jostled hair), when not as drawn: a spot whose pixel moved keeps it."""
    f = ctx.get("face")
    if not f:
        return {}
    cur = head_px if head_px is not None else f["px"]
    out = {}
    for k in sorted(f["ghost"]):
        if cur.get(k) == f["px"][k]:
            out[k] = f["px"][f["ghost"][k]]
    depth, mouth = marks(f, pose)
    px = f["px"]
    for k in sorted(depth):
        c = skin_at(f, k)
        if c is None or cur.get(k) != px.get(k):
            continue
        if k in mouth and not ((k[0] - 1, k[1]) in px and (k[0] + 1, k[1]) in px):
            continue  # a mouth stays off the cheeks' outline
        out[k] = shaded(c, depth[k], "mouth_depth" if k in mouth else "nose_depth")
    return out


def lid_depths(ctx, which):
    """{(x, y) in the eye set: depth} for its lid pixels (one of the set's skin tones): soften[tone index]."""
    f = ctx["face"]
    if which in f["lids"]:
        return f["lids"][which]
    import uv
    png = "%s/eyes/eyes-%s-ai.png" % (uv.UV, which)
    side = uv.load(uv.side_of(png))
    tones = [hexc(t) for t in side.get("materials", {}).get("skin", []) if t]
    tol = int(side.get("tolerance", ctx["spec"]["tolerance"]))
    soft = conf().get("eyes", {}).get("soften", {})
    out = {}
    for k, c in raw(png).items():
        i = near(c, tones, tol)
        if i >= 0 and str(i) in soft:
            out[k] = int(soft[str(i)])
    f["lids"][which] = out
    return out


def eyes(ctx, which, pose, turn, hp):
    """The eye layer {(x, y): colour} from the eyes' spot (eye_at): the set's two eyes, the right one moved to the head's own gap, both
    by the gaze, and 1 px the way the head is turned (at 2 the far eye is round the head). hp: the head as drawn this frame.
    UvFolkFace.eyes."""
    import folk
    e = folk.eyes_img(None, ctx, which)
    ep = e.load()
    g = folk.gaze(pose)
    ea = ctx["eye_at"]
    gap = int(ctx["gap"])
    f = ctx.get("face")
    sh = sign(turn)
    if not f:  # no face to keep them on: as they ever were
        moved = {}
        for s in (sh, 0):  # turned: the eyes 1 px that way, or where they are if that leaves the face
            for yy in range(e.height):
                for xx in range(e.width):
                    if ep[xx, yy][3]:
                        gg = g[1] if xx >= 2 else g[0]
                        if abs(turn) == 2 and (xx >= 2) == (turn > 0):
                            continue  # turned far: the eye on that side is round the head, out of sight
                        q = (xx + (gap - 3 if xx >= 2 else 0) + gg[0] + s, yy + gg[1])
                        if (q[0] + ea[0], q[1] + ea[1]) in hp:  # an eye stays on its face
                            moved[q] = ep[xx, yy]
            if moved:
                break
        return moved
    lid = lid_depths(ctx, which)
    lo, hi = [int(v) for v in conf().get("eyes", {}).get("rows", [-1, 1])]
    tries = []  # (turn shift, keep the gaze's x, keep its y): the gaze whole, then less of it, then at rest
    for s in ((sh, 0) if sh else (0,)):
        tries += [(s, True, True), (s, True, False), (s, False, True)]
    tries.append(None)
    px = f["px"]
    for t in tries:
        placed, fine = {}, True
        for yy in range(e.height):
            for xx in range(e.width):
                c = ep[xx, yy]
                if not c[3] or (abs(turn) == 2 and (xx >= 2) == (turn > 0)):
                    continue
                gg = g[1] if xx >= 2 else g[0]
                o = (0, 0) if t is None else ((gg[0] if t[1] else 0) + t[0], gg[1] if t[2] else 0)
                q = (xx + (gap - 3 if xx >= 2 else 0) + o[0], yy + o[1])
                if q[1] < lo or q[1] > hi:
                    continue  # past its own rows: under the brow, or a lowered lid
                P = (q[0] + ea[0], q[1] + ea[1])
                if (xx, yy) in lid:  # a lid or crease: shading of the skin under it
                    base = skin_at(f, P)
                    if base is not None and hp.get(P) == px.get(P) and P not in f["covered"]:
                        placed[q] = shaded(base, lid[(xx, yy)])
                    continue
                if P not in hp or P in f["covered"]:
                    if 0 <= q[1] < e.height:
                        fine = False  # an eye stays on its face, out from under the hair: try nearer rest
                        break
                    continue  # glancing up or down past the face or under the hair: that pixel hides
                placed[q] = c
            if not fine:
                break
        if fine and placed:
            return placed
    return {}


def noses():
    return sorted(conf().get("noses", {}))


def mouth_kinds():
    return sorted(conf().get("mouths", {}))


def mouths():
    """The mouth states a pose may set."""
    return list(MOUTHS)
