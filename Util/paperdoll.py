#!/usr/bin/env python3
"""Gambeson composed sprites (addons/paperdoll, docs/sprite-design.md): placeholder parts drawn to the design
language, armor sets, and dolls baked to the Units/<Name>*.png poses Util/anim.py makes animations of.

  python3 Util/paperdoll.py parts                 # redraw every part: Parts/<slot>/<id>-ai.png + .tres, sets in Parts/sets/
  python3 Util/paperdoll.py bake Dolls/demonologist Demonologist-ai   # the doll's poses -> Units/<Name>[-left|-right|-1|-2].png, then anim.py setup
  python3 Util/paperdoll.py shots <dir>           # contact sheets of the Demonologist and swapped-part variants (4x, PNG)
  python3 Util/paperdoll.py check                 # every part has its .tres, AI art is marked, no "?" in a file name

Parts are ASCII on a 24x32 cell (CELL), shaded by rule (see shade()): '#' fills with the part's main ramp, '+' with its
trim ramp, '.' is clear, 'e' an eye; o d m l / O D M L set a tone of the main / trim ramp by hand. AI-made art (all of it
here) has "-ai" in its file name, since "?" can't be in a file (Windows export), and `ai = true` in its .tres, which
shows its title with " ??" (CLAUDE.md). Plain python3.
"""
import argparse, colorsys, os, subprocess, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import tres
from tres import ROOT, die, exists, import_project, read, write
import icon

CELL = (24, 32)
SLOTS = ("legs", "boots", "armor", "gloves", "head", "helmet", "accessory")  # Paperdoll.SLOTS
RAMP = {"o": 0, "d": 1, "m": 2, "l": 3}  # outline, shadow, base, light

SKIN = {"pale": "#e6c7ae", "tan": "#d2a47c", "umber": "#9a6a48"}


def ramp(hexs):
    """(outline, shadow, base, light): shadows lean cool and darker, lights warm and softer, the outline a deep tone of the hue (never black)."""
    r, g, b, _ = icon.colour(hexs)
    h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)

    def tone(dv, ds, toward, k):
        hh = (h + ((toward / 360 - h + 0.5) % 1 - 0.5) * k) % 1
        rr, gg, bb = colorsys.hsv_to_rgb(hh, max(0, min(1, s + ds)), max(0, min(1, v * dv)))
        return (round(rr * 255), round(gg * 255), round(bb * 255), 255)
    return (tone(0.38, 0.12, 255, 0.12), tone(0.7, 0.06, 250, 0.08), (r, g, b, 255), tone(1.22, -0.12, 50, 0.1))


def shade(art, a, b, eye):
    """ASCII -> pixel rows. The rules that make every part alike: a filled cell touching clear space is the outline,
    the dark ramp tone where that space is below or right and the shadow tone where it is only above or left
    (a soft lit edge); inside, a cell under or right of an edge takes the light tone and one above or left of an edge the shadow;
    the rest is the base tone. Three tones and an outline, no dithering, no gradient."""
    ra, rb = ramp(a), ramp(b)
    h, w = len(art), max(len(r) for r in art)
    art = [r.ljust(w, ".") for r in art]
    fill = lambda x, y: 0 <= x < w and 0 <= y < h and art[y][x] != "."
    edge = lambda x, y: fill(x, y) and not all(fill(x + dx, y + dy) for dx, dy in ((0, 1), (0, -1), (1, 0), (-1, 0)))
    px = [[(0, 0, 0, 0)] * w for _ in range(h)]
    for y in range(h):
        for x in range(w):
            c = art[y][x]
            if c == ".":
                continue
            if c == "e":
                px[y][x] = icon.colour(eye)
            elif c in "odml":
                px[y][x] = ra[RAMP[c]]
            elif c in "ODML":
                px[y][x] = rb[RAMP[c.lower()]]
            else:
                rp = ra if c == "#" else rb
                up, dn, lf, rt = (not fill(x, y - 1), not fill(x, y + 1), not fill(x - 1, y), not fill(x + 1, y))
                if up or dn or lf or rt:
                    px[y][x] = ra[0] if (dn or rt) else ra[1]
                else:
                    lit, dim = edge(x, y - 1) or edge(x - 1, y), edge(x, y + 1) or edge(x + 1, y)
                    px[y][x] = rp[2] if lit == dim else (rp[3] if lit else rp[1])
    return px


