#!/usr/bin/env python3
"""Folk figures' bodies and motion (docs/folk/body.md): what a figure is built as, apart from how it moves.

- build: a figure's own numbers over its body's (fig "build": arm_w, leg_w, torso_w as pixels added to the widths; arm_len, leg_len,
  torso_len as scales of the bone lengths). body_of(fig) is the body dict bones() and skin() take.
- species (folk.json species: human, dwarf, elf, halfling, orc): a default body and build, and body-type transforms over every frame of
  whatever style it moves in (posture, stance, stride, swing, bob, head), and how much each part answers a push (weight).
- idioms (folk.json idioms): building blocks (start_walk, mid_run, land, recoil ...) that change the previous frame's pose by a strength
  and carry motion data (direction, velocity, gravity, inertia, hair, flags). A frame's tags (its own, or folk.json frame_tags) name the
  idioms it is; motion_of() reads them. build() makes an animation from a start pose and a list of idioms.
- the secondary response: on a figure with a species (or a weight) each frame's push moves the loose parts a little (the head dips on a
  landing, the torso leans into a stop, arms and hair trail a start).

addons/paperdoll/folk_build.gd (FolkBuild) and folk_idiom.gd (FolkIdiom) are the same in Godot, number for number.

  python3 Util/folk.py idioms --style steady --from idle crouch jump fall land recover   # frames built from idioms, as JSON
"""
import json, math, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import rig

from folk_tables import LIMBS, NUMS, BUILD, WEIGHTS, MIRROR, DROP  # shared with FolkBuild and FolkIdiom (Assets/rigs/tables/folk.json)


def R():
    return rig.rig("folk")


def rnd(x):
    return int(math.floor(x + 0.5))


# ---- build and species ----
def species_of(fig):
    """The figure's species entry ({} for none)."""
    return R().get("species", {}).get(fig.get("species") or "", {})


def build_of(fig):
    """The build overrides it takes: its species' own, then its own over them (key by key)."""
    out = dict(species_of(fig).get("build", {}))
    out.update(fig.get("build") or {})
    return {k: v for k, v in out.items() if k in BUILD}


def body_name(fig):
    return fig.get("body") or species_of(fig).get("body") or "medium"


def built(B, b):
    """A body's numbers with build overrides b: widths plus pixels (at least 1), lengths times scales (rounded, at least 1). The hips
    stay as wide as the legs."""
    out = dict(B)
    au, af, ah, aw = B["arm"]
    lt, ls, lw, gap = B["leg"]
    tl, tw0, tw1 = B["torso"]
    hl, hw = B["hips"]
    a_len, l_len, t_len = float(b.get("arm_len", 1.0)), float(b.get("leg_len", 1.0)), float(b.get("torso_len", 1.0))
    aw2 = max(1, aw + int(b.get("arm_w", 0)))
    lw2 = max(1, lw + int(b.get("leg_w", 0)))
    tw = int(b.get("torso_w", 0))
    out["arm"] = [max(1, rnd(au * a_len)), max(1, rnd(af * a_len)), ah, aw2]
    out["leg"] = [max(1, rnd(lt * l_len)), max(1, rnd(ls * l_len)), lw2, gap]
    out["torso"] = [max(1, rnd(tl * t_len)), max(2, tw0 + tw), max(2, tw1 + tw)]
    out["hips"] = [hl, hw + 2 * (lw2 - lw)]
    out["arm"][2] = max(1, ah + int(b.get("hand", 0)))  # hand and foot sizes: pixels added to their length
    if int(b.get("foot", 0)):
        ft = list(B["foot"])
        ft[0] = max(2, ft[0] + int(b["foot"]))
        out["foot"] = ft
    if int(b.get("broad", -1)) >= 0:  # how round its shoulders are (0 to 2)
        out["shoulder_round"] = max(0, min(2, int(b["broad"])))
    return out


def body_of(fig):
    """The body bones() takes for the figure: its body's entry, or that with its build over it (the same dict when it has none)."""
    B = R()["bodies"][body_name(fig)]
    b = build_of(fig)
    return built(B, b) if b else B


def weights_of(fig):
    """Each part's weight (torso, head, arms, hair) and its mass: its species', then its own (fig weight). None: neither (no response)."""
    S = species_of(fig)
    w = fig.get("weight")
    if not S and not isinstance(w, dict):
        return None
    out = {k: 1.0 for k in WEIGHTS}
    for src in (S.get("weight", {}), w if isinstance(w, dict) else {}):
        for k in WEIGHTS:
            if k in src:
                out[k] = float(src[k])
    return out


