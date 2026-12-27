class_name FolkDemoDark
extends Node2D

# The dark demo (docs/folk/demo.md; Jackson, 2026-12-27: "demo scene of tired villager in a star nest, two nearby starmen, protected a
# randomized adventuring party, and a traditional adventuring party: classic Wizard, paladin, rogue, barbarian with 2h axe. map is dark,
# emissives should be more brilliant / visible and have greater visual impact on sprites"). Staged as: the two starmen float beside the
# star nest, guarding the tired villager dozing in it; the classic party comes in from the west, the randomized party (led by the
# energetic fighter) from the east; the gaunt death knight watches from the dark at the top. Every unit is a live FolkTree (runtime
# composition, nothing baked), lit by a FolkLightRig from its own lighting part tags. Dev scene: no game rule reads it.

# Since 2026-12-27 (Jackson: "use gambeson starnest scenario: its in space, uses star tiles / use tile creator to spin up a few powered
# tiles: heal, empower, protect, energize, / negative: debuff, daze, damage / tone down darkness in demoscene slightly, unlit units should
# still be fairly visible, as if at night") the scene stands on a Starnest in the void: three generators grown from the nest's cell
# SPACING apart and wired by starpanes, star flooring laid by the Nexus's own rules (AstralNexus.layout(): platforms, walkways, Stardust),
# drawn through the battles' Ground layer (GroundLayer: the dual grid, each terrain's TileLook); the seven powered star tiles made with
# `Util/god tile ... --agent` lie under seven units, who show what each tile does (auras, energy, a squint, wounds).

const SCENE := "res://Scenes/folk_demo_dark.tscn"
const RUNTIME := "res://Assets/uv/folk/runtime/%s.json"
const NEST := "res://Assets/props/star-nest-%s-ai.png"
const NEST_SIDE := "res://Assets/props/star-nest-ai.json"
const FPS := 24.0
const CELLS := Vector2i(16, 10)  # the map (the screen shows 15 x 8.4 of it; one more each way so the dual grid covers the edges)
const T := 32
const NEST_CELL := Vector2i(7, 4)  # where the Starnest was cast: its first generator, the villager's nest on it
const GROWN: Array[Vector2i] = [Vector2i(-6, 0), Vector2i(6, 0)]  # the generators it grew, from the first (Starnest: a side times SPACING)
const SPUR := Vector2i(7, 1)  # a starpane run north from the nest, out over the void: the death knight's perch
const MAP_SEED := 2412  # the walkways' and Stardust's rolls (AstralNexus.layout's rng)
const FOOT := Vector2(0, -6)  # a unit's frame top-left from its cell's
# The powered tiles (Util/god tile, Terrain/*.tres): word -> [terrain, the unit standing on it]
const POWERED := {
	"heal": ["res://Terrain/healing_star.tres", "paladin"],
	"empower": ["res://Terrain/empowering_star.tres", "barbarian"],
	"protect": ["res://Terrain/warding_star.tres", "fighter"],
	"energize": ["res://Terrain/energizing_star.tres", "wizard"],
	"debuff": ["res://Terrain/withering_star.tres", "random_1"],
	"daze": ["res://Terrain/dazing_star.tres", "random_2"],
	"damage": ["res://Terrain/searing_star.tres", "random_3"],
}
# What each tile shows on the unit standing on it (folk tags, modifiers, emotes, injuries; docs/folk/demo.md)
const SHOWS := {
	"heal": {"part_tags": {"unit": ["aura=#7ae89a", "light_power=0"]}},
	"empower": {"part_tags": {"unit": ["aura=#ffd860", "light_power=0"], "main": ["radiating", "light_radius=30"]}},
	"protect": {"part_tags": {"unit": ["aura=#7aa8ff", "light_power=0"]}},
	"energize": {"modifiers": ["energetic"], "part_tags": {"hand_l": ["sparking!"]}},
	"debuff": {"emote": "exhausted"},
	"daze": {"emote": "squint"},
	"damage": {"injury": {"dirt": 2, "blood": 2, "blood_mouth": 1}},
}

@export var manual := false  # stepped by hand (advance), as the capture does
@export var party_seed := 7  # the randomized party's seed

var rig: FolkLightRig
var map: TileMapLayer
var ground: GroundLayer
var cells := {}  # Vector2i -> Terrain: the space map
var units := {}  # name -> {tree, plan: [[seconds, anim]], at, cell}
var t := 0.0
var _emotes := {}  # name -> {steps, fps, loop_from, t}

# name -> [figure, cell, faces left, plan: [[at seconds, animation or "emote:name"]] over a LOOP-second loop]
const LOOP := 8.0


