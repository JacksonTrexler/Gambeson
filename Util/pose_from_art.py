#!/usr/bin/env python3
"""Folk poses learned from hand-drawn frames (Assets/imports/<File>/, Util/ase.py; docs/imports.md): estimates the pose keys the folk
rig animates (Assets/rigs/folk.json `_poses`: al, ar, ll, lr [upper, lower] in degrees from straight down, positive toward screen
right; lean; x; air; w the weapon's angle counterclockwise from screen right) from a figure's layers, with a confidence per frame,
fits them onto a folk body (the hands go where the drawing's hands are, scaled to the body), and renders the fit beside the drawing.

  python3 Util/pose_from_art.py est Wander2HanderSwing            # per frame: joints and raw angles from the drawing, confidence
  python3 Util/pose_from_art.py fit Wander2HanderSwing [--frames 0,2,3] [--x-scale 0.5]   # folk poses (JSON), fitted to medium
  python3 Util/pose_from_art.py compare Wander2HanderSwing out.png [--anim NAME] [--scale 6]   # drawing / folk / overlay rows

Layers by manifest slot: `arms` (arm angles: each arm from its shoulder to the hands, its elbow the pixel farthest off that line),
`weapon` (the grip: its darkest pixels; the angle: grip to the farthest pixel), the merged head+torso+legs layer (head, neck, pelvis,
lean, legs split below the crotch, each knee the bend of its centre line). A file with one flattened layer gives the body only (lean,
legs; confidence lower). --anim renders a folk animation already in the rig (steady) instead of the fit, to check an overlay.
Plain python3 plus PIL. The estimates are a starting point a person or builder retimes and tunes; nothing here writes the rig.
"""
import argparse, json, math, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from tres import ROOT, die, rel
from PIL import Image, ImageDraw

IMPORTS = "Assets/imports"
DARK = 60          # a weapon pixel this dark (mean of r, g, b) or darker is its grip
BEND_MIN = 0.9     # a limb's centre line bowing less than this many px off its chord is straight (the joint sits along it)
KNEE_AT = 0.45     # where a straight leg's knee sits, hip to ankle
ELBOW_AT = 0.45    # where a straight arm's elbow sits, shoulder to hand
FOOT_ROWS = 2      # rows of foot under a leg's ankle


# ---- geometry ----
def ang(a, b):
    """The folk angle of a -> b: degrees from straight down, positive toward screen right (y grows down)."""
    return math.degrees(math.atan2(b[0] - a[0], b[1] - a[1]))


def wang(a, b):
    """The weapon angle of grip a -> tip b: degrees counterclockwise from screen right."""
    return math.degrees(math.atan2(-(b[1] - a[1]), b[0] - a[0]))


def mean(pts):
    return (sum(p[0] for p in pts) / len(pts), sum(p[1] for p in pts) / len(pts))


def mid(ps):
    return ((ps[0][0] + ps[1][0]) / 2.0, (ps[0][1] + ps[1][1]) / 2.0)


def seg_dist(p, a, b):
    """Signed distance of p off line a-b (positive to the line's right, looking from a to b)."""
    dx, dy = b[0] - a[0], b[1] - a[1]
    n = math.hypot(dx, dy) or 1.0
    return ((p[0] - a[0]) * dy - (p[1] - a[1]) * dx) / n


def lerp(a, b, t):
    return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)


def components(pts):
    pts, out = set(pts), []
    while pts:
        s = pts.pop()
        comp, todo = [s], [s]
        while todo:
            x, y = todo.pop()
            for dx in (-1, 0, 1):
                for dy in (-1, 0, 1):
                    q = (x + dx, y + dy)
                    if q in pts:
                        pts.remove(q)
                        comp.append(q)
                        todo.append(q)
        out.append(comp)
    return sorted(out, key=len, reverse=True)


def runs(xs):
    """Sorted xs as [(x0, x1)] runs of adjacent columns."""
    out = []
    for x in sorted(xs):
        if out and x == out[-1][1] + 1:
            out[-1] = (out[-1][0], x)
        else:
            out.append((x, x))
    return out


def opaque(png):
    im = Image.open(png).convert("RGBA")
    px = im.load()
    return {(x, y): px[x, y] for y in range(im.height) for x in range(im.width) if px[x, y][3] > 0}, im.size


