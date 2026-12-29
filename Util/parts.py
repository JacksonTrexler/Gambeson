#!/usr/bin/env python3
"""Gambeson sprite components (docs/sprite-components.md, .claude/skills/new-sprite-part): stub a part at the right
canvas, hold every part to the spec, write the tables the Godot side reads (Assets/parts/*.json), preview a figure.

  python3 Util/parts.py new <slot> <name> [--body medium] [--class blade] [--material skin:tan ...] [--dir Assets/parts/<slot>]
  python3 Util/parts.py check [png|dir ...] [--strict]   # every part, the tables and the ramps; errors fail, warnings print
  python3 Util/parts.py adopt <png...> --slot S [--class C] [--title T]   # a sidecar and .tres for art that exists (cut art)
  python3 Util/parts.py rig                               # rewrite Assets/parts/bodies.json from the seam deltas
  python3 Util/parts.py derive <medium part.png...> --body stout lanky [--dir D]   # the seam derivation of a medium torso, arm or leg as that body's part
  python3 Util/parts.py bodies <doll.tres> <out.png> [--scale 8]   # the figure on every body type (seams at compose time), feet on the ground row
  python3 Util/parts.py ramp <material> <name> (--colours #a #b ... | --from material:name --hue H [--sat S] [--val V])
  python3 Util/parts.py preview <doll.tres> [out.png] [--scale 6]   # every animation of a prefab figure on one sheet (Godot, headless)
  python3 Util/parts.py anims <doll.tres> <sheet.png> [--gifs dir] [--scale 4]   # a labelled row per animation and a GIF each; fails on a frame past the cell

A body variant must equal the seam derivation of its medium sibling unless its sidecar says `retouched` (check).
A part is <slot>/<name>-<body>[-<pose>][-ai].png, a sidecar <same>.json (title, ai, slot, body, materials as
material -> tones dark to light, hands, seams, covers, class) and a SpritePart <same>.tres to pick in the Inspector.
Every pixel is a tone (within spec.json tolerance) of a declared material; the tables are in Assets/parts/. AI-made
art has "-ai" in its file name, `ai: true` in its sidecar and " ??" after its title until a person reviews it.
Plain python3 plus PIL.
"""
import argparse, colorsys, glob, json, os, re, subprocess, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from tres import ROOT, die, import_project, rel
from PIL import Image

TABLES = "Assets/parts"
SAMPLE_DIRS = ["Assets/parts-sample", "Assets/parts"]
REVIEW = " ??"
ORIENTS = ["e", "ene", "ne", "nne", "n", "nnw", "nw", "wnw", "w", "wsw", "sw", "ssw", "s", "sse", "se", "ese"]
OPS = [[], ["h"], ["v"], ["rot"], ["t"], ["t", "h"], ["t", "v"], ["t", "rot"]]  # how a weapon's other orientations come from its rest (the same as PartOps.orient)
POSES = ["down", "up", "out", "fwd"]
LIMBS = {"arm_l": "arm", "arm_r": "arm", "leg_l": "leg", "leg_r": "leg"}


def table(name, must=True):
    p = os.path.join(ROOT, TABLES, name + ".json")
    if not os.path.exists(p):
        if must:
            die("%s is missing: python3 Util/parts.py rig / ramp writes it" % rel(p))
        return {}
    with open(p) as f:
        return json.load(f)


def save_table(name, data):
    p = os.path.join(ROOT, TABLES, name + ".json")
    os.makedirs(os.path.dirname(p), exist_ok=True)
    with open(p, "w") as f:
        json.dump(data, f, indent=1)
        f.write("\n")
    print("wrote", rel(p))


def hexc(c):
    return "#%02x%02x%02x" % tuple(c[:3])


def rgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def value(c):
    return colorsys.rgb_to_hsv(*[v / 255 for v in c[:3]])[2]


SEAM_ROWS, SEAM_COLS = ("knee", "y"), ("xl", "xr")  # sidecar seam keys: a row index (y) or a column index (x) on the part's canvas


def at_diagonal(opaque, at, column=False):
    """True if a seam line at row (or column) `at` sits on a diagonal edge: a run's end steps the same 1 px per row
    on both sides of the line, so repeating the line would bend it. Rows and columns are the same test, transposed."""
    pts = {(y, x) if column else (x, y) for x, y in opaque}  # (along, across): `across` is the line index being repeated

    def ends(r):
        merged = []
        for a in sorted(a for a, b in pts if b == r):
            if merged and a == merged[-1][1] + 1:
                merged[-1][1] = a
            else:
                merged.append([a, a])
        return merged

    above, here, below = ends(at - 1), ends(at), ends(at + 1)
    if not (len(above) == len(here) == len(below)):
        return False
    for i in range(len(here)):
        for edge in (0, 1):
            d1, d2 = here[i][edge] - above[i][edge], below[i][edge] - here[i][edge]
            if d1 == d2 and abs(d1) == 1:
                return True
    return False


# ---- the body table ----
def cmd_rig(a):
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    import parts_sample as ps
    bodies = {}
    for b, d in ps.DELTA.items():
        r = {k: list(v) for k, v in ps.rig(b).items()}
        r["foot_l"] = [r["hip_l"][0] - 3, -2]  # where the boots' canvas starts: the bottom three rows of the leg
        r["foot_r"] = [r["hip_r"][0] - 2, -2]
        small = d["head"] == "small"
        was = table("bodies", False).get("bodies", {}).get(b, {})  # its parameters and tags are data (Util/body.py set), kept as they are
        bodies[b] = {"cell": ps.CELL[b], "params": was.get("params", {}), "rig": r,
                     "eyes": {"at": [[2, 4], [5, 4]] if small else [[2, 5], [5, 5]], "h": 1 if small else 2}}
        if was.get("tags"):
            bodies[b]["tags"] = was["tags"]
    slots = {  # canvas (medium) and where its top-left lies: a rig point plus an offset
        "back": {"size": [16, 16], "attach": "neck", "offset": [-8, -4]},
        "head": {"size": [8, 8], "attach": "neck", "offset": [-4, -8]},
        "hair": {"size": [12, 12], "attach": "neck", "offset": [-6, -10]},
        "helmet": {"size": [12, 12], "attach": "neck", "offset": [-6, -10]},
        "torso": {"size": [12, 10], "attach": "neck", "offset": [-6, 0]},
        "arm_l": {"size": [5, 8], "attach": "shoulder_l", "offset": [-4, 0], "pivot": [4, 0]},
        "arm_r": {"size": [5, 8], "attach": "shoulder_r", "offset": [0, 0], "pivot": [0, 0]},
        "leg_l": {"size": [6, 8], "attach": "hip_l", "offset": [-3, -1]},
        "leg_r": {"size": [6, 8], "attach": "hip_r", "offset": [-2, -1]},
        "boots": {"size": [6, 3], "attach": "foot_l", "offset": [0, 0], "attach_r": "foot_r"},
        "gloves": {"size": [3, 3], "attach": "hand", "offset": [-1, -1]},
        "weapon": {"size": [24, 24], "attach": "hand", "offset": [-12, -12]},
        "offhand": {"size": [24, 24], "attach": "hand", "offset": [-12, -12]},
        "fx": {"size": [32, 32], "attach": "origin", "offset": [-16, -30]},
    }
    seams = {  # where a part's rows and columns repeat or drop to make another body (canvas coordinates of the medium part): section 5
        "torso": {"h": 4, "wl": 3, "wr": 8}, "leg_l": {"h": 3}, "leg_r": {"h": 3}, "arm_l": {"h": 3, "w": 2}, "arm_r": {"h": 3, "w": 1}}
    save_table("bodies", {"origin": "cell (w/2, h-2)", "ai": True, "bodies": bodies, "slots": slots, "seams": seams})


