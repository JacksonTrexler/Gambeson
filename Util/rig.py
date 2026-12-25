#!/usr/bin/env python3
"""Gambeson rigs (docs/sprite-components.md section 13): a UV figure's body plan described in data, Assets/rigs/<rig>.json. A rig names
its drawing letters (each a body part and a region), its texture layout (rest), its anchors and seams (found from the letters of each
drawn frame), the body parameters that reshape it and how (derive: seams), its body types, the piece slots that dress it (layers,
slots) and the parts that ride its anchors (anchored: a head on the neck, a tail, horns on the head). The humanoid's file feeds the piece
slots and Util/uv.py's letters; its drawing, anchors and derivation stay the hand-written ones (derive: "humanoid"), so nothing it draws
changes. Every other rig is handled here, and by addons/paperdoll/uv_rig.gd in Godot, pixel for pixel (Tests/uv_walk_test.gd).

  python3 Util/uv.py bake Assets/uv/canine/stand-canine-ai.txt   # a drawing that starts `rig canine` bakes here
  python3 Util/rig.py show canine                                # its letters, slots, anchored parts, poses, bodies, animations
  python3 Util/rig.py check                                      # (uv.py check runs it too)

A part that rides an anchor (a head, a tail, horns) is a PNG with a sidecar: materials (as any part), joint [x, y] (its pixel that sits on
the anchor) and points {name: [x, y]} (where parts that ride it sit: a head's crown). A pose is a sibling PNG, <stem>-<pose>-ai.png, with
its own sidecar; a pose not drawn falls back to the rest one.
"""
import argparse, glob, json, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from tres import ROOT, die, rel
from PIL import Image

RIGS = "Assets/rigs"
_rigs = {}


def path(p):
    return p if os.path.isabs(p) else os.path.join(ROOT, p)


def load(p):
    with open(path(p)) as f:
        return json.load(f)


def side_of(png):
    return os.path.splitext(path(png))[0] + ".json"


def names():
    return sorted(os.path.basename(p)[:-5] for p in glob.glob(os.path.join(ROOT, RIGS, "*.json")))


def rig(name):
    if name not in _rigs:
        p = os.path.join(ROOT, RIGS, name + ".json")
        os.path.exists(p) or die("no rig %s (%s)" % (name, ", ".join(names())))
        r = load(p)
        d = os.path.join(ROOT, RIGS, name + ".d")  # overlays: <rig>.d/*.json merged in by name order (dicts merge, anything else replaces)
        if os.path.isdir(d):
            for f in sorted(os.listdir(d)):
                if f.endswith(".json"):
                    merge(r, load(os.path.join(d, f)))
        _rigs[name] = r
    return _rigs[name]


def merge(dst, src):
    """src laid over dst in place: a dict key that is a dict in both merges, any other replaces (UvRig.merge)."""
    for k, v in src.items():
        if isinstance(v, dict) and isinstance(dst.get(k), dict):
            merge(dst[k], v)
        else:
            dst[k] = v
    return dst


def letters_of(name):
    """letter -> region id."""
    return {k: int(v["region"]) for k, v in rig(name)["letters"].items()}


def regions_of(name):
    return {int(k): v for k, v in rig(name)["regions"].items()}


def slot_letters(name, slot):
    """The letters a piece in this slot may paint: every letter for '*'."""
    s = rig(name).get("slots", {}).get(slot)
    if s is None:
        return None
    return set(rig(name)["letters"]) if s["letters"] == "*" else set(s["letters"])


def slot_texels(name, slot):
    """The texels (u, v) a piece in this slot may paint: those of its letters in the rest layout."""
    keep = slot_letters(name, slot) or set()
    out = set()
    for v, row in enumerate(rig(name)["rest"]):
        for u, ch in enumerate(row):
            if ch in keep:
                out.add((u, v))
    return out


def rig_of_base(png):
    return load(side_of(png)).get("rig", "humanoid")


def rig_of_fig(fig):
    return rig_of_base(fig["base"]) if fig.get("base") else fig.get("rig", "humanoid")


def is_rig(fig):
    return rig_of_fig(fig) != "humanoid"


