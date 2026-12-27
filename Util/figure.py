#!/usr/bin/env python3
"""Gambeson figures for people: build a UV figure from pieces, without writing JSON by hand (docs/guides/custom-units.md walks through it).
A figure is a rig's base, pieces stacked in the rig's slot order (clothes, armor, boots, gloves, a robe; a canine's coat, barding, collar),
parts on its anchored slots (head, hair, helmet, weapon; a canine's head, tail, horns), body type and colours. The same choices made in
the Tavern (Scenes/tavern.tscn) or in a UvDoll's Inspector land in the same files.

  python3 Util/figure.py pieces [--rig humanoid] [--slot torso]          # what there is to wear, slot by slot, with the .tres to drag in
  python3 Util/figure.py new knight --rig humanoid --piece gambeson --piece greaves --helmet great-helm --weapon axe \\
      [--body stout] [--color cloth=#3a7bd5] [--ramp skin=umber] [--head ...] [--hair ...] [--base stand] [--doll] [--human]
                                                                         # Assets/uv/figures/<id>-ai.json, its strip, and with --doll Dolls/<id>.tres
  python3 Util/figure.py new-piece surcoat --rig humanoid --slot over [--material cloth:wine]
                                                                         # a piece to paint: its slot's texels filled, sidecar, .tres
  python3 Util/figure.py template humanoid                               # docs/sprite-ref/<rig>-template.png: the texture layout to paint on
  python3 Util/figure.py wear plate breastplate greaves sabatons gauntlets great-helm   # an item shows these on a UV figure that equips it
  python3 Util/figure.py tres                                            # a SpritePart .tres for every piece and part that lacks one
  python3 Util/figure.py check

Names are matched loosely: a piece or part by its file stem without -ai (gambeson, great-helm, wolf-head). A colour is any #rrggbb: it
dyes that material (PartOps.dye_ramp), so one piece comes in every colour.
"""
import argparse, glob, json, os, re, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from tres import ROOT, die, rel
from PIL import Image, ImageDraw
import rig as rigs

UV = "Assets/uv"
WEAPONS = "Assets/parts/weapon"
SAMPLE = "Assets/parts-sample"
REF = "docs/sprite-ref"


def path(p):
    return p if os.path.isabs(p) else os.path.join(ROOT, p)


def load(p):
    with open(path(p)) as f:
        return json.load(f)


def side_of(png):
    return os.path.splitext(path(png))[0] + ".json"


def stem(png):
    return re.sub(r"-ai$", "", os.path.basename(png)[:-4])


def pieces(name=None):
    """[(rig, slot, png, sidecar)]: texture pieces (Assets/uv/pieces/<rig>/, and the older outfits)."""
    out = []
    for png in sorted(glob.glob(os.path.join(ROOT, UV, "pieces", "*", "*.png")) + glob.glob(os.path.join(ROOT, UV, "outfit", "*.png"))):
        if not os.path.exists(side_of(png)):
            continue
        side = load(side_of(png))
        r = side.get("rig", "humanoid")
        if side.get("kind") in ("piece", "outfit", "overlay") and side.get("slot") and (name is None or r == name):
            out.append((r, side["slot"], rel(png), side))
    return out


def anchored(name=None):
    """[(rig, slot, png, sidecar)]: parts for anchored slots: a rig's own (Assets/uv/parts/<rig>/, rest poses only), and on the humanoid the
    prefab heads, hair, helmets and weapons."""
    out = []
    for png in sorted(glob.glob(os.path.join(ROOT, UV, "parts", "*", "*.png"))):
        if not os.path.exists(side_of(png)):
            continue
        side = load(side_of(png))
        r = side.get("rig", "humanoid")
        if side.get("pose", "rest") == "rest" and (name is None or r == name):
            out.append((r, side["slot"], rel(png), side))
    if name in (None, "humanoid"):
        for d, slots in ((SAMPLE, ("head", "hair", "helmet")), (WEAPONS, ("weapon",)), (SAMPLE, ("weapon",))):
            for png in sorted(glob.glob(os.path.join(ROOT, d, "*.png"))):
                if not os.path.exists(side_of(png)):
                    continue
                side = load(side_of(png))
                if side.get("slot") in slots and os.path.exists(os.path.splitext(png)[0] + ".tres"):
                    out.append(("humanoid", side["slot"], rel(png), side))
    return out


def find(name, slot, want, pool):
    """A piece or part by a loose name (its stem without -ai, or a path)."""
    if os.path.exists(path(want)):
        return rel(path(want))
    hits = [p for r, s, p, _ in pool if r == name and (slot is None or s == slot) and stem(p) in (want, want + "-ai")]
    hits = hits or [p for r, s, p, _ in pool if r == name and (slot is None or s == slot) and want in stem(p)]
    if len(hits) != 1:
        die("%s %s: %s (python3 Util/figure.py pieces --rig %s)" % (slot or "piece", want, "several match: " + ", ".join(hits) if hits else "none matches", name))
    return hits[0]