# ---- a file's frames ----
def load_file(name):
    D = os.path.join(ROOT, IMPORTS, name)
    if not os.path.isdir(D):
        die("no import %s (python3 Util/ase.py import; docs/imports.md)" % name)
    with open(os.path.join(D, "manifest.json")) as f:
        man = json.load(f)
    slug = {}
    for L in man["layers"]:
        role = "arms" if L.get("slot") == "arms" else "weapon" if L.get("slot") == "weapon" else \
            "body" if L.get("slot") is None and L.get("covers") else None
        if role and role not in slug:
            slug[role] = L["slug"]
    frames = []
    for fr in man["frames"]:
        st = fr["stem"]
        layers = {}
        for role, sg in slug.items():
            p = os.path.join(D, "%s-%s.png" % (sg, st))
            if os.path.exists(p):
                layers[role] = opaque(p)[0]
        flat, size = opaque(os.path.join(D, "_flat-%s.png" % st))
        if "body" not in layers:
            layers["body"] = flat
        frames.append({"index": fr["index"], "duration": fr["duration"], "layers": layers, "flat": os.path.join(D, "_flat-%s.png" % st),
                       "size": size})
    return man, frames


# ---- estimate one frame ----
def est_body(px):
    pts = list(px)
    if not pts:
        return None
    rows = {}
    for x, y in pts:
        rows.setdefault(y, []).append(x)
    ys = sorted(rows)
    top, bot = ys[0], ys[-1]
    w = {y: max(rows[y]) - min(rows[y]) + 1 for y in ys}
    head_w = max(w[y] for y in ys[:4])
    sh = next((y for y in ys[2:] if w[y] >= head_w + 3), top + 6)  # the shoulder row: much wider than the head
    head = mean([(x, y) for y in ys if y < sh for x in rows[y]])
    # the crotch: the first row from which every row down splits in two runs (allowing the feet to touch the ground's row)
    crotch = None
    for y in ys:
        if y <= sh + 3:
            continue
        if all(len(runs(rows[yy])) >= 2 for yy in ys if yy >= y and yy < bot - 1):
            crotch = y
            break
    if crotch is None:
        crotch = bot - 7
    pel_row = max(y for y in ys if y < crotch)
    pelvis = (sum(rows[pel_row]) / len(rows[pel_row]), pel_row + 0.5)
    neck = (head[0], sh - 0.5)
    legs_px = [(x, y) for x, y in pts if y >= crotch]
    comps = [c for c in components(legs_px) if len(c) >= 3]
    legs = []
    for c in comps[:2]:
        legs.append(leg_of(c))
    legs.sort(key=lambda L: L["hip"][0])
    conf = 1.0
    if len(legs) < 2:
        conf -= 0.4
    return {"head": head, "neck": neck, "shoulder_row": sh, "pelvis": pelvis, "crotch": crotch, "floor": bot, "top": top,
            "lean": math.degrees(math.atan2(neck[0] - pelvis[0], pelvis[1] - neck[1])),
            "legs": legs, "conf": conf}


def centre_line(c):
    rows = {}
    for x, y in c:
        rows.setdefault(y, []).append(x)
    return [(sum(rows[y]) / len(rows[y]), y + 0.5) for y in sorted(rows)]


def bend(line, a, b, at):
    """The joint on a centre line from a to b: its point farthest off the chord, or the point `at` along it when it hardly bows."""
    best, bd = None, 0.0
    for p in line[1:-1]:
        dd = seg_dist(p, a, b)
        if abs(dd) > abs(bd):
            best, bd = p, dd
    if best is None or abs(bd) < BEND_MIN:
        return lerp(a, b, at), 0.0
    return best, bd


def leg_of(c):
    line = centre_line(c)
    bot = max(y for _, y in c)
    hip = line[0]
    ank_rows = [p for p in line if p[1] <= bot - FOOT_ROWS + 1]
    ankle = ank_rows[-1] if ank_rows else line[-1]
    knee, bd = bend([p for p in line if p[1] <= ankle[1]], hip, ankle, KNEE_AT)
    return {"hip": hip, "knee": knee, "ankle": ankle, "foot": bot, "a": [ang(hip, knee), ang(knee, ankle)], "bow": bd}


