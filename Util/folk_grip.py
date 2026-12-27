#!/usr/bin/env python3
"""Grips for folk weapons (docs/folk/weapons.md; Jackson, 2026-12-25: "would love to see animation sets for two handers / bastard
swords, twohanded weapons (or using 1.5 handed weapons with two hands) and offhanded trinkets are mutually exclusive").

  grips      a weapon's sidecar says how it may be held: "grip": "one" (a dagger), "two" (a claymore, halberd, maul) or "hand_half"
             (a bastard sword: one-handed when an off-hand item is held, two-handed otherwise, or as the figure's "grip" says), and
             "grip_sets": the weapon set each grip plays ({"one": "standard", "two": "bastard"}). A weapon without them takes its class's
             grip (grips.classes) or its set's (grips.sets).
  exclusive  offhand_free(fig): whether the figure's off-hand slot can hold anything (no, while the grip in use is two-handed); drawing
             leaves the off-hand item out when it can't, and the Tavern clears whichever choice the other one rules out (settled()).
  two hands  a frame with "two": true has both hands on the grip: the near hand (al) is solved onto the weapon's hilt, "hilt" pixels
             from the grip toward the pommel (the weapon's sidecar, or the frame's own), on the figure's own body (gripped()).
  off-hand   an off-hand item (a lantern, a holy symbol, a buckler: slot "offhand") draws in the near hand, which takes a simple hold
             pose (grips.offhand) unless the frame says "own_hand" (it poses the near arm itself), over the body (a buckler over the
             hand too), behind it when the near arm is behind.

addons/paperdoll/folk_grip.gd (FolkGrip) does the same in Godot, pixel for pixel (Tests/folk_twohand_test.gd).

  python3 Util/folk_grip.py art         # the weapons and trinkets (Assets/parts/weapon/*-ai.png, sidecars, .tres)
  python3 Util/folk_grip.py build       # the two-handed weapon sets into Assets/rigs/folk.d/60-weapons.json (weapons, grips)
  python3 Util/folk_grip.py sample      # 8x strips and GIFs to /mnt/project-files/screenshots/tavern/twohand-*
  python3 Util/folk_grip.py check       # every two-handed animation's frame counts and leads
  python3 Util/folk_grip.py sig         # the grip rules on its CASES (Tests/folk_twohand_test.gd compares Godot's)
"""
import copy, json, math, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import rig
from tres import ROOT

ONE, TWO, HALF = "one", "two", "hand_half"
_sides = {}
_solved = {}  # (body, pose, target) as text -> the near arm's [upper, fore]
_pix = {}  # (path, grip turn) -> the weapon's pixels relative to its grip (positions only)


def R():
    return rig.rig("folk")


def rules():
    return R().get("grips", {})


def side(path):
    if not path:
        return {}
    if path not in _sides:
        p = rig.side_of(path)
        _sides[path] = rig.load(p) if os.path.exists(p) else {}
    return _sides[path]


# ---- grips ----
def allowed(fig):
    """The grips the figure's weapon allows: its sidecar's grip (hand_half: both), else its class's or its set's (grips.classes,
    grips.sets), else one."""
    s = side(fig.get("weapon"))
    g = s.get("grip")
    if not g and fig.get("weapon"):
        g = rules().get("classes", {}).get(s.get("class", ""), "")
    if not g and fig.get("weapon_set"):
        g = rules().get("sets", {}).get(fig["weapon_set"], "")
    if g == HALF:
        return [ONE, TWO]
    return [g] if g in (ONE, TWO) else [ONE]


def grip_of(fig):
    """The grip in use: the figure's own grip if its weapon allows it, the only one it allows, else (a hand-and-a-half weapon) one-handed
    when an off-hand item is held, two-handed otherwise."""
    al = allowed(fig)
    want = fig.get("grip", "")
    if want in al:
        return want
    if len(al) == 1:
        return al[0]
    return ONE if fig.get("offhand") else TWO


def offhand_free(fig):
    """Whether the figure's off-hand slot can hold anything: not while its grip is two-handed."""
    return grip_of(fig) != TWO


def offhand_drawn(fig):
    return bool(fig.get("offhand")) and offhand_free(fig)


def weapon_set(fig):
    """The weapon set the grip in use plays (its sidecar's grip_sets), or "" (the weapon's own folk_set or class decides: UvFolk.weapon_set)."""
    gs = side(fig.get("weapon")).get("grip_sets", {})
    return gs.get(grip_of(fig), "")


def settled(spec, slot):
    """What a choice in `slot` clears from a figure spec so the two stay apart (the Tavern): a two-handed grip clears the off-hand item;
    an off-hand item puts a hand-and-a-half weapon in one hand and takes a two-handed-only weapon away. Returns the slots cleared."""
    out = []
    if slot == "offhand" and spec.get("offhand"):
        if spec.get("grip") == TWO and ONE in allowed(spec):
            out.append("grip")
        elif TWO in allowed(spec) and ONE not in allowed(spec):
            out.append("weapon")
    elif slot in ("weapon", "grip") and spec.get("offhand") and not offhand_free(spec):
        out.append("offhand")
    return out


def fits(spec, slot, path):
    """Whether a part in `slot` can go with the rest of the spec without clearing anything (the Tavern greys out what can't)."""
    s = dict(spec)
    s[slot] = path
    if slot == "offhand":
        return not path or ONE in allowed(s)
    if slot == "weapon":
        return not s.get("offhand") or ONE in allowed(s)
    return True


# ---- two hands on the grip ----
def _rnd(x):
    return int(math.floor(x + 0.5))


def weapon_px(path, g):
    import uv, parts
    key = (path, g)
    if key not in _pix:
        _pix[key] = sorted(uv.weapon_pixels(path, g, {}, parts.table("spec"))[0].keys())
    return _pix[key]


def hilt_at(fig, g, hilt):
    """Where the near hand holds, relative to the grip: the weapon's own pixel behind the grip whose distance from it is nearest `hilt`
    (ties: the farther, then by x, y), so the hand lands on the drawn hilt; else straight back along the weapon's turn."""
    import folk
    a = folk.rad((3 + g) * 22.5)  # the turn's compass point (PartOps.NAMES: from east, counter-clockwise)
    tx, ty = folk.cos(a), -folk.sin(a)  # snapped trig (folk.snap): the same on every machine
    best, at = None, None
    h2 = hilt * hilt
    for x, y in weapon_px(fig["weapon"], g):
        if x * tx + y * ty >= -0.5:
            continue
        d2 = x * x + y * y
        k = (abs(d2 - h2), -d2, x, y)
        if best is None or k < best:
            best, at = k, (x, y)
    if at is None:
        at = (_rnd(-tx * hilt), _rnd(-ty * hilt))
    return at


def _with(pose, k, u, f):
    p = dict(pose)
    p[k] = [u, f] + list(pose[k][2:])
    return p


ARM = {"al": ("u", "hand_l"), "ar": ("U", "hand_r")}