func cast() -> Array:
	var party := FolkParty.party(party_seed, 3)
	return [
		["death_knight", "u-death-knight-ai", SPUR, true, [[2.5, "attack"], [6.0, "ready"]]],
		["starman_w", "u-starman-ai", NEST_CELL + Vector2i(-1, 0), false, [[4.0, "cast"]]],
		["starman_e", "u-starman-ai", NEST_CELL + Vector2i(1, 0), true, []],
		["villager", "u-villager-tired-ai", NEST_CELL, false, [[0.0, "emote:doze"], [4.0, "emote:sleep"]]],
		["wizard", "u-wizard-classic-ai", Vector2i(1, 3), false, [[1.0, "cast"], [5.5, "cast"]]],
		["paladin", "u-paladin-ai", Vector2i(3, 4), false, [[3.0, "attack"]]],
		["rogue", "u-rogue-hooded-ai", Vector2i(1, 6), false, [[0.5, "attack"], [1.3, "attack.combo"], [5.0, "attack"]]],
		["barbarian", "u-barbarian-greataxe-ai", Vector2i(2, 5), false, [[2.0, "attack"], [6.5, "attack.combo"]]],
		["fighter", "u-fighter-curly-ai", Vector2i(11, 4), true, [[6.0, "attack"]]],
		["random_1", party[0], Vector2i(13, 3), true, [[1.5, "attack"]]],
		["random_2", party[1], Vector2i(12, 5), true, [[3.5, "attack"]]],
		["random_3", party[2], Vector2i(13, 6), true, [[2.2, "emote:hit_front"], [5.0, "attack"], [6.8, "emote:hit_front"]]],
	]


# The cells of the powered tile under unit `nm`: its own and the one in front of it (toward the nest), so the tile shows past the unit.
func powered_cells(nm: String) -> Array[Vector2i]:
	for c: Array in cast():
		if String(c[0]) == nm:
			var at: Vector2i = c[2]
			return [at, at + (Vector2i.LEFT if c[3] else Vector2i.RIGHT)]
	return []


# The tile word whose powered tile `nm` stands on, or "".
static func tile_of(nm: String) -> String:
	for w: String in POWERED:
		if String(POWERED[w][1]) == nm:
			return w
	return ""


func _ready() -> void:
	rig = FolkLightRig.new()
	rig.manual = manual
	add_child(rig)
	_lay_map()
	var side: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(NEST_SIDE))
	var feet: Array = side.get("feet", [20, 14])
	var nest_at := Vector2(NEST_CELL * T) + Vector2(16 - int(feet[0]), 26 - int(feet[1]))
	_sprite(NEST % "back", nest_at, rig.map_mat, 0)
	var front := _sprite(NEST % "front", nest_at, rig.map_mat, 1000)
	var stars := _stars(NEST % "front", NEST % "back", side)
	stars.position = nest_at
	stars.material = rig.glow_mat
	add_child(stars)
	rig.add_static(nest_at + Vector2(20, 8), side.get("light_tags", []))
	for c: Array in cast():
		var nm := String(c[0])
		var fig: Dictionary = (UvFigure.json(RUNTIME % c[1]) if c[1] is String else (c[1] as Dictionary)).duplicate(true)
		var shows: Dictionary = SHOWS.get(tile_of(nm), {})
		_dress(fig, shows)
		var tr := FolkTree.new()
		tr.name = nm
		rig.add_tree(tr)
		add_child(tr)
		tr.build(fig)
		if shows.has("injury"):
			tr.injure(shows["injury"])
		var cell: Vector2i = c[2]
		var at := Vector2(cell * T) + FOOT
		if nm == "villager":
			at = nest_at + Vector2(4, -16)  # sat in the nest
		tr.position = at + (Vector2(32, 0) if c[3] else Vector2.ZERO)
		tr.scale = Vector2(-1, 1) if c[3] else Vector2.ONE
		tr.z_index = int(at.y) + 32
		tr.repeat = false
		tr.play("idle", FPS)
		tr.playing = not manual
		tr.set_process(not manual)
		tr.finished.connect(_back_to_idle.bind(tr))
		var plan: Array = (c[4] as Array).duplicate()
		if shows.has("emote"):
			plan.push_front([0.0, "emote:" + String(shows["emote"])])
		units[nm] = {"tree": tr, "plan": plan, "at": at, "cell": cell}
	front.z_index = int(nest_at.y) + 40  # the nest's near rim over the villager's feet
	stars.z_index = front.z_index + 1
	rig.update()


# A powered tile's show laid on a figure: its part tags joined to the figure's, its modifiers added.
static func _dress(fig: Dictionary, shows: Dictionary) -> void:
	var pt: Dictionary = (fig.get("part_tags", {}) as Dictionary).duplicate(true) if fig.get("part_tags") is Dictionary else {}
	var add: Dictionary = shows.get("part_tags", {})
	for part: String in add:
		var have: Array = pt.get(part, [])
		pt[part] = have + (add[part] as Array)
	if not pt.is_empty():
		fig["part_tags"] = pt
	var mods: Array = (fig.get("modifiers", []) as Array).duplicate()
	for m: Variant in shows.get("modifiers", []):
		if m not in mods:
			mods.append(m)
	if not mods.is_empty():
		fig["modifiers"] = mods