# ---- bake: a drawing that starts `rig <name>` -> the UV base and its anchors ----
def parse(txt):
    name, frames, cur = None, [], None
    for line in open(path(txt)).read().splitlines():
        if line.startswith("#") or not line.strip():
            continue
        if line.startswith("rig "):
            name = line.split()[1]
        elif line.startswith("frame "):
            words = line.split()
            cur = {"name": words[1], "rows": [], "opts": dict(w.split("=", 1) for w in words[2:])}
            frames.append(cur)
        else:
            cur is not None or die("%s: a drawing row before any frame" % txt)
            cur["rows"].append(line)
    return name, frames


def is_rig_drawing(txt):
    for line in open(path(txt)).read().splitlines():
        if line.startswith("#") or not line.strip():
            continue
        return line.startswith("rig ") and line.split()[1] != "humanoid"
    return False


def lettered(name, rows):
    """{letter: [(x, y)]} of a frame's rows, x and y relative to the origin (feet on y 0)."""
    R = rig(name)
    g = R["grid"]
    known = R["letters"]
    out = {}
    y0 = 1 - g["frame_h"]
    for r, line in enumerate(rows):
        for c, ch in enumerate(line):
            if ch != ".":
                ch in known or die("rig %s: unknown letter %r at row %d col %d" % (name, ch, r, c))
                out.setdefault(ch, []).append((c + g["x0"], r + y0))
    return out


def rest_px(name):
    """{letter: [(x, y)]} of the rest layout, in texture coordinates (u, v)."""
    out = {}
    for v, row in enumerate(rig(name)["rest"]):
        for u, ch in enumerate(row):
            if ch != ".":
                out.setdefault(ch, []).append((u, v))
    return out