# --- the parts. slot, id, title, anchor (top-left on the cell), art, main colour, trim colour, eye colour.

HEAD = """
.######.
########
########
##e##e##
##e##e##
########
########
.######.""".split()
HEAD_SMALL = """
.####.
######
#e##e#
######
######
.####.""".split()
HAIR = """
..####..
.######.
########
########
##....##
#......#""".split()
HAIR_SMALL = """
.####.
######
######
#....#""".split()
HOOD = """
...####...
..######..
.########.
##########
##########
##########
##......##
##......##
##......##
###....###
.########.
..######..""".split()
HELM = """
.########.
##########
##########
++++++++++
##########
##..++..##
##..++..##
.#......#.""".split()
ROBE = """
..########..
.##########.
############
##d##++##d##
##d##++##d##
##d##++##d##
##d##++##d##
##d##++##d##
##d##++##d##
++d++++++d++
.##########.
.####++####.
.####++####.
.####++####.
####d++d####
############
++++++++++++
############""".split()
TUNIC = """
..########..
.##########.
############
##d######d##
##d######d##
##d######d##
##d######d##
++d++++++d++
.##########.
.##########.""".split()
MAIL = """
..########..
.##++++++##.
++########++
++d######d++
##d######d##
##d######d##
##d######d##
++d++++++d++
.##########.
.##########.
.##########.""".split()
LEGS = """
##########
####..####
####..####
####..####
####..####
####..####
####..####""".split()
BOOTS = """
.####..####.
.####..####.
#####..#####
#####..#####""".split()
GAUNTLETS = """
##........##
##........##
##........##
oo........oo""".split()
HANDS = """
lm........lm
mm........mm
md........md
oo........oo""".split()
STAFF = """
..+++...
.+++++..
.+++++..
..+++...
...m....
...m....
...m....
...m....
...m....
...m....
...m....
...m....
...m....
...m....
...m....
...m....
...m....
...m....
...m....
...m....
...m....
...m....
...m....
...m....
...m....
...m....
...m....
""".split()
PLATE = """
..########..
++########++
++########++
++d######d++
##d######d##
##d######d##
##d######d##
++d++++++d++
.##########.
.##########.
.##########.""".split()
BLADE = """
.#.
.##
.##
.##
.##
.##
.##
.##
.##
.##
.##
+++
.m.
.m.
.m.""".split()
CAPE = """
..##########..
.############.
##############
##############
##############
##############
##############
##############
##############
##############
##############
##############
##############
##############
.############.
..##########..""".split()

