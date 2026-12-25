"""Material tags on folk figures (docs/folk/materials.md): what a part is made of changes how its pixels look and move, subtly.

A piece, head, hair, helmet or weapon sidecar may say "material_tags": [tag]; a figure spec's "material_tags" {key: [tag]} adds to them,
where a key is a slot (boots, shirt, over...), a part (head, hair, helmet, eyes, weapon), a colour material (armor, hair, boots...) or
"*" (all of it). A tag "-x" takes x away; "dripping=#rrggbb" drips that colour. Util/folk.py frame() records which part drew each pixel
(owners/claim) and calls apply() at the end; hair_of() bends the hair's jostle. addons/paperdoll/folk_materials.gd is the same, pixel for
pixel: only integer maths (and the same float steps), noise from a hash of a pixel's place on its part and the frame, never random.

Child components take their parent's tags (the user, 2026-12-25: "child components apply tags from parent"): a part whose sidecar says
"parent": <slot or part key> (a hat's trim piece: "helmet"; a sash: "over") takes the tags of the part that key names first, then its own
sidecar's and its own keys' come over them (a "-x" of its own takes an inherited x away). The eyes are the head's child, and the face's
shading (nose, mouth, softened lids) is drawn by the head and takes the skin's material, so a face accessory always wears the head's
tags. A sidecar's "component_tags" {colour material: [tag]} tags one colour material of the part (a hat's "trim") over the part's own.
A child joins its parent's family: one glint, one set of drips, one noise pattern for both. register() adds a component drawn as its
own layer (owner ids from 110 up).

Motion: fabric (its back edge trails behind the way the body moves, rows lower down further, to a max), rigid (hair jostles a degree
less, fabric trails half), bouncy (a degree more, and jostles on landing and lifting frames that have none), flowing (lifts and trails a
degree more, sags a degree less). Look: drained (desaturated), dirty (sparse grimy texels), clean (dark specks smoothed), soaked (dark wet
splotches), damp (a few), metallic (a glint on its upper edge that moves with lean, turn and tilt), dripping / bleeding (beads run down
it and some fall off its bottom).
"""
import math

from folk_tables import OWNERS, COMPONENT, MOTION  # shared with FolkMaterials (Assets/rigs/tables/folk.json)
HEAD, HAIR, HELM, EYES, WEAPON, OFFHAND = (OWNERS[k] for k in ("head", "hair", "helmet", "eyes", "weapon", "offhand"))  # owner ids of the layers over the body (a body texture's id is its index); COMPONENT: register()ed components take ids from there up
PARTS = {v: k for k, v in OWNERS.items()}


def R():
    import folk
    return folk.R()


def conf():
    return R().get("materials", {})


def h3(a, b, c):
    """A hash of three integers: 32 bits, the same in GDScript's 64-bit ints (FolkMaterials.h3)."""
    n = (a * 374761393 + b * 668265263 + c * 1442695041) & 0xffffffff
    n = ((n ^ (n >> 13)) * 1274126177) & 0xffffffff
    return n ^ (n >> 16)


def luma(c):
    return (c[0] * 299 + c[1] * 587 + c[2] * 114) // 1000


def parse(tags):
    """[tag] -> [(name, arg)] in order ("dripping=#88ccff" -> ("dripping", "#88ccff"))."""
    out = []
    for t in tags or []:
        t = str(t)
        n, _, a = t.partition("=")
        out.append((n, a))
    return out