def _reach(body, pose, k):
    """[shoulder (cell), the arm's reach to its hand anchor] for arm k on the pose."""
    import folk
    sh = [b for b in folk.bones(body, pose)[0] if b[0] == ARM[k][0]][0][1]
    lim = pose[k]
    s1 = float(lim[2]) if len(lim) > 2 else 1.0
    s2 = float(lim[3]) if len(lim) > 3 else 1.0
    return sh, float(body["arm"][0]) * s1, float(body["arm"][1]) * s2 + float(body["arm"][2]) / 2.0


def _fits(sh, L, target):
    O = R()["origin"]
    vx = target[0] + O[0] + 0.5 - sh[0]
    vy = target[1] + O[1] + 0.5 - sh[1]
    return vx * vx + vy * vy <= (L - 0.25) * (L - 0.25)


def solve(body, pose, k, target):
    """Arm k's [upper, fore] (whole degrees) that puts its hand anchor on `target` (cell anchors, as bones() gives them): the two bones
    aimed at it (the elbow the lower of the two ways, back when they are as low), then the nearest whole-degree pose by its drawn anchor."""
    import folk
    key = json.dumps([body, pose, k, target], sort_keys=True)
    if key in _solved:
        return _solved[key]
    O = R()["origin"]
    sh, L1, L2 = _reach(body, pose, k)
    px = target[0] + O[0] + 0.5
    py = target[1] + O[1] + 0.5
    vx = px - sh[0]
    vy = py - sh[1]
    D = math.sqrt(vx * vx + vy * vy)
    D = min(max(D, abs(L1 - L2) + 0.01), L1 + L2 - 0.01)
    phi = folk.snap(math.atan2(vx, vy)) * 180.0 / math.pi  # trig snapped (folk.snap): machine-proof
    c = min(max((L1 * L1 + D * D - L2 * L2) / (2.0 * L1 * D), -1.0), 1.0)
    alpha = folk.snap(math.acos(c)) * 180.0 / math.pi
    up = phi + alpha
    y1, y2 = folk.cos(folk.rad(up)), folk.cos(folk.rad(phi - alpha))
    if abs(y1 - y2) * L1 < float(rules().get("elbow_tie", 0.5)):  # as low either way: the elbow back (toward screen left)
        if folk.sin(folk.rad(phi - alpha)) < folk.sin(folk.rad(up)):
            up = phi - alpha
    elif y2 > y1:  # the elbow the lower way
        up = phi - alpha
    ex = sh[0] + L1 * folk.sin(folk.rad(up))
    ey = sh[1] + L1 * folk.cos(folk.rad(up))
    fore = folk.snap(math.atan2(px - ex, py - ey)) * 180.0 / math.pi
    u0, f0 = _rnd(up), _rnd(fore)
    res = [u0, f0]
    h = folk.bones(body, _with(pose, k, u0, f0))[1][ARM[k][1]]
    if h[0] != target[0] or h[1] != target[1]:  # rounding moved the hand: the nearest whole-degree pose within 3 degrees that lands it
        best = None
        for du in range(-3, 4):
            for df in range(-3, 4):
                h = folk.bones(body, _with(pose, k, u0 + du, f0 + df))[1][ARM[k][1]]
                dx, dy = h[0] - target[0], h[1] - target[1]
                kk = (dx * dx + dy * dy, abs(du) + abs(df), du, df)
                if best is None or kk < best:
                    best, res = kk, [u0 + du, f0 + df]
    _solved[key] = res
    return res


def _sign(v):
    return (v > 0) - (v < 0)


def plant_kind(fig):
    """How the figure's weapon rests on the ground (docs/folk/tome.md): its sidecar's "plant", else its class's (grips.plant.classes):
    "point" (a sword point down, a hammer or maul head down) or "butt" (a halberd or staff butt down)."""
    s = side(fig.get("weapon"))
    P = rules().get("plant", {})
    k = s.get("plant") or P.get("classes", {}).get(s.get("class", ""), "point")
    return k if k in P.get("kinds", {}) else "point"


def planted(fig, pose):
    """A frame with "plant" as the weapon resting on the ground (docs/folk/tome.md): the far hand holding it at the pommel or shaft, solved
    so the weapon's lowest pixel lands on the ground row (grips.plant.ground, cell anchors), the hand "x" columns from the shoulders'
    middle (or the nearest of grips.plant.dx that lands exactly), at the kind's first turn that does; "lift": the tip that many rows off
    the ground. {"mid": true}: on the way down or up, held in both hands at the kind's mid turn before the body (the two-handed branch of
    gripped solves it). The pose comes back with its w, over and back set and "planted" marked."""
    import folk, folk_body
    P = pose.get("plant")
    if not isinstance(P, dict):
        P = {}
    PL = rules().get("plant", {})
    K = PL.get("kinds", {}).get(plant_kind(fig), {})
    q = dict(pose)
    q.pop("plant", None)
    if P.get("mid"):
        q.update({"w": K.get("mid", -22.5), "two": True, "hold": list(K.get("mid_hold", [4, 4])), "over": bool(K.get("mid_over", True)),
                  "back": ["ar"]})
        return q
    body = folk_body.body_of(fig)
    O = R()["origin"]
    shr, L1, L2 = _reach(body, q, "ar")
    shl = _reach(body, q, "al")[0]
    cx = int(math.floor((shl[0] + shr[0]) / 2.0)) - O[0]
    xo = int(P.get("x", K.get("x", 6)))
    ground = int(PL.get("ground", -1)) - int(P.get("lift", 0))
    turns = [P["turn"]] if "turn" in P else list(K.get("turns", [-67.5]))
    best = None
    for t in turns:
        g = folk.rnd((float(t) - folk.REST_W) / 22.5) % 16
        low = max(p[1] for p in weapon_px(fig["weapon"], g))
        for dx in PL.get("dx", [0, 1, -1, 2, -2, 3, -3]):
            T = [cx + xo + int(dx), ground - low]
            if not _fits(shr, L1 + L2, T):
                continue
            u, f = solve(body, q, "ar", T)
            r = _with(q, "ar", u, f)
            h = folk.bones(body, r)[1]["hand_r"]
            if h[0] == T[0] and h[1] == T[1]:
                best = (r, t, True)
                break
            if best is None:
                best = (r, t, False)
        if best is not None and best[2]:
            break
    if best is None:
        return q
    r = dict(best[0])
    r.update({"w": best[1], "over": bool(P.get("over", K.get("over", False))), "back": ["ar"], "planted": True})
    return r


