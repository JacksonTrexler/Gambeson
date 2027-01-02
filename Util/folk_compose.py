#!/usr/bin/env python3
"""Composed folk animations (docs/folk/magic.md): animations built from a base plus variants, and weapon tweaks, instead of separate
sets. The rules live in the rig's "compose" block (Assets/rigs/folk.d/50-magic.json); addons/paperdoll/folk_compose.gd (FolkCompose)
does the same in Godot, pixel for pixel (Tests/folk_magic_test.gd).

  base       compose.anims.<name>: frames (pose dicts, as a style's anims) with "use": [gesture] (named partial poses, merged first)
             and a "stage" each; "tw": {tweak: keys} says what a weapon tweak changes on that frame.
  variants   compose.variants.<v>.ops (and an animation's own variant_ops.<v>), applied in order:
               extend     {at: stage, frames: [delta]}  frames added after the stage's last frame (a longer charge)
               interject  {at: stage, frames: [delta]}  frames put in before the stage's first frame (a flash before the release)
                          (extend and interject: from: another stage whose frame the new ones are made from, or prev)
               over       {at: stage | [stages] | "*", ...delta}  the delta laid over each frame at those stages (in place)
               loop       {at: stage, frames: [delta]}  the animation becomes a loop of those frames (holding a charge)
               anim       {set: {fps, loop}}           the animation's own numbers
             A delta: use [gesture], set {key: value}, add {numbers: lean, air, x, turn, head, limbs per angle, energy: its size},
             energy_one (only the first energy kept), drop [key], stage. extend, interject and loop derive each new frame from the stage's frame.
             An animation names its variants ("variants": ["charged", ["curse", "charged"]]); each comes out as name_v1_v2.
  tweaks     compose.tweaks.<t>: how a held weapon changes the composed animations that allow it (an animation's "tweaks"): swap (the
             casting hand moves to the other arm), set (keys over every frame), ops (as a variant's), then each frame's own tw.<t>. compose.tweak_of maps a
             weapon set (folk.json weapon_sets) to its tweak. Applied by tweaked(A, wset) (UvFolk.armed's hook).
  energy     a pose's "energy" ({kind, size, at, dx, dy, phase, tint} or a list of them): a stamp from compose.stamps drawn over the
             frame in the figure's element's tones (compose.elements; fig "element"), lighting the pixels beside it as radiating does.

  python3 Util/folk_compose.py show invoke_blast_charged    # an animation composed, as JSON
"""
import json, math, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import rig

NUMS = ("lean", "air", "x", "turn", "tilt", "gaze")
from folk_tables import LIMBS, SWAP  # shared with FolkCompose (Assets/rigs/tables/folk.json)


def R():
    return rig.rig("folk")


def rules():
    return R().get("compose", {})


def has_rules():
    return bool(rules().get("anims"))


def _copy(v):
    if isinstance(v, dict):
        return {k: _copy(x) for k, x in v.items()}
    if isinstance(v, list):
        return [_copy(x) for x in v]
    return v


def _energies(e):
    if e is None:
        return []
    return e if isinstance(e, list) else [e]


# ---- frames ----
def resolved(f):
    """A written frame: its gestures merged in order, then its own keys over them."""
    G = rules().get("gestures", {})
    out = {}
    for g in f.get("use", []):
        for k, v in G.get(g, {}).items():
            if not k.startswith("_"):
                out[k] = _copy(v)
    for k, v in f.items():
        if k != "use":
            out[k] = _copy(v)
    return out


def _energy_merged(f, keys):
    """The frame with keys (kind, tint, phase, at ...) laid into each of its energies."""
    es = []
    for e in _energies(f.get("energy")):
        e = dict(e)
        e.update(_copy(keys))
        es.append(e)
    if es:
        f["energy"] = es if isinstance(f.get("energy"), list) else es[0]
    return f


def derive(src, delta, st):
    """A frame from another by a delta: use (gestures replace), set (replace), add (numbers add; limbs per angle, missing ones from the
    stand pose; head [dx, dy]; energy: each energy's size), energy {keys laid into each energy}, drop, stage."""
    out = _copy(src)
    G = rules().get("gestures", {})
    for g in delta.get("use", []):
        for k, v in G.get(g, {}).items():
            if not k.startswith("_"):
                out[k] = _copy(v)
    for k, v in delta.get("set", {}).items():
        out[k] = _copy(v)
    for k, v in delta.get("add", {}).items():
        if k == "energy":
            es = [dict(e) for e in _energies(out.get("energy"))]
            for e in es:
                e["size"] = max(0, min(4, int(e.get("size", 1)) + int(v)))
            if es:
                out["energy"] = es if isinstance(out.get("energy"), list) else es[0]
        elif k in LIMBS:
            base = list(out.get(k, st.get(k, [0, 0])))
            for i in range(min(len(base), len(v))):
                base[i] = base[i] + v[i]
            out[k] = base
        elif k == "head":
            h = out.get("head", [0, 0])
            out[k] = [h[0] + v[0], h[1] + v[1]]
        else:
            out[k] = out.get(k, 0) + v
    if delta.get("energy_one") and isinstance(out.get("energy"), list) and out["energy"]:
        out["energy"] = out["energy"][0]  # only the first energy goes on (a flash in place of all of them)
    if isinstance(delta.get("energy"), dict):
        out = _energy_merged(out, delta["energy"])
    for k in delta.get("drop", []):
        out.pop(k, None)
    if "stage" in delta:
        out["stage"] = delta["stage"]
    return out


