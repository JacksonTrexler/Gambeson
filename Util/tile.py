#!/usr/bin/env python3
"""Gambeson tile authoring: a kind of ground (Terrain/<id>.tres), its placeholder art (Tiles/<id>.png), and
optionally a tile carrying it in a scene's tile set, ready to paint in the editor.

  python3 Util/tile.py new sand --tags sand,loose,rough --enter 2 --color "#d8c48a" [--glyph Sa] \\
      [--effect "stat=movement amount=-1"] [--afflicts "stat=luck amount=-1 name=Sandblind" --turns 2] \\
      [--at-end "stat=regen amount=0.1"] [--set exit=1] [--set depth=2] [--scene museum] [--human] [--dry-run]
  python3 Util/tile.py part turf --kind ground --name Turf --tags grass --slot ground=plant.turf --set cuts=0.3,0.62,0.78 [--human]
  python3 Util/tile.py art grass --parts turf,tufts [--edge edge_soft] [--priority 3] [--ramp ground=plant.moss] [--variation 16] [--alpha 1]
  python3 Util/tile.py new bog --words "green wet glowy" [--on-turn-end poison] [--on-step W] [--human]   (through `Util/god tile`: TileOps)
  python3 Util/tile.py check

Tile parts (docs/plans/tileparts.md): `part` writes Assets/tiles/parts/<id>.tres (TilePart.gd's fields are its vocabulary);
`art` gives a terrain a TileLook from parts, merges the parts' tags into its tags, and renders its 1x icon (Tiles/<id>.png, its
look) and reference sheet through Util/tileforge.py. A terrain without `art` keeps its look and path exactly.

Terrain.gd's fields are the vocabulary: --set key=value sets any of them (concealment, looks_like, dice,
damage_tags, passes, drag, brittle...). Effects use Effect.gd's stats ("stat=mitigate amount=0.5 tags=fire").
A tile Battle.paint()s gets its art from Terrain.look, so a scene needs --scene only to paint it by hand.
Replace Tiles/<id>.png with art any time (32x32). An AI-made name gets " ??" (CLAUDE.md); --human for a
name a person gave.
"""
import argparse, json, os, re, sys

from tres import Doc, ai_name, die, exists, files, import_project, literal, read, readers, sections, typed, write, add_ext, free_id, ext_id_for
import icon

TERRAIN = "res://Scripts/Terrain.gd"
EFFECT = "res://Scripts/Effect.gd"


def fields():  # Terrain.gd's @export vars: what --set may name
    return set(re.findall(r"^@export(?:_\w+\([^)]*\))? var (\w+)", read("Scripts/Terrain.gd"), re.M))


def terrain_tres(a):
    d = Doc('[gd_resource type="Resource" script_class="Terrain" format=3]')
    d.props = ["script = " + d.res("Script", TERRAIN), 'name = "%s"' % ai_name(a.name, a.human),
               "look = " + d.res("Texture2D", "res://Tiles/%s.png" % a.id)]
    for key in ("enter", "turns"):
        if getattr(a, key) is not None:
            d.props.append("%s = %d" % (key, getattr(a, key)))
    if a.tags:
        d.props.append("tags = " + literal("tags", a.tags))
    for key, specs in (("effects", a.effect), ("afflicts", a.afflicts), ("at_end", a.at_end)):
        if specs:
            refs = [d.effect("Effect_%s_%d" % (key, i + 1), s, a.human) for i, s in enumerate(specs)]
            d.props.append("%s = %s" % (key, typed(EFFECT, d, refs)))
    known = fields()
    for kv in a.set:
        k, _, v = kv.partition("=")
        k in known or die("--set %s: Terrain.gd has no such field (%s)" % (k, ", ".join(sorted(known))))
        d.props.append("%s = %s" % (k, literal(k, v)))
    return d.text()