def find(L, rule, facing):
    """An anchor or seam by its rule ({of: letters, y: top|bottom, x: front|back|mid}) on a frame's letters; None if none are drawn."""
    pts = [p for ch in rule["of"] for p in L.get(ch, [])]
    if not pts:
        return None
    if "y" in rule and "x" not in rule:
        return min(y for _, y in pts) if rule["y"] == "top" else max(y for _, y in pts)
    if "x" in rule and "y" not in rule:
        xs = [x for x, _ in pts]
        return {"front": max(xs) if facing == "right" else min(xs), "back": min(xs) if facing == "right" else max(xs),
                "mid": (min(xs) + max(xs)) // 2}[rule["x"]]
    y = min(y for _, y in pts) if rule["y"] == "top" else max(y for _, y in pts)
    xs = [x for x, yy in pts if yy == y]
    x = {"front": max(xs) if facing == "right" else min(xs), "back": min(xs) if facing == "right" else max(xs),
         "mid": (min(xs) + max(xs) + 1) // 2}[rule["x"]]
    return [x, y]


def bake(txt):
    import uv  # the shared row-for-row texel mapping
    name, frames = parse(txt)
    R = rig(name)
    regs = letters_of(name)
    rp = rest_px(name)
    cell, origin = R["cell"], R["origin"]
    img = Image.new("RGBA", (cell * len(frames), cell), (0, 0, 0, 0))
    out = []
    for f, fr in enumerate(frames):
        if len(fr["rows"]) != R["grid"]["frame_h"]:
            die("%s frame %s: %d rows, not %d" % (txt, fr["name"], len(fr["rows"]), R["grid"]["frame_h"]))
        L = lettered(name, fr["rows"])
        for ch, fpx in L.items():
            ch in rp or die("%s frame %s: %r is not in %s's rest" % (txt, fr["name"], ch, name))
            for (x, y), (u, v) in uv.map_part(fpx, [(u - 8, v) for u, v in rp[ch]]).items():  # map_part hands back rest x + 8: u
                img.putpixel((f * cell + origin[0] + x, origin[1] + y), (u, v, regs[ch], 255))
        an = {"name": fr["name"]}
        for k, rule in R.get("anchors", {}).items():
            p = find(L, rule, R.get("facing", "right"))
            if p is not None:
                an[k] = p
        seams = {}
        for k, rule in R.get("seams", {}).items():
            s = find(L, rule, R.get("facing", "right"))
            if s is not None:
                seams[k] = s
        an["seams"] = seams
        poses = {k: v for k, v in fr["opts"].items() if k in R.get("poses", {})}
        for k, v in poses.items():
            v in R["poses"][k] or die("%s frame %s: %s pose %s is not one of %s" % (txt, fr["name"], k, v, R["poses"][k]))
        if poses:
            an["poses"] = poses
        out.append(an)
    png = os.path.splitext(path(txt))[0] + ".png"
    img.save(png)
    stem = os.path.basename(png)[:-4]
    side = {"title": "%s ??" % stem.replace("-ai", "").replace("-", " "), "ai": True, "uv": True, "rig": name, "anim": stem.split("-")[0],
            "body": "medium", "drawn": rel(path(txt)), "cell": cell, "origin": list(origin), "texture": R["texture"],
            "regions": R["regions"], "fps": 6, "frames": out}
    with open(side_of(png), "w") as f:
        json.dump(side, f, indent=1)
        f.write("\n")
    print("wrote", rel(png), "and its sidecar:", len(frames), "frames (rig %s)" % name)


# ---- derive: a body type or a figure's own parameters, by the rig's seams ----
def params(name, body="medium", override=None):
    """The rig's body parameters for a body type, with a figure's override added (they are all deltas)."""
    P = dict(rig(name).get("bodies", {}).get(body, {}))
    for k, v in (override or {}).items():
        P[k] = int(P.get(k, 0)) + int(v)
    return {k: v for k, v in P.items() if int(v) != 0}


def seam_px(px, axis, at, n, away):
    import parts
    return parts.seam_px(px, axis, at, n, away)


def seam_axis(R, k):
    """A seam's axis: x for a column ({x: ...}), y for a row ({y: ...})."""
    return "x" if "x" in R.get("seams", {}).get(k, {}) else "y"


def derive_frame(px, fr, P, R):
    """A frame's pixels (relative to the origin) and anchors on parameters P: each of the rig's derive ops repeats or drops |n| lines at
    its seam; the anchors and the seams on the side that moves move with them (UvRig.derive_frame)."""
    fr = json.loads(json.dumps(fr))
    seams = fr.get("seams", {})
    for op in R.get("derive", []):
        n = int(P.get(op["param"], 0))
        if n == 0 or op["at"] not in seams:
            continue
        ix = 0 if op["axis"] == "x" else 1
        at, away = int(seams[op["at"]]), int(op["away"])
        px = seam_px(px, op["axis"], at, n, away)
        for k, v in fr.items():
            if k not in ("name", "seams", "poses") and isinstance(v, list) and (v[ix] - at) * away >= 0:
                v[ix] += away * n
        for k in sorted(seams):
            if seam_axis(R, k) == op["axis"] and (seams[k] - at) * away >= 0:
                seams[k] += away * n
    return px, fr


def derived(base, body="medium", override=None):
    """A rig base on a body type and a figure's parameters: (Image, frames, pixels lost, sidecar)."""
    import uv
    side = load(side_of(base))
    img = Image.open(path(base)).convert("RGBA")
    name = side.get("rig", "humanoid")
    P = params(name, body, override)
    if not P:
        return img, side["frames"], 0, side
    cell, o = side["cell"], side["origin"]
    out = Image.new("RGBA", img.size, (0, 0, 0, 0))
    frames, lost = [], 0
    for f, fr in enumerate(side["frames"]):
        px, nf = derive_frame(uv.frame_px(img, f, cell, o), fr, P, rig(name))
        for (x, y), c in px.items():
            if 0 <= x + o[0] < cell and 0 <= y + o[1] < cell:
                out.putpixel((f * cell + x + o[0], y + o[1]), c)
            else:
                lost += 1
        frames.append(nf)
    return out, frames, lost, side


# ---- parts that ride anchors ----
def pose_png(png, pose):
    """A part's drawing for a pose: <stem>-<pose>-ai.png beside it (or <stem>-<pose>.png), else the rest one."""
    if not pose or pose == "rest":
        return png
    stem = os.path.splitext(png)[0]
    want = (stem[:-3] + "-%s-ai.png" % pose) if stem.endswith("-ai") else stem + "-%s.png" % pose
    return want if os.path.exists(path(want)) else png


def ridden(fig, R):
    """The figure's anchored parts in the rig's order: [(slot, png, rule)], those it names."""
    return [(s, fig[s], rule) for s, rule in R.get("anchored", {}).items() if fig.get(s)]


def compose(fig, look=None, subs=None, pad=0):
    """A rig figure's frames: [Image]. `subs` (one per frame, anims.json-style sub-frames) moves them (UvRig.frame); `pad` widens each
    image by that many columns a side."""
    import uv, parts
    spec = parts.table("spec")
    name = rig_of_fig(fig)
    R = rig(name)
    base, frames, _, side = derived(fig["base"], fig.get("body", "medium"), fig.get("params"))
    cell, O = side["cell"], side["origin"]
    ramps = fig.get("ramps", {})
    texs = [uv.recolored(t, ramps, spec)[0].load() for t in fig.get("textures", [])]
    tw, th = side["texture"]
    cache = {}

    def layer(png, pose):
        p = pose_png(png, pose)
        if p not in cache:
            img, sd = uv.recolored(p, ramps, spec)
            cache[p] = (img, sd)
        return cache[p]

    bp = base.load()
    out = []
    for f, fr in enumerate(frames):
        sub = (subs[f] if subs else None) or {}
        img = Image.new("RGBA", (cell + 2 * pad, cell), (0, 0, 0, 0))
        o = (O[0] + int(sub.get("dx", 0)) + pad, O[1] + int(sub.get("dy", 0)))
        hd = sub.get("head", [0, 0])
        poses = dict(fr.get("poses", {}), **sub.get("poses", {}))
        placed = {}  # slot -> (top-left, sidecar, pose) of the parts already placed, for parts riding them

        def place(slot, png, rule):
            host = rule.get("on")
            if host:
                if host not in placed:
                    return
                tl, hs, pose = placed[host]
                pt = hs.get("points", {}).get(rule.get("point", ""))
                if pt is None:
                    return
                im, sd = layer(png, pose)
                j = sd.get("joint", [0, 0])
                at = (tl[0] + pt[0] - j[0], tl[1] + pt[1] - j[1])
            else:
                a = fr.get(rule["anchor"])
                if a is None:
                    return
                pose = poses.get(slot, "rest")
                im, sd = layer(png, pose)
                j = sd.get("joint", [0, 0])
                d = hd if slot == "head" else [0, 0]
                at = (o[0] + a[0] + d[0] - j[0], o[1] + a[1] + d[1] - j[1])
            placed[slot] = (at, sd, pose)
            uv.put(img, im, at)

        parts_ = ridden(fig, R)
        for slot, png, rule in parts_:
            if rule.get("under"):
                place(slot, png, rule)
        for y in range(cell):
            for x in range(cell):
                u, v, reg, al = bp[f * cell + x, y]
                if not al:
                    continue
                for t in reversed(texs):
                    if u < tw and v < th and t[u, v][3]:
                        X, Y = x + o[0] - O[0], y + o[1] - O[1]
                        if 0 <= X < img.width and 0 <= Y < img.height:
                            img.putpixel((X, Y), t[u, v])
                        break
        for slot, png, rule in parts_:
            if not rule.get("under"):
                place(slot, png, rule)
        out.append(img)
    return out


# ---- check ----
def check(rep):
    """Rig files, rig bases and the parts that ride them. Returns the number of rig bases."""
    n = 0
    for name in names():
        R = rig(name)
        who = "%s/%s.json" % (RIGS, name)
        tw, th = R["texture"]
        if len(R["rest"]) > th or any(len(r) > tw for r in R["rest"]):
            rep.err(who, "rest is bigger than the %dx%d texture" % (tw, th))
        for ch, v in R["letters"].items():
            if str(v["region"]) not in R["regions"]:
                rep.err(who, "letter %s: region %s is not one of %s" % (ch, v["region"], sorted(R["regions"])))
        drawn = {ch for row in R["rest"] for ch in row if ch != "."}
        for ch in drawn - set(R["letters"]):
            rep.err(who, "rest letter %s is not in letters" % ch)
        for ch in set(R["letters"]) - drawn:
            rep.err(who, "letter %s has no texels in rest" % ch)
        for s in R.get("layers", []):
            if s not in R.get("slots", {}):
                rep.err(who, "layer %s has no slot" % s)
        for s, v in R.get("slots", {}).items():
            if s not in R.get("layers", []):
                rep.err(who, "slot %s is not in layers (its place in the stack)" % s)
            if v["letters"] != "*":
                for ch in v["letters"]:
                    if ch not in R["letters"]:
                        rep.err(who, "slot %s: letter %s is not in letters" % (s, ch))
        if R.get("derive") == "humanoid":
            continue
        if R.get("derive") == "pose":  # posed from a skeleton, not derived: Util/folk.py checks it
            import folk
            folk.check(lambda kind, msg: rep.err(who, msg) if kind == "error" else rep.warn(who, msg))
            continue
        for op in R.get("derive", []):
            if op["param"] not in R.get("params", {}):
                rep.err(who, "derive param %s is not in params" % op["param"])
            if op["at"] not in R.get("seams", {}):
                rep.err(who, "derive seam %s is not in seams" % op["at"])
        for b, P in R.get("bodies", {}).items():
            for k, v in P.items():
                lim = R.get("params", {}).get(k)
                if lim is None:
                    rep.err(who, "body %s: %s is not a parameter" % (b, k))
                elif not lim.get("min", -99) <= v <= lim.get("max", 99):
                    rep.err(who, "body %s: %s = %d is outside %s..%s" % (b, k, v, lim.get("min"), lim.get("max")))
        for a, an in R.get("animations", {}).items():
            if "like" in an:
                if an["like"] not in R["animations"]:
                    rep.err(who, "animation %s is like %s, which isn't here" % (a, an["like"]))
                continue
            for sub in an.get("frames", []):
                if sub.get("base") not in R.get("bases", {}):
                    rep.err(who, "animation %s: base %s is not in bases" % (a, sub.get("base")))
        for k, v in R.get("plays", {}).items():
            if v not in R.get("animations", {}):
                rep.err(who, "plays %s: %s is not an animation" % (k, v))
        for k, b in R.get("bases", {}).items():
            if not os.path.exists(path(b)):
                rep.err(who, "base %s %s is missing" % (k, b))
                continue
            side = load(side_of(b))
            fnames = [fr["name"] for fr in side["frames"]]
            for a, an in R.get("animations", {}).items():
                for sub in an.get("frames", []):
                    if sub.get("base") == k and isinstance(sub.get("f"), str) and sub["f"] not in fnames:
                        rep.err(who, "animation %s: frame %s is not in %s" % (a, sub["f"], b))
                    for s, p in sub.get("poses", {}).items():
                        if p not in R.get("poses", {}).get(s, []):
                            rep.err(who, "animation %s: %s pose %s is not one of %s" % (a, s, p, R.get("poses", {}).get(s)))
    for png in sorted(glob.glob(os.path.join(ROOT, "Assets", "uv", "**", "*.png"), recursive=True)):
        sp = side_of(png)
        if not os.path.exists(sp):
            continue
        side = load(sp)
        if not side.get("uv") or side.get("rig", "humanoid") == "humanoid":
            continue
        name = side["rig"]
        R = rig(name)
        if R.get("derive") == "pose":
            continue  # a folk strip: Util/folk.py check holds it to its poses (its blue channel carries flags over the region)
        n += 1
        who = rel(png)
        img = Image.open(png).convert("RGBA")
        tw, th = side["texture"]
        regs = letters_of(name)
        rp = rest_px(name)
        texel_region = {uv: regs[ch] for ch, pts in rp.items() for uv in pts}
        for c in set(img.get_flattened_data() if hasattr(img, "get_flattened_data") else img.getdata()):
            if c[3] not in (0, 255):
                rep.err(who, "alpha %d" % c[3])
            elif c[3]:
                if c[0] >= tw or c[1] >= th:
                    rep.err(who, "uv (%d, %d) is off the %dx%d texture" % (c[0], c[1], tw, th))
                elif texel_region.get((c[0], c[1])) != c[2]:
                    rep.err(who, "uv (%d, %d) carries region %d, but its rest letter's is %s" % (c[0], c[1], c[2], texel_region.get((c[0], c[1]))))
        need = {a for s, r in R.get("anchored", {}).items() if r.get("anchor") for a in [r["anchor"]]}
        for k, fr in enumerate(side["frames"]):
            for a in need:
                if a not in fr:
                    rep.err(who, "frame %d (%s) has no %s anchor" % (k, fr["name"], a))
    return n


def check_piece(rep, png, side):
    """A piece (a texture layer for a slot, Assets/uv/pieces/<rig>/*): paints only its slot's texels, in declared tones."""
    name = side.get("rig", "humanoid")
    slot = side.get("slot")
    who = rel(png)
    if name not in names():
        rep.err(who, "rig %s is not in %s" % (name, RIGS))
        return
    if slot not in rig(name).get("slots", {}):
        rep.err(who, "slot %s is not one of %s's slots (%s)" % (slot, name, ", ".join(rig(name).get("slots", {}))))
        return
    img = Image.open(png).convert("RGBA")
    tw, th = rig(name)["texture"]
    if img.size != (tw, th):
        rep.err(who, "%s, not the %s texture's %dx%d" % (img.size, name, tw, th))
    ok = slot_texels(name, slot)
    stray = [(x, y) for y in range(img.height) for x in range(img.width) if img.getpixel((x, y))[3] and (x, y) not in ok]
    if stray:
        rep.err(who, "paints %d texels outside the %s slot's letters (%s), e.g. %s" % (len(stray), slot, "".join(sorted(slot_letters(name, slot))), stray[:4]))


def check_ridden(rep, png, side):
    """A part that rides a rig's anchor (a head, tail, horns): it has a joint. A humanoid's parts sit by the prefab canvases instead."""
    if side.get("rig", "humanoid") != "humanoid" and "joint" not in side:
        rep.err(rel(png), "no joint (the pixel that sits on its anchor)")


def cmd_show(a):
    R = rig(a.rig)
    print("%s (%s, faces %s), texture %dx%d" % (R["title"], R.get("kind", ""), R.get("facing", ""), R["texture"][0], R["texture"][1]))
    print("letters:", ", ".join("%s %s" % (k, v["part"]) for k, v in R["letters"].items()))
    print("piece slots, bottom to top:")
    for s in R.get("layers", []):
        v = R["slots"][s]
        print("  %-8s %s (letters %s)" % (s, v["title"], v["letters"]))
    print("anchored parts:")
    for s, v in R.get("anchored", {}).items():
        print("  %-8s %s" % (s, v.get("title", "")))
    if R.get("poses"):
        print("poses:", "; ".join("%s: %s" % (k, ", ".join(v)) for k, v in R["poses"].items()))
    bodies = R.get("bodies", {})
    if isinstance(bodies, dict):
        print("bodies:", "; ".join("%s %s" % (k, v or "(as drawn)") for k, v in bodies.items()))
        print("parameters:", "; ".join("%s: %s" % (k, v["doc"]) for k, v in R.get("params", {}).items()))
    if R.get("animations"):
        print("animations:", ", ".join(R["animations"]))
        print("plays:", ", ".join("%s -> %s" % kv for kv in R.get("plays", {}).items()))


def cmd_check(a):
    import parts
    rep = parts.Report()
    n = check(rep)
    for w in rep.warns:
        print("warn ", w)
    for e in rep.errors:
        print("ERROR", e)
    print("rig.py check: %d rigs, %d rig bases, %d errors" % (len(names()), n, len(rep.errors)))
    sys.exit(1 if rep.errors else 0)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)
    s = sub.add_parser("show")
    s.add_argument("rig")
    sub.add_parser("check")
    a = ap.parse_args()
    {"show": cmd_show, "check": cmd_check}[a.cmd](a)


if __name__ == "__main__":
    main()