def _at(frames, at, last):
    idx = [i for i, f in enumerate(frames) if f.get("stage") == at]
    if not idx:
        return -1
    return idx[-1] if last else idx[0]


def apply_op(anim, op, st):
    """One variant step on an animation {fps, loop, frames}: a new animation (the old one untouched)."""
    a = dict(anim)
    frs = list(a["frames"])
    kind = op.get("op", "over")
    if kind == "anim":
        for k, v in op.get("set", {}).items():
            a[k] = _copy(v)
        return a
    if kind == "over":
        at = op.get("at", "*")
        ats = at if isinstance(at, list) else [at]
        frs = [derive(f, op, st) if ("*" in ats or f.get("stage") in ats) else f for f in frs]
    elif kind in ("extend", "interject"):
        i = _at(frs, op.get("at", ""), kind == "extend")
        if i >= 0:
            k = i  # from: the stage whose frame the new ones are made from ("prev": the frame before)
            if op.get("from") == "prev":
                k = i - 1
            elif op.get("from"):
                k = _at(frs, op["from"], True)
            src = frs[k] if k >= 0 else frs[i]
            new = [derive(src, d, st) for d in op.get("frames", [])]
            j = i + 1 if kind == "extend" else i
            frs = frs[:j] + new + frs[j:]
    elif kind == "loop":
        i = _at(frs, op.get("at", ""), True)
        if i >= 0:
            frs = [derive(frs[i], d, st) for d in op.get("frames", [])]
            a["loop"] = True
    a["frames"] = frs
    return a


def variant(anim, names, st, spec=None):
    """An animation with variants applied in order: each's own ops, then the animation's variant_ops for it."""
    V = rules().get("variants", {})
    out = anim
    for v in names:
        ops = list(V.get(v, {}).get("ops", [])) + list((spec or {}).get("variant_ops", {}).get(v, []))
        for op in ops:
            out = apply_op(out, op, st)
    return out


def built(name, st):
    """compose.anims.<name> as an animation: its frames resolved, marked composed, with the tweaks it allows."""
    spec = rules()["anims"][name]
    frs = []
    for f in spec.get("frames", []):
        g = resolved(f)
        for k in LIMBS:  # every limb written out: variants and tweaks add to them without the stand pose
            if k not in g:
                g[k] = list(st.get(k, [0, 0]))
        frs.append(g)
    a = {"fps": spec.get("fps", 12), "loop": spec.get("loop", False), "composed": True,
         "tweaks": list(spec.get("tweaks", [])), "frames": frs}
    for k in ("needs", "replaces", "tweak_keys"):  # a mark it needs (a tome), the animation it takes the place of, per-tweak keys
        if k in spec:
            a[k] = _copy(spec[k])
    if spec.get("from"):  # another composed animation with variants laid in
        a = dict(built(spec["from"], st))
        a = variant(a, spec.get("with", []), st, rules()["anims"][spec["from"]])
        for k in ("fps", "loop"):
            if k in spec:
                a[k] = spec[k]
    return a


def numbered(a):
    """The animation with each frame's index as its "beat" (what a pulsing energy and a cast's effect tags move by)."""
    return dict(a, frames=[dict(f, beat=i) for i, f in enumerate(a["frames"])])


def composed(style, A):
    """The style's animations (UvFolk.anims's result) with the composed ones added after them, each then its variants. A style that
    is `like` another already has them, scaled (only names it lacks are added)."""
    C = rules().get("anims", {})
    if not C:
        return A
    st = dict(R()["styles"][style]["stand"])
    out = dict(A)
    for name, spec in C.items():
        if name.startswith("_") or name in out:
            continue
        if spec.get("styles") and style not in spec["styles"]:
            continue
        base = built(name, st)
        out[name] = numbered(base)
        for v in spec.get("variants", []):
            vs = v if isinstance(v, list) else [v]
            n2 = name + "_" + "_".join(vs)
            if n2 not in out:
                out[n2] = numbered(variant(base, vs, st, spec))
    return out


def make(style, name, names):
    """One composed animation with any variants, in any combination (one the rules don't list, made at run time: curse then charged)."""
    st = dict(R()["styles"][style]["stand"])
    spec = rules()["anims"][name]
    return numbered(variant(built(name, st), names, st, spec))


def anims(style):
    """folk.anims(style) composed (what folk.anims returns once its hook is in)."""
    import folk
    return composed(style, folk.anims(style))


# ---- weapon tweaks ----
def tweak_of(wset):
    return rules().get("tweak_of", {}).get(wset or "", "")


def tweak_frame(f, T, t):
    g = _copy(f)
    if T.get("swap"):
        al, ar = g.get("al"), g.get("ar")
        for k, v in (("ar", al), ("al", ar)):
            if v is None:
                g.pop(k, None)
            else:
                g[k] = v
        es = []
        for e in _energies(g.get("energy")):
            e = dict(e)
            e["at"] = SWAP.get(e.get("at", ""), e.get("at", ""))
            es.append(e)
        if es:
            g["energy"] = es if isinstance(g.get("energy"), list) else es[0]
    for keys in (T.get("set", {}),):
        for k, v in keys.items():
            if k == "energy" and isinstance(v, dict):
                g = _energy_merged(g, v)
            else:
                g[k] = _copy(v)
    return g


