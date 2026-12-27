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
HEAD, HAIR, HELM, EYES, WEAPON = (OWNERS[k] for k in ("head", "hair", "helmet", "eyes", "weapon"))  # owner ids of the layers over the body (a body texture's id is its index); COMPONENT: register()ed components take ids from there up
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
    for src, k in ((HEAD, "head"), (HAIR, "hair"), (HELM, "helmet"), (WEAPON, "weapon")):
        st["keys"][src] = [k]
        if fig.get(k):
            side = uv.load(uv.side_of(fig[k]))
            st["side"][src] = parse(side.get("material_tags", []))
            paths.append((fig[k], side))
            _child(st, named, src, side)
    st["keys"][EYES] = ["eyes"]
    st["parent"][EYES] = HEAD  # the eyes are the head's
    order = list(range(len(fig.get("textures", [])))) + [HEAD, HAIR, HELM, WEAPON]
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
            for tb in ("nose_depth", "mouth_depth"):  # the nose's and the mouth's own depths
                for d in range(1, len(folk_face.conf().get(tb, {})) + 1):
                    st["mat"].setdefault(tuple(folk_face.shaded(c + (255,), d, tb)[:3]), "skin")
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
    extra = extra_keys(st, img, own)  # "hands", "weapon_head": keys that pick pixels, not parts
    for p in sorted(own):
        src, su, sv = own[p]
        c = px[p]
        if not c[3]:
            continue
        tg = tags_of(st, src, st["mat"].get(tuple(c[:3]), ""))
        if p in extra:
            tg = with_keys(st, tg, extra[p])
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
            reach = {}  # each row's furthest pixel once trailed: a row trails at most one past the row above (a clean stair, no sliver)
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
                if y - 1 in reach:
                    m = min(m, (e[0] - reach[y - 1] + 1) if back < 0 else (reach[y - 1] + 1 - e[0]))
                c = folk.shade(ctx, px[e])
                got = e[0]
                for s in range(1, m + 1):
                    X = e[0] + back * s
                    if X < 0 or X >= W or not under(X, y):
                        break
                    px[X, y] = c
                    own[(X, y)] = own[e]
                    tagged[(X, y)] = tagged[e]
                    got = X
                reach[y] = got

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

    # magic effects (sparking, embers, lightning, frost, radiant, shadow, arcane, venom): drawn last, over the part and beside it
    effects(img, fx_groups(st, tagged, own), tick)


# ---- magic effect tags (docs/folk/materials.md "Magic effects"; Assets/rigs/folk.d/55-effects.json) ----
FX = ("shadow", "frost", "radiant", "venom", "arcane", "embers", "sparking", "lightning")  # drawn in this order: darks first, brights last
RUNES = (((0, 0), (1, 1)), ((0, 0), (0, 1), (1, 0)), ((0, 0), (1, 0), (1, 1)), ((1, 0), (0, 1)))  # arcane's blinking glyphs


def _letter(o):
    """A body pixel's place on the rest map ('h', 'H': a hand), '' for any other owner."""
    if o[0] >= HEAD:
        return ""
    rest = R()["rest"]
    if 0 <= o[2] < len(rest) and 0 <= o[1] < len(rest[o[2]]):
        return rest[o[2]][o[1]]
    return ""


def extra_keys(st, img, own):
    """{(X, Y): [key]}: the per-pixel keys a figure may tag beyond slots, parts and materials: "hands" (the body's hand texels, whoever
    drew them) and "weapon_head" (the held weapon's pixels round its far end from the hand that grips it)."""
    out = {}
    px = img.load()
    if "hands" in st["fig"]:
        for p in sorted(own):
            if px[p][3] and _letter(own[p]) in ("h", "H"):
                out.setdefault(p, []).append("hands")
    if "weapon_head" in st["fig"]:
        wp = [p for p in sorted(own, key=lambda q: (q[1], q[0])) if own[p][0] == WEAPON and px[p][3]]
        if wp:
            ws = set(wp)
            grip = [p for p in sorted(own, key=lambda q: (q[1], q[0])) if px[p][3] and _letter(own[p]) in ("h", "H")
                    and any((p[0] + dx, p[1] + dy) in ws for dy in (-1, 0, 1) for dx in (-1, 0, 1))]
            if grip:
                gx, gy = sum(p[0] for p in grip) // len(grip), sum(p[1] for p in grip) // len(grip)
            else:
                gx, gy = wp[-1]
            far = max(wp, key=lambda p: ((p[0] - gx) ** 2 + (p[1] - gy) ** 2, p[0], p[1]))
            r = int(conf().get("weapon_head", 2))
            for p in wp:
                if max(abs(p[0] - far[0]), abs(p[1] - far[1])) <= r:
                    out.setdefault(p, []).append("weapon_head")
    return out