def est_weapon(px):
    if not px:
        return None
    dark = [p for p, c in px.items() if sum(c[:3]) / 3 <= DARK]
    pts = list(px)
    grip = mean(dark) if dark else None
    if grip is None:
        return {"pts": pts, "grip": None}
    tip = max(pts, key=lambda p: (p[0] - grip[0]) ** 2 + (p[1] - grip[1]) ** 2)
    tip = (tip[0] + 0.5, tip[1] + 0.5)
    grip = (grip[0] + 0.5, grip[1] + 0.5)
    return {"pts": pts, "grip": grip, "tip": tip, "w": wang(grip, tip), "len": math.hypot(tip[0] - grip[0], tip[1] - grip[1]),
            "conf": 1.0 if len(dark) >= 1 and len(pts) >= 5 else 0.5}


def est_arms(px, body, weapon):
    if not px:
        return None
    pts = list(px)
    ys = sorted({y for _, y in pts})
    top2 = [p for p in pts if p[1] <= ys[0] + 1]
    rs = runs({x for x, _ in top2})
    if len(rs) >= 2:
        sl = mean([p for p in top2 if p[0] <= rs[0][1]])
        sr = mean([p for p in top2 if p[0] >= rs[-1][0]])
        conf = 1.0
    else:  # one arm shows its root: the other's sits across the torso, mirrored about the neck
        s = mean(top2)
        nx = body["neck"][0] if body else s[0]
        o = (2 * nx - s[0], s[1])
        sl, sr = (s, o) if s[0] < o[0] else (o, s)
        conf = 0.6
    sl, sr = (sl[0] + 0.5, sl[1] + 0.5), (sr[0] + 0.5, sr[1] + 0.5)
    if weapon and weapon.get("grip"):
        hand = weapon["grip"]
    else:  # no weapon: each arm's farthest pixel from its shoulder
        hand = None
        conf -= 0.2
    out = {"shoulders": [sl, sr], "hand": hand, "conf": conf, "arms": []}
    for side, s in ((-1, sl), (1, sr)):
        mine = [p for p in pts if (p[0] + 0.5 - s[0]) ** 2 + (p[1] + 0.5 - s[1]) ** 2 <=
                (p[0] + 0.5 - (sr if side < 0 else sl)[0]) ** 2 + (p[1] + 0.5 - (sr if side < 0 else sl)[1]) ** 2]
        h = hand or max(((p[0] + 0.5, p[1] + 0.5) for p in mine), key=lambda p: (p[0] - s[0]) ** 2 + (p[1] - s[1]) ** 2)
        cl = [(p[0] + 0.5, p[1] + 0.5) for p in mine]
        best, bd = None, 0.0
        for p in cl:
            t = ((p[0] - s[0]) * (h[0] - s[0]) + (p[1] - s[1]) * (h[1] - s[1])) / (((h[0] - s[0]) ** 2 + (h[1] - s[1]) ** 2) or 1)
            if 0.15 < t < 0.85:
                dd = seg_dist(p, s, h)
                if abs(dd) > abs(bd):
                    best, bd = p, dd
        if best is None or abs(bd) < BEND_MIN:
            el, bd = lerp(s, h, ELBOW_AT), 0.0
        else:
            el = best
        out["arms"].append({"shoulder": s, "elbow": el, "hand": h, "a": [ang(s, el), ang(el, h)], "bow": bd, "n": len(mine)})
    return out


def estimate(fr):
    L = fr["layers"]
    body = est_body(L["body"])
    weapon = est_weapon(L.get("weapon"))
    arms = est_arms(L.get("arms"), body, weapon)
    conf = body["conf"] if body else 0.0
    parts = [conf]
    if arms:
        parts.append(arms["conf"])
    if weapon and weapon.get("grip"):
        parts.append(weapon["conf"])
    flat_only = "arms" not in L
    c = sum(parts) / len(parts) * (0.6 if flat_only else 1.0)
    return {"body": body, "arms": arms, "weapon": weapon, "conf": round(c, 2)}


# ---- fit onto a folk body ----
def unwrap(a, ref):
    while a - ref > 180:
        a -= 360
    while a - ref < -180:
        a += 360
    return a


def ik(sh, target, l1, l2, sign, ref=None):
    """Two-bone angles (folk convention) from shoulder sh to reach target; sign: which side the joint bows (+1 right of the chord)."""
    dx, dy = target[0] - sh[0], target[1] - sh[1]
    dist = max(min(math.hypot(dx, dy), l1 + l2 - 1e-6), abs(l1 - l2) + 1e-6)
    base = math.degrees(math.atan2(dx, dy))
    c = (l1 * l1 + dist * dist - l2 * l2) / (2 * l1 * dist)
    off = math.degrees(math.acos(max(-1.0, min(1.0, c))))
    up = base + sign * off  # a joint bowing to the chord's +x side (seg_dist > 0) turns the upper bone further counterclockwise
    el = (sh[0] + math.sin(math.radians(up)) * l1, sh[1] + math.cos(math.radians(up)) * l1)
    lo = math.degrees(math.atan2(target[0] - el[0], target[1] - el[1]))
    if ref:
        up, lo = unwrap(up, ref[0]), unwrap(lo, ref[1])
    return [round(up), round(lo)]