def state(fig, ctx):
    """What the figure's tags are, worked out once (kept in ctx)."""
    if "_mt" in ctx:
        return ctx["_mt"]
    import uv
    from recolor import ramp_of, recolor_part
    from PIL import Image
    st = {"on": False, "fig": {}, "side": {}, "keys": {}, "mat": {}, "cache": {}, "parent": {}, "comp": {}}
    named = {}  # src -> the key its sidecar names as its parent
    ft = fig.get("material_tags") or {}
    st["fig"] = {k: parse(v) for k, v in ft.items()}
    st["on"] = any(len(v) > 0 for v in ft.values())
    paths = []
    for i, t in enumerate(fig.get("textures", [])):
        side = uv.load(uv.side_of(t))
        st["side"][i] = parse(side.get("material_tags", []))
        st["keys"][i] = [side["slot"]] if side.get("slot") else []
        paths.append((t, side))
        _child(st, named, i, side)
    for src, k in ((HEAD, "head"), (HAIR, "hair"), (HELM, "helmet"), (WEAPON, "weapon"), (OFFHAND, "offhand")):
        st["keys"][src] = [k]
        if fig.get(k):
            side = uv.load(uv.side_of(fig[k]))
            st["side"][src] = parse(side.get("material_tags", []))
            paths.append((fig[k], side))
            _child(st, named, src, side)
    st["keys"][EYES] = ["eyes"]
    st["parent"][EYES] = HEAD  # the eyes are the head's
    order = list(range(len(fig.get("textures", [])))) + [HEAD, HAIR, HELM, WEAPON, OFFHAND]
    for src in sorted(named):
        for o in order:
            if o != src and named[src] in st["keys"].get(o, []):
                st["parent"][src] = o
                break
    st["on"] = st["on"] or any(len(v) > 0 for v in st["side"].values()) or any(len(L) > 0 for c in st["comp"].values() for L in c.values())
    if st["on"]:  # colour -> its material, as the figure's ramps recolour each part's declared tones (first one found keeps it)
        ramps, spec = ctx["ramps"], ctx["spec"]
        for t, side in paths:
            mats = side.get("materials", {})
            chosen = {m: ramp_of(m, n) for m, n in ramps.items() if m in mats}
            for m in sorted(mats):
                idx = [i for i, c in enumerate(mats[m]) if c]
                if not idx:
                    continue
                img = Image.new("RGBA", (len(idx), 1), (0, 0, 0, 0))
                for k, i in enumerate(idx):
                    img.putpixel((k, 0), tuple(int(mats[m][i][q:q + 2], 16) for q in (1, 3, 5)) + (255,))
                got = recolor_part(img, side, chosen, side.get("tolerance", spec["tolerance"])).load()
                for k in range(len(idx)):
                    st["mat"].setdefault(tuple(got[k, 0][:3]), m)
        import folk_face  # the face's shading of the skin (nose, mouth, lids) is skin too
        for c in sorted(k for k, m in st["mat"].items() if m == "skin"):
            for d in (1, 2, -1):
                st["mat"].setdefault(tuple(folk_face.shaded(c + (255,), d)[:3]), "skin")
    ctx["_mt"] = st
    return st


def _child(st, named, src, side):
    """A sidecar's parent key and component tags."""
    if side.get("parent"):
        named[src] = str(side["parent"])
    ct = side.get("component_tags") or {}
    if ct:
        st["comp"][src] = {str(m): parse(v) for m, v in ct.items()}


def register(st, src, keys, parent=None, tags=()):
    """A component drawn as its own layer (owner src, from COMPONENT up): its figure keys, its parent's owner id and its own tags."""
    st["keys"][src] = list(keys)
    st["side"][src] = parse(tags)
    if parent is not None:
        st["parent"][src] = parent
    st["cache"] = {}
    st["on"] = st["on"] or len(st["side"][src]) > 0


def lineage(st, src):
    """[root, ..., src]: the owners whose tags a pixel of src takes, eldest first."""
    out, s = [], src
    while s is not None and s not in out:
        out.insert(0, s)
        s = st["parent"].get(s)
    return out


def root(st, src):
    return lineage(st, src)[0]