def with_keys(st, tg, keys):
    """A pixel's tags with the figure's lists for its extra keys laid over them."""
    out = dict(tg)
    for k in keys:
        for n, a in st["fig"].get(k, []):
            if n.startswith("-"):
                out.pop(n[1:], None)
            else:
                out[n] = a
    return out


def fx_groups(st, tagged, own):
    """[(name, seed, arg, [(X, Y)] by row then column)] of the magic-tagged pixels: a group per tag and part (its family's root; each
    hand apart), the part's seed its group key."""
    g = {}
    for p in sorted(tagged, key=lambda q: (q[1], q[0])):
        src, su, sv, tg = tagged[p]
        for n in FX:
            if n in tg:
                l = _letter(own.get(p, (HEAD, 0, 0)))
                key = root(st, src) * 4 + (1 if l == "h" else 2 if l == "H" else 0)
                g.setdefault(n, {}).setdefault(key, []).append(p)
    out = []
    for n in FX:
        for key in sorted(g.get(n, {})):
            ps = g[n][key]
            out.append((n, key, tagged[ps[0]][3][n], ps))
    return out


def effects(img, groups, tick):
    for n, seed, arg, ps in groups:
        fx(img, n, ps, seed, arg, tick)


def _mix(c, g, k):
    return ((c[0] * (256 - k) + g[0] * k) >> 8, (c[1] * (256 - k) + g[1] * k) >> 8, (c[2] * (256 - k) + g[2] * k) >> 8, c[3])