def shaped(S, pose, st):
    """A species' body-type transforms over a pose of any style: stride and swing scale the legs' and arms' difference from the style's
    stand pose; stance spreads the legs that many degrees past the pose's; posture leans it; bob scales its air; head moves the head."""
    out = dict(pose)
    for k in LIMBS:
        f = float(S.get("stride", 1.0)) if k in ("ll", "lr") else float(S.get("swing", 1.0))
        if k in out and f != 1.0:
            s0 = st.get(k, [0, 0])
            v = list(out[k])
            for i in range(min(2, len(v))):
                v[i] = s0[i] + (v[i] - s0[i]) * f
            out[k] = v
    sp = float(S.get("stance", 0))
    if sp != 0 and "ll" in out and "lr" in out:
        ll, lr = list(out["ll"]), list(out["lr"])
        sg = 1.0 if lr[0] >= ll[0] else -1.0  # the leg further toward screen right goes further that way
        h = sp / 2.0
        ll[0] = ll[0] - sg * h
        ll[1] = ll[1] - sg * h
        lr[0] = lr[0] + sg * h
        lr[1] = lr[1] + sg * h
        out["ll"], out["lr"] = ll, lr
    if float(S.get("posture", 0)) != 0:
        out["lean"] = out.get("lean", 0) + float(S["posture"])
    if float(S.get("bob", 1.0)) != 1.0 and "air" in out:
        out["air"] = out["air"] * float(S["bob"])
    hd = S.get("head", [0, 0])
    if int(hd[0]) or int(hd[1]):
        h = out.get("head", [0, 0])
        out["head"] = [h[0] + int(hd[0]), h[1] + int(hd[1])]
    return out


# ---- motion: a frame's tags ----
def tag(t):
    """A tag as (idiom, strength): "land" or ["land", 0.5]."""
    if isinstance(t, (list, tuple)):
        return str(t[0]), (float(t[1]) if len(t) > 1 else 1.0)
    return str(t), 1.0


def tags_of(pose, anim, k):
    """The frame's tags: its own, else folk.json frame_tags for its animation and index."""
    if pose.get("tags") is not None:
        return pose["tags"]
    rows = R().get("frame_tags", {}).get(anim or "", [])
    return rows[k] if 0 <= k < len(rows) else []


def motion_of(pose, anim="", k=0):
    """What the frame means for the rest of the body, from its tags' idioms (each's motion times its strength): dir (the last named),
    velocity (the most), gravity (the last that is not grounded), inertia (summed, each axis within -2..2), hair (the last named), flags
    (all). A frame's own motion {} sets any of them outright."""
    I = R().get("idioms", {})
    out = {"tags": [], "dir": [0, 0], "velocity": 0.0, "gravity": "grounded", "inertia": [0.0, 0.0], "hair": None, "flags": []}
    for t in tags_of(pose, anim, k):
        name, s = tag(t)
        if name not in I:
            continue
        out["tags"].append(name)
        m = I[name].get("motion", {})
        if "dir" in m:
            out["dir"] = [int(m["dir"][0]), int(m["dir"][1])]
        out["velocity"] = max(out["velocity"], float(m.get("velocity", 0)) * s)
        if m.get("gravity", "grounded") != "grounded":
            out["gravity"] = str(m["gravity"])
        if "inertia" in m:
            iv = out["inertia"]
            out["inertia"] = [iv[0] + float(m["inertia"][0]) * s, iv[1] + float(m["inertia"][1]) * s]
        if "hair" in m:
            out["hair"] = [str(m["hair"][0]), float(m["hair"][1]) * s]
        for f in m.get("flags", []):
            if f not in out["flags"]:
                out["flags"].append(str(f))
    own = pose.get("motion")
    if isinstance(own, dict):
        for key in ("dir", "velocity", "gravity", "inertia", "hair", "flags"):
            if key in own:
                out[key] = own[key]
        out["inertia"] = [float(out["inertia"][0]), float(out["inertia"][1])]
        out["velocity"] = float(out["velocity"])
    out["inertia"] = [min(max(out["inertia"][0], -2.0), 2.0), min(max(out["inertia"][1], -2.0), 2.0)]
    return out


