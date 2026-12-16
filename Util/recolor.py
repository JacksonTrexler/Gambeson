#!/usr/bin/env python3
"""Recolor sprites by named ramps (docs/sprite-components.md section 4, .claude/skills/recolor). Its own file, not a parts.py
subcommand: a whole hand-made sprite has no sidecar, so nothing here needs the part checker.

  python3 Util/recolor.py styles                                  # the named styles (Assets/parts/styles.json) and their ramps
  python3 Util/recolor.py sprite <png> --list                     # a whole sprite's colour families, each dark to light
  python3 Util/recolor.py sprite <png> --style bronze [--map f0=skin:pale | cloth=cloth:violet ...] [--keep #hex ...]
  python3 Util/recolor.py sprite <png> --styles steel bronze void --sheet out.png     # one file per style, and a side-by-side sheet
  python3 Util/recolor.py part <part.png...> --style bronze       # a component part: its sidecar's materials, tone for tone
  python3 Util/recolor.py part <part.png...> --dye cloth=#3a7bd5  # any colour: a 4-tone ramp made from it (dye_ramp; PartOps.dye_ramp)
  python3 Util/recolor.py doll <doll.tres> --styles steel bone --sheet out.png        # a PrefabDoll's idle frame per style (Godot)

Rules: a ramp keeps its tone order (tone i of n goes to the same place in the target ramp, spread when the counts differ), so the
shading survives; the source file is never written (the output is <name>-<style>-ai.png in --out, default Assets/recolored, and
refuses to be the source); near-black (eye) pixels and --keep colours are left alone. Whole sprites: colours within --merge of each
other are one tone; tones group by the role guessed from hue and saturation (parts.guess_material: skin, hair, metal, cloth, leather,
trim); a role splits where its hues part by more than 35 degrees; each family sorts by lightness and takes the style's ramp for its
role; --map overrides a family (f0, f1, see --list) or a role.
AI-made names carry ' ??' on shown labels (the sheet); file names and ramp ids carry '-ai' / no '?'.
"""
import argparse, colorsys, json, os, subprocess, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from parts import ROOT, die, guess_material, hexc, merge_tones, rgb, table, value
from PIL import Image, ImageDraw

OUT = "Assets/recolored"
REVIEW = " ??"


def styles():
    return table("styles")["styles"]


DYE_STEP = 0.07  # dV between a dye's tones (section 2: .04 to .10; the whole ramp spans 3 steps, .21 <= .25)
DYE_FLOOR = 0.04  # the deep tone's least V: a dye never makes pure black (that is for eyes and slits)
DYE_LEAN = (8, 4, 0, 4)  # degrees each tone's hue leans: deep and shadow cool (toward 240), light warm (toward 60), base as picked


def _lean(h, target, deg):
    d = (target - h + 180.0) % 360.0 - 180.0
    return h + (deg if d > 0 else -deg) if abs(d) > deg else target


def dye_ramp(c):
    """A 4-tone ramp (deep, shadow, base, light) from one colour (RGB 0..255): the picked colour is the base (its V held between
    2 steps above DYE_FLOOR and 1 from white), the others step DYE_STEP in V and lean their hue (DYE_LEAN). PartOps.dye_ramp is the same,
    pixel for pixel."""
    h, s, v = colorsys.rgb_to_hsv(c[0] / 255.0, c[1] / 255.0, c[2] / 255.0)
    v = min(max(v, 2 * DYE_STEP + DYE_FLOOR), 1.0 - DYE_STEP)
    out = []
    for k, (dv, target) in enumerate(((-2, 240.0), (-1, 240.0), (0, 0.0), (1, 60.0))):
        hh = _lean(h * 360.0, target, DYE_LEAN[k]) % 360.0 / 360.0 if s > 0 and DYE_LEAN[k] else h
        r, g, b = colorsys.hsv_to_rgb(hh, s, v + dv * DYE_STEP)
        out.append((int(r * 255.0 + 0.5), int(g * 255.0 + 0.5), int(b * 255.0 + 0.5)))
    return out


def ramp_of(material, name):
    """A named ramp's tones (RGB, dark to light); a name "#rrggbb" is a dye (dye_ramp), any colour at all."""
    if name.startswith("#"):
        return dye_ramp(rgb(name))
    r = table("ramps")["materials"].get(material, {}).get(name)
    if not r:
        die("no ramp %s:%s in ramps.json (python3 Util/parts.py ramp)" % (material, name))
    return [rgb(h) for h in r]


def tone(i, n, m):
    """Tone i of n declared goes to the same place of a ramp of m tones: the same index when the counts agree, else spread
    (the same rule as PartOps.tone)."""
    if n == m:
        return i
    if n <= 1:
        return m // 2
    return max(0, min(m - 1, round(i * (m - 1) / (n - 1))))


def out_path(src, style, out):
    base = os.path.splitext(os.path.basename(src))[0]
    if base.endswith("-ai"):
        base = base[:-3]
    path = os.path.join(out if os.path.isabs(out) else os.path.join(ROOT, out), "%s-%s-ai.png" % (base, style))
    if os.path.realpath(path) == os.path.realpath(src):
        die("the output would be the source: " + src)
    return path