def add_to_scene(scene, tid):
    p = "Scenes/%s.tscn" % scene
    exists(p) or die("--scene %s: no %s" % (scene, p))
    text = read(p)
    secs = sections(text)
    ts = next((s for s in secs if s["kind"] == "sub_resource" and s["attrs"].get("type") == "TileSet"), None) or die("%s has no TileSet" % p)
    taken = [int(m) for m in re.findall(r"^sources/(\d+) = ", text, re.M)]
    n = max(taken) + 1 if taken else 0
    tex, ter = free_id(secs, "tile_" + tid), free_id(secs, "t_" + tid)
    text = add_ext(text, '[ext_resource type="Texture2D" path="res://Tiles/%s.png" id="%s"]\n[ext_resource type="Resource" path="res://Terrain/%s.tres" id="%s"]' % (tid, tex, tid, ter))
    atlas = free_id(sections(text), "Atlas_" + tid)
    block = '[sub_resource type="TileSetAtlasSource" id="%s"]\ntexture = ExtResource("%s")\ntexture_region_size = Vector2i(32, 32)\n0:0/0 = 0\n0:0/0/custom_data_0 = ExtResource("%s")\n\n' % (atlas, tex, ter)
    head = '[sub_resource type="TileSet" id="%s"]' % ts["attrs"]["id"]
    text = text.replace(head, block + head, 1)
    last = list(re.finditer(r"^sources/\d+ = .*$", text, re.M))[-1]
    text = text[:last.end()] + '\nsources/%d = SubResource("%s")' % (n, atlas) + text[last.end():]
    return p, text, n


def new(a):
    tid = a.id
    re.fullmatch(r"[a-z][a-z0-9_]*", tid) or die("the id is a file name: lower_snake (sand, hot_coals)")
    exists("Terrain/%s.tres" % tid) and die("Terrain/%s.tres exists" % tid)
    a.name = a.name or tid.replace("_", " ").title()
    if a.words:  # said in words: the Tile tab's verbs through god tile (TileOps), the one process people and agents share
        return words(a)
    out = [("Terrain/%s.tres" % tid, terrain_tres(a))]
    if a.scene:
        p, text, n = add_to_scene(a.scene, tid)
        if a.dry_run:
            print("--- would add to %s: source %d, a tile carrying Terrain/%s.tres ---" % (p, n, tid))
        else:
            out.append((p, text))
            print("%s: source %d paints it" % (p, n))
    for p, text in out:
        write(p, text, a.dry_run)
    for t in filter(None, (a.tags or "").split(",")):  # what its tags will do: the rules that ask about each
        r = readers(t.strip())
        print("tag %s: %s" % (t, "read by " + ", ".join(r) if r else "no rule reads it yet - flavour, or wire one (new-mechanic)"))
    icon.tile(tid, icon.colour(a.color), a.glyph or a.name[:2], a.dry_run)
    if a.dry_run:
        return 0
    import_project()
    print("\nnext: a test (Tests/<id>_test.gd: b.paint(c, load(\"res://Terrain/%s.tres\")), then what it does to a unit on it),"
          " the Glossary if it brings a new word, then `python3 Util/tile.py check` and the tests (.claude/skills/new-tile)" % tid)
    return check()


def words(a):
    import os, subprocess
    re.sub(r"[^a-z0-9]+", "_", a.name.lower()).strip("_") == a.id or die("--words: the name must make the id (%s -> %s)" % (a.name, a.id))
    cmd = [os.path.join(os.path.dirname(os.path.abspath(__file__)), "god"), "tile", a.name] + a.words.split()
    cmd += ["--on-turn-end", a.on_turn_end] if a.on_turn_end else []
    cmd += ["--on-step", a.on_step] if a.on_step else []
    cmd += [] if a.human else ["--agent"]
    if a.dry_run:
        print(" ".join(cmd))
        return 0
    return subprocess.call(cmd)


PART = "res://Scripts/Tiles/TilePart.gd"
LOOK = "res://Scripts/Tiles/TileLook.gd"