def dress(fig, paths):
    """A figure spec dressed in pieces and parts (UvDoll.dress): pieces stack over its textures in the rig's slot order, parts take their
    anchored slot."""
    name = rigs.rig_of_fig(fig)
    R = rigs.rig(name)
    order = R.get("layers", [])
    out = json.loads(json.dumps(fig))
    stack = []
    for i, p in enumerate(paths):
        side = load(side_of(p))
        slot = side.get("slot")
        if side.get("kind") in ("piece", "outfit", "overlay"):
            stack.append((order.index(slot) if slot in order else -1, i, p))
        elif slot in R.get("anchored", {}):
            out[slot] = p
    out["textures"] = list(out.get("textures", [])) + [p for _, _, p in sorted(stack)]
    return out


def tres_for(png, side):
    """A SpritePart .tres beside a piece or part (what a UvDoll's pieces, an item's parts and the Tavern take)."""
    out = os.path.splitext(path(png))[0] + ".tres"
    title = side.get("title", stem(png))
    text = ('[gd_resource type="Resource" script_class="SpritePart" format=3]\n\n'
            '[ext_resource type="Script" path="res://addons/paperdoll/sprite_part.gd" id="1_part"]\n'
            '[ext_resource type="Texture2D" path="res://%s" id="2_tex"]\n\n'
            '[resource]\nscript = ExtResource("1_part")\nslot = &"%s"\ntexture = ExtResource("2_tex")\ntitle = %s\nai = %s\n'
            % (rel(path(png)), side.get("slot", "armor"), json.dumps(title), "true" if side.get("ai") else "false"))
    with open(out, "w") as f:
        f.write(text)
    return rel(out)


def cmd_pieces(a):
    for name in [a.rig] if a.rig else rigs.names():
        R = rigs.rig(name)
        print("%s (python3 Util/rig.py show %s)" % (name, name))
        have = pieces(name)
        for s in R.get("layers", []):
            if a.slot and a.slot != s:
                continue
            got = [(p, sd) for r, sl, p, sd in have if sl == s]
            print("  %-8s %s" % (s, ", ".join("%s (%s)" % (stem(p), sd.get("title", "")) for p, sd in got) or "-"))
        parts = anchored(name)
        for s in R.get("anchored", {}):
            if a.slot and a.slot != s:
                continue
            got = [p for r, sl, p, _ in parts if sl == s]
            print("  %-8s %s" % (s, ", ".join(stem(p) for p in got) or "-"))


def cmd_new(a):
    name = a.rig
    R = rigs.rig(name)
    bases = R.get("bases", {})
    a.base in bases or die("--base %s: %s has %s" % (a.base, name, ", ".join(bases)))
    fig = {"title": (a.name or a.id.replace("_", " ")) + ("" if a.human else " ??"), "ai": not a.human, "base": bases[a.base], "textures": []}
    on = [find(name, None, p, pieces(name)) for p in a.piece]
    for slot in R.get("anchored", {}):
        v = getattr(a, slot, None)
        if v:
            on.append(find(name, slot, v, anchored(name)))
    fig = dress(fig, on)
    if not fig["textures"]:
        die("no pieces: add a coat or an outfit (python3 Util/figure.py pieces --rig %s)" % name)
    ramps = {}
    for kv in a.ramp + a.color:
        m, _, v = kv.partition("=")
        v or die("want material=ramp or material=#rrggbb, not %r" % kv)
        ramps[m] = v
    if ramps:
        fig["ramps"] = ramps
    if a.body != "medium":
        fig["body"] = a.body
    bodies = R.get("bodies", {})
    a.body in (bodies if isinstance(bodies, (dict, list)) else []) or die("--body %s: %s has %s" % (a.body, name, ", ".join(bodies)))
    out = "%s/figures/%s%s.json" % (UV, a.id, "" if a.human else "-ai")
    with open(path(out), "w") as f:
        f.write(json.dumps(fig) + "\n")
    print("wrote", out)
    import uv
    strip = os.path.splitext(path(out))[0] + ".png"
    uv.strip(uv.compose(fig)).save(strip)
    print("wrote", rel(strip), "(its frames, the reference the Godot test compares)")
    if a.doll:
        d = "Dolls/%s.tres" % a.id
        text = ('[gd_resource type="Resource" script_class="UvDoll" format=3]\n\n'
                '[ext_resource type="Script" path="res://addons/paperdoll/uv_doll.gd" id="1_doll"]\n\n'
                '[resource]\nscript = ExtResource("1_doll")\nfigure = "res://%s"\nbody = &"%s"\n' % (out, a.body))
        with open(path(d), "w") as f:
            f.write(text)
        print("wrote", d, "(a unit takes it as doll: python3 Util/unit.py new <id> --doll %s)" % d)