def responded(pose, M, W):
    """The loose parts answering the frame's push (inertia [x, y]), by their weights: the torso leans 2 degrees a unit, the head moves
    3/4 px a unit (rounded: a run's footfall dips it, a walk's does not), the arms swing 6 and 10 degrees a unit of sideways push, and
    hair the frame leaves still jostles: as its idioms say, else trailing a sideways push."""
    ix, iy = M["inertia"]
    out = pose
    if ix != 0 or iy != 0:
        out = dict(pose)
        out["lean"] = out.get("lean", 0) + ix * W["torso"] * 2.0
        dx, dy = rnd(ix * W["head"] * 0.75), rnd(iy * W["head"] * 0.75)
        if dx or dy:
            h = out.get("head", [0, 0])
            out["head"] = [h[0] + dx, h[1] + dy]
        if ix != 0:
            for k in ("al", "ar"):
                if k in out:
                    v = list(out[k])
                    v[0] = v[0] + ix * W["arms"] * 6.0
                    v[1] = v[1] + ix * W["arms"] * 10.0
                    out[k] = v
    if not out.get("hair"):
        d, deg = "", 0
        if M["hair"] and len(M["hair"]) > 1:
            d, deg = M["hair"][0], min(max(rnd(M["hair"][1] * W["hair"]), 0), 2)
        elif ix != 0:
            d, deg = ("right" if ix > 0 else "left"), min(max(rnd(abs(ix) * W["hair"] * 1.5), 0), 2)
        if deg > 0:
            out = dict(out) if out is pose else out
            out["hair"] = [d, deg]
    return out


POSTURE_LEAN = 4  # degrees of lean per posture step


KNEE_STEP = 12  # degrees each knee step (build "knee") turns the thighs forward and the shins back (FolkBuild.KNEE_STEP)
KNEE_POSTURE = 10  # and each posture step past the usual hunch (docs/folk/combat.md)


def kneed(pose, b):
    """Both knees bent by b degrees: each thigh turned forward and each shin back (FolkBuild.kneed)."""
    if b == 0:
        return pose
    out = dict(pose)
    for k in ("ll", "lr"):
        if k in out:
            v = list(out[k])
            v[0] = float(v[0]) + b
            v[1] = float(v[1]) - b
            out[k] = v
    return out


def postured(fig, pose):
    """The figure's posture (build "posture": -1 a little too far back, 0 upright, 1 the usual 1 px forward hunch, 2 and 3 more): each
    step from 1 leans the trunk and puts the head 1 px forward or back (the user, 2026-12-26: a Bioforge posture slider). FolkBuild.postured."""
    dp = int(build_of(fig).get("posture", 1)) - 1
    pose = kneed(pose, int(build_of(fig).get("knee", 0)) * KNEE_STEP + max(0, dp) * KNEE_POSTURE)
    if dp == 0:
        return pose
    out = dict(pose)
    out["hunch"] = float(pose.get("hunch", 0)) + dp * POSTURE_LEAN  # the trunk alone (review-7 F4: leaning every limb opened joint gaps)
    h = pose.get("head", [0, 0])
    hx = int(h[0]) + dp
    if dp < 0:  # back: never past 1 px behind the neck (the frames' own furthest), or a head leaning away from a hit floats off it (review-7)
        hx = max(hx, min(int(h[0]), -1))
    out["head"] = [hx, int(h[1])]
    return out


def posed(fig, pose, st, anim="", k=0):
    """A frame of the figure's style as its body moves it: its species' transforms, then the response to the frame's motion. A figure
    with no species and no weight: the pose as it is."""
    pose = postured(fig, pose)
    S = species_of(fig)
    W = weights_of(fig)
    if not S and W is None:
        return pose
    out = shaped(S, pose, st) if S else pose
    if W is not None:
        out = responded(out, motion_of(out, anim, k), W)
    return out


# ---- idioms: building animations ----
def parse_step(step):
    """A step as ([(idiom, strength)], mirror): "land", "land:0.5", "recoil+footfall", "mid_walk~" (left and right swapped),
    ["land", 0.5], or {"idiom" or "idioms", "strength", "mirror"}."""
    if isinstance(step, dict):
        names = step.get("idioms") or [step.get("idiom", "")]
        parts = [tag(n) for n in names]
        s = float(step.get("strength", 1.0))
        return [(n, v * s) for n, v in parts], bool(step.get("mirror", False))
    if isinstance(step, (list, tuple)):
        return [tag(step)], False
    txt = str(step).strip()
    mirror = txt.endswith("~")
    txt = txt.rstrip("~")
    parts = []
    for p in txt.split("+"):
        n, _, s = p.partition(":")
        parts.append((n.strip(), float(s) if s else 1.0))
    return parts, mirror