def gripped(fig, pose):
    """A pose as the grip holds it (the hook after folk_body.posed): both hands on a two-handed frame's weapon, or the near hand holding
    the off-hand item. A two-handed frame's "hold" [dx, dy] puts the far hand (the grip) that far from the shoulders' middle, moved toward
    it a pixel at a time until both hands reach (the near one the hilt); without it the far arm stays as written unless the near hand
    can't reach, when it is brought in the same way. The near hand is then solved onto the hilt. A frame with "plant" rests the weapon
    on the ground first (planted); with "two" too the near hand joins the far one on the planted weapon's hilt."""
    import folk, folk_body
    if pose.get("plant") and fig.get("weapon"):
        pose = planted(fig, pose)
    if pose.get("two") and fig.get("weapon") and pose.get("w") is not None:
        body = folk_body.body_of(fig)
        O = R()["origin"]
        g = folk.rnd((float(pose["w"]) - folk.REST_W) / 22.5) % 16
        hilt = int(pose.get("hilt", side(fig["weapon"]).get("hilt", 2)))
        at = hilt_at(fig, g, hilt)
        shr, L1r, L2r = _reach(body, pose, "ar")
        shl, L1l, L2l = _reach(body, pose, "al")
        cx = int(math.floor((shl[0] + shr[0]) / 2.0)) - O[0]
        cy = int(math.floor((shl[1] + shr[1]) / 2.0)) - O[1]
        hold = pose.get("hold")
        if hold is not None:
            G = [cx + int(hold[0]), cy + int(hold[1])]
        else:
            G = list(folk.bones(body, pose)[1]["hand_r"][:2])
        G0 = list(G)
        S = float(rules().get("stretch", 1.3))  # the near arm reaches across the body toward the viewer: drawn up to this much longer
        for _ in range(0 if pose.get("planted") else 12):  # a planted weapon stays where it rests
            if _fits(shr, L1r + L2r, G) and _fits(shl, (L1l + L2l) * S, [G[0] + at[0], G[1] + at[1]]):
                break
            G = [G[0] + _sign(cx - G[0]), G[1] + _sign(cy - G[1])]
        if hold is not None or G != G0:  # the far hand where it is held, or brought in until the near one reaches the hilt
            u, f = solve(body, pose, "ar", G)
            pose = _with(pose, "ar", u, f)
        hr = folk.bones(body, pose)[1]["hand_r"]
        T = [hr[0] + at[0], hr[1] + at[1]]
        vx = T[0] + O[0] + 0.5 - shl[0]
        vy = T[1] + O[1] + 0.5 - shl[1]
        need = math.sqrt(vx * vx + vy * vy) / (L1l + L2l - 0.25)
        if need > 1.0:  # stretched (the same both bones) as far as it must, in twentieths
            k = min(S, math.ceil(need * 20.0) / 20.0)
            p = dict(pose)
            p["al"] = [pose["al"][0], pose["al"][1], k, k]
            pose = p
        u, f = solve(body, pose, "al", T)
        return _with(pose, "al", u, f)
    if offhand_drawn(fig) and not pose.get("own_hand"):  # a frame with "own_hand" poses the near arm itself: the item stays in that hand
        H = rules().get("offhand", {})
        hold = H.get("holds", {}).get(side(fig["offhand"]).get("hold", ""), H.get("hold", [6, 64]))  # its sidecar's hold (hang, grip, cover)
        st = folk.stand(fig.get("style") if fig.get("style") in R()["styles"] else R()["default_style"])
        sway = (float(pose["al"][0]) - float(st["al"][0])) * float(H.get("follow", 0.5))
        return _with(pose, "al", _rnd(float(hold[0]) + sway), _rnd(float(hold[1]) + sway))
    return pose


# ---- the off-hand item ----
def offhand(img, fig, ctx, fr, o, pose, hands):
    """The off-hand item drawn in the near hand (the hook after the weapon held over the body): over the body and the near hand's
    fingers over it (a buckler covers the hand), only where nothing is drawn while the near arm is behind the body. Nothing when the
    grip in use is two-handed."""
    if not offhand_drawn(fig):
        return
    import uv
    oh = ctx.setdefault("offhand", {})
    page = side(fig["offhand"]).get("pages", {}).get(pose.get("book", "") or "", "")  # an open tome's page on this frame (docs/folk/tome.md)
    key = "px:" + page if page else "px"
    if key not in oh:
        oh[key] = uv.weapon_pixels(page or fig["offhand"], int(rules().get("offhand", {}).get("turn", 0)), ctx["ramps"], ctx["spec"])[0]
    hx, hy = o[0] + fr["hand_l"][0], o[1] + fr["hand_l"][1]
    if len(allowed(fig)) == 2:  # beside a hand-and-a-half weapon: the item's own nudge (the user, 2026-12-26: the lantern 1 px right and down)
        nh = side(fig["offhand"]).get("nudge_half", [0, 0])
        hx, hy = hx + int(nh[0]), hy + int(nh[1])
    behind = "al" in pose.get("back", [])
    for (x, y), c in sorted(oh[key].items(), key=lambda kv: (kv[0][1], kv[0][0])):
        X, Y = hx + x, hy + y
        if 0 <= X < img.width and 0 <= Y < img.height and not (behind and img.getpixel((X, Y))[3]):
            img.putpixel((X, Y), c)
    if behind or side(fig["offhand"]).get("hold") == "cover":
        return
    for X, Y, c in hands:  # the near hand's fingers round its handle
        if abs(X - hx) <= 2 and abs(Y - hy) <= 2:
            img.putpixel((X, Y), c)



# ---- the art: the weapons and trinkets as pixel maps (python3 Util/folk_grip.py art) ----
ART_DIR = "Assets/parts/weapon"
METAL = ["#5a606b", "#6c737f", "#7f8794", "#959daa"]  # D M L H
LEATHER = ["#3a2b1c", "#4a3724"]  # w W
BRASS = ["#5e4a22", "#75602c", "#8c7434"]  # t T B
GLOW = ["#a8862c", "#bf9a36", "#d6b04a"]  # a lantern's light (1 2 3)
KEY = {"D": METAL[0], "M": METAL[1], "L": METAL[2], "H": METAL[3], "w": LEATHER[0], "W": LEATHER[1],
       "t": BRASS[0], "T": BRASS[1], "B": BRASS[2], "1": GLOW[0], "2": GLOW[1], "3": GLOW[2]}

def _pts(spec):
    """{(x, y): key} from [(y, {x: key})]."""
    out = {}
    for y, row in spec:
        for x, c in row.items():
            out[(x, y)] = c
    return out


BASTARD_NNE = _pts([
    (1, {15: "H"}), (2, {14: "H", 15: "M"}), (3, {14: "L", 15: "M"}), (4, {14: "L", 15: "D"}),
    (5, {13: "H", 14: "M"}), (6, {13: "L", 14: "M"}), (7, {13: "L", 14: "D"}), (8, {12: "H", 13: "M"}), (9, {12: "L", 13: "D"}),
    (10, {10: "t", 11: "T", 12: "B", 13: "T", 14: "T", 15: "t"}),
    (11, {12: "W"}), (12, {12: "w"}), (13, {11: "W"}), (14, {11: "w"}), (15, {11: "B", 12: "t"})])