def fit(frames, ests, body="medium", style="steady", x_scale=1.0, air_scale=1.0):
    import folk
    Rg = folk.R()
    B = Rg["bodies"][body]
    st = folk.stand(style)
    au, af, ah, aw = B["arm"]
    e0 = ests[0]["body"]
    floor0 = max(e["body"]["floor"] for e in ests)
    out, prev = [], None
    for e in ests:
        b, A, W = e["body"], e["arms"], e["weapon"]
        p = {}
        p["lean"] = round(b["lean"], 1)
        if len(b["legs"]) == 2:
            for k, L, ref in (("ll", b["legs"][0], st["ll"]), ("lr", b["legs"][1], st["lr"])):
                r = prev[k] if prev else ref
                p[k] = [round(unwrap(L["a"][0], r[0])), round(unwrap(L["a"][1], r[1]))]
        dx = (b["pelvis"][0] - e0["pelvis"][0]) * x_scale
        if abs(dx) >= 0.5:
            p["x"] = round(dx)
        air = (floor0 - b["floor"]) * air_scale
        if air >= 0.5:
            p["air"] = round(air)
        if W and W.get("grip"):
            p["w"] = round(W["w"])
            p["over"] = True
        if A:
            p["back"] = []
            # the drawing's hands relative to its neck, scaled to the folk torso (neck to pelvis), reached from the folk shoulders
            art_t = math.hypot(b["neck"][0] - b["pelvis"][0], b["neck"][1] - b["pelvis"][1]) or 1.0
            folk_t = B["belt"] + B["torso"][0] + B["neck"][0]
            s = folk_t / art_t
            pose = folk.full(style, dict(p, al=st["al"], ar=st["ar"]))
            bl, an = folk.bones(body, pose)
            sh = {"al": next(x for x in bl if x[0] == "u")[1], "ar": next(x for x in bl if x[0] == "U")[1]}
            fm = mid([sh["al"], sh["ar"]])
            for k, arm in (("al", A["arms"][0]), ("ar", A["arms"][1])):
                h = arm["hand"]
                ms = mid(A["shoulders"])  # the hands from the shoulders' midpoint: the folk shoulders sit lower under the head than drawn ones
                tgt = (fm[0] + (h[0] - ms[0]) * s, fm[1] + (h[1] - ms[1]) * s)
                sign = 1 if arm["bow"] > 0 else -1 if arm["bow"] < 0 else (1 if k == "al" else -1)
                ref = prev[k] if prev and k in prev else arm["a"]
                p[k] = ik(sh[k], tgt, au, af + ah / 2.0, sign, ref)
        p["_conf"] = e["conf"]
        out.append(p)
        prev = p
    return out


# ---- the comparison sheet ----
def render_poses(poses, fig, style="steady", pad=8):
    import folk, folk_body
    ctx = folk.prepare(fig)
    st = folk.stand(style)
    return [folk.frame(fig, ctx, folk_body.posed(fig, folk.full(style, {k: v for k, v in p.items() if not k.startswith("_")}), st, "", i),
                       {"a": "", "k": i}, pad) for i, p in enumerate(poses)]


def art_cells(frames, ests, cell=32, pad=8):
    """Each drawing cropped to a folk cell (plus pad): its floor on the folk origin row, its first frame's pelvis on the origin column."""
    import folk
    O = folk.R()["origin"]
    floor = max(e["body"]["floor"] for e in ests)
    px0 = ests[0]["body"]["pelvis"][0]
    x0 = int(round(px0)) - O[0] - pad
    y0 = floor - O[1]
    return [Image.open(fr["flat"]).convert("RGBA").crop((x0, y0, x0 + cell + 2 * pad, y0 + cell)) for fr in frames]


