#!/usr/bin/env python3
"""Sample for docs/sprite-components.md: cut two of the user's hand-made units (Journeyer, the duelist)
into spec parts, rig them by per-frame anchor tables, recolor through material ramps, and reshape the
duelist's armor for the small and large bodies by seam rows and columns (never by scaling).

  python3 Util/parts_sample.py      # writes Assets/parts-sample/*-ai.png, rig-ai.json, docs/sprite-ref/*.png

Coordinates are relative to the body origin O: x right, y up is negative; O is the ground point under
the figure's centre line (the line falls between column -1 and 0), the bottom row of the feet is y = 0.
"""
import colorsys, json, os
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SORTED = "Assets/sorted/sheet-base-sprites-void-shades-monsters-auto"
OUT = "Assets/parts-sample"
REF = "docs/sprite-ref"

# ---- body types: the medium rig is read off the Journeyer; the others are seam deltas from it ----
CELL = {"small": 32, "medium": 32, "stout": 32, "lanky": 32, "large": 48}
DELTA = {  # rows / columns added (+) or removed (-) at each part's seams, against medium
    "small":  {"torso_w": -2, "torso_h": -4, "leg_h": -2, "arm_h": -2, "limb_w": 0, "head": "small"},
    "medium": {"torso_w": 0, "torso_h": 0, "leg_h": 0, "arm_h": 0, "limb_w": 0, "head": "std"},
    "stout":  {"torso_w": 3, "torso_h": -1, "leg_h": -2, "arm_h": -1, "limb_w": 1, "head": "std"},
    "lanky":  {"torso_w": -1, "torso_h": 2, "leg_h": 2, "arm_h": 3, "limb_w": 0, "head": "std"},
    "large":  {"torso_w": 5, "torso_h": 3, "leg_h": 3, "arm_h": 3, "limb_w": 1, "head": "std"},
}
MED = {"leg_h": 7, "torso_h": 10, "torso_w": 12, "arm_h": 8}  # medium: leg 7 visible rows, torso 10 rows (neck to hip), arm 8; canvases in SLOTS


def rig(body):
    """Named attach points (relative to O) for a body type: everything follows from the seam deltas."""
    d = DELTA[body]
    leg_h, torso_h = MED["leg_h"] + d["leg_h"], MED["torso_h"] + d["torso_h"]
    half = d["torso_w"] // 2
    waist_y = -leg_h  # the torso's bottom row sits on the legs' top row
    neck_y = waist_y - torso_h + 1
    return {
        "hip_l": (-4 - half, -leg_h + 1), "hip_r": (1 + d["torso_w"] - half, -leg_h + 1),
        "waist": (0, waist_y), "neck": (0, neck_y),
        "shoulder_l": (-5 - half, neck_y + 1), "shoulder_r": (4 + d["torso_w"] - half, neck_y + 1),
    }


# ---- pixel helpers ----
def load(path):
    return Image.open(os.path.join(ROOT, path)).convert("RGBA")


def cut(img, labels, want, cx, foot):
    """{(x, y) rel O: rgba} of the pixels labelled `want` in an ASCII label grid."""
    px, out = img.load(), {}
    for y, row in enumerate(labels):
        for x, ch in enumerate(row):
            if ch in want and px[x, y][3]:
                out[(x - cx, y - foot)] = px[x, y]
    return out


def shift(part, dx, dy):
    return {(x + dx, y + dy): c for (x, y), c in part.items()}




def anchor_ops(part, p, op):
    """Flip / transpose a part about point p (lossless pixel moves): 'h', 'v', 't' (transpose), 'rot' (180)."""
    px, py = p
    f = {"h": lambda x, y: (2 * px - x - 1, y), "v": lambda x, y: (x, 2 * py - y), "t": lambda x, y: (px + (y - py), py + (x - px)),
         "rot": lambda x, y: (2 * px - x - 1, 2 * py - y), "id": lambda x, y: (x, y)}[op]
    return {f(x, y): c for (x, y), c in part.items()}, f