BASTARD_NE = _pts(
    [(10 - i, {13 + i: ("H" if i == 6 else "L")}) for i in range(7)] + [(10 - i, {14 + i: ("D" if i in (0, 3) else "M")}) for i in range(6)] +
    [(9, {11: "t"}), (10, {12: "T"}), (11, {13: "B"}), (12, {14: "T"}), (13, {15: "t"})] +
    [(12, {12: "w"}), (13, {11: "W"}), (14, {10: "w"}), (15, {9: "B"})])
# the bastard sword's ne: the blade's light edge (13,10)..(19,4), its dark edge beside it; merge rows that share a y
CLAYMORE_NNE = _pts([
    (0, {16: "H"}), (1, {15: "H", 16: "M"}), (2, {15: "L", 16: "M"}), (3, {15: "L", 16: "D"}),
    (4, {14: "H", 15: "M"}), (5, {14: "L", 15: "M"}), (6, {14: "L", 15: "D"}),
    (7, {13: "H", 14: "M"}), (8, {13: "L", 14: "M"}), (9, {13: "L", 14: "D"}),
    (10, {9: "t", 12: "H", 13: "M", 16: "t"}), (11, {10: "T", 11: "B", 12: "B", 13: "B", 14: "T", 15: "T"}),
    (12, {12: "W"}), (13, {12: "w"}), (14, {11: "W"}), (15, {11: "w"}), (16, {11: "W"}), (17, {10: "B", 11: "t"})])
CLAYMORE_NE = _pts(
    [(10 - i, {13 + i: ("H" if i == 9 else "L")}) for i in range(10)] + [(10 - i, {14 + i: ("D" if i in (0, 4, 8) else "M")}) for i in range(9)] +
    [(8, {11: "t"}), (9, {11: "T"}), (10, {12: "B"}), (11, {13: "B"}), (12, {14: "T"}), (12, {15: "t"})] +
    [(12, {12: "W"}), (13, {11: "w"}), (14, {10: "W"}), (15, {9: "w"}), (16, {8: "B"})])


def _shaft_x(y):
    return 12 + (12 - y) // 3  # a nne line through the grip: three rows a column (the staff's slope)


HALBERD_NNE = _pts(
    [(y, {_shaft_x(y): ("W" if y < 11 or 14 <= y < 16 or y > 18 else "w")}) for y in range(8, 21)] +
    [(21, {_shaft_x(21): "T"})] +
    [(0, {16: "H"}), (1, {15: "H"}), (2, {15: "L"}), (3, {15: "L", 16: "D"}),
     (4, {12: "D", 14: "M", 15: "M", 16: "L", 17: "D"}), (5, {13: "D", 14: "M", 15: "M", 16: "L", 17: "H"}),
     (6, {13: "M", 14: "D", 15: "M", 16: "L", 17: "L"}), (7, {13: "D", 14: "D", 15: "M", 16: "D"}), (8, {16: "D"})])
MAUL_NNE = _pts(  # the grip near the butt: both hands low on the haft, the head far out (a sledge's hold)
    [(0, {12: "M", 13: "L", 14: "H", 15: "H", 16: "L"}), (1, {11: "M", 12: "L", 13: "L", 14: "L", 15: "L", 16: "L", 17: "M"}),
     (2, {11: "D", 12: "M", 13: "M", 14: "M", 15: "M", 16: "M", 17: "D"}), (3, {12: "D", 13: "D", 14: "D", 15: "D", 16: "D"}),
     (4, {14: "T"})] +
    [(y, {_shaft_x(y): ("w" if 10 <= y <= 13 else "W")}) for y in range(5, 14)] + [(14, {_shaft_x(14): "B"})])
LANTERN = _pts([(12, {12: "L"}), (13, {11: "D", 12: "L", 13: "D"}),
                (14, {10: "D", 11: "1", 12: "2", 13: "1", 14: "D"}), (15, {10: "D", 11: "2", 12: "3", 13: "2", 14: "D"}),
                (16, {10: "D", 11: "1", 12: "2", 13: "1", 14: "D"}), (17, {11: "M", 12: "M", 13: "M"})])
SYMBOL = _pts([(7, {12: "T"}), (8, {11: "T", 12: "B", 13: "T"}), (9, {10: "t", 11: "B", 12: "B", 13: "B", 14: "t"}),
               (10, {11: "T", 12: "B", 13: "t"}), (11, {12: "W"}), (12, {12: "w"})])
BUCKLER = _pts([(9, {11: "L", 12: "L", 13: "M"}), (10, {10: "L", 11: "W", 12: "W", 13: "W", 14: "M"}),
                (11, {9: "L", 10: "W", 11: "W", 12: "M", 13: "W", 14: "w", 15: "D"}),
                (12, {9: "M", 10: "W", 11: "M", 12: "H", 13: "M", 14: "w", 15: "D"}),
                (13, {9: "M", 10: "W", 11: "W", 12: "D", 13: "w", 14: "w", 15: "D"}),
                (14, {10: "M", 11: "w", 12: "w", 13: "w", 14: "D"}), (15, {11: "D", 12: "D", 13: "D"})])

PARTS = {
    "bastard-sword": ("bastard sword ??", "weapon", "blade", {"grip": "hand_half", "hilt": 2, "grip_sets": {"one": "standard", "two": "bastard"}},
                      {"nne": BASTARD_NNE, "ne": BASTARD_NE}),
    "claymore": ("claymore ??", "weapon", "blade", {"grip": "two", "hilt": 2, "grip_sets": {"two": "twohand"}},
                 {"nne": CLAYMORE_NNE, "ne": CLAYMORE_NE}),
    "halberd": ("halberd ??", "weapon", "polearm", {"grip": "two", "hilt": 5, "grip_sets": {"two": "pole"}}, {"nne": HALBERD_NNE}),
    "maul": ("maul ??", "weapon", "heavy", {"grip": "two", "hilt": 3, "grip_sets": {"two": "maul"}}, {"nne": MAUL_NNE}),
    "lantern": ("lantern ??", "offhand", "tome", {"rig": "folk", "hold": "hang", "nudge_half": [1, 1]}, {"nne": LANTERN}),
    "holy-symbol": ("holy symbol ??", "offhand", "tome", {"rig": "folk", "hold": "grip"}, {"nne": SYMBOL}),
    "buckler": ("buckler ??", "offhand", "shield", {"rig": "folk", "hold": "cover"}, {"nne": BUCKLER}),
}
MATS = {"D": "metal", "M": "metal", "L": "metal", "H": "metal", "w": "leather", "W": "leather", "t": "trim", "T": "trim", "B": "trim",
        "1": "trim", "2": "trim", "3": "trim"}


def _materials(keys):
    out = {}
    if keys & set("DMLH"):
        out["metal"] = METAL
    if keys & set("wW"):
        out["leather"] = LEATHER
    if keys & set("123"):
        out["trim"] = GLOW  # a lantern's light (it has no brass)
    elif keys & set("tTB"):
        out["trim"] = BRASS
    return out