# The space map: a Starnest cast on NEST_CELL (Behaviours/star_place.gd _nest's shape: generators grown SPACING apart, each wired to the
# one it grew from), laid by AstralNexus.layout (startile platforms, starpane wires, walkways, Stardust), a starpane spur north, the
# powered tiles under their units, the void (the Astral Nexus's) everywhere else. Cell -> Terrain.
static func space_map() -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = MAP_SEED
	var inside := func(c: Vector2i) -> bool: return c.x >= 0 and c.y >= 0 and c.x < CELLS.x and c.y < CELLS.y
	var gens: Array[Vector2i] = [NEST_CELL]
	var wires := []
	for g: Vector2i in GROWN:
		gens.append(NEST_CELL + g)
		wires.append([NEST_CELL, NEST_CELL + g])
	wires.append([NEST_CELL, SPUR])
	var lattice := {}
	for g in gens:
		lattice[g] = true
	var tiles: Array[Vector2i] = []
	var panes: Array[Vector2i] = []
	var dust := AstralNexus.layout(gens, wires, rng, inside, lattice, tiles, panes)
	var out := {}
	var space: Terrain = load("res://Terrain/astral_void.tres")
	for y in CELLS.y:
		for x in CELLS.x:
			out[Vector2i(x, y)] = space
	for c in dust:
		out[c] = AstralNexus.STARDUST
	for c in tiles:
		out[c] = Battle.STARTILE
	for c in panes:
		out[c] = Battle.STARPANE
	for c in gens:
		out[c] = AstralNexus.GENERATOR
	return out


# The map: a logic layer (each cell's tile carries its Terrain, as a battle's map does) drawn through a Ground layer (the dual grid of
# each terrain's look); glowing tiles and the generators light the units (tile_light).
func _lay_map() -> void:
	cells = space_map()
	for w: String in POWERED:
		var pt: Terrain = load(String(POWERED[w][0]))
		for c: Vector2i in powered_cells(String(POWERED[w][1])):
			cells[c] = pt
	var ts := TileSet.new()
	ts.tile_size = Vector2i(T, T)
	ts.add_custom_data_layer()
	ts.set_custom_data_layer_name(0, "terrain")
	ts.set_custom_data_layer_type(0, TYPE_OBJECT)
	var ids := {}
	for tr: Terrain in cells.values():
		if ids.has(tr):
			continue
		var src := TileSetAtlasSource.new()
		src.texture = tr.look if tr.look else TileCompose.icon(tr.art)
		src.texture_region_size = Vector2i(T, T)
		ids[tr] = ts.add_source(src)  # (first: a source's tiles take the set's custom data layers)
		src.create_tile(Vector2i.ZERO)
		src.get_tile_data(Vector2i.ZERO, 0).set_custom_data("terrain", tr)
	map = TileMapLayer.new()
	map.tile_set = ts
	map.material = rig.map_mat
	map.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	map.z_index = -4096
	add_child(map)
	for c: Vector2i in cells:
		map.set_cell(c, ids[cells[c]], Vector2i.ZERO)
		var l := tile_light(cells[c])
		if not l.is_empty() and c != NEST_CELL:  # (the nest's own light stands for the generator under it)
			rig.add_static(Vector2(c * T) + Vector2(16, 16), l)
	if DisplayServer.get_name() != "headless":  # (headless runs never compose: the logic layer alone, as battles)
		ground = GroundLayer.over(map, {}, {})
		ground.material = rig.map_mat


# The light a tile gives off (light.tile_light, light.generator in 78-demo.json), or {}: a generator its own; a look with a glow part,
# its ground's ramp (the lighter end) lightened, radius and power stepped by the glow level.
static func tile_light(tr: Terrain) -> Dictionary:
	var C := FolkLight.C()
	if tr == null or tr.art == null:
		return {}
	if &"generator" in tr.tags:
		var G: Dictionary = C.get("generator", {})
		return {"color": String(G.get("color", "#ff9a48")), "radius": int(G.get("radius", 44)), "power": int(G.get("power", 80)),
			"flicker": int(G.get("flicker", 2))}
	var level := 0
	for p: TilePart in tr.art.parts:
		if p and p.kind == &"glow":
			level = maxi(level, p.glow_level)
	if level == 0:
		return {}
	var K: Dictionary = C.get("tile_light", {})
	var ground_part: TilePart = null
	for p: TilePart in tr.art.parts:
		if p and p.kind == &"ground":
			ground_part = p
	var tones: Array = TileCompose.ramp(ground_part, &"ground", tr.art) if ground_part else []
	var col := Color("#ffffff")
	if not tones.is_empty():
		var tn: Array = tones[tones.size() * 3 / 4]
		col = Color8(int(tn[0]), int(tn[1]), int(tn[2])).lightened(float(K.get("lift", 45)) / 100.0)
	return {"color": "#" + col.to_html(false), "radius": int(K.get("radius", 22)) + int(K.get("radius_step", 8)) * level,
		"power": int(K.get("power", 40)) + int(K.get("power_step", 15)) * level, "flicker": int(K.get("flicker", 1))}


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
