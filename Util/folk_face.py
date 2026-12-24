"""Faces on folk heads (docs/folk/face.md): a nose and a mouth drawn as shading on the head's own skin, a pixel or two each, a tone
down from the skin under them. Placed from the head's eyes (its sidecar's eye_at and eye_gap) unless the sidecar sets "nose" or "mouth"
({"at": [x, y], "kind": ...}); a figure spec's "nose" picks the nose's kind. A pose's "mouth" (closed, open, gasp, smile, grin, frown,
exhale, grimace) and "nose" (wrinkle) change them for a frame. Only skin pixels take it: hair, a beard or an eye over the spot keeps its
own colour. addons/paperdoll/folk_face.gd is the same, pixel for pixel.
"""
from PIL import Image

DEPTH = {1: 224, 2: 188}  # a shade's channels: the skin's own times this / 256 (integer maths, as Godot does it)

# kind -> {state: [[dx, dy, depth]]} from the nose's spot (on the eyes' lower row, between them, a pixel toward the way it faces)
NOSES = {
    "button": {"rest": [[0, 0, 1]], "wrinkle": [[0, 0, 1], [-1, -1, 1]]},
    "hook": {"rest": [[0, 0, 1], [1, 1, 1]], "wrinkle": [[0, -1, 1], [0, 0, 1], [1, 1, 1]]},
    "witch": {"rest": [[0, 0, 1], [0, 1, 1], [1, 1, 2]], "wrinkle": [[0, -1, 1], [0, 0, 1], [1, 0, 2], [-1, -1, 1]], "lively": True},
    "none": {},
}
# kind -> [[dx, dy, depth]] from the mouth's spot (the row under the eyes, a pixel behind the nose)
MOUTHS = {
    "closed": [[0, 0, 1]],
    "open": [[0, 0, 2]],
    "gasp": [[0, 0, 2], [1, 0, 1]],
    "smile": [[0, 0, 1], [1, 0, 1]],
    "grin": [[0, 0, 1], [1, 0, 2], [-1, 0, 1]],
    "frown": [[0, 0, 1], [-1, 1, 1]],
    "exhale": [[1, 0, 2]],
    "grimace": [[-1, 0, 1], [0, 0, 2], [1, 0, 1]],
    "none": [],
}
LIVELY = ("gasp", "grin", "frown", "grimace")  # a lively nose (a witch's) wrinkles with these mouths by itself


def shaded(c, depth):
    k = DEPTH.get(int(depth), DEPTH[2])
    return (c[0] * k // 256, c[1] * k // 256, c[2] * k // 256, c[3])


def skin_mask(png, spec):
    """The head drawing's skin pixels: raw colours within tolerance of its declared skin tones. UvFolkFace.skin_mask."""
    import uv
    side = uv.load(uv.side_of(png))
    tones = [tuple(int(t[q:q + 2], 16) for q in (1, 3, 5)) for t in side.get("materials", {}).get("skin", []) if t]
    tol = int(side.get("tolerance", spec["tolerance"]))
    img = Image.open(uv.path(png)).convert("RGBA")
    px = img.load()
    out = set()
    for y in range(img.height):
        for x in range(img.width):
            c = px[x, y]
            if c[3] and any(max(abs(c[i] - t[i]) for i in range(3)) <= tol for t in tones):
                out.add((x, y))
    return out


def prepare(fig, ctx):
    """ctx["face"]: where the nose and mouth sit on the head and what kinds they are (None: no head, or no skin on it)."""
    import uv
    ctx["face"] = None
    if ctx.get("head") is None or not fig.get("head"):
        return
    mask = skin_mask(fig["head"], ctx["spec"])
    if not mask:
        return
    side = uv.load(uv.side_of(fig["head"]))
    ex, ey = int(ctx["eye_at"][0]), int(ctx["eye_at"][1])
    nose = side.get("nose") or {}
    mouth = side.get("mouth") or {}
    nx = ex + (int(ctx["gap"]) + 1) // 2
    p = ctx["head"].load()
    ctx["face"] = {"mask": mask, "px": {(x, y): p[x, y] for y in range(ctx["head"].height) for x in range(ctx["head"].width) if p[x, y][3]},
                   "nose_at": tuple(int(v) for v in nose.get("at", [nx, ey + 1])),
                   "mouth_at": tuple(int(v) for v in mouth.get("at", [nx - 1, ey + 2])),
                   "nose": fig.get("nose") or nose.get("kind", "button"), "mouth": mouth.get("kind", "closed")}


def pixels(ctx, pose, head_px=None):
    """The face's pixels {(x, y): colour} in the head drawing's own coordinates, for this pose. head_px: the head as it is drawn this
    frame (jostled hair), when not as drawn: a spot whose pixel moved keeps it."""
    f = ctx.get("face")
    if not f:
        return {}
    mouth = pose.get("mouth") or f["mouth"]
    kind = NOSES.get(f["nose"], NOSES["button"])
    state = pose.get("nose") or ("wrinkle" if kind.get("lively") and mouth in LIVELY else "rest")
    depth = {}
    for at, marks in ((f["nose_at"], kind.get(state, kind.get("rest", []))), (f["mouth_at"], MOUTHS.get(mouth, MOUTHS["closed"]))):
        for dx, dy, dd in marks:
            k = (at[0] + dx, at[1] + dy)
            depth[k] = max(depth.get(k, 0), dd)
    cur = head_px if head_px is not None else f["px"]
    out = {}
    for k in sorted(depth):
        if k in f["mask"] and k in f["px"] and cur.get(k) == f["px"][k]:
            out[k] = shaded(f["px"][k], depth[k])
    return out