def _png(pts, path):
    from PIL import Image
    img = Image.new("RGBA", (24, 24), (0, 0, 0, 0))
    for (x, y), c in pts.items():
        h = KEY[c]
        img.putpixel((x, y), (int(h[1:3], 16), int(h[3:5], 16), int(h[5:7], 16), 255))
    import folk
    folk.save_png(img, path)  # unchanged pixels: the file left as it is (no re-encode churn)


TRES = """[gd_resource type="Resource" script_class="SpritePart" format=3]

[ext_resource type="Script" path="res://addons/paperdoll/sprite_part.gd" id="1_part"]
[ext_resource type="Texture2D" path="res://{png}" id="2_tex"]
{extra}
[resource]
script = ExtResource("1_part")
slot = &"{slot}"
texture = ExtResource("2_tex")
title = "{title}"
ai = true
{poses}"""


def cmd_art():
    for name, (title, slot, cls, extra, drawn) in PARTS.items():
        for orient, pts in drawn.items():
            stem = os.path.join(ART_DIR, "%s-%s-ai" % (name, orient))
            _png(pts, os.path.join(ROOT, stem + ".png"))
            keys = set(pts.values())
            side = {"title": title, "ai": True, "slot": slot, "body": "medium", "materials": _materials(keys), "class": cls}
            side.update(extra)
            if orient != "nne":
                side["pose"] = orient
            with open(os.path.join(ROOT, stem + ".json"), "w") as f:
                json.dump(side, f, indent=1)
                f.write("\n")
            print("wrote", stem + ".png")
        rest = os.path.join(ART_DIR, "%s-nne-ai" % name)
        others = [o for o in drawn if o != "nne"]
        ext = "".join('[ext_resource type="Texture2D" path="res://%s-%s-ai.png" id="%d_%s"]\n' % (os.path.join(ART_DIR, name), o, 3 + i, o)
                      for i, o in enumerate(others))
        poses = ("poses = {\n" + ",\n".join('&"%s": ExtResource("%d_%s")' % (o, 3 + i, o) for i, o in enumerate(others)) + "\n}\n") if others else ""
        with open(os.path.join(ROOT, rest + ".tres"), "w") as f:
            f.write(TRES.format(png=rest + ".png", extra=ext, slot=slot, title=title, poses=poses))



# ---- the two-handed weapon sets (python3 Util/folk_grip.py build) ----
OVERLAY = "Assets/rigs/folk.d/60-weapons.json"
LOOPS = ("idle", "walk", "run", "ready")
LEADS = ("walk_in", "walk_out", "run_in", "run_out", "ready_in", "ready_out")


def H(hold, w, over=True, **k):
    """A two-handed frame's arms: the far hand `hold` [dx, dy] from the shoulders' middle, the weapon at w (degrees, from screen right
    counter-clockwise), over the body unless the blade is behind it; the near hand is solved onto the hilt at run time."""
    f = {"two": True, "hold": list(hold), "w": w, "over": over, "back": ["ar"]}
    f.update(k)
    return f


# ---- the claymore's set: everything held in both hands ----
# Weapon turns are whole 22.5 degree steps away from the four cardinal points (a blade draws nne and ne and their flips, no e, n, w, s);
# a blade tilted back past upright goes behind the head (over False), so it never crosses the face.
B = False  # behind the body
TWOHAND = {
    "idle": [H((3, 3), 45)] * 3 + [H((3, 4), 45)] * 3 + [H((3, 3), 45)] * 2,
    "walk": [H((2, 3), 135, B), H((2, 4), 135, B), H((2, 3), 135, B), H((2, 3), 135, B),
             H((2, 3), 135, B), H((2, 4), 135, B), H((2, 3), 135, B), H((2, 3), 135, B)],
    "walk_in": [H((3, 3), 67.5), H((2, 3), 112.5, B)],
    "walk_out": [H((2, 3), 112.5, B), H((3, 3), 67.5)],
    "run": [H((2, 3), 112.5, B), H((2, 4), 112.5, B), H((2, 3), 112.5, B), H((1, 3), 112.5, B),
            H((2, 3), 112.5, B), H((2, 4), 112.5, B), H((2, 3), 112.5, B), H((1, 3), 112.5, B)],
    "run_in": [H((3, 3), 67.5), H((2, 3), 112.5, B)],
    "run_out": [H((2, 3), 112.5, B), H((3, 3), 67.5)],
    # the middle guard: crouched, the hilt at the hip, the point leveled at the foe
    "ready": [H((4, 4), 22.5)] * 2 + [H((4, 5), 22.5)] * 3 + [H((4, 4), 22.5)] * 3,
    "ready_in": [H((3, 3), 45), H((4, 4), 22.5)],
    "ready_out": [H((4, 4), 22.5), H((3, 3), 45)],
    # a block: the blade pushed out before it, the point up and forward, clear of the face
    "guard": [H((4, 3), 45), H((6, 2), 45), H((6, 2), 45), H((5, 3), 45), H((6, 2), 45), H((6, 2), 45), H((5, 3), 45), H((3, 3), 45)],
    "hurt": [H((2, 3), 67.5), H((1, 4), 112.5, B), H((2, 5), 67.5), H((3, 4), 45), H((3, 4), 45), H((3, 3), 45), H((3, 3), 45),
             H((3, 3), 45)],
    # an overhead cleave: lifted, wound up behind the head, brought over, struck forward and down, followed through, back to the guard
    "attack": [H((1, 2), 112.5, B), H((1, -5), 157.5, B), H((3, -4), 67.5), H((5, 3), -22.5, gleam=True), H((5, 4), -45),
               H((4, 6), -67.5), H((4, 5), -22.5), H((3, 4), 22.5)],
    "thrust": [H((2, 4), 22.5), H((0, 4), 22.5), H((3, 4), 22.5), H((6, 3), 22.5, gleam=True), H((6, 3), 22.5), H((6, 4), 22.5),
               H((4, 4), 22.5), H((3, 3), 45)],
    "slam": [H((1, 2), 112.5, B), H((1, -6), 135, B), H((3, -3), 67.5), H((5, 3), -22.5), H((5, 6), -45), H((5, 7), -67.5),
             H((4, 6), -45), H((3, 4), 22.5)],
}
# a horizontal sweep: drawn back past the hip, swept through at the waist, held out, carried low, back to the guard (whole frames: the
# steady attack's legs under it)
SWEEP_ARMS = [H((3, 3), 45), H((0, 4), 157.5, B), H((3, 4), 22.5), H((6, 4), 22.5, gleam=True), H((5, 5), -22.5), H((3, 6), -45),
              H((3, 5), 22.5), H((3, 4), 45)]
SWEEP_BODY = [{"lean": -2, "look": "e", "gaze": 0}, {"lean": -6, "turn": -1, "tilt": 1}, {"lean": 2, "tilt": 0}, {"lean": 9, "tilt": 15},
              {"lean": 9, "tilt": 15}, {"lean": 8}, {"lean": 5}, {"lean": 2}]