def casts(fig, wset=None):
    """Does the figure cast (compose.gate): its own "casts" key, else a weapon of a casting set (a staff), an element, or a caster's tag
    (caster, mage, cleric, warlock ...). Only casters get the composed casts: the rest keep the plain set (load time)."""
    if "casts" in fig:
        return bool(fig["casts"])
    G = rules().get("gate", {})
    if (weapon_set(fig) if wset is None else wset) in G.get("sets", []) or fig.get("element"):
        return True
    return any(str(t) in G.get("tags", []) for t in fig.get("tags", []) or [])


def marks_of(fig):
    """The figure's marks on its weapon set (docs/folk/tome.md): "+tome" while an off-hand tome it reads from is held (the off-hand
    item's sidecar "reads"), "+half" while a hand-and-a-half weapon is held in one hand with nothing in the other."""
    import folk_grip as G
    out = ""
    if G.offhand_drawn(fig) and G.side(fig["offhand"]).get("reads"):
        out += "+tome"
    if fig.get("weapon") and len(G.allowed(fig)) == 2 and G.grip_of(fig) == G.ONE and not G.offhand_drawn(fig):
        out += "+half"
    return out


def casting_set(fig, wset=None):
    """The figure's weapon set as armed takes it (UvFolk.weapon_set's hook): its set and its marks (marks_of), marked again
    (compose.gate.mark) when it doesn't cast, so armed (tweaked) leaves the composed casts out."""
    w = weapon_set(fig) if wset is None else wset
    if not rules().get("anims"):
        return w
    if casts(fig, w):
        return w + marks_of(fig)
    return w + rules().get("gate", {}).get("mark", "/plain")


def _ungated(wset):
    m = rules().get("gate", {}).get("mark", "/plain")
    return wset[:-len(m)] if wset.endswith(m) else wset


def plain_set(wset):
    """A weapon set without the gate's mark or its marks (what armed looks its weapon's animations up by)."""
    w = _ungated(wset)
    i = w.find("+")
    return w if i < 0 else w[:i]


def marks(wset):
    """The marks on a weapon set ("staff+tome": ["tome"])."""
    w = _ungated(wset)
    i = w.find("+")
    return [] if i < 0 else w[i + 1:].split("+")


def tweak_for(wset):
    """The tweak a (marked) weapon set plays: compose.tweak_of's entry for the whole set and marks, else for a mark alone ("+tome"),
    else for the set."""
    TO = rules().get("tweak_of", {})
    w = _ungated(wset)
    if w in TO:
        return TO[w]
    for k in marks(wset):
        if "+" + k in TO:
            return TO["+" + k]
    return TO.get(plain_set(wset), "")


def tweaked(A, wset):
    """The composed animations that allow it, tweaked for the held weapon's set (UvFolk.armed's hook): the rest as they are. A set
    marked by the gate (casting_set: the figure doesn't cast) has the composed animations left out. A composed animation that "needs" a
    mark (a tome's chant) is kept only with it, and one that "replaces" another (a tome's cast) takes its place. A tweak applies to the
    animations that list it or one it is "for"; each frame takes its own tw for the tweak, else for the first of the tweak's "tw_from"
    it has; at the tweak's "guard" stages the weapon set's own idle arms go over the frame (back to its guard)."""
    m = rules().get("gate", {}).get("mark", "/plain")
    if wset.endswith(m):
        return {n: a for n, a in A.items() if not a.get("composed")}
    ms = marks(wset)
    A = {n: a for n, a in A.items() if not (a.get("composed") and a.get("needs") and a["needs"] not in ms)}
    t = tweak_for(wset)
    T = rules().get("tweaks", {}).get(t)
    out = dict(A)
    if T:
        fors = [t] + list(T.get("for", []))
        chain = [t] + list(T.get("tw_from", []))
        guard = None
        if T.get("guard"):
            ia = R().get("weapons", {}).get(plain_set(wset), {}).get("anims", {}).get("idle", {})
            if ia.get("arms"):
                guard = ia["arms"][0]
        for n, a in A.items():
            if a.get("composed") and any(x in a.get("tweaks", []) for x in fors):
                T2 = dict(T)
                T2.update(a.get("tweak_keys", {}).get(t, {}))
                b = dict(a, frames=[tweak_frame(f, T2, t) for f in a["frames"]])
                for op in T2.get("ops", []):
                    b = apply_op(b, op, {})
                b["frames"] = [_own_tw(f, chain) for f in b["frames"]]
                if guard is not None:
                    fr = []
                    for f in b["frames"]:
                        if f.get("stage") in T["guard"]:
                            f = _copy(f)
                            f.pop("plant", None)
                            for k, v in guard.items():
                                f[k] = _copy(v)
                        fr.append(f)
                    b["frames"] = fr
                out[n] = numbered(b)
    for n in [n for n, a in out.items() if a.get("composed") and a.get("replaces")]:
        r = out[n]["replaces"]
        if r in out:
            out[r] = out[n]
        del out[n]
    return out