#        slot, id, title, anchor, art, main, trim, eye
PARTS = [
    ("head", "human_pale_ember", "Pale human face, ember eyes", (8, 5), HEAD, SKIN["pale"], SKIN["pale"], "#ff8a2a"),
    ("head", "human_tan", "Tan human face", (8, 5), HEAD, SKIN["tan"], SKIN["tan"], "#2a1a1a"),
    ("head", "small_tan", "Small folk face (1 px eyes)", (9, 7), HEAD_SMALL, SKIN["tan"], SKIN["tan"], "#2a1a1a"),
    ("helmet", "hood_scholar", "Scholar's hood", (7, 2), HOOD, "#4b3070", "#4b3070", "#000000"),
    ("helmet", "hair_short", "Short hair", (8, 3), HAIR, "#6b4a2e", "#6b4a2e", "#000000"),
    ("helmet", "hair_small", "Small folk hair", (9, 5), HAIR_SMALL, "#a0522d", "#a0522d", "#000000"),
    ("helmet", "helm_open", "Open helm", (7, 3), HELM, "#8c95a6", "#c9a24a", "#000000"),
    ("armor", "robe_scholar", "Scholar's robe", (6, 12), ROBE, "#5a3d85", "#d9a441", "#000000"),
    ("armor", "tunic_cloth", "Cloth tunic", (6, 12), TUNIC, "#6f8f4e", "#7a5232", "#000000"),
    ("armor", "mail_hauberk", "Mail hauberk", (6, 12), MAIL, "#8c95a6", "#c9a24a", "#000000"),
    ("legs", "trousers_dark", "Dark trousers", (7, 21), LEGS, "#3d3552", "#3d3552", "#000000"),
    ("legs", "trousers_brown", "Brown trousers", (7, 21), LEGS, "#6b5238", "#6b5238", "#000000"),
    ("legs", "chausses_mail", "Mail chausses", (7, 21), LEGS, "#7d8696", "#7d8696", "#000000"),
    ("boots", "boots_soft", "Soft boots", (6, 27), BOOTS, "#4a3426", "#4a3426", "#000000"),
    ("boots", "boots_plate", "Plated boots", (6, 27), BOOTS, "#8c95a6", "#8c95a6", "#000000"),
    ("gloves", "gloves_cloth", "Cloth gloves", (6, 20), HANDS, "#a88c62", "#a88c62", "#000000"),
    ("gloves", "hands_bare", "Bare hands", (6, 20), HANDS, SKIN["tan"], SKIN["tan"], "#000000"),
    ("gloves", "gauntlets_steel", "Steel gauntlets", (6, 20), GAUNTLETS, "#8c95a6", "#8c95a6", "#000000"),
    ("head", "human_ashen", "Ashen human face, violet eyes", (8, 5), HEAD, "#b9b2c4", "#b9b2c4", "#c07bff"),
    ("helmet", "hood_garbulon", "Garbulon's hood", (7, 2), HOOD, "#2a2745", "#2a2745", "#000000"),
    ("armor", "robe_garbulon", "Garbulon's robe", (6, 12), ROBE, "#2a2745", "#6f9a5b", "#000000"),
    ("armor", "plate_harness", "Plate harness", (6, 12), PLATE, "#a9b1bf", "#7a8294", "#000000"),
    ("accessory", "blade_steel", "Steel blade", (17, 8), BLADE, "#b4bccb", "#c9a24a", "#000000"),
    ("accessory", "staff_ember", "Ember staff", (15, 4), STAFF, "#6b4a2f", "#ff8a2a", "#000000"),
    ("accessory", "cape_red", "Red cape", (5, 13), CAPE, "#9a2f3a", "#9a2f3a", "#000000"),
]

# --- the quadruped set: tail, legs, body, head in three sizes, facing right (Paperdoll.slots = QUAD_SLOTS, rig = QUAD_RIG).
# Body, legs and tail are drawn by rule (rect(), legs(), tail()), so a new size is a row in QUAD; the heads are drawn by hand.
QUAD_SLOTS = ("tail", "legs", "body", "head")  # bottom to top: the body covers the leg tops and the tail's root, the head the shoulder
# pose -> slot -> pixels. left coils the beast back (a hit reels it, an attack winds up), right lunges (the head furthest, the legs planted);
# idle 2 breathes. A quadruped has no hands: attacking = left, right is a lunge.
QUAD_RIG = {
    "left": {"body": (-1, 1), "head": (-2, 2), "tail": (0, 1)},
    "right": {"body": (1, 0), "head": (2, 0), "tail": (0, -1)},
    "idle2": {"body": (0, 1), "head": (0, 1), "tail": (0, 1)},
}
EYE_WOLF = "#f0b030"
# size -> cell, then each slot's anchor and measures (body w x h, legs w x h, tail w x h)
QUAD = {
    "small": {"cell": (16, 20), "body": ((3, 10), 8, 4), "legs": ((3, 12), 8, 6), "head": (7, 7), "tail": ((1, 11), 4, 4)},
    "medium": {"cell": (24, 32), "body": ((5, 19), 13, 6), "legs": ((5, 23), 13, 8), "head": (11, 15), "tail": ((1, 20), 6, 5)},
    "large": {"cell": (32, 32), "body": ((7, 16), 17, 8), "legs": ((7, 21), 17, 9), "head": (17, 8), "tail": ((1, 17), 8, 6)},
}
QUAD_HEADS = {
    "small": """
.#.#...
.#####.
#e#####
#######
.######
..###..""".split(),
    "medium": """
..#..#.....
..##.##....
.#######...
.##e#####..
.##########
.#########.
..#######..
...#####...""".split(),
    "large": """
..#...#......
..##.###.....
..########...
.##########..
.###e########
.#############
.############.
..###########.
...#########..
....#######...""".split(),
}