# ---- ramps ----
def cmd_ramp(a):
    t = table("ramps", must=False) or {"ai": True, "materials": {}}
    mats = t["materials"]
    if a.colours:
        tones = [rgb(c) for c in a.colours]
    else:
        m, n = a.source.split(":")
        base = [rgb(c) for c in mats[m][n]]
        tones = retint(base, a.hue, a.sat, a.val)
    if not 1 <= len(tones) <= 4:
        die("a ramp has 1 to 4 tones")
    mats.setdefault(a.material, {})[a.name] = [hexc(c) for c in tones]
    save_table("ramps", t)


def retint(ramp, hue, sat_scale=1.0, val_scale=1.0, shift_deg=8):
    """Same tone count and value steps, the hue moved; shadows lean a little cool and lights warm (Util/parts_sample.py)."""
    n, out = len(ramp), []
    for i, c in enumerate(ramp):
        h, s, v = colorsys.rgb_to_hsv(*[x / 255 for x in c[:3]])
        lean = (i - (n - 1) / 2) / max(1, (n - 1) / 2)
        r, g, b = colorsys.hsv_to_rgb(((hue - lean * shift_deg) % 360) / 360, min(1, s * sat_scale), min(1, v * val_scale))
        out.append((round(r * 255), round(g * 255), round(b * 255)))
    return out


# ---- sidecars ----
def sidecar_path(png):
    return os.path.splitext(png)[0] + ".json"


def parts_in(paths):
    out = []
    for p in paths or SAMPLE_DIRS:
        p = p if os.path.isabs(p) else os.path.join(ROOT, p)
        if os.path.isdir(p):
            out += sorted(f for f in glob.glob(os.path.join(p, "**", "*.png"), recursive=True))
        else:
            out.append(p)
    return [f for f in out if os.path.exists(sidecar_path(f))]


def load_sidecar(png):
    with open(sidecar_path(png)) as f:
        return json.load(f)


def write_tres(png, side):
    path = os.path.splitext(png)[0] + ".tres"
    res = "res://" + rel(png)
    text = ('[gd_resource type="Resource" script_class="SpritePart" format=3]\n\n'
            '[ext_resource type="Script" path="res://addons/paperdoll/sprite_part.gd" id="1_part"]\n'
            '[ext_resource type="Texture2D" path="%s" id="2_tex"]\n\n[resource]\nscript = ExtResource("1_part")\n'
            'slot = &"%s"\ntexture = ExtResource("2_tex")\ntitle = "%s"\nai = %s\n') % (
        res, side["slot"], side["title"].replace('"', "'"), "true" if side.get("ai") else "false")
    with open(path, "w") as f:
        f.write(text)
    return path


def title_of(name, ai):
    words = [w for w in name.replace("_", " ").split("-") if w not in ("ai", "medium", "small", "stout", "lanky", "large")]
    return " ".join(words) + (REVIEW if ai else "")


def hand_of(img):
    """A stub hand point for an arm: the middle of its second-to-last row (the 2x2 lump's top). Hand-edit the sidecar to move it."""
    rows = sorted({y for y in range(img.height) for x in range(img.width) if img.getpixel((x, y))[3]})
    if len(rows) < 2:
        return [2, 5]
    y = rows[-2]
    xs = [x for x in range(img.width) if img.getpixel((x, y))[3]]
    return [int(sum(xs) / len(xs) + 0.5), y]


def body_delta(body):
    """A body's seam deltas for prefab parts, projected from its parameters (Util/body.py delta)."""
    import body as bodyp
    return bodyp.delta(body)


def expected_size(slot, body, bodies):
    s = bodies["slots"][slot]["size"]
    d = body_delta(body)
    w, h = s
    if slot == "torso":
        w, h = w + d["torso_w"], h + d["torso_h"]
    elif slot in ("leg_l", "leg_r"):
        w, h = w + d["limb_w"], h + d["leg_h"]
    elif slot in ("arm_l", "arm_r"):
        w, h = w + d["limb_w"], h + d["arm_h"]
    return w, h


# material guess for cut art, by hue (the rules the sample was cut with, Util/parts_sample.py): skin, hair, metal, green or
# tan cloth, brown leather, anything else trim; pure black is an eye or a slit
def guess_material(c):
    h, s, v = colorsys.rgb_to_hsv(*[x / 255 for x in c[:3]])
    deg = h * 360
    if max(c[:3]) <= 8:
        return "eye"
    if 20 <= deg <= 36 and s < 0.31 and v > 0.34:
        return "skin"
    if (deg < 10 or deg > 350) and s < 0.3 and v > 0.5:
        return "hair"
    if s < 0.17 and (deg >= 200 or s < 0.05):
        return "metal"
    if 70 <= deg <= 110 or (34 <= deg <= 42 and s < 0.45 and v < 0.3):
        return "cloth"
    if 20 <= deg <= 50:
        return "leather"
    return "trim"


def merge_tones(colours, tol):
    """Near-duplicate colours (brush noise) merge into one tone, dark to light: a group is what lies within tol of its first."""
    groups = []
    for c in sorted(colours, key=lambda c: (sum(c), c)):
        if groups and max(abs(a - b) for a, b in zip(c, groups[-1][0])) <= tol:
            groups[-1].append(c)
        else:
            groups.append([c])
    return [max(g, key=lambda c: colours[c]) for g in groups], {c: i for i, g in enumerate(groups) for c in g}