def stamp(canvas, part, at, o):
    cpx = canvas.load()
    for (x, y), c in part.items():
        X, Y = o[0] + at[0] + x, o[1] + at[1] + y
        if 0 <= X < canvas.width and 0 <= Y < canvas.height:
            cpx[X, Y] = c


# ---- the user's two units, labelled pixel by pixel ----
# h hair/helmet  f head (face)  t torso  a arm_l  b arm_r  l leg_l  r leg_r  w weapon  . dropped
JOURNEYER = ("Units/Journeyer.png", 8, 23, [  # eyes at columns 6 and 9 (cx-2, cx+1), feet on row 23
    "......h.hh.......",
    "....hhhhhhh......",
    "...hhhhhhhhh.....",
    "..hhhhhhhhh......",
    "...hhfffhffh.....",
    "....fffffff......",
    "....fffffff......",
    "....tttttt.......",   # the neck row belongs to the torso (under the chin)
    "...attttttb......",   # the raised right arm (cols 11-16) is dropped: arm_r is arm_l mirrored
    "..aatttttttb.....",
    "..aatttttttb.....",
    ".aa..ttttt.......",
    ".aa..ttttt.......",
    "aaa..ttttt.......",
    "aa..tttttt.......",
    "....tttttt.......",
    "....tttttt.......",
    "....lllrrr.......",
    "...lll.rrr.......",
    "...lll.rrr.......",
    "..lll..rrr.......",
    "..lll...rrr......",
    "..lll...rrr......",
    "..llll..rrrr.....",
])
DUELIST = (f"{SORTED}/unit-duelist-sword.png", 9, 19, [  # eyes at columns 7 and 10, feet on row 19
    ".....hhhhhh.......w",
    "....hhhhhhhh.....ww",
    "....hhhhhhhh.....ww",
    "....hhhhhhhh.....ww",
    ".....hhhhhhh....ww.",
    ".....ttttttt....ww.",
    "....attttttttt..ww.",
    "...atttttttttb.ww..",
    "..aatttttttttbbww..",
    ".aaatttttttttbwww..",
    ".aaa.ttttttttbbww..",
    "aaa..ttttttt.bbbbw.",
    "aaa..ttttttt..bb...",
    ".....ttttttt..w....",
    "....llll.rrrr......",
    "....lll...rrr......",
    "...lll....rrr......",
    "...lll....rrr......",
    "..lll......rrr.....",
    "..lll......rrr.....",
])
HALFLING = (f"{SORTED}/unit-halfling-leather-suave.png", 6, 16, [  # 1 px eyes at columns 4 and 7
    "....h..hh...",
    "...hhhhhhh..",
    ".hhhhhhhhh..",
    "..hffffff...",
    "..fffffff...",
    "...fffff....",
])


def parts_of(spec):
    path, cx, foot, labels = spec
    img = load(path)
    return {k: cut(img, labels, k, cx, foot) for k in "hftablrw"}


def journeyer():
    p = parts_of(JOURNEYER)
    # the user's head and hair sit 0 px off the medium rig: the Journeyer IS the medium reference
    arm_l = p["a"]
    arm_r, _ = anchor_ops(arm_l, (0, 0), "h")  # mirror about the centre line (between -1 and 0)
    arm_r = {k: v for k, v in arm_r.items() if k not in p["t"]}
    return {"hair": p["h"], "head": p["f"], "torso": p["t"], "arm_l": arm_l, "arm_r": shift(arm_r, 0, 0),
            "leg_l": p["l"], "leg_r": p["r"]}


SWORD_GRIP = [(15, 11), (15, 12)]  # hidden under the glove in the original: drawn here in the hilt's dark tone