def cmd_new_piece(a):
    R = rigs.rig(a.rig)
    a.slot in R.get("slots", {}) or die("--slot %s: %s has %s" % (a.slot, a.rig, ", ".join(R.get("slots", {}))))
    m, _, rn = a.material.partition(":")
    ramps = json.load(open(path("Assets/parts/ramps.json")))["materials"]
    tones = ramps.get(m, {}).get(rn) or die("no ramp %s (Assets/parts/ramps.json)" % a.material)
    tw, th = R["texture"]
    img = Image.new("RGBA", (tw, th), (0, 0, 0, 0))
    mid = tones[len(tones) // 2]
    for u, v in rigs.slot_texels(a.rig, a.slot):
        img.putpixel((u, v), tuple(int(mid[i:i + 2], 16) for i in (1, 3, 5)) + (255,))
    os.makedirs(path("%s/pieces/%s" % (UV, a.rig)), exist_ok=True)
    png = "%s/pieces/%s/%s%s.png" % (UV, a.rig, a.id, "" if a.human else "-ai")
    os.path.exists(path(png)) and die("%s exists" % png)
    img.save(path(png))
    side = {"title": (a.name or a.id.replace("-", " ")) + ("" if a.human else " ??"), "ai": not a.human, "kind": "piece", "rig": a.rig,
            "slot": a.slot, "materials": {m: tones}}
    with open(side_of(png), "w") as f:
        json.dump(side, f, indent=1)
        f.write("\n")
    print("wrote", png, "(its slot's texels in one tone: paint over them in any tone of", a.material, "or add materials to the sidecar)")
    print("wrote", tres_for(png, side))
    print("the layout to paint on: python3 Util/figure.py template %s" % a.rig)


SLOT_COLOURS = ["#d9a441", "#4f9dd6", "#c0504d", "#6fbf5f", "#9b6fd6", "#d67fb0", "#5fc0b8", "#bfbf5f"]


def cmd_template(a):
    """The rig's texture at 12x: each letter's texels, shaded by slot, with its letter drawn on it, beside a legend."""
    R = rigs.rig(a.rig)
    tw, th = R["texture"]
    k = 12
    owner = {}
    for i, s in enumerate(R.get("layers", [])):
        if R["slots"][s]["letters"] != "*":
            for ch in R["slots"][s]["letters"]:
                owner.setdefault(ch, i)
    img = Image.new("RGBA", (tw * k + 260, max(th * k, 20 * (len(R["letters"]) + len(R.get("layers", [])) + 3))), (34, 34, 34, 255))
    dr = ImageDraw.Draw(img)
    for v, row in enumerate(R["rest"]):
        for u, ch in enumerate(row):
            if ch == ".":
                continue
            c = SLOT_COLOURS[owner.get(ch, 7) % len(SLOT_COLOURS)]
            dr.rectangle([u * k, v * k, u * k + k - 1, v * k + k - 1], fill=c, outline="#222222")
            dr.text((u * k + 3, v * k + 1), ch, fill="#111111")
    x, y = tw * k + 10, 4
    dr.text((x, y), "%s texture %dx%d (u across, v down)" % (a.rig, tw, th), fill="#ffffff")
    y += 20
    for i, s in enumerate(R.get("layers", [])):
        L = R["slots"][s]["letters"]
        dr.rectangle([x, y, x + 10, y + 10], fill=SLOT_COLOURS[i % len(SLOT_COLOURS)] if L != "*" else "#888888")
        dr.text((x + 16, y), "%s: %s (%s)" % (s, R["slots"][s]["title"], L), fill="#ffffff")
        y += 18
    y += 6
    for ch, v in R["letters"].items():
        dr.text((x, y), "%s  %s (%s)" % (ch, v["part"], R["regions"][str(v["region"])]), fill="#cccccc")
        y += 16
    os.makedirs(path(REF), exist_ok=True)
    out = "%s/%s-template.png" % (REF, a.rig)
    img.save(path(out))
    print("wrote", out)


def cmd_tres(a):
    n = 0
    for r, s, png, side in pieces() + [x for x in anchored() if x[2].startswith(UV)]:
        if not os.path.exists(os.path.splitext(path(png))[0] + ".tres") or a.force:
            print("wrote", tres_for(png, side))
            n += 1
    print("%d .tres written" % n)


def cmd_wear(a):
    """Add pieces and parts to an item's parts (Item.parts): a UV figure that equips it wears them (DollLook, UvDoll.takes); the older
    dolls keep the parts they take."""
    from tres import add_ext
    item = a.item if a.item.endswith(".tres") else "Items/%s.tres" % a.item
    os.path.exists(path(item)) or die("no %s" % item)
    text = open(path(item)).read()
    pool = pieces("humanoid") + anchored("humanoid")
    refs = []
    for w in a.parts:
        png = find("humanoid", None, w, pool)
        t = os.path.splitext(png)[0] + ".tres"
        os.path.exists(path(t)) or die("%s has no .tres (python3 Util/figure.py tres)" % png)
        refs.append(t)
    if 'id="pd_part"' not in text:
        text = add_ext(text, '[ext_resource type="Script" path="res://addons/paperdoll/sprite_part.gd" id="pd_part"]')
    m = re.search(r"^parts = Array\[ExtResource\(\"pd_part\"\)\]\(\[(.*)\]\)$", text, re.M)
    have = [x.strip() for x in m.group(1).split(",") if x.strip()] if m else []
    for i, t in enumerate(refs):
        if 'path="res://%s"' % t in text:
            print("%s already wears %s" % (item, t))
            continue
        rid = "uv_%d" % i
        while 'id="%s"' % rid in text:
            rid += "_"
        text = add_ext(text, '[ext_resource type="Resource" path="res://%s" id="%s"]' % (t, rid))
        have.append('ExtResource("%s")' % rid)
    line = 'parts = Array[ExtResource("pd_part")]([%s])' % ", ".join(have)
    text = text.replace(m.group(0), line) if m else text.rstrip("\n") + "\n" + line + "\n"
    with open(path(item), "w") as f:
        f.write(text)
    print("wrote", item)


def check(rep):
    for r, s, png, side in pieces():
        if s not in rigs.rig(r).get("slots", {}):
            rep.err(png, "slot %s is not one of %s's" % (s, r))
        if not os.path.exists(os.path.splitext(path(png))[0] + ".tres"):
            rep.err(png, "no .tres (python3 Util/figure.py tres)")
    for r, s, png, side in anchored():
        if png.startswith(UV) and not os.path.exists(os.path.splitext(path(png))[0] + ".tres"):
            rep.err(png, "no .tres (python3 Util/figure.py tres)")
        if s not in rigs.rig(r).get("anchored", {}):
            rep.err(png, "slot %s is not one of %s's anchored slots" % (s, r))


def cmd_check(a):
    import parts
    rep = parts.Report()
    check(rep)
    for e in rep.errors:
        print("ERROR", e)
    print("figure.py check: %d pieces, %d parts, %d errors" % (len(pieces()), len(anchored()), len(rep.errors)))
    sys.exit(1 if rep.errors else 0)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)
    p = sub.add_parser("pieces")
    p.add_argument("--rig")
    p.add_argument("--slot")
    n = sub.add_parser("new")
    n.add_argument("id")
    n.add_argument("--name")
    n.add_argument("--human", action="store_true", help="a person named it: no ?? and no -ai")
    n.add_argument("--rig", default="humanoid")
    n.add_argument("--base", default="stand", help="the base it shows in its strip: stand or walk")
    n.add_argument("--piece", action="append", default=[], help="a piece to wear: repeat, any order (they stack in slot order)")
    for s in ("head", "hair", "helmet", "weapon", "tail", "horns"):
        n.add_argument("--" + s)
    n.add_argument("--body", default="medium")
    n.add_argument("--ramp", action="append", default=[], help="material=ramp (Assets/parts/ramps.json): skin=umber")
    n.add_argument("--color", action="append", default=[], help="material=#rrggbb: any colour")
    n.add_argument("--doll", action="store_true", help="also write Dolls/<id>.tres, a UvDoll a unit can take")
    np_ = sub.add_parser("new-piece")
    np_.add_argument("id")
    np_.add_argument("--rig", default="humanoid")
    np_.add_argument("--slot", required=True)
    np_.add_argument("--material", default="cloth:moss", help="material:ramp its texels start in")
    np_.add_argument("--name")
    np_.add_argument("--human", action="store_true")
    t = sub.add_parser("template")
    t.add_argument("rig")
    w = sub.add_parser("wear")
    w.add_argument("item", help="Items/<x>.tres, or its stem")
    w.add_argument("parts", nargs="+", help="pieces and parts by stem: breastplate great-helm axe")
    tr = sub.add_parser("tres")
    tr.add_argument("--force", action="store_true")
    sub.add_parser("check")
    a = ap.parse_args()
    {"pieces": cmd_pieces, "new": cmd_new, "new-piece": cmd_new_piece, "template": cmd_template, "tres": cmd_tres, "wear": cmd_wear, "check": cmd_check}[a.cmd](a)


if __name__ == "__main__":
    main()