def tags_of(st, src, mat):
    """{name: arg} for a pixel drawn by owner src in colour material mat: its sidecar's, then the figure's for *, its slot or part, its
    material (later ones may take earlier ones away)."""
    key = (src, mat)
    if key in st["cache"]:
        return st["cache"][key]
    out = {}
    lists = []
    for i, s in enumerate(lineage(st, src)):  # the parent's first, a child's own over them
        lists.append(st["side"].get(s, []))
        if i == 0:
            lists.append(st["fig"].get("*", []))
        lists += [st["fig"].get(k, []) for k in st["keys"].get(s, [])]
        if mat:
            lists.append(st["comp"].get(s, {}).get(mat, []))
    if mat:
        lists.append(st["fig"].get(mat, []))
    for L in lists:
        for n, a in L:
            if n.startswith("-"):
                out.pop(n[1:], None)
            else:
                out[n] = a
    st["cache"][key] = out
    return out


def owners(fig, ctx):
    """{} to record which part drew each pixel, for a figure with material tags; None (record nothing, draw as ever) without."""
    return {} if state(fig, ctx)["on"] else None


def claim(own, img, px, at, src, ref):
    """Pixels px {(x, y)} drawn at `at` by owner src: each place in the image remembers it, and its place relative to ref (the neck)."""
    if own is None:
        return
    for (x, y) in px:
        X, Y = at[0] + x, at[1] + y
        if 0 <= X < img.width and 0 <= Y < img.height:
            own[(X, Y)] = (src, X - ref[0], Y - ref[1])


def hair_of(fig, ctx, pose, src):
    """The pose's hair jostle [dir, degree] as the hair's motion tags bend it (src HEAD: a head's own hair; HAIR: a hair part)."""
    j = pose.get("hair")
    st = state(fig, ctx)
    if not st["on"]:
        return j
    tg = tags_of(st, src, "hair")
    if not any(m in tg for m in MOTION):
        return j
    ok = isinstance(j, (list, tuple)) and len(j) >= 2 and j[0] in ("up", "down", "left", "right")
    d, deg = (j[0], int(j[1])) if ok else ("", 0)
    if "bouncy" in tg and deg <= 0:  # a landing lifts it, the top of a step lets it fall: curls answer even where the frame says nothing
        g = pose.get("gravity", "")
        if g == "low":
            d, deg = "up", 0
        elif g == "high":
            d, deg = "down", 0
    if d == "":
        return j
    if "rigid" in tg:
        deg -= 1
    if "bouncy" in tg:
        deg += 1
    if "flowing" in tg:
        deg += -1 if d == "down" else 1
    return [d, min(max(deg, 0), 3)]


def colour(h):
    return tuple(int(h[q:q + 2], 16) for q in (1, 3, 5))


