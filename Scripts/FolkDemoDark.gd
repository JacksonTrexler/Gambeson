class_name FolkDemoDark
extends Node2D

# The dark demo (docs/folk/demo.md; Jackson, 2026-12-27: "demo scene of tired villager in a star nest, two nearby starmen, protected a
# randomized adventuring party, and a traditional adventuring party: classic Wizard, paladin, rogue, barbarian with 2h axe. map is dark,
# emissives should be more brilliant / visible and have greater visual impact on sprites"). Staged as: the two starmen float beside the
# star nest, guarding the tired villager dozing in it; the classic party comes in from the west, the randomized party (led by the
# energetic fighter) from the east; the gaunt death knight watches from the dark at the top. Every unit is a live FolkTree (runtime
# composition, nothing baked), lit by a FolkLightRig from its own lighting part tags. Dev scene: no game rule reads it.

const SCENE := "res://Scenes/folk_demo_dark.tscn"
const RUNTIME := "res://Assets/uv/folk/runtime/%s.json"
const TILES := "res://Assets/props/night-tiles-ai.png"
const NEST := "res://Assets/props/star-nest-%s-ai.png"
const NEST_SIDE := "res://Assets/props/star-nest-ai.json"
const FPS := 24.0

@export var manual := false  # stepped by hand (advance), as the capture does
@export var party_seed := 7  # the randomized party's seed

var rig: FolkLightRig
var map: TileMapLayer
var units := {}  # name -> {tree, plan: [[seconds, anim]], at}
var t := 0.0
var _emotes := {}  # name -> {steps, fps, loop_from, t}

# name -> [figure, cell top-left (px), faces left, plan: [[at seconds, animation or "emote:name"]] over a LOOP-second loop]
const LOOP := 8.0


func cast() -> Array:
	var party := FolkParty.party(party_seed, 3)
	return [
		["death_knight", "u-death-knight-ai", Vector2(232, 20), true, [[2.5, "attack"], [6.0, "ready"]]],
		["starman_w", "u-starman-ai", Vector2(176, 104), false, [[4.0, "cast"]]],
		["starman_e", "u-starman-ai", Vector2(272, 100), true, []],
		["villager", "u-villager-tired-ai", Vector2(224, 114), false, [[0.0, "emote:doze"], [4.0, "emote:sleep"]]],
		["wizard", "u-wizard-classic-ai", Vector2(30, 150), false, [[1.0, "cast"], [5.5, "cast"]]],
		["paladin", "u-paladin-ai", Vector2(76, 176), false, [[3.0, "attack"]]],
		["rogue", "u-rogue-hooded-ai", Vector2(48, 210), false, [[0.5, "attack"], [1.3, "attack.combo"], [5.0, "attack"]]],
		["barbarian", "u-barbarian-greataxe-ai", Vector2(104, 222), false, [[2.0, "attack"], [6.5, "attack.combo"]]],
		["fighter", "u-fighter-curly-ai", Vector2(366, 170), true, [[6.0, "attack"]]],
		["random_1", party[0], Vector2(410, 146), true, [[1.5, "attack"]]],
		["random_2", party[1], Vector2(398, 206), true, [[3.5, "attack"]]],
		["random_3", party[2], Vector2(436, 186), true, [[5.0, "attack"]]],
	]


func _ready() -> void:
	rig = FolkLightRig.new()
	rig.manual = manual
	add_child(rig)
	_lay_map()
	var side: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(NEST_SIDE))
	var nest_at := Vector2(220, 130)
	_sprite(NEST % "back", nest_at, rig.map_mat, 0)
	var front := _sprite(NEST % "front", nest_at, rig.map_mat, 1000)
	var stars := _stars(NEST % "front", NEST % "back", side)
	stars.position = nest_at
	stars.z_index = 1001
	stars.material = rig.glow_mat
	add_child(stars)
	rig.add_static(nest_at + Vector2(20, 8), side.get("light_tags", []))
	for c: Array in cast():
		var fig: Dictionary = UvFigure.json(RUNTIME % c[1]) if c[1] is String else c[1]
		var tr := FolkTree.new()
		tr.name = String(c[0])
		rig.add_tree(tr)
		add_child(tr)
		tr.build(fig)
		var at: Vector2 = c[2]
		tr.position = at + (Vector2(32, 0) if c[3] else Vector2.ZERO)
		tr.scale = Vector2(-1, 1) if c[3] else Vector2.ONE
		tr.z_index = int(at.y) + 32
		tr.repeat = false
		tr.play("idle", FPS)
		tr.playing = not manual
		tr.set_process(not manual)
		tr.finished.connect(_back_to_idle.bind(tr))
		units[String(c[0])] = {"tree": tr, "plan": c[4], "at": at}
	front.z_index = int(nest_at.y) + 40  # the nest's near rim over the villager's feet
	stars.z_index = front.z_index + 1
	rig.update()