# the halberd: lower, the point forward; the hands further apart (its sidecar's hilt); no ne drawing, so odd steps only
POLE = dict(TWOHAND)
POLE.update({
    "idle": [H((3, 4), 22.5)] * 3 + [H((3, 5), 22.5)] * 3 + [H((3, 4), 22.5)] * 2,
    "walk": [H((2, 3), 112.5, B)] * 2 + [H((2, 4), 112.5, B)] * 2 + [H((2, 3), 112.5, B)] * 2 + [H((2, 4), 112.5, B)] * 2,
    "walk_in": [H((3, 4), 45), H((2, 3), 112.5, B)],
    "walk_out": [H((2, 3), 112.5, B), H((3, 4), 22.5)],
    "ready": [H((2, 4), -22.5)] * 2 + [H((2, 5), -22.5)] * 3 + [H((2, 4), -22.5)] * 3,
    "ready_in": [H((3, 4), 22.5), H((2, 4), -22.5)],
    "ready_out": [H((2, 4), -22.5), H((3, 4), 22.5)],
    "guard": [H((4, 3), 45), H((6, 2), 67.5), H((6, 2), 67.5), H((5, 3), 67.5), H((6, 2), 67.5), H((6, 2), 67.5), H((5, 3), 45),
              H((3, 4), 22.5)],
    "hurt": [H((2, 4), 45), H((1, 4), 112.5, B), H((2, 5), 45), H((3, 5), 22.5), H((3, 5), 22.5), H((3, 4), 22.5), H((3, 4), 22.5),
             H((3, 4), 22.5)],
    "thrust": [H((2, 4), 22.5), H((-1, 4), 22.5), H((2, 4), 22.5), H((6, 4), 22.5, gleam=True), H((6, 4), 22.5), H((6, 5), -22.5),
               H((3, 5), 22.5), H((3, 4), 22.5)],
})
# the maul: held low before it, the head forward, carried on the shoulder, every blow from overhead
MAUL = dict(TWOHAND)
MAUL.update({
    "idle": [H((3, 3), -22.5)] * 8,
    "walk": [H((2, 3), 157.5, B), H((2, 4), 157.5, B), H((2, 3), 157.5, B), H((1, 3), 157.5, B),
             H((2, 3), 157.5, B), H((2, 4), 157.5, B), H((2, 3), 157.5, B), H((1, 3), 157.5, B)],
    "walk_in": [H((3, 3), 22.5), H((2, 3), 112.5, B)],
    "walk_out": [H((2, 3), 112.5, B), H((3, 3), -22.5)],
    "run": [H((2, 3), 112.5, B), H((2, 4), 112.5, B), H((2, 3), 112.5, B), H((1, 3), 112.5, B)] * 2,
    "run_in": [H((3, 3), 22.5), H((2, 3), 112.5, B)],
    "run_out": [H((2, 3), 112.5, B), H((3, 3), -22.5)],
    "ready": [H((2, 3), 112.5, B)] * 2 + [H((2, 4), 112.5, B)] * 3 + [H((2, 3), 112.5, B)] * 3,
    "ready_in": [H((3, 3), -22.5), H((2, 3), 112.5, B)],
    "ready_out": [H((2, 3), 112.5, B), H((3, 3), -22.5)],
    "guard": [H((3, 3), 67.5), H((5, 3), 67.5), H((5, 3), 67.5), H((4, 3), 67.5), H((5, 3), 67.5), H((5, 3), 67.5), H((3, 3), 22.5),
              H((3, 3), -22.5)],
    "hurt": [H((2, 4), -22.5), H((1, 4), 22.5), H((2, 5), -22.5), H((3, 4), -22.5), H((3, 4), -22.5), H((3, 3), -22.5), H((3, 3), -22.5),
             H((3, 3), -22.5)],
    "attack": [H((1, 2), 112.5, B), H((1, -6), 157.5, B), H((3, -3), 67.5), H((5, 3), -22.5), H((5, 6), -67.5), H((5, 6), -67.5),
               H((4, 5), -67.5), H((3, 3), -22.5)],
    "slam": [H((1, 2), 112.5, B), H((1, -6), 157.5, B), H((3, -3), 67.5), H((5, 3), -22.5), H((5, 6), -67.5), H((5, 7), -67.5),
             H((4, 6), -67.5), H((3, 3), -22.5)],
    "thrust": [H((3, 4), -22.5), H((1, 4), 22.5), H((3, 4), 22.5), H((6, 3), 22.5, gleam=True), H((6, 3), 22.5), H((5, 4), -22.5),
               H((4, 5), -22.5), H((3, 3), -22.5)],
})
# the bastard sword in both hands: carried as the claymore, its blows the style's own one-handed ones with the near hand on the hilt
CARRY = ("idle", "walk", "walk_in", "walk_out", "run", "run_in", "run_out", "ready", "ready_in", "ready_out", "guard")


def _style_names():
    import folk
    return [n for n, a in folk.anims("steady").items() if not a.get("composed")]


def _sweep():
    import folk
    att = folk.anims("steady")["attack"]["frames"]
    frames = []
    for i in range(8):
        f = {k: copy.deepcopy(v) for k, v in att[i].items() if k not in ("al", "ar", "w", "over", "back", "look", "tilt", "gaze", "turn")}
        f.update(SWEEP_BODY[i])
        f.update(SWEEP_ARMS[i])
        f["al"], f["ar"] = [-20, -22], [18, 30]  # replaced by the grip (folk_grip.gripped)
        frames.append(f)
    return {"fps": 20, "frames": frames}


def sets():
    names = _style_names()
    out = {}
    for name, table, title in (("twohand", TWOHAND, "two-handed sword (claymore, greatsword) ??"), ("pole", POLE, "halberd or poleaxe ??"),
                               ("maul", MAUL, "two-handed maul ??")):
        an = {n: {"arms": table[n]} for n in table}
        for n in names:
            if n not in an:
                an[n] = {"arms": [{"two": True, "back": ["ar"]}]}  # the style's own arms, both hands on it
        an["sweep"] = _sweep()
        out[name] = {"title": title, "_note": "both hands on the grip: two frames' near hand is solved onto the hilt (docs/folk/weapons.md)",
                     "anims": an}
    an = {n: {"arms": TWOHAND[n]} for n in CARRY}
    for n in names:
        if n not in an:
            an[n] = {"arms": [{"two": True}]}  # the one-handed blow, the near hand on the hilt (a weapon tweak, not a set of blows)
    out["bastard"] = {"title": "bastard sword in both hands ??", "_note": "carried as the claymore; its blows are the style's own with the near hand on the hilt", "anims": an}
    return out