def part(a):
    import tileforge as tf
    re.fullmatch(r"[a-z][a-z0-9_]*", a.id) or die("the id is a file name: lower_snake (turf, edge_soft)")
    a.kind in tf.PART_KINDS or die("--kind %s: one of %s" % (a.kind, ", ".join(tf.PART_KINDS)))
    p = "Assets/tiles/parts/%s.tres" % a.id
    d = Doc('[gd_resource type="Resource" script_class="TilePart" format=3]')
    d.props = ["script = " + d.res("Script", PART), 'id = &"%s"' % a.id,
               'name = "%s"' % ai_name(a.name or a.id.replace("_", " ").capitalize(), a.human), 'kind = &"%s"' % a.kind]
    if a.tags:
        d.props.append("tags = Array[StringName]([%s])" % ", ".join('&"%s"' % t.strip() for t in a.tags.split(",")))
    if a.slot:
        pairs = [kv.partition("=") for kv in a.slot]
        for k, _, v in pairs:
            v in tf.RAMPS or die("--slot %s=%s: no such ramp (%s)" % (k, v, ", ".join(sorted(tf.RAMPS))))
        d.props.append("slots = Dictionary[StringName, StringName]({%s})" % ", ".join('&"%s": &"%s"' % (k, v) for k, _, v in pairs))
    for kv in a.set:
        k, _, v = kv.partition("=")
        k in tf.PART_DEF or die("--set %s: TilePart.gd has no such field (%s)" % (k, ", ".join(sorted(tf.PART_DEF))))
        was = tf.PART_DEF[k]
        if re.fullmatch(r"Vector2i?\(.*\)", v):  # a constructor as written: offset=Vector2i(10, 10)
            d.props.append("%s = %s" % (k, v))
        elif isinstance(was, list) and k == "bleeds":  # ground part ids a grid edge creeps into
            d.props.append("%s = Array[StringName]([%s])" % (k, ", ".join('&"%s"' % x.strip() for x in v.split(","))))
        elif isinstance(was, list):
            d.props.append("%s = Array[float]([%s])" % (k, ", ".join(repr(float(x)) for x in v.split(","))))
        elif isinstance(was, bool):
            d.props.append("%s = %s" % (k, "true" if v in ("1", "true") else "false"))
        elif isinstance(was, int):
            d.props.append("%s = %d" % (k, int(v)))
        elif isinstance(was, float):
            d.props.append("%s = %r" % (k, float(v)))
        elif isinstance(was, tuple):
            c = v.lstrip("#")
            d.props.append("%s = Color(%s)" % (k, ", ".join("%.8g" % (int(c[i:i + 2], 16) / 255.0) for i in (0, 2, 4)) + ", 1"))
        else:
            d.props.append('%s = &"%s"' % (k, v))
    for st in a.stroke:  # a drawn part's polylines: "tone x,y x,y ..."
        re.fullmatch(r"[0-3]( -?\d+,-?\d+)+", st.strip()) or die("--stroke %r: \"tone x,y x,y ...\", tone 0-3" % st)
    if a.stroke:
        d.props.append("strokes = PackedStringArray(%s)" % ", ".join(json.dumps(st.strip()) for st in a.stroke))
    for sp in a.sprite:
        exists(sp.replace("res://", "")) or die("--sprite %s: no such file" % sp)
    if a.sprite and a.kind == "prop":
        len(a.sprite) == 1 or die("--sprite: a prop has one sprite")
        d.props.append("sprite = " + d.res("Texture2D", a.sprite[0]))
    elif a.sprite:
        d.props.append("sprites = Array[Texture2D]([%s])" % ", ".join(d.res("Texture2D", sp) for sp in a.sprite))
    write(p, d.text(), a.dry_run)  # a .tres needs no import
    return 0