def nearest_d(c, tones):
    return min((max(abs(x - y) for x, y in zip(c, rgb(t))) for ts in tones.values() for t in ts if t), default=0)


def cmd_adopt(a):
    spec = table("spec")
    a.ramp_of = dict(r.split(":") for r in a.ramp or [])
    for p in a.pngs:
        png = p if os.path.isabs(p) else os.path.join(ROOT, p)
        img = Image.open(png).convert("RGBA")
        count = {}
        for y in range(img.height):
            for x in range(img.width):
                c = img.getpixel((x, y))
                if c[3]:
                    count[c[:3]] = count.get(c[:3], 0) + 1
        by = {}
        for c in count:
            m = guess_material(c)
            if m == "eye" and a.slot not in ("head", "helmet"):
                m = "trim"
            by.setdefault(m, {})[c] = count[c]
        if a.slot == "head" and "eye" not in by and count:  # the face's eyes are its darkest pixels
            dk = min(count, key=sum)
            by.setdefault("eye", {})[dk] = by[guess_material(dk)].pop(dk)
        ramps = table("ramps")["materials"]
        mats = {}
        for m, cols in by.items():
            if not cols:
                continue
            if m in a.ramp_of:  # tones sit at their place in the named ramp, so a part holding only its light tones recolors right
                ref = [rgb(t) for t in ramps[m][a.ramp_of[m]]]
                near = {min(range(len(ref)), key=lambda i: max(abs(x - y) for x, y in zip(c, ref[i]))) for c in cols}
                mats[m] = [hexc(ref[i]) if i in near else None for i in range(len(ref))]
            else:
                mats[m] = [hexc(c) for c in merge_tones(cols, a.merge)[0]]
        worst = max((nearest_d(c, mats) for c in count), default=0)
        name = os.path.splitext(os.path.basename(png))[0]
        side = {"title": a.title or title_of(name, True), "ai": True, "slot": a.slot, "body": a.body, "materials": mats}
        if worst > spec["tolerance"]:
            side["tolerance"] = worst  # cut art keeps its brush noise: a pixel this far from its tone still counts as it
        if a.cls:
            side["class"] = a.cls
        if a.slot in ("arm_l", "arm_r"):
            side["hands"] = {"down": hand_of(img)}
        if a.slot in ("leg_l", "leg_r"):
            side["seams"] = {"knee": 3}
        if a.slot == "helmet":
            side["covers"] = a.covers
        with open(sidecar_path(png), "w") as f:
            json.dump(side, f, indent=1)
            f.write("\n")
        if a.derived:
            side["derived"] = a.derived  # an orientation the runtime also makes from the rest drawing: kept to prove it does
            with open(sidecar_path(png), "w") as f:
                json.dump(side, f, indent=1)
                f.write("\n")
        else:
            write_tres(png, side)
        print("adopted", rel(png), {m: len(t) for m, t in mats.items()})