GRIPS = {
    "_note": "docs/folk/weapons.md. A weapon's sidecar grip (one, two, hand_half) and grip_sets win; else its class's grip here, or its set's. offhand: the near hand's hold pose for an off-hand item (al [upper, fore], plus follow x the frame's own swing), the turn it is drawn at. elbow_tie: an arm solved to a hand (two-handed grips) bends its elbow the lower way, unless the two ways are within this many px of as low: then back (a hand held near below the shoulder otherwise flipped the elbow front and back key to key as the walk bobbed).",
    "classes": {"blade": "one", "dagger": "one", "axe": "one", "heavy": "two", "polearm": "two", "staff": "one", "bow": "two",
                "unarmed": "one", "tome": "one", "shield": "one"},
    "sets": {"greatsword": "two", "heavy": "two", "bow": "two", "twohand": "two", "pole": "two", "maul": "two", "bastard": "two",
             "standard": "one", "staff": "one", "offhand": "one"},
    "offhand": {"hold": [6, 64], "holds": {"hang": [-14, 30], "grip": [-10, 40], "cover": [24, 70]}, "follow": 0.5, "turn": 0},
    "elbow_tie": 1.5,
}


BAKE = {"twohand": "claymore", "pole": "halberd", "maul": "maul"}


def _baked(W):
    """Each held frame's arms as the grip solves them on a medium body under the steady style's frame, written into the data, so what
    reads the data alone (Bioforge, the live tree) shows both hands on the weapon; at run time gripped() solves them on the figure's own."""
    import folk
    A = folk.anims("steady")
    for s, wname in BAKE.items():
        fig = {"rig": "folk", "style": "steady", "body": "medium", "weapon": ART_DIR + "/%s-nne-ai.png" % wname}
        for n, a in W[s]["anims"].items():
            if n in A and "arms" in a:
                frs = A[n]["frames"]
                for i, arm in enumerate(a["arms"]):
                    if arm.get("hold") is not None:
                        q = gripped(fig, folk.full("steady", dict(frs[i % len(frs)], **arm)))
                        arm["ar"], arm["al"] = [int(q["ar"][0]), int(q["ar"][1])], [int(q["al"][0]), int(q["al"][1])]
            elif "frames" in a:
                for f in a["frames"]:
                    if f.get("hold") is not None:
                        q = gripped(fig, folk.full("steady", f))
                        f["ar"], f["al"] = [int(q["ar"][0]), int(q["ar"][1])], [int(q["al"][0]), int(q["al"][1])]
    return W


def build():
    data = {"_about": "Two-handed weapon sets and grips (docs/folk/weapons.md; Util/folk_grip.py build writes the weapons from its tables). ??",
            "grips": GRIPS,
            "anchored": {"offhand": {"title": "an off-hand trinket in the near hand (lantern, holy symbol, buckler) ??", "anchor": "hand"}},
            "weapons": _baked(sets())}
    with open(os.path.join(ROOT, OVERLAY), "w") as f:
        json.dump(data, f, indent=1, sort_keys=False)
        f.write("\n")
    print("wrote", OVERLAY)


def check():
    import folk
    errs = []
    WS = rig.load(OVERLAY)["weapons"]
    for s, ws in WS.items():
        for st in folk.R()["styles"]:
            A = folk.armed(folk.anims(st), s)
            for n in list(LOOPS) + ["attack", "thrust", "slam", "guard", "hurt"] + (["sweep"] if "sweep" in ws["anims"] else []):
                k = len(A[n]["frames"])  # loops 8; a blow at least 8 (a style's longer blow spreads the set's 8 arms over its frames: folk.armed)
                if k != 8 and (n in LOOPS or k < 8):
                    errs.append("%s %s %s: %d frames (want 8)" % (s, st, n, k))
            for n in LEADS:
                if len(A[n]["frames"]) != 2:
                    errs.append("%s %s %s: %d frames (want 2)" % (s, st, n, len(A[n]["frames"])))
        for n, a in ws["anims"].items():
            if "arms" in a and len(a["arms"]) not in (1, 2, 8):
                errs.append("%s %s: %d arm frames" % (s, n, len(a["arms"])))
            for f in a.get("arms", a.get("frames", [])):  # the far hand too near its shoulder folds the arm forward (about 3.5 px right of the middle)
                h = f.get("hold")
                if h is not None and (h[0] - 3.5) ** 2 + h[1] ** 2 < 2.9 ** 2:
                    errs.append("%s %s: hold %s is too near the far shoulder" % (s, n, h))
    return errs


SHOTS = "/mnt/project-files/screenshots/tavern"
BASE = {"rig": "folk", "style": "steady", "body": "medium", "species": "human",
        "textures": ["Assets/uv/pieces/folk/body-bare-ai.png", "Assets/uv/pieces/folk/shirt-tunic-ai.png",
                     "Assets/uv/pieces/folk/pants-trousers-ai.png", "Assets/uv/pieces/folk/boots-low-ai.png", "Assets/uv/pieces/folk/belt-ai.png"],
        "head": "Assets/uv/parts/folk/brown-hair-head-ai.png", "eyes": "open",
        "ramps": {"skin": "#b08a6c", "eye": "black", "shirt": "sky", "pants": "slate", "boots": "black"}}


def frames_of(fig, names, pad=6):
    """{name: [Image]} for the figure's animations as the game plays them (armed for its grip's set, gripped)."""
    import folk, folk_body, folk_compose, folk_grip
    style = fig.get("style", "steady")
    ctx = folk.prepare(fig)
    st = folk.stand(style)
    A = folk.armed(folk.anims(style), folk_compose.casting_set(fig))
    out = {}
    for n in names:
        out[n] = [folk.frame(fig, ctx, folk_grip.gripped(fig, folk_body.posed(fig, folk.full(style, p), st, n, k)), {"a": n, "k": k}, pad)
                  for k, p in enumerate(A[n]["frames"])]
    return out


def strip_img(frames, scale=8, bg=(58, 66, 54, 255)):
    from PIL import Image
    W, Hh = frames[0].width, frames[0].height
    s = Image.new("RGBA", (W * len(frames), Hh), bg)
    for i, f in enumerate(frames):
        s.alpha_composite(f, (i * W, 0))
    return s.resize((s.width * scale, Hh * scale), Image.NEAREST)


def gif(frames, path, ms=110, scale=8, bg=(58, 66, 54, 255)):
    from PIL import Image
    imgs = []
    for f in frames:
        b = Image.new("RGBA", f.size, bg)
        b.alpha_composite(f)
        imgs.append(b.resize((f.width * scale, f.height * scale), Image.NEAREST).convert("P", palette=Image.ADAPTIVE))
    imgs[0].save(path, save_all=True, append_images=imgs[1:], duration=ms, loop=0, disposal=2)


def _fig_of(name):
    return rig.load("Assets/uv/folk/figures/%s.json" % name)


def _row(frames, scale, bg):
    from PIL import Image
    W, Hh = frames[0].width, frames[0].height
    s = Image.new("RGBA", (W * len(frames), Hh), bg)
    for i, f in enumerate(frames):
        s.alpha_composite(f, (i * W, 0))
    return s.resize((s.width * scale, Hh * scale), Image.NEAREST)