# A dark night meadow: grass, a trodden path from west to east, star moss round the nest.
func _lay_map() -> void:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(32, 32)
	var src := TileSetAtlasSource.new()
	src.texture = load(TILES)
	src.texture_region_size = Vector2i(32, 32)
	for i in 5:
		src.create_tile(Vector2i(i, 0))
	ts.add_source(src, 0)
	map = TileMapLayer.new()
	map.tile_set = ts
	map.material = rig.map_mat
	map.z_index = -4096
	add_child(map)
	for y in 9:
		for x in 15:
			var v := posmod(x * 7 + y * 13 + (x * y) % 5, 3)
			var tile := Vector2i(v, 0)
			map.set_cell(Vector2i(x, y), 0, tile)


func _sprite(path: String, at: Vector2, mat: Material, z: int) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(path)
	s.centered = false
	s.position = at
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.material = mat
	s.z_index = z
	add_child(s)
	return s


# The nest's star motes alone (they shine: drawn full-bright over the woven twigs).
func _stars(front: String, back: String, side: Dictionary) -> Sprite2D:
	var a := (load(back) as Texture2D).get_image()
	var b := (load(front) as Texture2D).get_image()
	a.convert(Image.FORMAT_RGBA8)
	b.convert(Image.FORMAT_RGBA8)
	var lit: Array = (side.get("materials", {}) as Dictionary).get("light", [])
	var keep := {}
	for h: Variant in lit:
		keep[Color(String(h)).to_rgba32()] = true
	var img := Image.create_empty(a.get_width(), a.get_height(), false, Image.FORMAT_RGBA8)
	for src: Image in [a, b]:
		for y in src.get_height():
			for x in src.get_width():
				var c := src.get_pixel(x, y)
				if c.a8 > 0 and keep.has(c.to_rgba32()):
					img.set_pixel(x, y, c)
	var s := Sprite2D.new()
	s.texture = ImageTexture.create_from_image(img)
	s.centered = false
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return s


func _back_to_idle(tr: FolkTree) -> void:
	tr.play("idle", FPS)
	tr.playing = not manual


# Moves the whole scene on by dt: each unit's plan (an action at its time, then back to idle), the emotes, the trees, the lights.
func advance(dt: float) -> void:
	var before := fposmod(t, LOOP)
	t += dt
	var now := fposmod(t, LOOP)
	for nm: String in units:
		var u: Dictionary = units[nm]
		var tr: FolkTree = u["tree"]
		for step: Array in u["plan"]:
			var at := float(step[0])
			var hit := (before <= at and at < now) or (now < before and (at >= before or at < now)) or (t <= dt and at == 0.0)
			if hit:
				var what := String(step[1])
				if what.begins_with("emote:"):
					_emote(nm, what.substr(6))
				else:
					tr.play(what, FPS)
					tr.playing = not manual
		if manual:
			tr.advance(dt)
	for nm: String in _emotes:
		var e: Dictionary = _emotes[nm]
		e["t"] = float(e["t"]) + dt
		var steps: Array = e["steps"]
		var i := int(float(e["t"]) * float(e["fps"]))
		if bool(e["loop"]) and i >= steps.size():
			var lf := clampi(int(e["loop_from"]), 0, steps.size() - 1)
			i = lf + (i - lf) % (steps.size() - lf)
		var tr2: FolkTree = units[nm]["tree"]
		tr2.set_fx(steps[mini(i, steps.size() - 1)] if i < steps.size() or bool(e["loop"]) else {})
	if manual:
		rig.advance(dt)


# An emote (76-faces.json emotes) played on a tree: its steps as pose changes the tree lays over what it plays (as FolkFx does on a unit).
func _emote(nm: String, emote: String) -> void:
	var e := UvFolk.effect(emote)
	if e.is_empty():
		return
	var steps := FolkFx.scaled(e.get("steps", []), 1.0)
	_emotes[nm] = {"steps": steps, "fps": float(e.get("fps", 12)), "loop": bool(e.get("loop", false)),
		"loop_from": FolkFx.scaled_index(e.get("steps", []), int(e.get("loop_from", 0)), 1.0), "t": 0.0}


func _process(delta: float) -> void:
	if not manual:
		advance(delta)