def _own_tw(f, t):
    """The frame with its own tw for tweak t (or the first tweak of the list t it has one for) laid over it; "drop": keys taken off."""
    tw = f.get("tw", {})
    for k in (t if isinstance(t, list) else [t]):
        if k in tw:
            d = tw[k]
            break
    else:
        return f
    g = f
    for k, v in d.items():
        if g is f:
            g = _copy(f)
        if k == "energy" and isinstance(v, dict):
            g = _energy_merged(g, v)
        elif k == "drop":
            for kk in v:
                g.pop(kk, None)
        else:
            g[k] = _copy(v)
    return g


def weapon_set(fig):
    """The figure's weapon set (UvFolk.weapon_set): its own, its weapon's folk_set, else its weapon class's."""
    if fig.get("weapon_set"):
        return fig["weapon_set"]
    import folk_grip
    gs = folk_grip.weapon_set(fig)  # the set its grip in use plays (docs/folk/weapons.md)
    if gs:
        return gs
    if fig.get("weapon"):
        side = rig.load(rig.side_of(fig["weapon"]))
        if "folk_set" in side:  # as UvFolk.weapon_set: a sidecar's own set, even none
            return side["folk_set"]
        return R().get("weapon_sets", {}).get(side.get("class", ""), "")
    return ""


# ---- energy ----
def _hex(h):
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16))


def stamp(kind, size, phase):
    """The stamp for a kind, size and phase: the phase's own, else the size's; a size with none drawn takes the largest below it."""
    S = rules().get("stamps", {})
    for z in range(size, -1, -1):
        base = "%s%d" % (kind, z)
        if phase is not None and ("%s_%d" % (base, phase)) in S:
            return S["%s_%d" % (base, phase)]
        if base in S:
            return S[base]
    return None


def beat_of(pose, sub=None):
    """The frame a pose is on: its tick, else the sub-frame's index, else its beat (numbered), else 0."""
    if "tick" in pose:
        return int(pose["tick"])
    if sub and "k" in sub:
        return int(sub["k"])
    return int(pose.get("beat", 0))


def fx_jobs(fig, pose, es):
    """[(tag, arg, anchor, seed)]: the magic effect tags a frame lays on its casting hand or staff head: a pose's own "fx" [{at, tags}],
    then, at the stages compose.fx names, each energy's element's tags (compose.fx.elements: a list, or {stage: list}) at its anchor."""
    C = rules()
    F = C.get("fx", {})
    out = []
    for i, f in enumerate(pose.get("fx", []) or []):
        for t in f.get("tags", []):
            n, _, a = str(t).partition("=")
            out.append((n, a, f.get("at", "hand_r"), 300 + i))
    stage = pose.get("stage", "")
    ats = F.get("at", [])
    if stage in F.get("stages", []):
        seen = set()
        for e in es:
            at = e.get("at", "hand_l")
            if at not in ats:
                continue
            el = e.get("tint") or fig.get("element") or C.get("element", "arcane")
            tags = F.get("elements", {}).get(el, [])
            if isinstance(tags, dict):
                tags = tags.get(stage, [])
            for t in tags:
                n, _, a = str(t).partition("=")
                if (n, at) not in seen:
                    seen.add((n, at))
                    out.append((n, a, at, 200 + ats.index(at)))
    import folk_materials as FM
    return [j for n in FM.FX for j in out if j[0] == n]


def region(img, a, r):
    """The drawn pixels within r (each way) of a: [(X, Y)] by row, then column."""
    px = img.load()
    W, H = img.size
    return [(X, Y) for Y in range(a[1] - r, a[1] + r + 1) for X in range(a[0] - r, a[0] + r + 1) if 0 <= X < W and 0 <= Y < H and px[X, Y][3]]


def tip_of(fig, ctx, fr, o):
    """The held weapon's farthest pixel from the hand (gleam's tip), else the right hand."""
    t = (o[0] + fr["hand_r"][0], o[1] + fr["hand_r"][1])
    w = ctx.get("weapon", {})
    if fig.get("weapon") and "hand" in w:
        hand = fr["hand_" + w["hand"]]
        wpx = w.get(hand[2] % 16)
        if wpx:
            far = max(wpx, key=lambda k: (k[0] * k[0] + k[1] * k[1], k[0], k[1]))
            t = (o[0] + hand[0] + far[0], o[1] + hand[1] + far[1])
    return t