def rect(w, h):
    """A body: round-cornered, the lowest rows the belly (trim)."""
    rows = []
    for y in range(h):
        inset = 2 if y == 0 else 1 if y in (1, h - 1) else 0
        ch = "+" if y >= h - 2 else "#"
        rows.append("." * inset + ch * (w - 2 * inset) + "." * inset)
    rows[-1] = rows[-1].replace("#", "+")
    return rows


def legs(w, h):
    """Four legs from the side: near hind and near front (#) at the ends, the far ones (+, darker) tucked inside them, the lowest row a paw."""
    lw = max(2, w // 4)
    rows = []
    for y in range(h):
        row = ["."] * w
        for x0, n, ch in ((lw, lw - 1, "+"), (w - lw - (lw - 1), lw - 1, "+"), (0, lw, "#"), (w - lw, lw, "#")):
            for x in range(x0, x0 + n):
                row[x] = ch
        if y == h - 1:
            row[lw] = "#"  # the hind paw reaches back, the front paw forward
            row[w - lw - 1] = "#"
        rows.append("".join(row))
    return rows


def tail(w, h):
    """A tail hanging down and away from the rump (its root top right, its tip bottom left): a diagonal stroke."""
    k = max(2, w // 2)
    return ["." * round((w - k) * (1 - y / max(1, h - 1))) + "#" * k + "." * round((w - k) * y / max(1, h - 1)) for y in range(h)]


def quad_parts(kind, size, fur, belly, dark):
    """The PARTS rows of one kind of beast (an id like "wolf") at a size: its tail, legs, body and head."""
    out = []
    for q in (QUAD[size],):
        (bx, by), bw, bh = q["body"]
        (lx, ly), lw, lh = q["legs"]
        (tx, ty), tw, th = q["tail"]
        out += [("tail", "%s_tail_%s" % (kind, size), "%s tail (%s)" % (kind.title(), size), (tx, ty), tail(tw, th), fur, fur, "#000000"),
                ("legs", "%s_legs_%s" % (kind, size), "%s legs (%s)" % (kind.title(), size), (lx, ly), legs(lw, lh), fur, dark, "#000000"),
                ("body", "%s_body_%s" % (kind, size), "%s body (%s)" % (kind.title(), size), (bx, by), rect(bw, bh), fur, belly, "#000000"),
                ("head", "%s_head_%s" % (kind, size), "%s head (%s)" % (kind.title(), size), q["head"], QUAD_HEADS[size], fur, belly, EYE_WOLF)]
    return out


PARTS += (quad_parts("wolf", "medium", "#9aa0ab", "#c9ccd2", "#6f7480") + quad_parts("wolfdark", "large", "#5b5f6b", "#8d919c", "#3c3f49")
          + quad_parts("wolfpup", "small", "#b09a78", "#d9c9a8", "#80704f"))

BEHIND = {"cape_red"}  # accessories drawn under every layer
# a set: a set: id, title, armor, legs, boots, gloves, helmet (None: none)
SETS = [
    ("scholar", "Scholar's vestments", "robe_scholar", "trousers_dark", "boots_soft", "gloves_cloth", "hood_scholar"),
    ("soldier", "Soldier's harness", "mail_hauberk", "chausses_mail", "boots_plate", "gauntlets_steel", "helm_open"),
    ("garbulon", "Garbulon's vestments", "robe_garbulon", "trousers_dark", "boots_soft", "gloves_cloth", "hood_garbulon"),
    ("peasant", "Peasant's clothes", "tunic_cloth", "trousers_brown", "boots_soft", "hands_bare", None),
]


def part_path(slot, pid):
    return "Parts/%s/%s-ai" % (slot, pid)


def draw_parts(dry=False):
    write_dolls(dry)
    wear_items(dry)
    for slot, pid, title, anchor, art, a, b, eye in PARTS:
        path = part_path(slot, pid)
        px = shade(art, a, b, eye)
        icon.save(path + ".png", len(px[0]), len(px), px, dry)
        behind = pid in BEHIND
        write(path + ".tres", '[gd_resource type="Resource" script_class="SpritePart" format=3]\n\n'
              '[ext_resource type="Script" path="res://addons/paperdoll/sprite_part.gd" id="1_part"]\n'
              '[ext_resource type="Texture2D" path="res://%s.png" id="2_tex"]\n\n[resource]\nscript = ExtResource("1_part")\n'
              'slot = &"%s"\ntexture = ExtResource("2_tex")\nanchor = Vector2i(%d, %d)\n%stitle = "%s"\nai = true\n'
              % (path, slot, anchor[0], anchor[1], "behind = true\n" if behind else "", title), dry)
    for sid, title, *wear in SETS:
        slots = ("armor", "legs", "boots", "gloves", "helmet")
        ids = [(s, w) for s, w in zip(slots, wear) if w]
        ext = "".join('[ext_resource type="Resource" path="res://%s.tres" id="%d_%s"]\n' % (part_path(s, w), i + 2, s) for i, (s, w) in enumerate(ids))
        body = "".join('%s = ExtResource("%d_%s")\n' % (s, i + 2, s) for i, (s, w) in enumerate(ids))
        write("Parts/sets/%s-ai.tres" % sid, '[gd_resource type="Resource" script_class="ArmorSet" format=3]\n\n'
              '[ext_resource type="Script" path="res://addons/paperdoll/armor_set.gd" id="1_set"]\n%s\n[resource]\n'
              'script = ExtResource("1_set")\ntitle = "%s"\nai = true\n%s' % (ext, title, body), dry)


# dolls: id, set (or None), head, parts [(slot, id)], quadruped size (None: a humanoid on the 24x32 cell)
DOLLS = [
    ("garbulon_priest", "garbulon", ("head", "human_ashen"), [], None),
    ("wolf", None, ("head", "wolf_head_medium"), [("tail", "wolf_tail_medium"), ("legs", "wolf_legs_medium"), ("body", "wolf_body_medium")], "medium"),
    ("wolf_alpha", None, ("head", "wolfdark_head_large"), [("tail", "wolfdark_tail_large"), ("legs", "wolfdark_legs_large"), ("body", "wolfdark_body_large")], "large"),
    ("wolf_pup", None, ("head", "wolfpup_head_small"), [("tail", "wolfpup_tail_small"), ("legs", "wolfpup_legs_small"), ("body", "wolfpup_body_small")], "small"),
]
# what an item shows on a doll wearer (Item.parts), by item file: the part ids, slot by slot
ITEM_PARTS = {
    "gambeson": [("armor", "tunic_cloth")],
    "robe": [("armor", "robe_scholar")],
    "habergeon": [("armor", "mail_hauberk")],
    "brigandine": [("armor", "mail_hauberk"), ("legs", "chausses_mail"), ("boots", "boots_plate")],
    "half_plate": [("armor", "plate_harness"), ("legs", "chausses_mail"), ("gloves", "gauntlets_steel")],
    "plate": [("armor", "plate_harness"), ("legs", "chausses_mail"), ("boots", "boots_plate"), ("gloves", "gauntlets_steel"), ("helmet", "helm_open")],
    "staff": [("accessory", "staff_ember")],
    "broadsword": [("accessory", "blade_steel")],
    "rapier": [("accessory", "blade_steel")],
    "dagger": [("accessory", "blade_steel")],
}


def tres_value(v):
    if isinstance(v, tuple):
        return "Vector2i(%d, %d)" % v
    return "{\n%s\n}" % ",\n".join('&"%s": %s' % (k, tres_value(x)) for k, x in v.items())


def write_dolls(dry=False):
    for did, sid, head, parts, size in DOLLS:
        ids = [("set", "Parts/sets/%s-ai" % sid)] if sid else []
        ids += [("head", part_path(*head))] + [("p%d" % i, part_path(s, w)) for i, (s, w) in enumerate(parts)]
        ext = "".join('[ext_resource type="Resource" path="res://%s.tres" id="%s"]\n' % (p, i) for i, p in ids)
        cell = QUAD[size]["cell"] if size else CELL
        body = 'script = ExtResource("1_doll")\ncell = Vector2i(%d, %d)\n' % cell
        if sid:
            body += 'armor_set = ExtResource("set")\n'
        body += 'head = ExtResource("head")\n'
        if parts:
            body += 'parts = Array[ExtResource("2_part")]([%s])\n' % ", ".join('ExtResource("p%d")' % i for i in range(len(parts)))
        if size:
            body += "slots = Array[StringName]([%s])\nrig = %s\n" % (", ".join('&"%s"' % s for s in QUAD_SLOTS), tres_value(QUAD_RIG))
        write("Dolls/%s.tres" % did, '[gd_resource type="Resource" script_class="Paperdoll" format=3]\n\n'
              '[ext_resource type="Script" path="res://addons/paperdoll/paperdoll.gd" id="1_doll"]\n'
              '[ext_resource type="Script" path="res://addons/paperdoll/sprite_part.gd" id="2_part"]\n%s\n[resource]\n%s' % (ext, body), dry)


def wear_items(dry=False):
    """Item.parts for ITEM_PARTS: the part ids added to the item's .tres (replaced if already there)."""
    import re
    for item, ps in ITEM_PARTS.items():
        path = "Items/%s.tres" % item
        text = read(path)
        text = re.sub(r"^parts = .*\n", "", text, flags=re.M)
        text = re.sub(r'^\[ext_resource type="(?:Resource|Script)" path="res://(?:Parts/|addons/paperdoll/)[^\n]*\n', "", text, flags=re.M)
        ext = '[ext_resource type="Script" path="res://addons/paperdoll/sprite_part.gd" id="pd_part"]'
        for i, (s, w) in enumerate(ps):
            ext += '\n[ext_resource type="Resource" path="res://%s.tres" id="pd_%d"]' % (part_path(s, w), i)
        text = tres.add_ext(text, ext)
        text = text.rstrip("\n") + '\nparts = Array[ExtResource("pd_part")]([%s])\n' % ", ".join('ExtResource("pd_%d")' % i for i in range(len(ps)))
        write(path, text, dry)


def godot(*args):
    r = subprocess.run(["godot", "--headless", "--path", ROOT, "-s", "Util/paperdoll_bake.gd", "--"] + list(args), capture_output=True, text=True)
    print(r.stdout.strip())
    if r.returncode or "SCRIPT ERROR" in r.stdout + r.stderr:
        die("godot failed:\n" + r.stdout + r.stderr)


def bake(doll, name):
    if not exists(doll + ".tres"):
        die("%s.tres: no such doll" % doll)
    godot("bake", "res://%s.tres" % doll, name)
    import anim
    class A:
        targets, all, dry_run = ["Units/" + name], False, False
    anim.setup(A)
    import_project()


def shots(out):
    os.makedirs(out, exist_ok=True)
    godot("shots", os.path.abspath(out))


def check(_a=None):
    problems = []
    for slot, pid, *_ in PARTS:
        path = part_path(slot, pid)
        for ext in (".png", ".tres"):
            if not exists(path + ext):
                problems.append("%s%s missing (python3 Util/paperdoll.py parts)" % (path, ext))
        if exists(path + ".tres") and "ai = true" not in read(path + ".tres"):
            problems.append("%s.tres: AI art without ai = true (shown without ' ??')" % path)
    for top, _, files in os.walk(os.path.join(ROOT, "Parts")):
        for f in files:
            if "?" in f:
                problems.append("%s: '?' can't be in a file name (Windows export); mark AI art '-ai'" % f)
            if f.endswith(".png") and "-ai" not in f:
                problems.append("%s: not AI-marked (-ai); a person-drawn one is fine: delete this line's check" % f)
    for sid, *_ in SETS:
        if not exists("Parts/sets/%s-ai.tres" % sid):
            problems.append("Parts/sets/%s-ai.tres missing" % sid)
    for p in problems:
        print(p)
    print("paperdoll.py check: %s" % ("%d problem(s)" % len(problems) if problems else "ok"))
    return 1 if problems else 0


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)
    p = sub.add_parser("parts")
    p.add_argument("--dry-run", action="store_true")
    b = sub.add_parser("bake")
    b.add_argument("doll")
    b.add_argument("name")
    s = sub.add_parser("shots")
    s.add_argument("dir")
    sub.add_parser("check")
    a = ap.parse_args()
    if a.cmd == "parts":
        draw_parts(a.dry_run)
        if not a.dry_run:
            import_project()
    elif a.cmd == "bake":
        bake(a.doll, a.name)
    elif a.cmd == "shots":
        shots(a.dir)
    else:
        sys.exit(check())


if __name__ == "__main__":
    main()