def apply(img, fig, ctx, pose, sub, own):
    """The frame's tagged pixels changed by their tags, in place (Util/folk.py frame() calls it before the gleam)."""
    import folk
    st = state(fig, ctx)
    C = conf()
    px = img.load()
    W, H = img.width, img.height
    tagged = {}  # (X, Y) -> (src, su, sv, tags)
    for p in sorted(own):
        src, su, sv = own[p]
        c = px[p]
        if not c[3]:
            continue
        tg = tags_of(st, src, st["mat"].get(tuple(c[:3]), ""))
        if tg:
            tagged[p] = (src, su, sv, tg)
    if not tagged:
        return

    def group(name):
        """{src: [(X, Y)] sorted by row then column} of the pixels tagged name."""
        out = {}
        for p in sorted(tagged, key=lambda q: (q[1], q[0])):
            if name in tagged[p][3]:
                out.setdefault(root(st, tagged[p][0]), []).append(p)
        return out

    rest = R()["rest"]

    def under(X, Y):
        """May trailing fabric cover this pixel: an empty one, or the body's trunk or legs behind it (not an arm, a head or a weapon)."""
        if not px[X, Y][3]:
            return True
        o = own.get((X, Y))
        return o is not None and o[0] < HEAD and rest[o[2]][o[1]] not in "uUaAhH"

    # fabric: each row's back edge trails behind the way the body moves (pose vel, else the animation's speed), lower rows further,
    # over empty pixels and the trunk and legs behind it, in its own darker tone (its underside)
    v = float(pose["vel"]) if "vel" in pose else float(C.get("speed", {}).get(str(sub.get("a", "")), 0.0))
    if v != 0.0:
        fc = C.get("fabric", {})
        back = -1 if v > 0 else 1
        for src, ps in sorted(group("fabric").items()):
            top = min(p[1] for p in ps)
            rows = max(p[1] for p in ps) - top + 1
            edge = {}
            for p in ps:
                if p[1] not in edge or (p[0] < edge[p[1]][0] if back < 0 else p[0] > edge[p[1]][0]):
                    edge[p[1]] = p
            for y in sorted(edge):
                e = edge[y]
                tg = tagged[e][3]
                stretch = float(fc.get("stretch", 0.6))
                mx = int(fc.get("max", 2))
                if "rigid" in tg:
                    stretch = stretch * 0.5
                if "bouncy" in tg:
                    stretch = stretch * 1.5
                if "flowing" in tg:
                    stretch = stretch * 1.5
                    mx += 1
                m = min(mx, folk.rnd(stretch * abs(v) * float(y - top + 1) / float(rows)))
                c = folk.shade(ctx, px[e])
                for s in range(1, m + 1):
                    X = e[0] + back * s
                    if X < 0 or X >= W or not under(X, y):
                        break
                    px[X, y] = c
                    own[(X, y)] = own[e]
                    tagged[(X, y)] = tagged[e]

    for p in sorted(tagged):  # drained: the colour two thirds washed out toward its grey
        if "drained" in tagged[p][3]:
            c = px[p]
            g = luma(c)
            px[p] = ((c[0] * 2 + g * 3) // 5, (c[1] * 2 + g * 3) // 5, (c[2] * 2 + g * 3) // 5, c[3])
    for p in sorted(tagged):  # dirty: about one texel in six of the part grimier (stuck to the part: its own place, not the frame's)
        src, su, sv, tg = tagged[p]
        if "dirty" in tg and h3(root(st, src) * 7 + 1, su, sv) % 6 == 0:
            c = px[p]
            px[p] = (c[0] * 3 // 4, c[1] * 7 // 10, c[2] * 3 // 5, c[3])
    snap = {p: px[p] for p in tagged}
    for p in sorted(tagged):  # clean: a speck much darker than the clean pixels around it eased halfway to them
        if "clean" not in tagged[p][3]:
            continue
        nb = [snap[q] for q in ((p[0] - 1, p[1]), (p[0] + 1, p[1]), (p[0], p[1] - 1), (p[0], p[1] + 1)) if q in tagged and "clean" in tagged[q][3]]
        if len(nb) < 3:
            continue
        avg = tuple(sum(q[i] for q in nb) // len(nb) for i in range(3))
        c = snap[p]
        if luma(avg) - luma(c) >= 24:
            px[p] = ((c[0] + avg[0]) // 2, (c[1] + avg[1]) // 2, (c[2] + avg[2]) // 2, c[3])
    for p in sorted(tagged):  # soaked: wet splotches (2x2 texel blobs) darker, the rest a little; damp: half the splotches, lightly
        src, su, sv, tg = tagged[p]
        if "soaked" in tg or "damp" in tg:
            w = h3(root(st, src) * 7 + 2, su >> 1, sv >> 1) % 4
            c = px[p]
            if "soaked" in tg:
                px[p] = (c[0] * 3 // 4, c[1] * 3 // 4, c[2] * 4 // 5, c[3]) if w else (c[0] * 7 // 8, c[1] * 7 // 8, c[2] * 9 // 10, c[3])
            elif w <= 1:
                px[p] = (c[0] * 7 // 8, c[1] * 7 // 8, c[2] * 9 // 10, c[3])

    # metallic: one glint on the part's upper edge, slid along it by the lean, turn and tilt; a softer one below and behind it
    k = folk.rnd(float(pose.get("lean", 0)) / 3.0) + int(pose.get("turn", 0))
    if pose.get("tilt") is not None:
        k += folk.rnd(2.0 * folk.cos(folk.rad(float(int(pose["tilt"]) % 16) * 22.5)))
    k = min(max(k, -3), 3)
    for src, ps in sorted(group("metallic").items()):
        best = ps[0]
        for p in ps:
            s, b = -4 * p[1] + k * p[0], -4 * best[1] + k * best[0]
            if s > b:
                best = p
        c = px[best]
        px[best] = (c[0] + (255 - c[0]) // 2, c[1] + (255 - c[1]) // 2, c[2] + (255 - c[2]) // 2, c[3])
        q = (best[0] - 1, best[1] + 1)
        if q in tagged and "metallic" in tagged[q][3]:
            c = px[q]
            px[q] = (c[0] + (255 - c[0]) // 4, c[1] + (255 - c[1]) // 4, c[2] + (255 - c[2]) // 4, c[3])

    # dripping / bleeding: a few beads each run down one of the part's own columns, frame by frame, and some fall off its bottom
    tick = int(pose["tick"]) if "tick" in pose else int(sub.get("k", 0))
    dc = C.get("drip", {})
    for salt, name in ((3, "dripping"), (4, "bleeding")):
        for src, ps in sorted(group(name).items()):
            arg = tagged[ps[0]][3][name]
            col = colour(arg if arg.startswith("#") else dc.get(name, "#a9d3ee"))
            cols = sorted({tagged[p][1] for p in ps})
            for j in range(int(dc.get("drops", 2))):
                hj = h3(src * 7 + salt, j, 0)
                u = cols[hj % len(cols)]
                line = [p for p in ps if tagged[p][1] == u]  # already by row, then column
                falls = (hj >> 5) % 2 == 0
                P = len(line) + (4 if falls else 2)
                t = (tick + (hj >> 9) % P) % P
                if t < len(line) or not falls:
                    p = line[min(t, len(line) - 1)]
                    c = px[p]
                    px[p] = ((c[0] + col[0]) // 2, (c[1] + col[1]) // 2, (c[2] + col[2]) // 2, c[3])
                else:
                    b = line[-1]
                    yy = b[1] + 1 + (t - len(line)) * 2
                    if 0 <= yy < H:
                        px[b[0], yy] = col + (255,)

    # radiating: the part brightens toward its glow, and the pixels of other parts beside it (2 at most) catch its light on the side
    # that faces it, the nearer the more (the user, 2026-12-24: "illuminates nearby components/parts directionally")
    glow = group("radiating")
    if glow:
        rc = C.get("radiate", {})
        near = [int(x) for x in rc.get("near", [48, 24])]
        lit, near_d = {}, {}
        for src, ps in sorted(glow.items()):
            arg = tagged[ps[0]][3]["radiating"]
            gc = colour(arg if arg.startswith("#") else rc.get("color", "#fff3a0"))
            for p in ps:
                lit[p] = gc
                for dy in range(-len(near), len(near) + 1):
                    for dx in range(-len(near), len(near) + 1):
                        q = (p[0] + dx, p[1] + dy)
                        d = max(abs(dx), abs(dy))
                        if d and 0 <= q[0] < W and 0 <= q[1] < H and (q not in near_d or d < near_d[q][0]):
                            near_d[q] = (d, gc)
        snap = {}
        for q, (d, gc) in sorted(near_d.items(), key=lambda kv: (kv[0][1], kv[0][0])):
            if q in lit or not px[q][3]:
                continue
            k = near[d - 1]
            c = px[q]
            snap[q] = ((c[0] * (256 - k) + gc[0] * k) >> 8, (c[1] * (256 - k) + gc[1] * k) >> 8, (c[2] * (256 - k) + gc[2] * k) >> 8, c[3])
        k = int(rc.get("self", 64))
        for p, gc in sorted(lit.items(), key=lambda kv: (kv[0][1], kv[0][0])):
            c = px[p]
            snap[p] = ((c[0] * (256 - k) + gc[0] * k) >> 8, (c[1] * (256 - k) + gc[1] * k) >> 8, (c[2] * (256 - k) + gc[2] * k) >> 8, c[3])
        for q, c in snap.items():
            px[q] = c