def anchor(fig, ctx, fr, o, at):
    hl = (o[0] + fr["hand_l"][0], o[1] + fr["hand_l"][1])
    hr = (o[0] + fr["hand_r"][0], o[1] + fr["hand_r"][1])
    if at == "hand_l":
        return hl
    if at == "hand_r":
        return hr
    if at == "between":
        return ((hl[0] + hr[0]) // 2, (hl[1] + hr[1]) // 2)
    if at in ("tip", "between_tip"):
        t = tip_of(fig, ctx, fr, o)
        if at == "tip":
            return t
        return ((hl[0] + t[0]) // 2, (hl[1] + t[1]) // 2)
    n = (o[0] + fr["neck"][0], o[1] + fr["neck"][1])
    if at == "head":
        return (n[0], n[1] - 4)
    return (n[0], n[1] + 7)  # body: the middle of the torso


def energy(img, fig, ctx, fr, o, pose, sub=None):
    """The pose's energy drawn over the frame (in place): each stamp's tones from the element's ramp (1 the core ... 4 the edge; a
    lower-case letter a-d only where nothing is drawn, behind the body), then every drawn pixel beside it within len(light) lit
    toward the element's light tone, the nearer the more (as radiating lights its neighbours)."""
    es = _energies(pose.get("energy"))
    if not es and not pose.get("fx"):
        return
    C = rules()
    W, H = img.size
    px = img.load()
    tick = beat_of(pose, sub)
    rad = int(C.get("fx", {}).get("radius", 2))
    airy = set(C.get("fx", {}).get("on_energy", []))  # anchors in the air (between the hands): their tags go on the energy drawn there
    jobs = [(n, a, None if at in airy else region(img, anchor(fig, ctx, fr, o, at), rad), seed, at)
            for n, a, at, seed in fx_jobs(fig, pose, es)]  # the hand or staff head as drawn, before the energy goes over it
    lit = {}
    near = {}
    for e in es:
        el = e.get("tint") or fig.get("element") or C.get("element", "arcane")
        ramp = [_hex(h) for h in C.get("elements", {}).get(el, ["#ffffff", "#d0e0ff", "#8090ff", "#4040a0"])]
        glow = _hex(C["glow"][el]) if el in C.get("glow", {}) else ramp[1]  # what it lights toward (darkness: a near-black)
        size = int(e.get("size", 1))
        kind = e.get("kind", "orb")
        L = C.get("light", {}).get(str(size), [40, 16])
        phase = e.get("phase")
        if kind in C.get("pulse", {}):  # a pulsing kind: its phase from the frame, its light from its phase
            seq = C["pulse"][kind]
            phase = int(seq[tick % len(seq)])
            lo = C.get("light_of", {}).get(kind, {}).get(str(phase))
            if lo is not None:
                L = [min(160, int(k) + 8 * max(0, size - 1)) for k in lo]
        s = stamp(kind, size, phase)
        if not s:
            continue
        a = anchor(fig, ctx, fr, o, e.get("at", "hand_l"))
        h, w = len(s), len(s[0])
        x0 = a[0] + int(e.get("dx", 0)) - w // 2
        y0 = a[1] + int(e.get("dy", 0)) - h // 2
        for yy in range(h):
            row = s[yy]
            for xx in range(w):
                ch = row[xx]
                if ch == ".":
                    continue
                X, Y = x0 + xx, y0 + yy
                if not (0 <= X < W and 0 <= Y < H):
                    continue
                if ch in "abcd":
                    if px[X, Y][3]:
                        continue
                    t = "abcd".index(ch)
                else:
                    t = "1234".index(ch)
                c = ramp[t]
                px[X, Y] = (c[0], c[1], c[2], 255)
                lit[(X, Y)] = True
                for dy in range(-len(L), len(L) + 1):
                    for dx in range(-len(L), len(L) + 1):
                        q = (X + dx, Y + dy)
                        d = max(abs(dx), abs(dy))
                        if d and 0 <= q[0] < W and 0 <= q[1] < H:
                            k = L[d - 1]
                            if q not in near or k > near[q][0]:
                                near[q] = (k, glow)
    for q in sorted(near, key=lambda p: (p[1], p[0])):
        if q in lit:
            continue
        c = px[q]
        if not c[3]:
            continue
        k, gc = near[q]
        px[q] = ((c[0] * (256 - k) + gc[0] * k) >> 8, (c[1] * (256 - k) + gc[1] * k) >> 8, (c[2] * (256 - k) + gc[2] * k) >> 8, c[3])
    if jobs:  # the cast's effect tags on its hand or staff head (folk_materials.fx), or on the energy between the hands
        import folk_materials as FM
        for n, a, ps, seed, at in jobs:
            FM.fx(img, n, ps if ps is not None else region(img, anchor(fig, ctx, fr, o, at), rad), seed, a, tick)


# ---- checks and samples ----
SIG_FIG = "Assets/uv/folk/figures/e-robe-ai.json"
SIG_ANIMS = (("invoke_blast_charged", True), ("invoke_coalesce", False), ("staff_attack_charged", True), ("staff_imbue_self_curse", True),
             ("invoke_raise_held", True))


def sig_anim(a):
    """A number that sums up an animation's frames (Tests/folk_magic_test.gd compares FolkCompose's with it)."""
    t = 0.0
    for i, f in enumerate(a["frames"]):
        v = 0.0
        for j, k in enumerate(LIMBS):
            p = f.get(k, [0, 0])
            v += (j * 2 + 1) * p[0] + (j * 2 + 2) * p[1]
        v += 17 * f.get("lean", 0) + 19 * f.get("w", 0)
        for e in _energies(f.get("energy")):
            v += 23 * int(e.get("size", 1)) + 29 * int(e.get("dx", 0)) + 31 * int(e.get("dy", 0)) + 37 * len(e.get("at", "")) + 41 * len(e.get("kind", ""))
        t += (i + 1) * v
    return int(math.floor(t * 2 + 0.5))


def sig_pixels(img):
    t = 0
    px = img.load()
    for y in range(img.height):
        for x in range(img.width):
            c = px[x, y]
            if c[3]:
                t += (x + 1) * (y + 3) * (c[0] + 3 * c[1] + 7 * c[2] + 11 * c[3])
    return t


def rendered(fig, name, armed=True):
    """The figure's frames of a composed animation, energy drawn (as UvFolk.frame will once its hook is in)."""
    import folk
    style = fig.get("style", R()["default_style"])
    A = anims(style)
    if armed:
        A = tweaked(A, weapon_set(fig))
    ctx = folk.prepare(fig)
    st = folk.stand(style)
    O = R()["origin"]
    out = []
    for k, p in enumerate(A[name]["frames"]):
        pose = folk.folk_body.posed(fig, folk.full(style, p), st, name, k)
        bare = {kk: v for kk, v in pose.items() if kk != "energy"}  # drawn here, hook or no hook
        img = folk.frame(fig, ctx, bare, {"a": name, "k": k})
        fr = folk.skin(folk.folk_body.body_of(fig), pose)[1]
        energy(img, fig, ctx, fr, (O[0], O[1]), pose, {"a": name, "k": k})
        out.append(img)
    return out


def sigs():
    fig = rig.load(SIG_FIG)
    out = {}
    for n, armed in SIG_ANIMS:
        f = dict(fig) if armed else dict(fig, weapon=None)
        A = anims(f.get("style", "steady"))
        if armed:
            A = tweaked(A, weapon_set(f))
        out[n] = [sig_anim(A[n]), sum(sig_pixels(i) for i in rendered(f, n, armed))]
    return out
FX_TAGS = ("sparking", "embers", "lightning", "frost", "radiant", "shadow", "arcane", "venom")
FX_CASTS = (("invoke_blast_void", False, ""), ("invoke_blast_void_charged", False, ""), ("invoke_coalesce_void_held", False, ""),
            ("staff_raise", True, "fire"), ("staff_raise_charged", True, "storm"), ("staff_chant", True, "holy"),
            ("invoke_blast", False, "frost"), ("invoke_raise", True, "nature"), ("staff_imbue_self_curse", True, "arcane"))


def looped(fig, name, n, energy_at=None, pad=0):
    """n frames of an animation (round its frames), armed, each with its sub-frame (a: name, k: index) and energy drawn; energy_at: an
    energy laid on every frame (a held orb)."""
    import folk
    style = fig.get("style", R()["default_style"])
    A = tweaked(anims(style), weapon_set(fig))
    ctx = folk.prepare(fig)
    st = folk.stand(style)
    O = R()["origin"]
    fs = A[name]["frames"]
    out = []
    for k in range(n):
        p = dict(fs[k % len(fs)])
        if energy_at:
            p["energy"] = dict(energy_at)
        pose = folk.folk_body.posed(fig, folk.full(style, p), st, name, k)
        bare = {kk: v for kk, v in pose.items() if kk != "energy"}
        img = folk.frame(fig, ctx, bare, {"a": name, "k": k}, pad)
        fr = folk.skin(folk.folk_body.body_of(fig), pose)[1]
        energy(img, fig, ctx, fr, (O[0] + pad, O[1]), pose, {"a": name, "k": k})
        out.append(img)
    return out


def cmd_fxsample(a):
    """Review sheets for the effect tags and the dark orb (8x): fx-staff-head.png and fx-hand.png (a row per tag, 8 frames),
    fx-<tag>.gif (staff head and hands side by side), fx-dark-orb.png (held at three sizes, then the void casts), fx-dark-orb-held.gif,
    fx-dark-orb-cast.gif, fx-casts.png and fx-casts.gif (each element's cast laying its tags on the hand or staff head)."""
    from PIL import Image, ImageDraw
    os.makedirs(a.out, exist_ok=True)
    base = rig.load(SIG_FIG)
    bare = dict(base, weapon=None)
    z, bg, lab = a.zoom, (58, 64, 78, 255), 14

    def sheet(rows, path):
        cw = max(f.width for _, r in rows for f in r)
        ch = rows[0][1][0].height
        w = max(len(r) for _, r in rows)
        out = Image.new("RGBA", (w * cw * z, len(rows) * (ch * z + lab)), bg)
        d = ImageDraw.Draw(out)
        for j, (label, frs) in enumerate(rows):
            y = j * (ch * z + lab)
            d.text((4, y + 1), label + " ??", fill=(230, 230, 240, 255))
            for i, f in enumerate(frs):
                out.alpha_composite(f.resize((f.width * z, f.height * z), Image.NEAREST), (i * cw * z, y + lab))
        out.save(path)
        print("wrote", path)

    def gif(cols, path, ms):
        n = max(len(c) for c in cols)
        frames = []
        for k in range(n):
            w = sum(c[0].width for c in cols) * z
            fr = Image.new("RGBA", (w, cols[0][0].height * z), bg)
            x = 0
            for c in cols:
                img = c[k % len(c)]
                fr.alpha_composite(img.resize((img.width * z, img.height * z), Image.NEAREST), (x, 0))
                x += img.width * z
            frames.append(fr.convert("RGB"))
        frames[0].save(path, save_all=True, append_images=frames[1:], duration=ms, loop=0, disposal=1)
        print("wrote", path)

    heads, hands = [], []
    for t in FX_TAGS:
        hd = looped(dict(base, material_tags={"weapon_head": [t]}), "idle", 8)
        hn = looped(dict(bare, material_tags={"hands": [t]}), "idle", 8)
        heads.append(("%s on the staff's head" % t, hd))
        hands.append(("%s on the hands" % t, hn))
        gif([hd, hn], os.path.join(a.out, "fx-%s.gif" % t), 125)
    sheet(heads, os.path.join(a.out, "fx-staff-head.png"))
    sheet(hands, os.path.join(a.out, "fx-hand.png"))
    rows = []
    for zz in (1, 2, 3):
        rows.append(("dark_orb size %d held (8-frame pulse)" % zz,
                     looped(bare, "idle", 8, {"kind": "dark_orb", "size": zz, "at": "hand_r", "dx": 2, "dy": -2, "tint": "void"}, 8)))
    held = rows[0][1]
    for n, f in (("invoke_blast_void", bare), ("invoke_blast_void_charged", bare), ("invoke_raise_void", bare),
                 ("invoke_coalesce_void", bare), ("invoke_blast_void_held", base)):
        rows.append((n, looped(f, n, len(tweaked(anims("steady"), weapon_set(f))[n]["frames"]), None, 8)))
    sheet(rows, os.path.join(a.out, "fx-dark-orb.png"))
    gif([held, rows[2][1]], os.path.join(a.out, "fx-dark-orb-held.gif"), 110)
    gif([rows[3][1], rows[4][1]], os.path.join(a.out, "fx-dark-orb-cast.gif"), 90)
    rows, cols = [], []
    for el in ("fire", "storm", "frost", "holy", "shadow", "arcane", "nature", "curse", "buff"):
        f = dict(base, element=el)
        fs = looped(f, "staff_raise", 8, None, 8)
        rows.append(("staff_raise, %s (%s)" % (el, ", ".join(rules()["fx"]["elements"][el] if isinstance(rules()["fx"]["elements"][el], list) else sorted({t for v in rules()["fx"]["elements"][el].values() for t in v}))), fs))
        cols.append(fs)
    sheet(rows, os.path.join(a.out, "fx-casts.png"))
    gif(cols[:5], os.path.join(a.out, "fx-casts.gif"), 110)


def fx_figs():
    """[(key, fig, anim, frames, held energy)] the effect checks draw (Tests/folk_materials_test.gd, folk_magic_test.gd alike)."""
    base = rig.load(SIG_FIG)
    out = []
    for t in FX_TAGS:
        out.append(("%s_0" % t, dict(base, material_tags={"weapon_head": [t], "hands": [t]}), "idle", 8, None))
        out.append(("%s_1" % t, dict(base, material_tags={"boots": [t + "=#40e0a0"], "eyes": [t]}), "walk", 8, None))
    bare = dict(base, weapon=None)
    for z in (1, 2, 3):
        out.append(("orb_held_%d" % z, bare, "idle", 8, {"kind": "dark_orb", "size": z, "at": "hand_r", "dx": 2, "dy": -2, "tint": "void"}))
    for n, armed, el in FX_CASTS:
        f = dict(base) if armed else dict(bare)
        if el:
            f["element"] = el
        out.append((n + ("_" + el if el else ""), f, n, 0, None))
    return out


def fx_sigs():
    out = {}
    for key, fig, n, count, e in fx_figs():
        if not count:
            import folk
            count = len(tweaked(anims(fig.get("style", "steady")), weapon_set(fig))[n]["frames"])
        out[key] = sum(sig_pixels(i) for i in looped(fig, n, count, e))
    return out


def check(rep):
    C = rules()
    if not C:
        return
    G, V, S = C.get("gestures", {}), C.get("variants", {}), C.get("stamps", {})
    for n, s in S.items():
        if n.startswith("_"):
            continue
        if not s or len(s) % 2 == 0 or any(len(r) != len(s[0]) for r in s) or len(s[0]) % 2 == 0:
            rep("error", "compose stamp %s: rows must be odd in number and length, all alike" % n)
        if any(ch not in ".1234abcd" for r in s for ch in r):
            rep("error", "compose stamp %s: only . 1-4 a-d" % n)
    for n, a in C.get("anims", {}).items():
        if n.startswith("_"):
            continue
        for i, f in enumerate(a.get("frames", [])):
            for g in f.get("use", []):
                if g not in G:
                    rep("error", "compose %s frame %d: no gesture %s" % (n, i, g))
            if "stage" not in f:
                rep("warn", "compose %s frame %d: no stage" % (n, i))
        for v in a.get("variants", []):
            for x in (v if isinstance(v, list) else [v]):
                if x not in V:
                    rep("error", "compose %s: no variant %s" % (n, x))
        for t in a.get("tweaks", []):
            if t not in C.get("tweaks", {}):
                rep("error", "compose %s: no tweak %s" % (n, t))
    for t in [""] + [k for k in C.get("tweak_of", {}) if not k.startswith("_")]:
        for n, a in tweaked(composed(R()["default_style"], {}), t).items():
            for i, f in enumerate(a["frames"]):
                for e in _energies(f.get("energy")):
                    b = "%s%d" % (e.get("kind", "orb"), int(e.get("size", 1)))
                    if b not in S and b + "_0" not in S:
                        rep("warn", "compose %s frame %d (%s): no stamp %s, a smaller one stands in" % (n, i, t or "bare", b))


SAMPLES = (("invoke_raise", ("", "charged", "held")), ("invoke_blast", ("", "charged", "held")),
           ("invoke_coalesce", ("", "charged", "held")), ("staff_raise", ("", "charged")), ("staff_chant", ("",)),
           ("staff_imbue_self", ("", "charged", "curse", "buff")), ("staff_imbue_other", ("", "charged", "curse", "buff")),
           ("staff_attack", ("", "charged")), ("staff_barrier", ("", "charged")))


def cmd_sample(a):
    """Review sheets: each cast and its variants as an 8x strip (rows: bare hands then a staff in the other hand, for the invokes) and
    a GIF that leads in from idle and back to it."""
    from PIL import Image, ImageDraw
    import folk
    os.makedirs(a.out, exist_ok=True)
    base = rig.load(a.figure)
    bare = dict(base, weapon=None, element=a.element)
    staff = dict(base, element=a.staff_element)
    z, bg = a.zoom, (58, 64, 78, 255)
    idle = {}
    for key, fig in (("bare", bare), ("staff", staff)):
        style = fig.get("style", "steady")
        A = tweaked(anims(style), weapon_set(fig))
        ctx = folk.prepare(fig)
        idle[key] = folk.frame(fig, ctx, folk.folk_body.posed(fig, folk.full(style, A["idle"]["frames"][0]), folk.stand(style), "idle", 0),
                               {"a": "idle", "k": 0})
    for name, vs in SAMPLES:
        figs = [("bare hands", bare), ("staff in the other hand", staff)] if name.startswith("invoke") else [("staff", staff)]
        rows = []
        for v in vs:
            n = name + ("_" + v if v else "")
            for label, fig in figs:
                rows.append(("%s  (%s)" % (n, label), rendered(fig, n)))
        cell = rows[0][1][0].width
        w = max(len(r[1]) for r in rows)
        lab = 14
        sheet = Image.new("RGBA", (w * cell * z, len(rows) * (cell * z + lab)), bg)
        d = ImageDraw.Draw(sheet)
        for j, (label, frs) in enumerate(rows):
            y = j * (cell * z + lab)
            d.text((4, y + 1), label + " ??", fill=(230, 230, 240, 255))
            for i, f in enumerate(frs):
                sheet.alpha_composite(f.resize((cell * z, cell * z), Image.NEAREST), (i * cell * z, y + lab))
        png = os.path.join(a.out, "magic-%s.png" % name)
        sheet.save(png)
        print("wrote", png)
        fps = rules()["anims"][name].get("fps", 12)
        for v in vs:
            n = name + ("_" + v if v else "")
            cols = [(rendered(fig, n), idle["staff" if fig is staff else "bare"]) for _, fig in figs]
            loop = rules()["anims"][name].get("loop") or v == "held"
            lead = 0 if loop else 3
            count = max(len(c[0]) for c in cols) + 2 * lead
            frames, durs = [], []
            for k in range(count):
                fr = Image.new("RGBA", (len(cols) * cell * z, cell * z), bg)
                for c, (frs, rest) in enumerate(cols):
                    i = k - lead
                    img = frs[i] if 0 <= i < len(frs) else rest
                    fr.alpha_composite(img.resize((cell * z, cell * z), Image.NEAREST), (c * cell * z, 0))
                frames.append(fr.convert("RGB"))
                durs.append(int(1000 / (10 if v == "held" else fps)) if lead <= k < count - lead else 160)
            gif = os.path.join(a.out, "magic-%s.gif" % n)
            frames[0].save(gif, save_all=True, append_images=frames[1:], duration=durs, loop=0, disposal=1)
            print("wrote", gif)


def main():
    import argparse
    ap = argparse.ArgumentParser()
    sp = ap.add_subparsers(dest="cmd")
    s = sp.add_parser("show")
    s.add_argument("name")
    s.add_argument("--style", default="steady")
    s.add_argument("--tweak", default="")
    sp.add_parser("check")
    sp.add_parser("sig")
    sp.add_parser("fxsig")
    s3 = sp.add_parser("fxsample")
    s3.add_argument("--out", default="/mnt/project-files/screenshots/tavern")
    s3.add_argument("--zoom", type=int, default=8)
    s2 = sp.add_parser("sample")
    s2.add_argument("--out", default="/mnt/project-files/screenshots/tavern")
    s2.add_argument("--figure", default=SIG_FIG)
    s2.add_argument("--element", default="arcane")
    s2.add_argument("--staff-element", default="fire")
    s2.add_argument("--zoom", type=int, default=8)
    a = ap.parse_args()
    if a.cmd == "show":
        A = anims(a.style)
        if a.tweak:
            A = tweaked(A, a.tweak)
        print(json.dumps(A[a.name], indent=1))
    elif a.cmd == "sample":
        cmd_sample(a)
    elif a.cmd == "sig":
        print(json.dumps(sigs()))
    elif a.cmd == "fxsample":
        cmd_fxsample(a)
    elif a.cmd == "fxsig":
        print(json.dumps(fx_sigs()))
    elif a.cmd == "check":
        n = [0]

        def rep(kind, msg):
            print(kind, msg)
            n[0] += kind == "error"
        check(rep)
        print(n[0], "errors")
        sys.exit(1 if n[0] else 0)


if __name__ == "__main__":
    main()