def duelist():
    path, cx, foot, labels = DUELIST
    img = load(path)
    p = parts_of(DUELIST)
    hilt = img.getpixel((14, 9))
    for g in SWORD_GRIP:
        p["w"][(g[0] - cx, g[1] - foot)] = hilt
    # the duelist is 20 px tall; the medium body is 24: one seam row in the torso (the plain skirt row)
    # and two in the legs (the thigh rows) bring him to the rig without redrawing a pixel
    up = 2  # everything above the hips moves up 2 to meet the medium rig (eyes on -19, -18)
    out = {}
    for k, name in (("h", "hair"), ("f", "head"), ("w", "weapon")):
        out[name] = shift(p[k], 0, -up)
    torso = shift(p["t"], 0, -up)
    torso = seam(torso, "y", -9, 1, away=1)  # the plain skirt row repeated; the belt row moves down to the hip row
    out["torso"] = torso
    out["arm_l"] = shift(p["a"], 0, -up)
    out["arm_r"] = shift(p["b"], 0, -up)
    out["weapon"] = shift(p["w"], 0, -up)
    for k, name, dx in (("l", "leg_l", 0), ("r", "leg_r", -1)):
        out[name] = shift(seam(p[k], "y", -3, 1, away=-1), dx, 0)  # one thigh row repeated (feet stay on y 0, the ground row)
    return out


# ---- materials: an indexed ramp per material; a part pixel is (material, tone) ----
def ramps_of(part_sets, materials):
    """materials: name -> predicate(rgb) ; returns colour -> (material, tone) and material -> ramp (dark to light)."""
    seen = {}
    for parts in part_sets:
        for name, part in parts.items():
            if name.startswith("_"):
                continue
            for c in part.values():
                seen[c[:3]] = seen.get(c[:3], 0) + 1
    ramps, index = {}, {}
    for name, pred in materials.items():
        cols = sorted([c for c in seen if pred(c)], key=lambda c: sum(c))
        tones = []  # merge near-duplicates (the user's brush leaves 1-3 step variations)
        for c in cols:
            if tones and max(abs(a - b) for a, b in zip(c, tones[-1][-1])) <= 5:
                tones[-1].append(c)
            else:
                tones.append([c])
        ramps[name] = [max(t, key=lambda c: seen[c]) for t in tones]
        for i, t in enumerate(tones):
            for c in t:
                index[c] = (name, i)
    return index, ramps


def hsv(c): return colorsys.rgb_to_hsv(*[v / 255 for v in c[:3]])


def retint(ramp, hue, sat_scale=1.0, val_scale=1.0, shift_deg=8):
    """A new ramp with the same tone count and value steps: hue moved, shadows a little cooler, lights warmer."""
    n, out = len(ramp), []
    for i, c in enumerate(ramp):
        h, s, v = hsv(c)
        lean = (i - (n - 1) / 2) / max(1, (n - 1) / 2)  # -1 darkest .. +1 lightest
        hh = ((hue - lean * shift_deg) % 360) / 360
        r, g, b = colorsys.hsv_to_rgb(hh, min(1, s * sat_scale), min(1, v * val_scale))
        out.append((round(r * 255), round(g * 255), round(b * 255)))
    return out


def recolor(parts, index, ramps, new):
    out = {}
    for name, part in parts.items():
        q = {}
        for xy, c in part.items():
            m = index.get(c[:3])
            if m and m[0] in new:
                q[xy] = new[m[0]][min(m[1], len(new[m[0]]) - 1)] + (255,)
            else:
                q[xy] = c
        out[name] = q
    return out