def apply(pose, name, s, st, mirror=False):
    """One idiom over a pose at strength s: toward, add, scale, set, in that order (mirror: its left and right limbs swapped)."""
    I = R().get("idioms", {}).get(name, {})
    out = {k: (list(v) if isinstance(v, list) else v) for k, v in pose.items()}

    def sw(k):
        return MIRROR.get(k, k) if mirror else k

    for key, tg in I.get("toward", {}).items():
        k = sw(key)
        if k in LIMBS:
            s0 = st.get(k, [0, 0])
            v = list(out.get(k, s0))
            for i in range(min(2, len(v), len(tg))):
                v[i] = v[i] + (s0[i] + tg[i] - v[i]) * s
            out[k] = v
        elif k == "head":
            h = out.get("head", [0, 0])
            out["head"] = [h[0] + (tg[0] - h[0]) * s, h[1] + (tg[1] - h[1]) * s]
        elif k in NUMS:
            c = out.get(k, st.get(k, 0))
            out[k] = c + (st.get(k, 0) + tg - c) * s
    for key, dv in I.get("add", {}).items():
        k = sw(key)
        if k in LIMBS:
            v = list(out.get(k, st.get(k, [0, 0])))
            for i in range(min(2, len(v), len(dv))):
                v[i] = v[i] + dv[i] * s
            out[k] = v
        elif k == "head":
            h = out.get("head", [0, 0])
            out["head"] = [h[0] + dv[0] * s, h[1] + dv[1] * s]
        elif k in NUMS:
            out[k] = out.get(k, 0) + dv * s
    for key, f in I.get("scale", {}).items():
        k = sw(key)
        g = 1.0 + (float(f) - 1.0) * s
        if k in LIMBS and k in out:
            s0 = st.get(k, [0, 0])
            v = list(out[k])
            for i in range(min(2, len(v))):
                v[i] = s0[i] + (v[i] - s0[i]) * g
            out[k] = v
        elif k == "head" and "head" in out:
            out["head"] = [out["head"][0] * g, out["head"][1] * g]
        elif k in NUMS and k in out:
            out[k] = st.get(k, 0) + (out[k] - st.get(k, 0)) * g
    for k, v in I.get("set", {}).items():
        out[k] = v
    return out


def build(start, steps, st):
    """An animation from a start pose and idiom steps: each frame is the one before with its step's idioms over it, tagged with them
    (stage: their names), so its motion comes from its tags. The head moves in whole pixels, the torso turns -1, 0 or 1."""
    prev = {k: v for k, v in start.items() if k not in DROP}
    out = []
    for step in steps:
        parts, mirror = parse_step(step)
        p = prev
        for n, s in parts:
            p = apply(p, n, s, st, mirror)
        if "head" in p:
            p["head"] = [rnd(p["head"][0]), rnd(p["head"][1])]
        if "turn" in p:
            p["turn"] = min(max(rnd(p["turn"]), -1), 1)
        prev = p
        f = dict(p)
        f["tags"] = [n if s == 1.0 else [n, s] for n, s in parts]
        f["stage"] = "+".join(n for n, _ in parts)
        out.append(f)
    return out


# ---- check ----
def check(rep):
    Rg = R()
    I = Rg.get("idioms", {})
    for n, S in Rg.get("species", {}).items():
        if S.get("body") and S["body"] not in Rg["bodies"]:
            rep("error", "folk species %s: body %s, no such body" % (n, S["body"]))
        for k in S.get("build", {}):
            if k not in BUILD:
                rep("error", "folk species %s: build key %s unknown (%s)" % (n, k, ", ".join(BUILD)))
    base = Rg["styles"][Rg.get("default_style", "steady")].get("anims", {})
    for a, rows in Rg.get("frame_tags", {}).items():
        if a not in base:
            rep("warn", "folk frame_tags %s: no such animation" % a)
        elif len(rows) != len(base[a]["frames"]):
            rep("warn", "folk frame_tags %s: %d rows for %d frames" % (a, len(rows), len(base[a]["frames"])))
        for row in rows:
            for t in row:
                if tag(t)[0] not in I:
                    rep("error", "folk frame_tags %s: no idiom %s" % (a, tag(t)[0]))
    for n, ro in Rg.get("routines", {}).items():
        for step in ro.get("steps", []):
            for t, _ in parse_step(step)[0]:
                if t not in I:
                    rep("error", "folk routine %s: no idiom %s" % (n, t))


def cmd_idioms(a):
    import folk
    style = a.style
    A = folk.anims(style)
    start = folk.full(style, A[a.start]["frames"][0]) if a.start in A else folk.stand(style)
    frames = build(start, a.steps, folk.stand(style))
    for i, f in enumerate(frames):
        f["_motion"] = {k: v for k, v in motion_of(f).items() if k != "tags"}  # shown, not kept: its tags give it
    print(json.dumps(frames, indent=1))


def add_commands(sp):
    c = sp.add_parser("idioms", help="frames built from idioms (folk.json idioms), as JSON")
    c.add_argument("steps", nargs="+")
    c.add_argument("--style", default="steady")
    c.add_argument("--from", dest="start", default="idle")
    c.set_defaults(fn=cmd_idioms)