def _stack(rows, gap=8, bg=(20, 22, 20, 255)):
    from PIL import Image
    out = Image.new("RGBA", (max(r.width for r in rows), sum(r.height for r in rows) + gap * (len(rows) - 1)), bg)
    y = 0
    for r in rows:
        out.paste(r, (0, y))
        y += r.height + gap
    return out


def _gif(seq, path, scale=8, bg=(58, 66, 54, 255)):
    """seq: [(Image, ms)], or a list of rows played side by side [[(Image, ms)], ...] (same lengths: the first row's timing)."""
    from PIL import Image
    rows = seq if seq and isinstance(seq[0], list) else [seq]
    imgs, ms = [], []
    for i in range(len(rows[0])):
        W, Hh = rows[0][i][0].width, rows[0][i][0].height
        b = Image.new("RGBA", (W * len(rows), Hh), bg)
        for r, row in enumerate(rows):
            b.alpha_composite(row[i][0], (r * W, 0))
        imgs.append(b.resize((b.width * scale, Hh * scale), Image.NEAREST).convert("P", palette=Image.ADAPTIVE))
        ms.append(rows[0][i][1])
    imgs[0].save(path, save_all=True, append_images=imgs[1:], duration=ms, loop=0, disposal=2)


def _timed(fig, names, pad=8):
    """[(Image, ms)] of the animations in order, each at its own pace (as the game plays them)."""
    import folk, folk_compose
    A = folk.armed(folk.anims(fig.get("style", "steady")), folk_compose.casting_set(fig))
    F = frames_of(fig, sorted(set(names)), pad)
    out = []
    for n in names:
        ms = max(40, int(round(1000.0 / float(A[n].get("fps", 8)))))
        out += [(im, ms) for im in F[n]]
    return out


def sample():
    """8x strips and GIFs of each two-handed weapon (idle, walk, attack, and the rest of its blows), the bastard sword in one hand with a
    lantern beside it in two, and the trinkets."""
    os.makedirs(SHOTS, exist_ok=True)
    bg = (58, 66, 54, 255)
    tour = ["idle", "walk_in", "walk", "walk", "walk_out", "idle", "attack", "idle"]
    for name, fig in (("claymore", "l-twohand-claymore-ai"), ("halberd", "l-twohand-halberd-ai"), ("maul", "l-twohand-maul-ai"),
                      ("bastard", "l-twohand-bastard-ai")):
        f = _fig_of(fig)
        names = ["idle", "walk", "attack", "run", "ready", "guard", "thrust", "slam", "hurt"] + (["sweep"] if name != "bastard" else [])
        F = frames_of(f, names, 8)
        for n in ("idle", "walk", "attack"):
            _row(F[n], 8, bg).save(os.path.join(SHOTS, "twohand-%s-%s.png" % (name, n)))
        _stack([_row(F[n], 4, bg) for n in names]).save(os.path.join(SHOTS, "twohand-%s-all.png" % name))
        _gif(_timed(f, tour), os.path.join(SHOTS, "twohand-%s.gif" % name))
        print("wrote twohand-%s-*.png, twohand-%s.gif" % (name, name))
    one = _fig_of("l-twohand-bastard-lantern-ai")
    two = dict(one)
    two.pop("offhand")
    rows = []
    for n in ("idle", "walk", "attack"):
        a, b = frames_of(one, [n], 8)[n], frames_of(two, [n], 8)[n]
        rows += [_row(a, 6, bg), _row(b, 6, bg)]
    _stack(rows).save(os.path.join(SHOTS, "twohand-bastard-one-vs-two.png"))
    _gif([_timed(one, tour), _timed(two, tour)], os.path.join(SHOTS, "twohand-bastard-one-vs-two.gif"))
    tr = []
    for t, w in (("lantern", "bastard-sword"), ("holy-symbol", "dagger"), ("buckler", "axe")):
        f = dict(one, weapon=ART_DIR + "/%s-nne-ai.png" % w, offhand=ART_DIR + "/%s-nne-ai.png" % t)
        tr.append(_timed(f, ["idle", "walk", "walk", "attack"]))
        F = frames_of(f, ["idle", "walk"], 8)
        _row(F["idle"][:4] + F["walk"], 6, bg).save(os.path.join(SHOTS, "twohand-trinket-%s.png" % t))
    _gif(tr, os.path.join(SHOTS, "twohand-trinkets.gif"))
    print("wrote twohand-bastard-one-vs-two.png/.gif, twohand-trinket-*.png, twohand-trinkets.gif")


W = "Assets/parts/weapon/"
CASES = [
    {"weapon": W + "claymore-nne-ai.png"},
    {"weapon": W + "claymore-nne-ai.png", "offhand": W + "lantern-nne-ai.png"},
    {"weapon": W + "bastard-sword-nne-ai.png"},
    {"weapon": W + "bastard-sword-nne-ai.png", "offhand": W + "lantern-nne-ai.png"},
    {"weapon": W + "bastard-sword-nne-ai.png", "offhand": W + "lantern-nne-ai.png", "grip": "two"},
    {"weapon": W + "bastard-sword-nne-ai.png", "grip": "one"},
    {"weapon": W + "dagger-nne-ai.png", "offhand": W + "buckler-nne-ai.png"},
    {"weapon": W + "warhammer-nne-ai.png", "offhand": W + "holy-symbol-nne-ai.png"},
    {"weapon": W + "staff-nne-ai.png", "offhand": W + "lantern-nne-ai.png"},
    {"offhand": W + "lantern-nne-ai.png"},
    {"weapon": W + "halberd-nne-ai.png", "grip": "one"},
    {"weapon_set": "greatsword", "offhand": W + "buckler-nne-ai.png"},
]


def sig():
    """The grip rules on CASES, as Tests/folk_twohand_test.gd computes them in Godot."""
    out = []
    for c in CASES:
        out.append([allowed(c), grip_of(c), offhand_free(c), offhand_drawn(c), weapon_set(c), settled(c, "offhand"), settled(c, "weapon"),
                    fits(c, "offhand", W + "lantern-nne-ai.png"), fits(c, "weapon", W + "claymore-nne-ai.png")])
    return out


def main():
    import argparse
    ap = argparse.ArgumentParser()
    sub = ap.add_subparsers(dest="cmd", required=True)
    sub.add_parser("art")
    sub.add_parser("build")
    sub.add_parser("sample")
    sub.add_parser("check")
    sub.add_parser("sig")
    a = ap.parse_args()
    if a.cmd == "sig":
        print(json.dumps(sig()))
    if a.cmd == "art":
        cmd_art()
    elif a.cmd == "build":
        build()
    elif a.cmd == "sample":
        sample()
    elif a.cmd == "check":
        errs = check()
        for e in errs:
            print("error", e)
        print("folk_grip check: %d errors" % len(errs))
        sys.exit(1 if errs else 0)


if __name__ == "__main__":
    main()