# ---- weapons: 8 lossless orientations from one drawing ----
def orientations(weapon, grip):
    """The weapon's orientations by flips and a transpose about its grip, named by where the tip points."""
    out = {}
    tipx, tipy = max(weapon, key=lambda p: (p[0] - grip[0]) ** 2 + (p[1] - grip[1]) ** 2)
    for ops in (["id"], ["h"], ["v"], ["rot"], ["t"], ["t", "h"], ["t", "v"], ["t", "rot"]):
        w, tip, g = weapon, (tipx, tipy), grip
        for op in ops:
            w, f = anchor_ops(w, g, op)
            tip = f(*tip)
            g = g if op in ("t",) else g  # the grip pixel is the pivot
            if op in ("h", "rot"):
                w = {(x + 1, y): c for (x, y), c in w.items()}  # flips about a pixel, not a line
                tip = (tip[0] + 1, tip[1])
        dx, dy = tip[0] - g[0], g[1] - tip[1]
        import math
        ang = math.degrees(math.atan2(dy, dx)) % 360
        names = ["e", "ene", "ne", "nne", "n", "nnw", "nw", "wnw", "w", "wsw", "sw", "ssw", "s", "sse", "se", "ese"]
        out[names[int((ang + 11.25) // 22.5) % 16]] = {(x - g[0], y - g[1]): c for (x, y), c in w.items()}
    return out


# ---- arms: poses derived losslessly, the hand point carried along ----
def arm_poses(arm, shoulder, side):
    """down (as drawn), up (flipped about the shoulder row), out (transposed: points away from the body)."""
    poses = {"down": arm}
    up, _ = anchor_ops(arm, (shoulder[0], shoulder[1]), "v")
    poses["up"] = shift(up, 0, -1)
    t, _ = anchor_ops(arm, shoulder, "t")
    if side == "l":
        t, _ = anchor_ops(t, shoulder, "rot")
        t, _ = anchor_ops(t, shoulder, "v")
    poses["out"] = t
    return poses



# ---- frame tables (the contract: every body type and every weapon of a class uses the same table) ----
WALK = [  # torso offset, leg lift (rows removed at the knee seam), arm offsets
    {"torso": (0, 0), "leg_l": 0, "leg_r": 0, "arm_l": (0, 0), "arm_r": (0, 0)},
    {"torso": (0, -1), "leg_l": 2, "leg_r": 0, "arm_l": (0, 1), "arm_r": (0, -1)},
    {"torso": (0, 0), "leg_l": 0, "leg_r": 0, "arm_l": (0, 0), "arm_r": (0, 0)},
    {"torso": (0, -1), "leg_l": 0, "leg_r": 2, "arm_l": (0, -1), "arm_r": (0, 1)},
]
SWORD_ATTACK = [  # arm_r pose, weapon orientation, weapon z (under: below torso and head), torso offset, leg lifts
    {"arm_r": "up", "weapon": "nnw", "z": "under", "torso": (-1, 0), "leg_l": 0, "leg_r": 1},
    {"arm_r": "out", "weapon": "ene", "z": "over", "torso": (1, 0), "leg_l": 1, "leg_r": 0},
    {"arm_r": "down", "weapon": "ese", "z": "over", "torso": (1, 1), "leg_l": 0, "leg_r": 0},
    {"arm_r": "down", "weapon": "nne", "z": "over", "torso": (0, 0), "leg_l": 0, "leg_r": 0},
]


def lift(leg, n, seam):
    """A raised leg: n thigh rows removed at the seam, so the foot comes up without moving the hip."""
    if not n:
        return leg
    top = min(y for _, y in leg)
    above = {k: v for k, v in leg.items() if k[1] < seam}
    below = {(x, y - n): c for (x, y), c in leg.items() if y >= seam + n}
    above.update(below)
    return above


# per-part seams (rows / columns that repeat or drop cleanly), in medium-rig coordinates
SEAMS = {"torso_h": -12, "torso_wl": -3, "torso_wr": 2, "leg_h": -4, "arm_h": -12, "leg_w": None, "arm_w": None}


def seam(part, axis, at, n, away=1):
    """Repeat (n > 0) or remove (n < 0) |n| lines from `at`; the lines on the `away` side move by away * n."""
    out = {}

    def put(v, x, y, c):
        out[(v, y) if axis == "x" else (x, v)] = c

    for (x, y), c in part.items():
        v = x if axis == "x" else y
        rel = (v - at) * away
        if rel < 0:
            put(v, x, y, c)
        elif n >= 0 or rel >= -n:
            put(v + away * n, x, y, c)
    for (x, y), c in part.items():
        if (x if axis == "x" else y) == at:
            for k in range(max(0, n)):
                put(at + away * k, x, y, c)
    return out


def reshape(parts, b):
    """The same parts on another body type: seams only, no scaling (the rig() points follow the same deltas)."""
    d = DELTA[b]
    dh, lh, ah, tw = d["torso_h"], d["leg_h"], d["arm_h"], d["torso_w"]
    wl, wr = tw // 2, tw - tw // 2
    q = {}
    T = seam(parts["torso"], "y", SEAMS["torso_h"], dh, away=-1)
    T = seam(T, "x", SEAMS["torso_wl"], wl, away=-1)
    T = seam(T, "x", SEAMS["torso_wr"], wr, away=1)
    q["torso"] = shift(T, 0, -lh)
    for side, dx in (("leg_l", -wl), ("leg_r", wr)):
        Lg = seam(parts[side], "y", SEAMS["leg_h"], lh, away=-1)
        if d["limb_w"]:  # a wider limb: its middle column repeats, the outer half moves out
            mid = (min(x for x, _ in Lg) + max(x for x, _ in Lg)) // 2
            Lg = seam(Lg, "x", mid, d["limb_w"], away=-1 if side == "leg_l" else 1)
        q[side] = shift(Lg, dx, 0)  # the seam already raised the hip; the feet stay on the ground
    up = -lh - dh
    for side, dx in (("arm_l", -wl), ("arm_r", wr)):
        A = seam(parts[side], "y", SEAMS["arm_h"], ah, away=1)
        if d["limb_w"]:
            A = seam(A, "x", -7 if side == "arm_l" else 5, d["limb_w"], away=-1 if side == "arm_l" else 1)
        q[side] = shift(A, dx, up)
    q["head"], q["hair"] = shift(parts["head"], 0, up), shift(parts["hair"], 0, up)
    if "weapon" in parts:  # a held weapon rides on the hand: the shoulder's move plus the arm's added rows
        q["weapon"] = shift(parts["weapon"], wr, up + ah)
    return q


def compose(parts, body="medium", frame=None, weapon=None, weapon_set=None, grip_r=None):
    """One frame on its cell. parts are in medium-rig coordinates already."""
    size = CELL[body]
    o = (size // 2, size - 2)
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    fr = frame or {}
    tdx, tdy = fr.get("torso", (0, 0))
    legs = {k: lift(parts[k], fr.get(k, 0), parts.get("_seam_" + k, -4)) for k in ("leg_l", "leg_r") if k in parts}
    arm_r = parts["arm_r"]
    pose = fr.get("arm_r", "down") if isinstance(fr.get("arm_r"), str) else "down"
    if "_arm_r_poses" in parts:
        arm_r = parts["_arm_r_poses"][pose]
    aldx, aldy = fr.get("arm_l", (0, 0)) if isinstance(fr.get("arm_l"), tuple) else (0, 0)
    ardx, ardy = fr.get("arm_r", (0, 0)) if isinstance(fr.get("arm_r"), tuple) else (0, 0)
    wpart = None
    if weapon_set:
        hp = parts["_hand_r"][pose]
        wpart = shift(weapon_set[fr.get("weapon", "nne")], hp[0], hp[1])
    up = (tdx, tdy)
    order = []
    if wpart and fr.get("z") == "under":
        order.append((wpart, (up[0] + ardx, up[1] + ardy)))
    order += [(legs.get("leg_l", {}), (0, 0)), (legs.get("leg_r", {}), (0, 0)),
              (parts["torso"], up), (parts["head"], up), (parts["hair"], up)]
    order.append((parts["arm_l"], (up[0] + aldx, up[1] + aldy)))
    if wpart and fr.get("z") != "under":
        order.append((wpart, (up[0] + ardx, up[1] + ardy)))
    if not weapon_set and "weapon" in parts:  # a weapon already placed in the rig (as cut)
        order.append((parts["weapon"], (up[0] + ardx, up[1] + ardy)))
    order.append((arm_r, (up[0] + ardx, up[1] + ardy)))
    for part, d in order:
        stamp(img, part, d, o)
    return img


def save_part(part, name, slot_size, at):
    """A part on its slot canvas: `at` is the canvas's top-left relative to O."""
    w, h = slot_size
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    stamp(img, part, (-at[0], -at[1]), (0, 0))
    lost = [p for p in part if not (0 <= p[0] - at[0] < w and 0 <= p[1] - at[1] < h)]
    img.save(os.path.join(ROOT, OUT, name))
    return len(lost)


# ---- review sheet ----
def upscale(img, s):
    return img.resize((img.width * s, img.height * s), Image.NEAREST)


def board(rows, s=8, pad=16, label_h=26, bg=(54, 54, 62, 255)):
    """rows: [(title, [(img, caption, tilebg)])] -> one PNG at s x."""
    cw = max(i.width for _, r in rows for i, _, _ in r) * s
    ncol = max(len(r) for _, r in rows)
    W = pad + ncol * (cw + pad)
    H = pad
    for _, r in rows:
        H += label_h + max(i.height for i, _, _ in r) * s + label_h + pad
    sheet = Image.new("RGBA", (W, H), bg)
    d = ImageDraw.Draw(sheet)
    y = pad
    for title, r in rows:
        d.text((pad, y + 6), title, fill=(235, 235, 240, 255))
        y += label_h
        rh = max(i.height for i, _, _ in r) * s
        for k, (img, cap, tile) in enumerate(r):
            x = pad + k * (cw + pad)
            if tile:
                tx = Image.new("RGBA", img.size, tile)
                tx.alpha_composite(img)
                img = tx
            else:
                ck = Image.new("RGBA", img.size)
                cp = ck.load()
                for yy in range(img.height):
                    for xx in range(img.width):
                        cp[xx, yy] = (78, 78, 88, 255) if (xx + yy) % 2 else (86, 86, 96, 255)
                ck.alpha_composite(img)
                img = ck
            sheet.alpha_composite(upscale(img, s), (x, y + rh - img.height * s))
            d.text((x, y + rh + 6), cap, fill=(220, 220, 228, 255))
        y += rh + label_h + pad
    return sheet


GRASS, DIRT = (90, 143, 60, 255), (138, 122, 92, 255)


def main():
    os.makedirs(os.path.join(ROOT, OUT), exist_ok=True)
    os.makedirs(os.path.join(ROOT, REF), exist_ok=True)
    J, D = journeyer(), duelist()

    # the duelist's sword hand and its derived arm poses
    shoulder_r = (4, -15)
    poses = arm_poses(D["arm_r"], shoulder_r, "r")
    D["_arm_r_poses"] = poses
    grip = (SWORD_GRIP[0][0] - DUELIST[1], SWORD_GRIP[0][1] - DUELIST[2] - 2)
    D["_hand_r"] = {"down": grip}
    _, fv = anchor_ops({}, shoulder_r, "v")
    hx, hy = fv(*grip)
    D["_hand_r"]["up"] = (hx, hy - 1)
    _, ft = anchor_ops({}, shoulder_r, "t")
    D["_hand_r"]["out"] = ft(*grip)
    sword = orientations(D["weapon"], grip)
    print("sword orientations", sorted(sword))
    J["_seam_leg_l"] = J["_seam_leg_r"] = -4
    D["_seam_leg_l"] = D["_seam_leg_r"] = -4

    # the parts, each on its slot canvas (medium)
    SLOTS = {"hair": ((12, 12), (-6, -26)), "head": ((8, 8), (-4, -24)), "torso": ((12, 10), (-6, -16)),
             "arm_l": ((5, 8), (-9, -15)), "arm_r": ((5, 8), (4, -15)), "leg_l": ((6, 8), (-7, -7)), "leg_r": ((6, 8), (-1, -7))}
    lost = {}
    for who, P in (("journeyer", J), ("duelist", D)):
        for slot, (size, at) in SLOTS.items():
            name = f"{who}-{slot}-medium-ai.png"
            lost[name] = save_part(P[slot], name, size, at)
    for k, w in sword.items():
        save_part(w, f"duelist-sword-{k}-ai.png", (24, 24), (-12, -12))

    # recolor through ramps: skin and cloth of the Journeyer, armor of the duelist
    def is_skin(c):
        h, s, v = hsv(c); return 20 <= h * 360 <= 36 and s < 0.31 and v > 0.34
    def is_cloth(c):
        h, s, v = hsv(c); return 70 <= h * 360 <= 110
    def is_hair(c):
        h, s, v = hsv(c); return (h * 360 < 10 or h * 360 > 350) and s < 0.3 and v > 0.5
    index, ramps = ramps_of([J], {"skin": is_skin, "cloth": is_cloth, "hair": is_hair})
    recolors = [
        ("skin umber, cloth wine", {"skin": retint(ramps["skin"], 22, 1.5, 0.72), "cloth": retint(ramps["cloth"], 350, 1.1, 0.95)}),
        ("skin pale, cloth slate", {"skin": retint(ramps["skin"], 24, 0.9, 1.22), "cloth": retint(ramps["cloth"], 215, 0.8, 1.0), "hair": retint(ramps["hair"], 40, 1.6, 0.75)}),
    ]
    J2 = [(cap, recolor({k: v for k, v in J.items() if not k.startswith("_")}, index, ramps, new)) for cap, new in recolors]

    def is_tunic(c):
        h, s, v = hsv(c); return 34 <= h * 360 <= 42 and s < 0.45
    def is_metal(c):
        h, s, v = hsv(c); return s < 0.05 and 0.1 < v < 0.3
    di, dr = ramps_of([{k: v for k, v in D.items() if not k.startswith("_")}], {"tunic": is_tunic, "metal": is_metal})
    D_blue = recolor({k: v for k, v in D.items() if not k.startswith("_")}, di, dr,
                     {"tunic": retint(dr["tunic"], 205, 1.0, 1.15), "metal": retint(dr["metal"], 30, 0.0, 1.35)})
    D_blue.update({k: v for k, v in D.items() if k.startswith("_")})

    # the duelist's armor on the small and large bodies: seams, not scaling
    Dm = {k: v for k, v in D.items() if not k.startswith("_")}
    sm = reshape(Dm, "small")
    hp = parts_of(HALFLING)  # the user's halfling head and hat: small heads are their own parts (1 px eyes)
    nk = rig("small")["neck"][1] - (-10)  # the halfling's neck row is 10 above its feet
    sm["head"], sm["hair"] = shift(hp["f"], 0, nk), shift(hp["h"], 0, nk)
    lg = reshape(Dm, "large")

    # frames
    walk = [compose(D, frame={**f, "weapon": "nne"}, weapon_set=sword) for f in WALK]
    jwalk = [compose(J, frame=f) for f in WALK]
    attack = [compose(D, frame=f, weapon_set=sword) for f in SWORD_ATTACK]
    neutral_d = compose(D, frame=SWORD_ATTACK[3], weapon_set=sword)

    def orig(spec):
        img = load(spec[0])
        c = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
        c.alpha_composite(img, (16 - spec[1], 30 - spec[2]))
        return c

    def on48(img):
        return img

    rows = [
        ("1  The user's originals (left of each pair) and the same pixels recomposed from spec parts on the medium rig", [
            (on48(orig(JOURNEYER)), "Journeyer (original)", GRASS), (on48(compose(J)), "Journeyer, parts ??", GRASS),
            (on48(orig(DUELIST)), "duelist (original)", GRASS), (on48(neutral_d), "duelist, parts ??", GRASS),
            (on48(compose(D_blue, frame=SWORD_ATTACK[3], weapon_set=sword)), "duelist, armor recolor ??", DIRT)]),
        ("2  Walk, 4 frames (front): torso bob, a leg lifted by removing thigh seam rows, arms counter-swing", [
            (on48(f), f"walk {i}", GRASS) for i, f in enumerate(walk)] + [(on48(jwalk[1]), "Journeyer walk 1", GRASS)]),
        ("3  Sword attack, 4 frames: arm pose + sword orientation + grip on the hand point (rigs any sword)", [
            (on48(f), ["wind-up: arm up, nnw, under", "strike: arm out, ene", "follow: arm down, ese", "recover: nne"][i], GRASS) for i, f in enumerate(attack)]),
        ("4  Recolor by material ramps (skin, cloth, hair keep their tone index)", [
            (on48(compose(J)), "Journeyer", GRASS)] + [(on48(compose(p)), cap + " ??", GRASS) for cap, p in J2]),
        ("5  One armor (the duelist's) on three bodies: seams added or removed, no scaling", [
            (on48(compose(sm)), "small ??", GRASS), (on48(compose({**Dm})), "medium", GRASS),
            (compose(lg, body="large"), "large ??", GRASS)]),
    ]
    board(rows).save(os.path.join(ROOT, REF, "sample-review.png"))

    # exploded parts sheet for the duelist
    ex = [(on48(Image.open(os.path.join(ROOT, OUT, f"duelist-{s}-medium-ai.png"))), s, None) for s in SLOTS] + \
         [(on48(Image.open(os.path.join(ROOT, OUT, f"duelist-sword-{k}-ai.png"))), "sword " + k, None) for k in ("nne", "nnw", "ene", "ese")]
    board([("Duelist parts on their slot canvases", ex[:6]), ("", ex[6:])]).save(os.path.join(ROOT, REF, "sample-parts.png"))

    # the references: the user's five named units, then the body-type references, on the 32 cell (feet on row 30)
    refs = [("wizard: unit-wizard-red", f"{SORTED}/unit-wizard-red.png", 10, 30), ("journeyer: Units/Journeyer", "Units/Journeyer.png", 8, 23),
            ("duelist: unit-duelist-sword", f"{SORTED}/unit-duelist-sword.png", 9, 19), ("void archer: Units/OlentArcher", "Units/OlentArcher.png", 7, 21),
            ("golem: monster-golem-white", f"{SORTED}/monster-golem-white.png", 9, 19),
            ("small: unit-halfling-leather-suave", f"{SORTED}/unit-halfling-leather-suave.png", 6, 16),
            ("stout: unit-body-dwarf-bearded", f"{SORTED}/unit-body-dwarf-bearded.png", 11, 19),
            ("lanky: the wizard (eyes -23)", f"{SORTED}/unit-wizard-red.png", 10, 30),
            ("large: monster-ice-golem", "Assets/sorted/sheet-astral-auto/monster-ice-golem.png", 17, 36)]
    cells = []
    for cap, path, cx, foot in refs:
        im = load(path)
        size = 48 if im.height > 30 or im.width > 30 else 32
        c = Image.new("RGBA", (size, size), (0, 0, 0, 0))
        c.alpha_composite(im, (size // 2 - cx, size - 2 - foot))
        cells.append((c, cap, GRASS))
    board([("The user's five named units on the 32 px cell over the grass tile (origin: centre line, feet on row 30)", cells[:5]),
           ("Body-type references", cells[5:])]).save(os.path.join(ROOT, REF, "references.png"))

    # rig data a script can check
    json.dump({"origin": "cell (w/2, h-2)", "cell": CELL, "delta": DELTA, "rig": {b: rig(b) for b in DELTA},
               "slots_medium": {k: {"size": v[0], "top_left": v[1]} for k, v in SLOTS.items()},
               "walk": WALK, "sword_attack": SWORD_ATTACK,
               "ramps_journeyer": {k: ["#%02x%02x%02x" % c for c in v] for k, v in ramps.items()},
               "ramps_duelist": {k: ["#%02x%02x%02x" % c for c in v] for k, v in dr.items()}},
              open(os.path.join(ROOT, OUT, "rig-ai.json"), "w"), indent=1)
    print("pixels outside slot canvases:", {k: v for k, v in lost.items() if v})
    print("ramps", {k: len(v) for k, v in ramps.items()}, {k: len(v) for k, v in dr.items()})


if __name__ == "__main__":
    main()