def sheet(arts, folks, out, scale=6, labels=None):
    w, h = arts[0].width, arts[0].height
    n = len(arts)
    gap = 2
    img = Image.new("RGBA", (n * (w * scale + gap), 3 * (h * scale + gap) + 14), (58, 58, 68, 255))
    dr = ImageDraw.Draw(img)
    for i in range(n):
        x = i * (w * scale + gap)
        a = arts[i].resize((w * scale, h * scale), Image.NEAREST)
        f = folks[i].resize((w * scale, h * scale), Image.NEAREST) if i < len(folks) else None
        img.alpha_composite(a, (x, 0))
        if f:
            img.alpha_composite(f, (x, h * scale + gap))
            ov = a.copy()
            ov.putalpha(ov.getchannel("A").point(lambda v: v // 2))
            img.alpha_composite(f, (x, 2 * (h * scale + gap)))
            img.alpha_composite(ov, (x, 2 * (h * scale + gap)))
        dr.text((x + 2, 3 * (h * scale + gap) + 1), labels[i] if labels else str(i), fill=(230, 230, 230, 255))
    img.save(out)


def default_fig():
    import folk, rig
    return rig.load(folk.figures()[0])


# ---- commands ----
def cmd_est(a):
    man, frames = load_file(a.file)
    for fr in frames:
        e = estimate(fr)
        b, A, W = e["body"], e["arms"], e["weapon"]
        legs = " ".join("%s[%d,%d]" % (n, L["a"][0], L["a"][1]) for n, L in zip(("ll", "lr"), b["legs"]))
        arms = " ".join("%s[%d,%d]" % (n, x["a"][0], x["a"][1]) for n, x in zip(("al", "ar"), A["arms"])) if A else "arms -"
        wp = "w %d grip %.1f,%.1f" % (W["w"], W["grip"][0], W["grip"][1]) if W and W.get("grip") else "w -"
        print("f%-2d conf %.2f  lean %+5.1f pelvis %.1f,%.1f floor %d  %s  %s  %s" % (
            fr["index"], e["conf"], b["lean"], b["pelvis"][0], b["pelvis"][1], b["floor"], legs, arms, wp))


def picked(frames, ests, spec):
    if not spec:
        return frames, ests
    idx = [int(i) for i in spec.split(",")]
    return [frames[i] for i in idx], [ests[i] for i in idx]


def cmd_fit(a):
    man, frames = load_file(a.file)
    ests = [estimate(fr) for fr in frames]
    poses = fit(frames, ests, a.body, a.style, a.x_scale, a.air_scale)
    if a.frames:
        poses = [poses[int(i)] for i in a.frames.split(",")]
    for p in poses:
        print(json.dumps(p))


def cmd_compare(a):
    import folk
    man, frames = load_file(a.file)
    ests = [estimate(fr) for fr in frames]
    arts = art_cells(frames, ests)
    labels = ["f%d %.2f" % (fr["index"], e["conf"]) for fr, e in zip(frames, ests)]
    fig = dict(default_fig(), body=a.body, style=a.style)
    if a.anim:
        A = folk.anims(a.style)[a.anim]
        poses = A["frames"]
        src = [int(i) for i in (a.frames or ",".join(str(i) for i in range(len(poses)))).split(",")]
        arts = [arts[i] for i in src]
        labels = ["%s k%d<-f%d" % (a.anim, k, i) for k, i in enumerate(src)]
    else:
        poses = fit(frames, ests, a.body, a.style, a.x_scale, a.air_scale)
        if a.frames:
            idx = [int(i) for i in a.frames.split(",")]
            poses, arts, labels = [poses[i] for i in idx], [arts[i] for i in idx], [labels[i] for i in idx]
    sheet(arts, render_poses(poses, fig, a.style), a.out, a.scale, labels)
    print("wrote", a.out)


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    sp = ap.add_subparsers(dest="cmd", required=True)
    for n in ("est", "fit", "compare"):
        p = sp.add_parser(n)
        p.add_argument("file")
        if n == "compare":
            p.add_argument("out")
            p.add_argument("--anim", help="a folk steady animation to show instead of the fit (--frames: the drawing frame per folk frame)")
            p.add_argument("--scale", type=int, default=6)
        if n != "est":
            p.add_argument("--frames", help="comma list of drawing frames")
            p.add_argument("--body", default="medium")
            p.add_argument("--style", default="steady")
            p.add_argument("--x-scale", type=float, default=1.0, help="the drawing's step forward (pelvis x) times this")
            p.add_argument("--air-scale", type=float, default=1.0, help="the drawing's lift off the floor times this")
    a = ap.parse_args()
    {"est": cmd_est, "fit": cmd_fit, "compare": cmd_compare}[a.cmd](a)


if __name__ == "__main__":
    main()
