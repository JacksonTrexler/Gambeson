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
    ("accessory", "staff_ember", "Ember staff", (15, 4), STAFF, "#6b4a2f", "#ff8a2a", "#000000"),
    ("accessory", "cape_red", "Red cape", (5, 13), CAPE, "#9a2f3a", "#9a2f3a", "#000000"),
]
BEHIND = {"cape_red"}  # accessories drawn under every layer
# a set: a set: id, title, armor, legs, boots, gloves, helmet (None: none)
SETS = [
    ("scholar", "Scholar's vestments", "robe_scholar", "trousers_dark", "boots_soft", "gloves_cloth", "hood_scholar"),
    ("soldier", "Soldier's harness", "mail_hauberk", "chausses_mail", "boots_plate", "gauntlets_steel", "helm_open"),
    ("peasant", "Peasant's clothes", "tunic_cloth", "trousers_brown", "boots_soft", "hands_bare", None),
]


def part_path(slot, pid):
    return "Parts/%s/%s-ai" % (slot, pid)


def draw_parts(dry=False):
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