def px(a):
    """`px <part> <tone|clear> x,y ...`: TileOps._px on a part file. Each cell becomes the opaque grey whose luma reads back as that tone of the part's
    first-slot ramp (grey = (tone * 256 + n - 1) // n), or clear; `clear` alone wipes; a blank canvas is saved as none. Godot's saved format."""
    import base64, tileforge as tf
    T = 32
    src = a.src or "Assets/tiles/parts/%s.tres" % a.part
    p = tf.load_part("res://" + src) if not os.path.isabs(src) else tf.load_part(src)
    p["kind"] == "drawn" and p["slots"] or die("px %s: not a drawn part with a slot" % a.part)
    n = len(tf.ramp(p, next(iter(p["slots"])), {"ramps": {}}))
    clear = a.tone == "clear"
    if not clear and not (a.tone.isdigit() and int(a.tone) < n):
        die("px %s %s: tone 0-%d or clear" % (a.part, a.tone, n - 1))
    if not a.cells and not clear:
        die("px %s %s: a tone wants cells x,y" % (a.part, a.tone))
    img = bytearray(p["pixels"]) if p["pixels"] and p["pixels_w"] == T else bytearray(T * T * 4)
    if not a.cells:
        img = bytearray(T * T * 4)
    grey = 0 if clear else (int(a.tone) * 256 + n - 1) // n
    for c in a.cells:
        m = re.fullmatch(r"(\d+),(\d+)", c)
        m and int(m[1]) < T and int(m[2]) < T or die("px: cell %r is not x,y inside the %d px tile" % (c, T))
        i = (int(m[2]) * T + int(m[1])) * 4
        img[i:i + 4] = bytes(4) if clear else bytes((grey, grey, grey, 255))
    text = read(src) if not os.path.isabs(src) else open(src, encoding="utf-8").read()
    text = re.sub(r'\[sub_resource type="Image" id="[^"]*"\]\ndata = \{.*?\n\}\n\n?', "", text, flags=re.S)
    text = re.sub(r"^pixels = .*\n", "", text, flags=re.M)
    if any(img[3::4]):
        sub = ('[sub_resource type="Image" id="Image_px"]\ndata = {\n"data": PackedByteArray("%s"),\n"format": "RGBA8",\n"height": %d,\n'
               '"mipmaps": false,\n"width": %d\n}\n\n' % (base64.b64encode(bytes(img)).decode(), T, T))
        text = text.replace("[resource]", sub + "[resource]", 1).rstrip("\n") + '\npixels = SubResource("Image_px")\n'
    if a.out:
        open(a.out, "w", encoding="utf-8").write(text)
        print("wrote", a.out)
        return 0
    write(src, text, False)
    return 0


def art(a):
    import tileforge as tf
    p = "Terrain/%s.tres" % a.id
    exists(p) or die("no %s" % p)
    ids = [x.strip() for x in a.parts.split(",") if x.strip()]
    for i in ids + [a.edge]:
        exists("Assets/tiles/parts/%s.tres" % i) or die("no part %s (python3 Util/tile.py part %s --kind ...)" % (i, i))
    kinds = [tf.load_part("res://Assets/tiles/parts/%s.tres" % i)["kind"] for i in ids]
    kinds.count("ground") == 1 or die("--parts: exactly one ground part (%s)" % ", ".join("%s:%s" % x for x in zip(ids, kinds)))
    tf.load_part("res://Assets/tiles/parts/%s.tres" % a.edge)["kind"] == "edge" or die("--edge %s: not an edge part" % a.edge)
    text = read(p)
    text = re.sub(r'\[sub_resource type="Resource" id="TileLook_art"\]\n(?:.+\n)*\n', "", text)  # a re-run replaces its art
    text = re.sub(r'^(art|look) = .*\n', "", text, flags=re.M)

    def ext(t, kind, path):
        secs = sections(t)
        rid = ext_id_for(secs, path)
        if rid:
            return t, rid
        rid = free_id(secs, re.sub(r"\W", "_", path.split("/")[-1].split(".")[0]))
        return add_ext(t, '[ext_resource type="%s" path="%s" id="%s"]' % (kind, path, rid)), rid

    text, part_s = ext(text, "Script", PART)
    text, look_s = ext(text, "Script", LOOK)
    refs = []
    for i in ids:
        text, rid = ext(text, "Resource", "res://Assets/tiles/parts/%s.tres" % i)
        refs.append(rid)
    text, edge = ext(text, "Resource", "res://Assets/tiles/parts/%s.tres" % a.edge)
    text, icon_id = ext(text, "Texture2D", "res://Tiles/%s.png" % a.id)
    lines = ['script = ExtResource("%s")' % look_s,
             "parts = Array[ExtResource(\"%s\")]([%s])" % (part_s, ", ".join('ExtResource("%s")' % r for r in refs)),
             'edge = ExtResource("%s")' % edge]
    if a.ramp:
        pairs = [kv.partition("=") for kv in a.ramp]
        for k, _, v in pairs:
            v in tf.RAMPS or die("--ramp %s=%s: no such ramp" % (k, v))
        lines.append("ramps = Dictionary[StringName, StringName]({%s})" % ", ".join('&"%s": &"%s"' % (k, v) for k, _, v in pairs))
    lines += ["priority = %d" % a.priority, "variation = %d" % a.variation]
    if a.alpha != 1.0:
        lines.append("alpha = %s" % a.alpha)
    text = text.replace("\n[resource]\n", '\n[sub_resource type="Resource" id="TileLook_art"]\n%s\n\n[resource]\n' % "\n".join(lines), 1)
    text = re.sub(r'^(script = ExtResource\("[^"]+"\)\nname = .*\n)', r'\1look = ExtResource("%s")\nart = SubResource("TileLook_art")\n' % icon_id, text, flags=re.M)
    implied = []
    for i in ids + [a.edge]:
        implied += [t for t in tf.load_part("res://Assets/tiles/parts/%s.tres" % i)["tags"] if t not in implied]
    m = re.search(r"^tags = Array\[StringName\]\(\[(.*)\]\)$", text, re.M)
    have = re.findall(r'&"([^"]+)"', m.group(1)) if m else []
    add = [t for t in implied if t not in have]
    if add:  # a part's tags merge into its terrain's (2.3): visuals and rules read one word
        new = "tags = Array[StringName]([%s])" % ", ".join('&"%s"' % t for t in have + add)
        text = text.replace(m.group(0), new) if m else text.rstrip("\n") + "\n" + new + "\n"
        print("%s: tags + %s (implied by its parts)" % (p, ", ".join(add)))
    write(p, text, a.dry_run)
    if a.dry_run:
        return 0
    tf._PARTS.clear()
    tf.render({a.id})
    import_project()
    return 0