# ---- new ----
def cmd_new(a):
    spec, bodies, wc = table("spec"), table("bodies"), table("weapons")
    if a.slot not in bodies["slots"]:
        die("slot is one of %s" % ", ".join(bodies["slots"]))
    if a.body not in bodies["bodies"]:
        die("body is one of %s" % ", ".join(bodies["bodies"]))
    ramps = table("ramps")["materials"]
    mats = {}
    for m in a.material or []:
        mat, nm = m.split(":")
        if nm not in ramps.get(mat, {}):
            die("no ramp %s in ramps.json (python3 Util/parts.py ramp)" % m)
        mats[mat] = ramps[mat][nm]
    size = list(expected_size(a.slot, a.body, bodies)) if a.slot not in ("gloves", "weapon", "offhand", "fx", "back", "boots") else bodies["slots"][a.slot]["size"]
    img = Image.new("RGBA", tuple(size), (0, 0, 0, 0))
    px = img.load()
    mark = rgb(spec["markers"]["anchor"]) + (255,)
    side = {"title": "", "ai": True, "slot": a.slot, "body": a.body, "materials": mats}
    if a.slot == "head":
        eyes = bodies["bodies"][a.body]["eyes"]
        ec = rgb(table("ramps")["materials"]["eye"][a.eye][0]) + (255,)
        for x, y in eyes["at"]:
            for k in range(eyes["h"]):
                px[x, y + k] = ec
        side["materials"]["eye"] = [table("ramps")["materials"]["eye"][a.eye][0]]
        px[size[0] // 2, size[1] - 1] = mark  # the neck
    elif a.slot in ("weapon", "offhand"):
        cls = a.cls or "blade"
        if cls not in wc["classes"]:
            die("class is one of %s" % ", ".join(wc["classes"]))
        side["class"] = cls
        g = wc["grip"]
        px[g[0], g[1]] = mark  # the grip sits on the hand point
        lo, hi = wc["classes"][cls]["length"]
        tick = rgb(spec["markers"]["length"]) + (255,)
        for n in (lo, hi):  # the class's length band: the tip belongs between these rows
            if n and 0 <= g[1] - n < size[1]:
                px[g[0], g[1] - n] = tick
    elif a.slot in ("arm_l", "arm_r"):
        pv = bodies["slots"][a.slot]["pivot"]
        px[pv[0], pv[1]] = mark  # the shoulder
        side["hands"] = {"down": [2, 5]}
    elif a.slot in ("leg_l", "leg_r"):
        px[size[0] // 2, 0] = mark  # the hip
        side["seams"] = {"knee": 3}
    elif a.slot == "torso":
        px[size[0] // 2, 0] = mark  # the neck
        side["seams"] = {"y": 4, "xl": 3, "xr": 8}
    elif a.slot in ("hair", "helmet"):
        px[size[0] // 2, size[1] - 3] = mark  # the neck, two rows under the canvas
        if a.slot == "helmet":
            side["covers"] = a.covers
    d = a.dir or os.path.join(TABLES, a.slot)
    name = "%s-%s-ai" % (a.name, a.body) if a.slot not in ("weapon", "offhand") else "%s-%s-ai" % (a.name, wc["classes"][side["class"]]["rest"])
    png = os.path.join(ROOT, d, name + ".png")
    if os.path.exists(png):
        die("%s exists" % rel(png))
    os.makedirs(os.path.dirname(png), exist_ok=True)
    img.save(png)
    side["title"] = title_of(a.name, True)
    with open(sidecar_path(png), "w") as f:
        json.dump(side, f, indent=1)
        f.write("\n")
    write_tres(png, side)
    print("stubbed", rel(png), "%dx%d" % tuple(size), "- anchors marked in magenta (and length ticks in cyan); draw, clear the markers, then check")
    for m, t in side["materials"].items():
        print("  %s: %s" % (m, " ".join(x or "-" for x in t)))
    import_project()


# ---- check ----
class Report:
    def __init__(self):
        self.errors, self.warns = [], []

    def err(self, who, msg):
        self.errors.append("%s: %s" % (who, msg))

    def warn(self, who, msg):
        self.warns.append("%s: %s" % (who, msg))


# ---- sprite tags (section 11): composable and inherited, like Scripts/Tags.gd PARENT ----
def sprite_tags(tags):
    """A sprite's tags and every parent's, own first then parents breadth-first (Assets/parts/sprite_tags.json)."""
    known = table("sprite_tags")["tags"]
    out, todo = [], list(tags or [])
    while todo:
        t = todo.pop(0)
        if t not in out:
            out.append(t)
            todo += known.get(t, {}).get("parents", [])
    return out


def rule_weight(tags, rule):
    """How hard a rule bites a sprite with these tags: the product of each resolved tag's weight for it (its own key, else "*",
    else 1). 0 exempts (formal), above 1 is stricter (messy)."""
    known = table("sprite_tags")["tags"]
    w = 1.0
    for t in sprite_tags(tags):
        r = known.get(t, {}).get("rules", {})
        w *= r.get(rule, r.get("*", 1.0))
    return w


def tag_default(tags, key):
    """A default the first resolved tag that names it gives (monster: eyes)."""
    known = table("sprite_tags")["tags"]
    for t in sprite_tags(tags):
        if key in known.get(t, {}):
            return known[t][key]
    return None


SHOULDER_FLAT = 4  # px: a shoulder line flat this long fails (section 11), divided by the rule's weight


def shoulder_run(opaque):
    """The longest flat stretch of the shoulder line: the silhouette's top edge, column by column, with the neck's columns skipped
    (a UV base's top row when it is narrower than the next, else the middle 4 of a torso's top row, where the neck stands)."""
    top = {}
    for x, y in opaque:
        top[x] = min(y, top.get(x, y))
    if not top:
        return 0
    y0 = min(top.values())
    row0 = sorted(x for x, y in opaque if y == y0)
    row1 = [x for x, y in opaque if y == y0 + 1]
    if len(row0) < len(row1):
        neck = set(row0)
    else:
        c = (row0[0] + row0[-1] + 1) // 2
        neck = set(range(c - 2, c + 2))
    best, run, last = 0, 0, None
    for x in sorted(top):
        if x in neck:
            continue
        joined = last is not None and all(k in neck for k in range(last[0] + 1, x))
        run = run + 1 if joined and top[x] == last[1] else 1
        best, last = max(best, run), (x, top[x])
    return best


def check_shoulders(rep, who, opaque, tags, body=None, override=None):
    """Section 11 as the user set it (2026-12-16/17), read from the body parameters (section 12; Util/body.py compose of the body, its tags
    and an override): a flat shoulder run of limit.shoulder_flat_cap px or more (times the rule's tag weight) is an error; with no cap (null)
    limit.shoulder_flat_warn only warns. masculine and heavy (stout, large) set the cap. A cap, never a requirement: a soft shoulder passes."""
    import body as bodyp
    P = bodyp.compose(body or "medium", tags, override)
    tags = list(tags or []) + table("bodies")["bodies"].get(body or "", {}).get("tags", [])
    w = rule_weight(tags, "soft_shoulders")
    n = shoulder_run(opaque)
    cap, soft = P.get("limit.shoulder_flat_cap"), P.get("limit.shoulder_flat_warn")
    if not w:
        return
    if cap is not None and n * w >= cap:
        rep.err(who, "shoulder flat run = %d px (x%.3g weight), limit.shoulder_flat_cap = %d: soften (body.py set <layer> shoulder_slope 1) or tag it formal" % (n, w, cap))
    elif cap is None and soft is not None and n * w >= soft:
        rep.warn(who, "shoulder flat run = %d px (x%.3g weight), limit.shoulder_flat_warn = %d (no cap on this body: a warning; soften: shoulder_drop / shoulder_slope)" % (n, w, soft))


def nearest(c, tones, tol):
    """The (material, tone) a colour is a tone of, within tol; None when off every ramp."""
    best = None
    for m, ts in tones.items():
        for i, t in enumerate(ts):
            if not t:
                continue
            d = max(abs(a - b) for a, b in zip(c, rgb(t)))
            if d <= tol and (best is None or d < best[0]):
                best = (d, m, i)
    return best[1:] if best else None


def check_part(png, rep, spec, bodies, wc, colours):
    who = rel(png)
    base = os.path.splitext(os.path.basename(png))[0]
    side = load_sidecar(png)
    if "?" in base:
        rep.err(who, "a file name has no ? (Windows)")
    if base.endswith("-ai") != bool(side.get("ai")):
        rep.err(who, "-ai in the file name iff ai in the sidecar")
    if side.get("ai") and not side.get("title", "").endswith("??"):
        rep.err(who, "an AI's title ends with ' ??'")
    if not side.get("derived") and not side.get("pose") and not os.path.exists(os.path.splitext(png)[0] + ".tres"):
        rep.err(who, "no .tres: python3 Util/parts.py adopt")
    slot, body = side.get("slot"), side.get("body", "medium")
    if slot not in bodies["slots"] or body not in bodies["bodies"]:
        return rep.err(who, "slot or body unknown")
    img = Image.open(png).convert("RGBA")
    want = tuple(wc["canvas"]) if slot in ("weapon", "offhand") else expected_size(slot, body, bodies)
    if slot in ("weapon", "offhand") and list(img.size) in wc["classes"].get(side.get("class"), {}).get("canvases", []):
        want = img.size  # a class that allows more than one canvas (a built staff's taller one)
    if img.size != tuple(want):
        rep.err(who, "canvas %dx%d, the %s %s is %dx%d" % (*img.size, body, slot, *want))
    check_derivation(png, side, rep, bodies)
    px = img.load()
    mats = side.get("materials", {})
    if side.get("tolerance", 0) > spec["tolerance"]:
        rep.warn(who, "tolerance %d: its pixels sit up to that far from a tone (cut art; drawn parts keep to %d)" % (side["tolerance"], spec["tolerance"]))
    if len(mats) > spec["max_materials"]:
        rep.err(who, "%d materials, at most %d" % (len(mats), spec["max_materials"]))
    ntones = sum(1 for t in mats.values() for x in t if x)
    if ntones > spec["max_colours_part"]:
        rep.err(who, "%d colours declared, at most %d" % (ntones, spec["max_colours_part"]))
    marks = {rgb(v) for v in spec["markers"].values()}
    used, count, opaque, dark = {}, 0, [], []
    eye_m = spec["eye_material"]
    for y in range(img.height):
        for x in range(img.width):
            c = px[x, y]
            if c[3] not in (0, 255):
                rep.err(who, "alpha %d at (%d,%d): 0 or 255 only" % (c[3], x, y))
            if not c[3]:
                continue
            count += 1
            opaque.append((x, y))
            if c[:3] in marks:
                rep.err(who, "an anchor or length marker is left at (%d,%d)" % (x, y))
                continue
            hit = nearest(c[:3], mats, side.get("tolerance", spec["tolerance"]))
            if not hit:
                rep.err(who, "colour %s at (%d,%d) is no tone of its materials" % (hexc(c), x, y))
                continue
            used[hit] = used.get(hit, 0) + 1
            if max(c[:3]) <= 8 and hit[0] != eye_m:
                rep.err(who, "pure black at (%d,%d) only in eyes and slits (the eye material)" % (x, y))
            if hit[0] == eye_m:
                dark.append((x, y))
    colours[base] = set(rgb(t) for ts in mats.values() for t in ts if t)
    # tone steps and shares (warnings: the user's own sample breaks the step rule)
    for m, ts in mats.items():
        vs = [value(rgb(t)) for t in ts if t]
        for a_, b_ in zip(vs, vs[1:]):
            if not spec["tone_step"][0] - 1e-9 <= b_ - a_ <= spec["tone_step"][1] + 1e-9:
                rep.warn(who, "%s tones step dV %.2f (want %.2f to %.2f)" % (m, b_ - a_, *spec["tone_step"]))
        if vs and vs[-1] - vs[0] > spec["ramp_span"] + 1e-9:
            rep.warn(who, "%s spans %.2f V (at most %.2f)" % (m, vs[-1] - vs[0], spec["ramp_span"]))
        n = sum(v for (mm, _), v in used.items() if mm == m)
        if len(ts) == 4 and ts[0] and n and used.get((m, 0), 0) / n > spec["deep_share"]:
            rep.warn(who, "%s deep tone covers %d%% (at most %d%%)" % (m, 100 * used.get((m, 0), 0) / n, 100 * spec["deep_share"]))
    # lone pixels
    lone = [(x, y) for x, y in opaque if not any((x + dx, y + dy) in set(opaque) for dx in (-1, 0, 1) for dy in (-1, 0, 1) if (dx, dy) != (0, 0))]
    if len(lone) > spec["max_lone_pixels"] and slot not in ("fx",):
        rep.warn(who, "%d lone pixels (at most %d)" % (len(lone), spec["max_lone_pixels"]))
    if slot == "head" and count:
        eyes = bodies["bodies"][body]["eyes"]
        want_px = {(x, y + k) for x, y in eyes["at"] for k in range(eyes["h"])}
        if set(dark) != want_px:
            rep.err(who, "eyes at %s, want %s (%d tall)" % (sorted(dark), sorted(want_px), eyes["h"]))
        import body as bodyp
        gap = bodyp.compose(body, side.get("tags", [])).get("limit.eye_gap")
        cols = sorted({x for x, _ in dark})
        starts = [c for i, c in enumerate(cols) if i == 0 or cols[i - 1] != c - 1]  # each eye's left column
        if gap is not None and len(starts) == 2 and starts[1] - starts[0] != gap:
            rep.err(who, "eye gap = %d px (eyes at x %d and %d), limit.eye_gap = %d" % (starts[1] - starts[0], starts[0], starts[1], gap))
    for t in side.get("tags", []):
        if t not in table("sprite_tags")["tags"]:
            rep.err(who, "tag %s is not in sprite_tags.json" % t)
    if slot == "torso" and not side.get("pose"):
        check_shoulders(rep, who, opaque, side.get("tags", []), body, side.get("params"))
    if slot in ("weapon", "offhand"):
        cls = side.get("class")
        if cls not in wc["classes"]:
            rep.err(who, "class %s unknown" % cls)
        else:
            g = wc["grip"]
            if px[g[0], g[1]][3] != 255:
                rep.err(who, "the grip pixel %s is empty" % g)
            lo, hi = wc["classes"][cls]["length"]
            xs, ys = [x for x, _ in opaque], [y for _, y in opaque]
            if opaque:
                ln = max(max(xs) - min(xs), max(ys) - min(ys)) + 1
                if hi and not lo <= ln <= hi:
                    rep.warn(who, "%s length %d, the class is %d to %d" % (cls, ln, lo, hi))
    if slot in ("arm_l", "arm_r"):
        for p, h in side.get("hands", {}).items():
            if p not in POSES or not (0 <= h[0] < img.width and 0 <= h[1] < img.height):
                rep.err(who, "hand %s %s is off the canvas or an unknown pose" % (p, h))
        if "down" not in side.get("hands", {}):
            rep.err(who, "an arm needs its hand point for the down pose")
    if slot in ("leg_l", "leg_r") and "knee" not in side.get("seams", {}):
        rep.err(who, "a leg needs its knee seam (lift removes rows there)")
    for k, at in side.get("seams", {}).items():
        if k in SEAM_ROWS or k in SEAM_COLS:
            if at_diagonal(opaque, at, k in SEAM_COLS):
                rep.err(who, "seam %s %d cuts through a diagonal edge (repeating it makes a kink): move the seam to a straight run" % (k, at))
    if slot == "helmet" and side.get("covers") not in ("none", "hair", "full"):
        rep.err(who, "a helmet says what it covers: none, hair or full")
    check_drawn_poses(png, side, rep, wc)


def check_drawn_poses(png, side, rep, wc):
    """A part's drawn poses (its .tres `poses`): each names a pose PNG beside it; a weapon has every orientation its class draws
    (weapons.json `drawn`: blade "ne", which no flip of the rest makes)."""
    tres = os.path.splitext(png)[0] + ".tres"
    if side.get("pose") or side.get("derived") or not os.path.exists(tres):
        return
    text = open(tres).read()
    poses = dict(re.findall(r'&"([a-z_-]+)": ExtResource\("([^"]+)"\)', text))
    paths = dict(re.findall(r'path="res://([^"]+)" id="([^"]+)"', text))
    paths = {i: p for p, i in paths.items()}
    for name, rid in poses.items():
        if not os.path.exists(os.path.join(ROOT, paths.get(rid, ""))):
            rep.err(rel(png), "pose %s names no PNG" % name)
    if side.get("slot") in ("weapon", "offhand"):
        wcl = wc["classes"].get(side.get("class"), {})
        for o in wcl.get("drawn", []):
            if o not in poses and not (wcl.get("drawn_optional") and not poses):
                rep.err(rel(png), "a %s draws %s too (weapons.json drawn): draw <name>-%s-ai.png, sidecar pose %s, and add it to the .tres poses" % (side.get("class"), o, o, o))


def check_tables(rep, bodies, wc, spec):
    ramps = table("ramps")["materials"]
    for m, rs in ramps.items():
        for n, ts in rs.items():
            if not 1 <= len(ts) <= 4:
                rep.err("ramps.json", "%s:%s has %d tones (1 to 4)" % (m, n, len(ts)))
            if "?" in n:
                rep.err("ramps.json", "a ramp id has no ? (%s)" % n)
    for n, st in table("styles", must=False).get("styles", {}).items():
        for m, r in st.items():
            if r not in ramps.get(m, {}):
                rep.err("styles.json", "style %s names ramp %s:%s, which ramps.json lacks" % (n, m, r))
    import parts_sample as ps
    for b, d in bodies["bodies"].items():
        want = ps.rig(b)
        for k, v in want.items():
            if tuple(d["rig"][k]) != tuple(v):
                rep.err("bodies.json", "%s %s is %s, the seam deltas give %s (python3 Util/parts.py rig)" % (b, k, d["rig"][k], v))
    anims = table("anims")["animations"]
    for n, an in anims.items():
        if "like" in an:
            if an["like"] not in anims:
                rep.err("anims.json", "%s is like %s: no such animation" % (n, an["like"]))
            continue
        for i, f in enumerate(an["frames"]):
            for k, v in f.items():
                where = "anims.json %s[%d] %s" % (n, i, k)
                if k == "torso" or (k == "head" and isinstance(v, list)):
                    continue
                if k == "head":
                    check_head_frame(rep, where, v)
                    continue
                if k in ("arm_l", "arm_r") and v.get("pose", "down") not in POSES:
                    rep.err(where, "unknown pose %s" % v["pose"])
                elif k == "weapon":
                    if v.get("orient", "nne") not in ORIENTS:
                        rep.err(where, "unknown orientation %s" % v.get("orient"))
                    if v.get("z", "over") not in ("over", "under"):
                        rep.err(where, "z is over or under")
                elif k not in ("leg_l", "leg_r", "arm_l", "arm_r"):
                    rep.err(where, "unknown key")
    for c, d in wc["classes"].items():
        if "attack." + d["attack"] not in anims:
            rep.err("weapons.json", "%s: no animation attack.%s" % (c, d["attack"]))
        if d["rest"] not in ORIENTS:
            rep.err("weapons.json", "%s rests at %s" % (c, d["rest"]))


# ---- body variants: the seam derivation of a medium part (the same as PartOps.fit; docs/sprite-components.md section 5) ----
FIT = ("torso", "leg_l", "leg_r", "arm_l", "arm_r")


def seam_px(px, axis, at, n, away):
    """|n| lines repeated (n > 0) or removed (n < 0) at line `at`; the lines on the `away` side move by away * n."""
    out = {}
    ix = 0 if axis == "x" else 1
    for k, c in px.items():
        rel = (k[ix] - at) * away
        if rel < 0:
            out[k] = c
        elif n >= 0 or rel >= -n:
            out[(k[0] + away * n, k[1]) if axis == "x" else (k[0], k[1] + away * n)] = c
    for k, c in px.items():
        if k[ix] == at:
            for i in range(max(0, n)):
                out[(at + away * i, k[1]) if axis == "x" else (k[0], at + away * i)] = c
    return out


def derive_px(px, slot, d, seams):
    """A medium part's pixels {(x, y): colour} on another body: PartOps.fit's result, then placed on the variant's own canvas (x moved by what
    grew on the left). A slot a body doesn't reshape comes back as it is."""
    if slot not in FIT or not px:
        return px
    tw = d["torso_w"]
    wl = tw // 2
    wr = tw - wl
    lw = d["limb_w"]
    left = 0
    if slot == "torso":
        px = seam_px(px, "y", seams.get("h", 4), d["torso_h"], -1)
        px = seam_px(px, "x", seams.get("wl", 3), wl, -1)
        px = seam_px(px, "x", seams.get("wr", 8), wr, 1)
        px = {(x, y + d["torso_h"]): c for (x, y), c in px.items()}
        left = wl
    elif slot in ("leg_l", "leg_r"):
        px = seam_px(px, "y", seams.get("h", 3), d["leg_h"], -1)
        if lw:
            xs = [x for x, _ in px]
            px = seam_px(px, "x", (min(xs) + max(xs)) // 2, lw, -1 if slot == "leg_l" else 1)
        px = {(x, y + d["leg_h"]): c for (x, y), c in px.items()}
        left = lw if slot == "leg_l" else 0
    else:
        px = seam_px(px, "y", seams.get("h", 3), d["arm_h"], 1)
        if lw:
            px = seam_px(px, "x", seams.get("w", 2), lw, -1 if slot == "arm_l" else 1)
        left = lw if slot == "arm_l" else 0
    return {(x + left, y): c for (x, y), c in px.items()}


def derive_img(img, slot, d, seams, size):
    px = img.load()
    src = {(x, y): px[x, y] for y in range(img.height) for x in range(img.width) if px[x, y][3]}
    out = Image.new("RGBA", size, (0, 0, 0, 0))
    lost = 0
    for (x, y), c in derive_px(src, slot, d, seams).items():
        if 0 <= x < size[0] and 0 <= y < size[1]:
            out.putpixel((x, y), c)
        else:
            lost += 1
    return out, lost


def seams_for(slot, side, bodies):
    s = dict(bodies.get("seams", {}).get(slot, {}))
    if "knee" in side.get("seams", {}):
        s["h"] = side["seams"]["knee"]
    return s


def medium_of(png, body):
    return png.replace("-%s" % body, "-medium", 1) if "-%s" % body in os.path.basename(png) else None


def check_derivation(png, side, rep, bodies):
    """A body variant equals the seam derivation of its medium sibling, unless its sidecar says `retouched` (hand-made on purpose)."""
    who = rel(png)
    slot, body = side.get("slot"), side.get("body", "medium")
    if body == "medium" or slot not in FIT or side.get("retouched"):
        return
    base = medium_of(png, body)
    if not base or not os.path.exists(base):
        return rep.warn(who, "no medium sibling to derive from (name it -%s- as the medium part is)" % body)
    mside = load_sidecar(base)
    size = expected_size(slot, body, bodies)
    want, lost = derive_img(Image.open(base).convert("RGBA"), slot, body_delta(body), seams_for(slot, mside, bodies), size)
    got = Image.open(png).convert("RGBA")
    if got.size != tuple(size):
        return  # the canvas check says so
    diff = sum(1 for a_, b_ in zip(want.getdata(), got.getdata()) if (a_[3] == 0 and b_[3] == 0) is False and a_ != b_)
    if diff or lost:
        rep.err(who, "%d pixels differ from the seam derivation of %s (python3 Util/parts.py derive, or mark the sidecar \"retouched\": true if it is hand-made)" % (diff + lost, rel(base)))


def cmd_derive(a):
    """The seam derivation of a medium part, written as another body's part (a starting point: retouch it and mark it `retouched`)."""
    bodies = table("bodies")
    for p in a.pngs:
        png = p if os.path.isabs(p) else os.path.join(ROOT, p)
        side = load_sidecar(png)
        slot = side["slot"]
        if slot not in FIT or "-medium" not in os.path.basename(png):
            die("%s: a medium torso, arm or leg only" % p)
        for body in a.body:
            out = png.replace("-medium", "-" + body, 1)
            if a.dir:
                out = os.path.join(a.dir if os.path.isabs(a.dir) else os.path.join(ROOT, a.dir), os.path.basename(out))
            size = expected_size(slot, body, bodies)
            d = body_delta(body)
            img, lost = derive_img(Image.open(png).convert("RGBA"), slot, d, seams_for(slot, side, bodies), size)
            if lost:
                die("%s on %s: %d pixels fall off the canvas" % (p, body, lost))
            os.makedirs(os.path.dirname(out), exist_ok=True)
            img.save(out)
            v = json.loads(json.dumps(side))
            v["body"] = body
            v["title"] = side["title"].replace(" ??", "") + " %s ??" % body
            if "hands" in v:
                v["hands"] = {k: list(_pt(h, slot, d, seams_for(slot, side, bodies))) for k, h in v["hands"].items()}
            with open(sidecar_path(out), "w") as f:
                json.dump(v, f, indent=1)
                f.write("\n")
            write_tres(out, v)
            print("derived", rel(out))


def _pt(h, slot, d, seams):
    r = derive_px({(h[0], h[1]): (255, 255, 255, 255)}, slot, d, seams)
    return min(r, key=lambda k: (k[1], k[0]))


def check_head_frame(rep, where, v):
    """A frame's head {pose, face, d}: a pose anims.json head_poses names, a face in its faces."""
    an = table("anims")
    if v.get("pose", "") not in [""] + [k for k in an.get("head_poses", {}) if not k.startswith("_")]:
        rep.err(where, "unknown head pose %s" % v.get("pose"))
    if v.get("face", "") not in [""] + an.get("faces", []):
        rep.err(where, "unknown face %s" % v.get("face"))


def cmd_check(a):
    spec, bodies, wc = table("spec"), table("bodies"), table("weapons")
    rep, colours = Report(), {}
    check_tables(rep, bodies, wc, spec)
    pngs = parts_in(a.paths)
    for png in pngs:
        check_part(png, rep, spec, bodies, wc, colours)
    # a PNG with no sidecar is an unchecked part
    for d in SAMPLE_DIRS:
        for f in glob.glob(os.path.join(ROOT, d, "**", "*.png"), recursive=True):
            if f not in pngs and not a.paths and not os.path.exists(sidecar_path(f)):
                rep.err(rel(f), "no sidecar (python3 Util/parts.py adopt)")
    if not a.paths:
        import uv  # the UV-mapped bases, textures and figure specs (Assets/uv)
        uv.check(rep)
    for w in rep.warns:
        print("warn ", w)
    if not a.paths:  # style scores against the user's sprites (Util/sprite_metrics.py): a report, never a failure
        try:
            import sprite_metrics
            print("score: distance from the user's sprites (0 their median, 1 the edge of their range; python3 Util/sprite_metrics.py report):")
            for sc, who, worst in sprite_metrics.report()[:8]:
                print("score %5.2f %s (furthest: %s)" % (sc, who, worst))
        except Exception as e:
            print("score: not measured (%s)" % e)
    for e in rep.errors:
        print("ERROR", e)
    print("parts.py check: %d parts, %d errors, %d warnings" % (len(pngs), len(rep.errors), len(rep.warns)))
    if rep.errors or (a.strict and rep.warns):
        sys.exit(1)


def cmd_preview(a):
    import_project()  # the figure loads the imported textures: re-import what you painted since the stub
    out = a.out or os.path.join("/tmp", os.path.basename(a.doll).replace(".tres", "") + "-preview.png")
    r = subprocess.run(["godot", "--headless", "--path", ROOT, "-s", "res://Util/parts_preview.gd", "--", a.doll, out, str(a.scale)], capture_output=True, text=True)
    print(r.stdout.strip()[-600:])
    if r.returncode:
        die("godot preview failed: " + r.stderr[-300:])
    print("wrote", out)


def cmd_bodies(a):
    """The prefab figure on every body type, feet on the ground row, labelled (Godot composes the frames)."""
    import tempfile
    from PIL import ImageDraw
    import_project()
    tmp = tempfile.mkdtemp(prefix="bodies")
    r = subprocess.run(["godot", "--headless", "--path", ROOT, "-s", "res://Util/parts_bodies.gd", "--", a.doll, tmp], capture_output=True, text=True)
    if r.returncode:
        die("godot bodies failed: " + (r.stdout + r.stderr)[-300:])
    order = [b for b in ("small", "stout", "medium", "lanky", "large")]
    shots = [(b, Image.open(os.path.join(tmp, b + ".png")).convert("RGBA")) for b in order]
    s, pad, lab = a.scale, 8, 16
    rows = max(im.height - (im.getbbox() or (0, im.height))[1] for _, im in shots)  # bottom-aligned (O is 2 rows up in every cell): leave out the empty rows over the tallest figure
    shots = [(n, im.crop((0, max(0, im.height - rows), im.width, im.height))) for n, im in shots]
    h = rows * s
    img = Image.new("RGBA", (sum(im.width * s + pad for _, im in shots) + pad, h + lab + 2 * pad), (90, 143, 60, 255))
    d = ImageDraw.Draw(img)
    x = pad
    for name, im in shots:
        d.line([(x, pad + h - s), (x + im.width * s, pad + h - s)], fill=(60, 100, 40, 255), width=1)  # the ground row under the feet
        img.alpha_composite(im.resize((im.width * s, im.height * s), Image.NEAREST), (x, pad + h - im.height * s))
        d.text((x, h + pad + 3), name + " (%d)" % im.width, fill=(255, 255, 255, 255))
        x += im.width * s + pad
    out = a.out if os.path.isabs(a.out) else os.path.join(ROOT, a.out)
    img.save(out)
    print("wrote", out)


def cmd_anims(a):
    """Every animation of a prefab figure: a labelled sheet (one row each, frames left to right at --scale, on grass) and an animated GIF
    per animation; fails if a frame spills past the cell."""
    import tempfile
    from PIL import ImageDraw, ImageFont
    import_project()
    tmp = tempfile.mkdtemp(prefix="parts-anims-")
    r = subprocess.run(["godot", "--headless", "--path", ROOT, "-s", "res://Util/parts_anims.gd", "--", a.doll, tmp] + (a.only or []), capture_output=True, text=True)
    if r.returncode or not os.path.exists(os.path.join(tmp, "index.json")):
        die("godot frame dump failed: " + (r.stdout + r.stderr)[-400:])
    index = json.load(open(os.path.join(tmp, "index.json")))
    sc, grass = a.scale, (0x5a, 0x8f, 0x3c, 255)
    cell = Image.open(os.path.join(tmp, "%s-0.png" % index[0]["name"])).size[0] * sc
    font = ImageFont.load_default()
    label_w = 8 + max(int(font.getlength(e["name"])) for e in index)
    cols = max(e["frames"] for e in index)
    gap = 2
    sheet = Image.new("RGBA", (label_w + cols * (cell + gap), len(index) * (cell + gap)), (0x20, 0x22, 0x26, 255))
    draw = ImageDraw.Draw(sheet)
    gifs = os.path.join(ROOT, a.gifs) if a.gifs else None
    if gifs:
        os.makedirs(gifs, exist_ok=True)
    bad = []
    for row, e in enumerate(index):
        y = row * (cell + gap)
        draw.text((4, y + cell // 2 - 6), e["name"], fill=(0xee, 0xee, 0xee, 255), font=font)
        frames = []
        for i in range(e["frames"]):
            f = Image.open(os.path.join(tmp, "%s-%d.png" % (e["name"], i))).convert("RGBA")
            big = Image.new("RGBA", (cell, cell), grass)
            big.alpha_composite(f.resize((cell, cell), Image.NEAREST))
            sheet.paste(big, (label_w + i * (cell + gap), y))
            frames.append(big.convert("RGB"))
        if gifs and frames:
            hold = [int(1000 / float(e["fps"]))] * len(frames)
            if not e["loop"]:
                hold[-1] += 600  # a one-shot rests on its last frame before it plays again
            frames[0].save(os.path.join(gifs, e["name"] + ".gif"), save_all=True, append_images=frames[1:], duration=hold, loop=0, disposal=1)
        if e["spill"]:
            bad.append("%s: %d pixels past the cell" % (e["name"], e["spill"]))
    out = os.path.join(ROOT, a.out)
    os.makedirs(os.path.dirname(out), exist_ok=True)
    sheet.save(out)
    print("wrote", rel(out), "(%d animations)" % len(index), ("and GIFs in " + rel(gifs)) if gifs else "")
    for b in bad:
        print("ERROR", b)
    if bad:
        sys.exit(1)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)
    n = sub.add_parser("new")
    n.add_argument("slot")
    n.add_argument("name")
    n.add_argument("--body", default="medium")
    n.add_argument("--class", dest="cls")
    n.add_argument("--material", nargs="+", action="extend")  # repeatable: --material a --material b keeps both
    n.add_argument("--eye", default="black")
    n.add_argument("--covers", default="hair")
    n.add_argument("--dir")
    c = sub.add_parser("check")
    c.add_argument("paths", nargs="*")
    c.add_argument("--strict", action="store_true")
    ad = sub.add_parser("adopt")
    ad.add_argument("pngs", nargs="+")
    ad.add_argument("--slot", required=True)
    ad.add_argument("--body", default="medium")
    ad.add_argument("--class", dest="cls")
    ad.add_argument("--title")
    ad.add_argument("--covers", default="hair")
    ad.add_argument("--ramp", nargs="*", help="material:ramp, as ramps.json names them: the tones take their place in that ramp")
    ad.add_argument("--derived", help="the rest drawing this one is a flip or transpose of: no .tres")
    ad.add_argument("--merge", type=int, default=5, help="colours this close merge into one tone")
    sub.add_parser("rig")
    dv = sub.add_parser("derive")
    dv.add_argument("pngs", nargs="+")
    dv.add_argument("--body", nargs="+", required=True)
    dv.add_argument("--dir")
    bd = sub.add_parser("bodies")
    bd.add_argument("doll")
    bd.add_argument("out")
    bd.add_argument("--scale", type=int, default=8)
    r = sub.add_parser("ramp")
    r.add_argument("material")
    r.add_argument("name")
    r.add_argument("--colours", nargs="*")
    r.add_argument("--from", dest="source")
    r.add_argument("--hue", type=float)
    r.add_argument("--sat", type=float, default=1.0)
    r.add_argument("--val", type=float, default=1.0)
    p = sub.add_parser("preview")
    p.add_argument("doll")
    p.add_argument("out", nargs="?")
    p.add_argument("--scale", type=int, default=6)
    an = sub.add_parser("anims")
    an.add_argument("doll")
    an.add_argument("out", help="the sheet PNG (repo-relative)")
    an.add_argument("--gifs", help="a directory for one GIF per animation (repo-relative)")
    an.add_argument("--scale", type=int, default=4)
    an.add_argument("--only", nargs="*", help="these animations only")
    a = ap.parse_args()
    if a.cmd == "ramp" and not a.colours and not (a.source and a.hue is not None):
        die("ramp: --colours, or --from material:name with --hue")
    {"new": cmd_new, "check": cmd_check, "adopt": cmd_adopt, "rig": cmd_rig, "bodies": cmd_bodies, "derive": cmd_derive, "ramp": cmd_ramp, "preview": cmd_preview, "anims": cmd_anims}[a.cmd](a)


if __name__ == "__main__":
    main()