def fx_tones(name, arg):
    """([bright, main, dim], light) for a magic tag: its own colour's (tag=#rrggbb), else folk.d/55-effects.json's."""
    E = conf().get("effects", {}).get(name, {})
    if arg.startswith("#"):
        m = colour(arg)
        t = [tuple(v + (255 - v) // 2 for v in m), m, tuple(v * 5 // 8 for v in m)]
        return t, t[int(E.get("light_tone", 1))]
    t = [colour(h) for h in E.get("tones", ["#ffffff", "#c0c0c0", "#808080"])]
    return t, colour(E["light"]) if "light" in E else t[1]


def fx(img, name, ps, seed, arg, tick):
    """One magic effect tag drawn on a part's pixels ps [(X, Y)] (by row, then column), in place: seeded by seed, moved by tick."""
    if not ps or name not in FX:
        return
    E = conf().get("effects", {}).get(name, {})
    tones, light = fx_tones(name, arg)
    px = img.load()
    W, H = img.size
    pset = set(ps)
    n = len(ps)
    cx, cy = sum(p[0] for p in ps) // n, sum(p[1] for p in ps) // n
    left, top = min(p[0] for p in ps), ps[0][1]
    edge = [p for p in ps if (p[0], p[1] - 1) not in pset or (p[0] - 1, p[1]) not in pset or (p[0] + 1, p[1]) not in pset or (p[0], p[1] + 1) not in pset]
    tops = [p for p in ps if (p[0], p[1] - 1) not in pset]
    bottoms = [p for p in ps if (p[0], p[1] + 1) not in pset]
    S = seed * 31
    count = int(E.get("count", 2))

    def dot(X, Y, col, k):  # a speck beside the part: drawn over empty pixels, blended k over drawn ones, never on the part itself
        if 0 <= X < W and 0 <= Y < H and (X, Y) not in pset:
            c = px[X, Y]
            px[X, Y] = (col[0], col[1], col[2], 255) if not c[3] else _mix(c, col, k)

    def lit(p, col, k):  # a pixel of the part tinted toward col
        c = px[p]
        if c[3]:
            px[p] = _mix(c, col, k)

    def shine(pts, ks, col, skip):  # the drawn pixels near pts (not in skip) pulled toward col, the nearer the more
        best = {}
        r = len(ks)
        for (X, Y) in pts:
            for dy in range(-r, r + 1):
                for dx in range(-r, r + 1):
                    d = max(abs(dx), abs(dy))
                    q = (X + dx, Y + dy)
                    if d and 0 <= q[0] < W and 0 <= q[1] < H and q not in skip and (q not in best or d < best[q]):
                        best[q] = d
        for q in sorted(best, key=lambda p: (p[1], p[0])):
            c = px[q]
            if c[3]:
                px[q] = _mix(c, col, int(ks[best[q] - 1]))

    def out(p, axis):  # the way out of the part from p (axis: along x or y only)
        dx, dy = p[0] - cx, p[1] - cy
        sx, sy = (dx > 0) - (dx < 0), (dy > 0) - (dy < 0)
        if dx == 0 and dy == 0:
            return (0, -1)
        if axis:
            return (sx, 0) if abs(dx) >= abs(dy) else (0, sy)
        return (sx, sy)

    def free(q):  # an empty pixel in the frame
        return 0 <= q[0] < W and 0 <= q[1] < H and not px[q][3]

    def pick(cands, start, to):  # the first of cands from start (round the list) whose speck, to(c), lands on an empty pixel; else None
        for i in range(len(cands)):
            c = cands[(start + i) % len(cands)]
            if free(to(c)):
                return c
        return None

    def jag(i, s):  # how far out a bolt's i-th pixel stands: 1 next to the part, then 1 or 2 by turns
        return 1 if i == 0 else 1 + (i + s) % 2

    near = [int(k) for k in E.get("near", [])]
    if name == "sparking":  # sparks pop off the edge for a frame: one pixel out, or two (a short streak); the edge flickers
        for j in range(count):
            h = h3(S + 11, tick, j)
            if h % 3 == 0:
                continue
            e = pick(edge, (h >> 2) % len(edge), lambda c: (c[0] + out(c, False)[0], c[1] + out(c, False)[1]))
            if e is None:
                continue
            d = out(e, False)
            lit(e, tones[0], 64)
            if (h >> 12) & 3 == 0:
                dot(e[0] + d[0], e[1] + d[1], tones[1], 160)
                dot(e[0] + 2 * d[0], e[1] + 2 * d[1], tones[0], 224)
            else:
                dot(e[0] + d[0], e[1] + d[1], tones[0], 224)
    elif name == "embers":  # specks rise off its top and fade over three frames (bright, orange, red), a warm flickering light beside it
        shine(ps, [near[0] + int(E.get("flicker", 8)) * (h3(S + 10, tick, 0) % 2)] if near else [], light, pset)
        for j in range(count):
            t2 = tick + h3(S + 12, j, 0) % 4
            life, cyc = t2 % 4, (t2 // 4) % 2
            if life == 3:
                continue
            h = h3(S + 13, j, cyc)
            b = pick(tops, h % len(tops), lambda c: (c[0], c[1] - 1))
            if b is None:
                continue
            drift = (h >> 8) % 3 - 1
            dot(b[0] + (drift if life >= 2 else 0), b[1] - 1 - life, tones[life], (224, 192, 128)[life])
    elif name == "lightning":  # on some frames a jagged bolt of 2-4 px crackles out from one point of the edge and back along it, a flash
        h = h3(S + 15, tick, 1)
        pts = []
        if h % 2 == 0:  # up to six tries round the edge for a bolt with room: all of it on empty pixels
            sg = 1 if (h >> 7) & 1 else -1
            L = 2 + (h >> 9) % 3
            s = (h >> 11) & 1
            for c in range(6):
                e = edge[((h >> 2) + c * 5) % len(edge)]
                d = out(e, True)
                pr = (-d[1] * sg, d[0] * sg)
                pts = [(e[0] + d[0] * jag(i, s) + pr[0] * i, e[1] + d[1] * jag(i, s) + pr[1] * i) for i in range(L)]
                if all(free(q) for q in pts):
                    break
                pts = []
        if pts:
            shine(pts + [e], near, light, set(pts))
            lit(e, tones[0], 128)
            for i, q in enumerate(pts):
                if 0 <= q[0] < W and 0 <= q[1] < H:
                    c = tones[0] if i == len(pts) // 2 else tones[1]
                    px[q] = (c[0], c[1], c[2], 255)
        else:
            lit(edge[(h >> 2) % len(edge)], tones[1], 80)  # between bolts: a crackle on the edge
    elif name == "frost":  # a rime creeping round the edge and back over the loop, and a pale glint every other pair of frames
        shine(ps, near, light, pset)
        tri = min(tick % 8, 8 - tick % 8)
        stage = 1 + tri // 2
        for p in edge:
            if h3(S + 16, p[0] - left, p[1] - top) % 6 < stage:
                lit(p, tones[1], 112)
        if tick % 4 < 2:
            lit(edge[h3(S + 17, tick // 2, 0) % len(edge)], tones[0], 176)
    elif name == "radiant":  # a soft gold light on it and beside it (as radiating), motes rising slowly above it
        shine(ps, near, light, pset)
        for p in ps:
            lit(p, tones[1], int(E.get("self", 40)))
        wd = max(p[0] for p in ps) - left + 3
        for j in range(count):
            life = (tick + h3(S + 18, j, 0) % 8) % 8
            if life >= 6:
                continue
            h = h3(S + 19, j, 0)
            dot(left - 1 + h % wd, top - 1 - life // 2, tones[1] if life < 4 else tones[2], 128 if life < 4 else 80)
    elif name == "shadow":  # it and what's beside it darkened a little, dark wisps drifting down off its bottom
        shine(ps, near, light, pset)
        for p in ps:
            lit(p, tones[2], int(E.get("self", 24)))
        for j in range(count):
            t2 = tick + h3(S + 20, j, 0) % 4
            life, cyc = t2 % 4, (t2 // 4) % 2
            if life == 3:
                continue
            h = h3(S + 21, j, cyc)
            b = bottoms[h % len(bottoms)]
            X = b[0] + ((h >> 8) % 3 - 1 if life == 2 else 0)
            Y = b[1] + 1 + life
            dot(X, Y, tones[life], (176, 128, 80)[life])
            if life == 1:
                dot(X, Y - 1, tones[2], 64)
    elif name == "arcane":  # little runes of 2-3 pixels blink violet on it (bright a frame, fading the next), a faint violet light
        for j in range(count):
            t2 = tick + h3(S + 22, j, 0) % 4
            life, cyc = t2 % 4, (t2 // 4) % 2
            if life >= 2:
                continue
            h = h3(S + 23, j, cyc)
            a = ps[(h >> 4) % n]
            rune = [(a[0] + o[0], a[1] + o[1]) for o in RUNES[h % len(RUNES)]]
            rune = [q for q in rune if q in pset]
            if life == 0:
                shine(rune, near, light, pset)
            for q in rune:
                lit(q, tones[0] if life == 0 else tones[1], 192 if life == 0 else 112)
    elif name == "venom":  # a green bead runs down one of its columns and drips off, a mote rising now and then, a faint green light
        shine(ps, near, light, pset)
        cols = sorted({p[0] for p in ps})
        h = h3(S + 24, 0, 0)
        line = [p for p in ps if p[0] == cols[h % len(cols)]]
        P = len(line) + 3
        t = (tick + (h >> 9) % P) % P
        if t < len(line):
            lit(line[t], tones[1], 144)
        else:
            b = line[-1]
            dot(b[0], b[1] + 1 + (t - len(line)) * 2, tones[1], 112)
        life = (tick + h3(S + 25, 0, 0) % 8) % 8
        if life < 4:
            h = h3(S + 26, 0, 0)
            b = tops[h % len(tops)]
            dot(b[0] + (h >> 8) % 3 - 1, b[1] - 1 - life // 2, tones[0] if life < 2 else tones[2], 128)