def art_problems():
    import tileforge as tf
    out = []
    for tid, lk in tf.looks().items():
        tags = re.search(r"^tags = Array\[StringName\]\(\[(.*)\]\)$", read("Terrain/%s.tres" % tid), re.M)
        have = re.findall(r'&"([^"]+)"', tags.group(1)) if tags else []
        for pt in lk["parts"] + [lk["edge"]]:
            for t in pt["tags"]:
                t in have or out.append("Terrain/%s.tres: part %s implies tag %s, missing from its tags (python3 Util/tile.py art %s ...)" % (tid, pt["id"], t, tid))
    return out


def check(_a=None):
    problems = []
    if any("art = SubResource" in read(p) for p in files("Terrain", ".tres")):
        import tileforge as tf
        problems += art_problems()
        if tf.check(quiet=True):
            problems.append("tileforge check: problems above (python3 Util/tileforge.py check)")
        import tile_qa as tq  # the artifact gate (docs/tile-qa.md): findings above Util/tile_qa_baseline.json
        problems += ["tile_qa %s %s: %s (python3 Util/tile_qa.py sheet out.png)" % (f["code"], f["terrain"], f["msg"]) for f in tq.gate(tq.run())]
    for p in files("Terrain", ".tres"):
        tid = p[len("Terrain/"):-5]
        text = read(p)
        m = re.search(r'^look = ExtResource\("([^"]+)"\)', text, re.M)
        if m and not exists("Tiles/%s.png" % tid) and "Tiles/%s.png" % tid in text:
            problems.append("%s: its look, Tiles/%s.png, is missing (python3 Util/icon.py tile %s --color ...)" % (p, tid, tid))
        if exists("Tiles/%s.png" % tid) and not exists("Tiles/%s.png.import" % tid):
            problems.append("Tiles/%s.png: not imported (godot --headless --path . --import)" % tid)
    for p in files("Tiles", ".png"):
        tid = p[len("Tiles/"):-4]
        if tid != "placeholder" and not exists("Terrain/%s.tres" % tid):
            problems.append("%s: art for no terrain (renamed? move it with Terrain/%s.tres)" % (p, tid))
    for p in problems:
        print(p)
    print("tile.py check: %s" % ("%d problem(s)" % len(problems) if problems else "ok"))
    return 1 if problems else 0


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)
    n = sub.add_parser("new", help="a kind of ground, its art, and optionally a tile in a scene")
    n.add_argument("id", help="file name: sand -> Terrain/sand.tres, Tiles/sand.png")
    n.add_argument("--name", help="shown name (default: from the id; gets ?? unless --human)")
    n.add_argument("--human", action="store_true", help="a person named it: no ??")
    n.add_argument("--tags", help="comma separated: water,wet / rough / sticky / beneficial / detrimental")
    n.add_argument("--enter", type=int, help="movement to step on (default 1)")
    n.add_argument("--effect", action="append", default=[], help="on whoever stands on it: \"stat=regen amount=0.1\"")
    n.add_argument("--afflicts", action="append", default=[], help="put on whoever steps on it, for --turns")
    n.add_argument("--at-end", dest="at_end", action="append", default=[], help="put on whoever ends its side's turn on it")
    n.add_argument("--turns", type=int)
    n.add_argument("--set", action="append", default=[], help="any other Terrain field: key=value (exit=1, depth=2, concealment=2)")
    n.add_argument("--color", default="#8a8f7a", help="the placeholder's colour")
    n.add_argument("--glyph", help="up to 2 letters on the placeholder (default: its name's first two)")
    n.add_argument("--scene", help="also a tile carrying it in Scenes/<scene>.tscn's tile set (museum, meadows)")
    n.add_argument("--words", help="the tile said in words, through god tile (TileOps): \"green wet glowy\"; the other look flags are then unused")
    n.add_argument("--on-turn-end", dest="on_turn_end", help="with --words: an effect put on whoever ends a turn on it (poison: venom)")
    n.add_argument("--on-step", dest="on_step", help="with --words: an effect put on whoever steps on it")
    n.add_argument("--dry-run", action="store_true")
    pp = sub.add_parser("part", help="a tile part: Assets/tiles/parts/<id>.tres")
    pp.add_argument("id")
    pp.add_argument("--kind", required=True)
    pp.add_argument("--name", help="shown name (gets ?? unless --human)")
    pp.add_argument("--human", action="store_true")
    pp.add_argument("--tags", help="tags it implies on its terrain: wet, light")
    pp.add_argument("--slot", action="append", default=[], help="material slot=ramp: ground=plant.turf")
    pp.add_argument("--set", action="append", default=[], help="any TilePart field: key=value (cuts=0.3,0.6,0.8)")
    pp.add_argument("--stroke", action="append", default=[], help='a drawn part\'s polyline, "tone x,y x,y ..." (repeat for more)')
    pp.add_argument("--sprite", action="append", default=[], help="res://... PNG: a decal's sprites (repeat) or a prop's sprite, drawn in its ramp by luma")
    pp.add_argument("--dry-run", action="store_true")
    px_ = sub.add_parser("px", help="a drawn part's canvas: px <part> <tone|clear> x,y ... (the Godot px verb: TileOps)")
    px_.add_argument("part")
    px_.add_argument("tone", help="0..N-1 of the part's first-slot ramp, or clear")
    px_.add_argument("cells", nargs="*", help="x,y cells; clear alone wipes the canvas")
    px_.add_argument("--src", help="read this part file instead of Assets/tiles/parts/<part>.tres")
    px_.add_argument("--out", help="write here instead of over the part file")
    ar = sub.add_parser("art", help="a terrain's look from parts (Terrain.art), its icon and reference sheet")
    ar.add_argument("id")
    ar.add_argument("--parts", required=True, help="bottom-up, exactly one ground: turf,tufts")
    ar.add_argument("--edge", default="edge_soft")
    ar.add_argument("--ramp", action="append", default=[], help="slot=ramp over the parts' own: ground=liquid.deep")
    ar.add_argument("--priority", type=int, default=0, help="higher draws over lower at a transition")
    ar.add_argument("--variation", type=int, default=16, help="macro windows used, 1-16")
    ar.add_argument("--alpha", type=float, default=1.0, help="laid as a layer, how opaque it draws over the ground (fog 0.5, glass 0.6)")
    ar.add_argument("--dry-run", action="store_true")
    sub.add_parser("check", help="every terrain's art is there and imported; art draws what its parts say")
    a = ap.parse_args()
    sys.exit({"new": new, "part": part, "px": px, "art": art, "check": check}[a.cmd](a))


if __name__ == "__main__":
    main()