def save(img, path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.save(path)
    print("wrote", os.path.relpath(path, ROOT) if path.startswith(ROOT) else path)


# ---- whole sprites ----
def is_eye(c):
    """A dark saturated red (the Journeyer's #421212) is an eye, left alone like pure black."""
    h, s, v = colorsys.rgb_to_hsv(*[x / 255 for x in c])
    return (h < 0.04 or h > 0.96) and s > 0.6 and 0.2 < v < 0.3


def hue_of(c):
    return colorsys.rgb_to_hsv(*[x / 255 for x in c[:3]])[0] * 360


def split_hues(tones, gap=35):
    """Tones of one role, grouped where their hues run together: a gap of more than `gap` degrees starts another family (the wrap joins)."""
    ts = sorted(tones, key=hue_of)
    groups = [[ts[0]]]
    for t in ts[1:]:
        if hue_of(t) - hue_of(groups[-1][-1]) > gap:
            groups.append([])
        groups[-1].append(t)
    if len(groups) > 1 and 360 - hue_of(groups[-1][-1]) + hue_of(groups[0][0]) <= gap:
        groups[0] += groups.pop()
    return groups


def families(img, merge, keep):
    """-> (families, tone_of): families is a list of {id, hue, role, tones (dark to light)}: the tones of one guessed role (parts.guess_material)
    whose hues run together, sorted by lightness; tone_of maps each colour to (family index, rank)."""
    count = {}
    for c in img.getdata():
        if c[3] and max(c[:3]) > 8 and c[:3] not in keep and not is_eye(c[:3]):
            count[c[:3]] = count.get(c[:3], 0) + 1
    merged, group = merge_tones(count, merge)
    role = {}
    for t in merged:
        role.setdefault(guess_material(t), []).append(t)
    fams = []
    for r in sorted(role):
        for g in split_hues(role[r]):
            tones = sorted(g, key=value)
            fams.append({"id": "f%d" % len(fams), "hue": "%d" % (sum(hue_of(t) for t in g) / len(g)), "tones": tones, "role": r})
    where = {t: (fi, i) for fi, f in enumerate(fams) for i, t in enumerate(f["tones"])}
    return fams, {c: where[merged[group[c]]] for c in count}


def pick(fam, style, maps):
    """The ramp (list of RGB) a family takes: a --map on its id or role, else the style's ramp for its role, else none."""
    for k in (fam["id"], fam["role"]):
        if k in maps:
            if maps[k].startswith("#"):  # --dye
                return dye_ramp(rgb(maps[k]))
            m, n = maps[k].split(":")
            return ramp_of(m, n)
    n = styles().get(style, {}).get(fam["role"])
    return ramp_of(fam["role"], n) if n else None


def recolor_sprite(img, style, merge=5, maps=None, keep=()):
    img = img.convert("RGBA")
    fams, tone_of = families(img, merge, set(keep))
    ramps = [pick(f, style, maps or {}) for f in fams]
    out = img.copy()
    px = out.load()
    for y in range(img.height):
        for x in range(img.width):
            c = px[x, y]
            if c[3] and c[:3] in tone_of:
                fi, i = tone_of[c[:3]]
                if ramps[fi]:
                    px[x, y] = ramps[fi][tone(i, len(fams[fi]["tones"]), len(ramps[fi]))] + (c[3],)
    return out, fams


def cmd_sprite(a):
    src = a.png if os.path.isabs(a.png) else os.path.join(ROOT, a.png)
    img = Image.open(src).convert("RGBA")
    keep = {rgb(k) for k in a.keep or []}
    maps = dict(m.split("=", 1) for m in (a.map or []) + (a.dye or []))
    if a.list:
        for f in families(img, a.merge, keep)[0]:
            print("%s  hue %-4s role %-7s %s" % (f["id"], f["hue"], f["role"], " ".join(hexc(t) for t in f["tones"])))
        return
    done = []
    for s in a.styles or [a.style or ("dye" if a.dye else None)]:
        if not s:
            die("--style or --styles or --dye (or --list)")
        out, _ = recolor_sprite(img, s, a.merge, maps, keep)
        path = out_path(src, s, a.out)
        save(out, path)
        done.append((s, out))
    sheet(a, [("original", img)] + done)


# ---- parts ----
def recolor_part(img, side, chosen, tol):
    """A component part's pixels: each is the nearest declared tone of a material (within tol), and takes the same tone place in the chosen ramp."""
    out = img.convert("RGBA").copy()
    px = out.load()
    mats = {m: [rgb(t) if t else None for t in ts] for m, ts in side.get("materials", {}).items()}
    for y in range(out.height):
        for x in range(out.width):
            c = px[x, y]
            if not c[3]:
                continue
            best, hit = 999, None
            for m, ts in mats.items():
                for i, t in enumerate(ts):
                    if t:
                        d = max(abs(p - q) for p, q in zip(c[:3], t))
                        if d < best:
                            best, hit = d, (m, i, len(ts))
            if hit and best <= tol and hit[0] in chosen:
                r = chosen[hit[0]]
                px[x, y] = r[tone(hit[1], hit[2], len(r))] + (c[3],)
    return out


def cmd_part(a):
    spec = table("spec")
    done = []
    for p in a.pngs:
        src = p if os.path.isabs(p) else os.path.join(ROOT, p)
        side_p = os.path.splitext(src)[0] + ".json"
        if not os.path.exists(side_p):
            die("no sidecar for %s (python3 Util/parts.py adopt)" % p)
        with open(side_p) as f:
            side = json.load(f)
        img = Image.open(src)
        for s in a.styles or [a.style]:
            chosen = {m: ramp_of(m, n) for m, n in styles()[s].items()} if s else {}
            chosen.update({m: ramp_of(m, n) for m, n in (r.split(":") for r in a.ramp or [])})
            chosen.update({m: dye_ramp(rgb(h)) for m, h in (d.split("=", 1) for d in a.dye or [])})
            out = recolor_part(img, side, chosen, side.get("tolerance", spec["tolerance"]))
            path = out_path(src, s or ("dye" if a.dye else "custom"), a.out)
            save(out, path)
            done.append((s or "custom", out))
    if a.sheet:
        sheet(a, [("original", Image.open(src))] + done)


# ---- a prefab doll (Godot composes it) ----
def cmd_doll(a):
    out = a.out if os.path.isabs(a.out) else os.path.join(ROOT, a.out)
    os.makedirs(out, exist_ok=True)
    r = subprocess.run(["godot", "--headless", "--path", ROOT, "-s", "res://Util/recolor_doll.gd", "--", a.doll, out, ",".join(a.styles)], capture_output=True, text=True)
    if r.returncode:
        die("godot failed: " + (r.stdout + r.stderr)[-400:])
    base = os.path.splitext(os.path.basename(a.doll))[0]
    shown = [("original", Image.open(os.path.join(out, "%s-original-ai.png" % base)))]
    for s in a.styles:
        shown.append((s, Image.open(os.path.join(out, "%s-%s-ai.png" % (base, s)))))
        print("wrote", os.path.join(out, "%s-%s-ai.png" % (base, s)))
    sheet(a, shown)


# ---- the side-by-side sheet ----
def sheet(a, shown):
    """The variants side by side at --scale on one grey ground, each labelled (AI names get ' ??')."""
    if not a.sheet:
        return
    s, pad, lab = a.scale, 8, 14
    crop = [im.convert("RGBA") for _, im in shown]
    boxes = [im.getbbox() or (0, 0, 1, 1) for im in crop]
    x0, y0 = min(b[0] for b in boxes), min(b[1] for b in boxes)
    x1, y1 = max(b[2] for b in boxes), max(b[3] for b in boxes)
    w, h = (x1 - x0) * s, (y1 - y0) * s
    img = Image.new("RGBA", ((w + pad) * len(shown) + pad, h + lab + 2 * pad), (90, 143, 60, 255))
    d = ImageDraw.Draw(img)
    for i, ((name, _), im) in enumerate(zip(shown, crop)):
        x = pad + i * (w + pad)
        img.alpha_composite(im.crop((x0, y0, x1, y1)).resize((w, h), Image.NEAREST), (x, pad))
        d.text((x, h + pad + 2), name + ("" if name == "original" else REVIEW), fill=(255, 255, 255, 255))
    path = a.sheet if os.path.isabs(a.sheet) else os.path.join(ROOT, a.sheet)
    save(img, path)


def cmd_styles(a):
    for n, st in styles().items():
        print("%-8s %s" % (n, "  ".join("%s:%s" % kv for kv in st.items())))


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)

    def common(p):
        p.add_argument("--style")
        p.add_argument("--styles", nargs="*")
        p.add_argument("--out", default=OUT)
        p.add_argument("--sheet")
        p.add_argument("--scale", type=int, default=8)
        p.add_argument("--dye", nargs="*", action="extend", help="material=#rrggbb (a role or family on a whole sprite): a ramp made from that one colour")

    sub.add_parser("styles")
    sp = sub.add_parser("sprite")
    sp.add_argument("png")
    sp.add_argument("--list", action="store_true")
    sp.add_argument("--map", nargs="*", help="family-or-role=material:ramp")
    sp.add_argument("--keep", nargs="*", help="colours to leave alone")
    sp.add_argument("--merge", type=int, default=5, help="colours this close are one tone")
    common(sp)
    pt = sub.add_parser("part")
    pt.add_argument("pngs", nargs="+")
    pt.add_argument("--ramp", nargs="*", help="material:ramp, on top of the style")
    common(pt)
    dl = sub.add_parser("doll")
    dl.add_argument("doll")
    common(dl)
    a = ap.parse_args()
    {"styles": cmd_styles, "sprite": cmd_sprite, "part": cmd_part, "doll": cmd_doll}[a.cmd](a)


if __name__ == "__main__":
    main()
