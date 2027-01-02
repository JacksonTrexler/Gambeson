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

# Later on 2026-12-27 (Jackson: "use starman sprite for starmen in this scenario"; "starmen should have a subtle yellow fiery glow /
# magical glow. intensity should be based on their power / there is a subtle tether from them to nearby siphoned units: small glowing
# yellow glitter / twinkling particles float away from siphoned unit towards siphoning starmen. / siphoned units become pale the more
# health and energy they lose, they move slower too"; "another nearby villager in demo scene unconscious, have them kneel and use sleep,
# full drain"): the starmen are the game's own Starman art (Units/Starman.png) floating, each glowing by its power (FolkSpiritFx); both
# villagers are siphoned (SIPHON): tethers of glitter from each to the starmen draining it, pale and slowed by what they've lost; the
# second villager kneels by the nest, asleep, drained dry (docs/folk/spirits.md).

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
const MAP_SEED := 2412  # the walkways' and Stardust's rolls (AstralNexus.layout's rng), the rock chunks' rims (rock_cells)
const ROCK := "res://Terrain/purple_rock.tres"  # the plain purple rock the circuits embed into (rock_cells)
const ROCK_REACH := 4  # a generator's rock chunk reaches this far out (Manhattan), one more by cell hash
const ROCK_SIDE := 3  # ...but never this far across (the wires' gap columns stay void)
const ROCKS: Array[Vector2i] = [Vector2i(4, 0), Vector2i(5, 0), Vector2i(4, 9), Vector2i(10, 0), Vector2i(10, 9), Vector2i(11, 9), Vector2i(15, 8)]  # free-floating chunks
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
# The starmen: the game's Starman art (Units/Starman.png), floating (combat.float's air and bob), glowing by their power (now, most)
const STARMAN_ART := "res://Units/Starman.png"
const STARMEN := {"starman_w": [NEST_CELL + Vector2i(-1, 0), 18, 20], "starman_e": [NEST_CELL + Vector2i(1, 0), 7, 20]}
# Who is siphoned, what it has left of its HP and Energy ([now, most]) and by which starmen (tethers run to each)
const SIPHON := {"villager": {"hp": [15, 22], "energy": [5, 18], "by": ["starman_w", "starman_e"]},
	"sleeper": {"hp": [1, 20], "energy": [0, 16], "by": ["starman_e"]}}
# The unconscious villager kneels on both knees, shins back along the floor (the pose held under everything it plays), and sleeps
# (its slump: the sleep emote's lean, head and arms); it kneels at the nest's near right rim (SLEEPER_AT off its cell's place)
const KNEEL := {"ll": [-4, -85], "lr": [6, -80], "stage": "kneel", "weight": "both", "gravity": "low"}
const SLEEPER_AT := Vector2(-6, -9)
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

# Light orbs (docs/folk/magic.md "Light orbs"; Jackson, 2026-12-29: "offhand "weapon" holding magic light / element ball to illuminate
# "magic lightsource""): the rogue, out past every light at the west platform's edge, carries a small radiant light in its off hand, the
# wizard a flame; each lights its holder, its neighbours and the floor (FolkLightOrb: the orb's own part tags through the rig).
const ORBS := {"rogue": "radiant", "wizard": "flame"}
# Who walks where (so a pool of light moves): name -> [[start s, end s, from cell, to cell]] within the LOOP, walking (the walk loop,
# facing the way it goes) from one cell to the other in whole pixels; between walks it stands where it got to.
const WALKS := {"rogue": [[2.0, 4.0, Vector2i(1, 6), Vector2i(3, 6)], [5.4, 7.4, Vector2i(3, 6), Vector2i(1, 6)]]}

@export var manual := false  # stepped by hand (advance), as the capture does
@export var party_seed := 7  # the randomized party's seed

var rig: FolkLightRig
var map: TileMapLayer
var ground: GroundLayer
var cells := {}  # Vector2i -> Terrain: the space map
var units := {}  # name -> {tree, plan: [[seconds, anim]], at, cell}
var starmen := {}  # name -> {sprite, cell, base (its place, the bob off), power, most, level, glow}
var fx: FolkSpiritFx
var t := 0.0
var _emotes := {}  # name -> {steps, fps, loop_from, t}

# name -> [figure, cell, faces left, plan: [[at seconds, animation or "emote:name"]] over a LOOP-second loop]
const LOOP := 8.0


func cast() -> Array:
	var party := FolkParty.party(party_seed, 3)
	return [
		["death_knight", "u-death-knight-ai", SPUR, true, [[2.5, "attack"], [6.0, "ready"]]],
		["villager", "u-villager-tired-ai", NEST_CELL, false, [[0.0, "emote:doze"], [4.0, "emote:sleep"]]],
		["sleeper", "u-villager-drained-ai", NEST_CELL + Vector2i(1, 1), true, [[0.0, "emote:sleep"]]],
		["wizard", "u-wizard-classic-ai", Vector2i(1, 3), false, [[1.0, "cast"], [5.5, "cast"]]],
		["paladin", "u-paladin-ai", Vector2i(3, 4), false, [[3.0, "attack"]]],
		["rogue", "u-rogue-hooded-ai", Vector2i(1, 6), false, [[0.3, "attack"], [1.0, "attack.combo"], [4.5, "attack"]]],
		["barbarian", "u-barbarian-greataxe-ai", Vector2i(2, 5), false, [[2.0, "attack"], [6.5, "attack.combo"]]],
		["fighter", "u-fighter-curly-ai", Vector2i(11, 4), true, [[6.0, "attack"]]],
		["random_1", party[0], Vector2i(13, 3), true, [[1.5, "attack"]]],
		["random_2", party[1], Vector2i(12, 5), true, [[3.5, "attack"]]],
		["random_3", party[2], Vector2i(13, 6), true, [[2.2, "emote:hit_front"], [5.0, "attack"], [6.8, "emote:hit_front"]]],
	]


# The cells of the powered tile under unit `nm`: its own and the one in front of it (toward the nest), so the tile shows past the unit;
# the one behind it where the front one is a starpane or a generator (the wires stay wires).
func powered_cells(nm: String) -> Array[Vector2i]:
	var m := space_map()
	for c: Array in cast():
		if String(c[0]) == nm:
			var at: Vector2i = c[2]
			var ahead: Vector2i = Vector2i.LEFT if c[3] else Vector2i.RIGHT
			var t: Terrain = m.get(at + ahead)
			return [at, at + (ahead if t != Battle.STARPANE and t != AstralNexus.GENERATOR else -ahead)]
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
	fx = FolkSpiritFx.new()
	fx.manual = manual
	add_child(fx)
	_starmen()
	for c: Array in cast():
		var nm := String(c[0])
		var fig: Dictionary = (UvFigure.json(RUNTIME % c[1]) if c[1] is String else (c[1] as Dictionary)).duplicate(true)
		var shows: Dictionary = SHOWS.get(tile_of(nm), {})
		_dress(fig, shows)
		if ORBS.has(nm):  # a light orb in the off hand (its light from its own part tags)
			fig["offhand"] = FolkLightOrb.path_of(String(ORBS[nm]))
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
		if nm == "sleeper":
			tr.hold(KNEEL)
			at += SLEEPER_AT
		tr.position = at + (Vector2(32, 0) if c[3] else Vector2.ZERO)
		tr.scale = Vector2(-1, 1) if c[3] else Vector2.ONE
		tr.z_index = int(at.y) + 32
		tr.repeat = false
		tr.play("idle", FPS)
		tr.playing = false  # (the scene steps every tree itself, at its own speed: advance)
		tr.set_process(false)
		tr.finished.connect(_back_to_idle.bind(tr))
		var plan: Array = (c[4] as Array).duplicate()
		if shows.has("emote"):
			plan.push_front([0.0, "emote:" + String(shows["emote"])])
		units[nm] = {"tree": tr, "plan": plan, "at": at, "cell": cell, "left": bool(c[3])}
	front.z_index = int(nest_at.y) + 40  # the nest's near rim over the villager's feet
	stars.z_index = front.z_index + 1
	_siphon()
	rig.update()


# The starmen: Units/Starman.png on their cells (its feet combat.float's air above the cell's floor line, centred), drawn full-bright (a
# being of starlight), each with its glow by power (FolkSpirit.level, FolkSpiritFx) and a body light of that level (a static: they bob
# a pixel, the light stays).
func _starmen() -> void:
	var F: Dictionary = UvFolk.R().get("combat", {}).get("float", {})
	var air := int(F.get("air", 3))
	var tex: Texture2D = load(STARMAN_ART)
	var bottom := 0
	var img := tex.get_image()
	for y in img.get_height():
		for x in img.get_width():
			if img.get_pixel(x, y).a8 > 0:
				bottom = maxi(bottom, y)
	var i := 0
	for nm: String in STARMEN:
		var cell: Vector2i = STARMEN[nm][0]
		var base := Vector2(cell * T) + Vector2(16 - img.get_width() / 2, 26 + FOOT.y - bottom - air)
		var s := _sprite(STARMAN_ART, base, rig.glow_mat, int(Vector2(cell * T).y + FOOT.y) + 32)
		s.name = nm
		var lv := FolkSpirit.level(int(STARMEN[nm][1]), int(STARMEN[nm][2]))
		var g := fx.add_glow(s, lv, 11 + i * 7)
		var l := FolkSpirit.light(lv)
		if not l.is_empty():
			rig.add_static(base + Vector2(img.get_width() / 2, img.get_height() / 2), l)
		starmen[nm] = {"sprite": s, "cell": cell, "base": base, "power": int(STARMEN[nm][1]), "most": int(STARMEN[nm][2]), "level": lv, "glow": g}
		i += 1


# The siphoned: each one's pallor (by what it has left) on its materials, and a tether of glitter from it to each starman draining it.
func _siphon() -> void:
	var i := 0
	for nm: String in SIPHON:
		if not units.has(nm):
			continue
		var S: Dictionary = SIPHON[nm]
		var tr: FolkTree = units[nm]["tree"]
		fx.set_pallor(tr, FolkSpirit.pallor(int(S["hp"][0]), int(S["hp"][1]), int(S["energy"][0]), int(S["energy"][1])))
		for by: String in S["by"]:
			if starmen.has(by):
				var sp: Sprite2D = starmen[by]["sprite"]
				fx.add_tether(func() -> Vector2: return tr.global_transform * Vector2(16, 18), func() -> Vector2: return sp.global_position + Vector2(7, 6),
					31 + i * 13)
				i += 1


# A unit's playback speed (1; a siphoned one slower by its pallor).
func speed_of(nm: String) -> float:
	return fx.speed_of(units[nm]["tree"]) if fx and units.has(nm) else 1.0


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
	AstralNexus.layout(gens, wires, rng, inside, lattice, tiles, panes)  # (its Stardust isn't laid: the rock chunks stand for the ground round the nest)
	var out := {}
	var space: Terrain = load("res://Terrain/astral_void.tres")
	for y in CELLS.y:
		for x in CELLS.x:
			out[Vector2i(x, y)] = space
	for c in rock_cells(gens):
		out[c] = load(ROCK)
	for c in tiles:
		out[c] = Battle.STARTILE
	for c in panes:
		out[c] = Battle.STARPANE
	for c in gens:
		out[c] = AstralNexus.GENERATOR
	return out


# The Starnest style guide's rock (Jackson, Dec 27: "Include chunks of plain purple rock the circuits embed into"): each generator's
# platform sits in a chunk of Purple Rock (ROCK_REACH out, Manhattan; one more by cell hash; never ROCK_SIDE or more across, so the
# starpane wires between chunks cross open void, and never north of the nest's platform, so the spur stands over the void), plus a few
# free-floating chunks (ROCKS). The circuits are laid over it: where they meet the rock they creep into it (their grid edge bleeds into
# the rock's ground), where they meet each other or the void their edges are clean grid lines (Assets/tiles/parts/edge_grid.tres).
static func rock_cells(gens: Array[Vector2i]) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for g in gens:
		for y in range(g.y - ROCK_REACH - 1, g.y + ROCK_REACH + 2):
			for x in range(g.x - ROCK_SIDE + 1, g.x + ROCK_SIDE):
				var c := Vector2i(x, y)
				var d := absi(x - g.x) + absi(y - g.y)
				var more := d == ROCK_REACH + 1 and TileCompose.h3(MAP_SEED, x, y) % 3 == 0
				if c.x < 0 or c.y < 0 or c.x >= CELLS.x or c.y >= CELLS.y or (d > ROCK_REACH and not more) or c in out:
					continue
				if g == NEST_CELL and y < g.y - AstralNexus.PLATFORM:
					continue
				out.append(c)
	for c in ROCKS:
		if c not in out:
			out.append(c)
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
	tr.playing = false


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
					tr.playing = false
		_walk(nm, before, now, dt)
		tr.advance(dt * speed_of(nm))
	for nm: String in _emotes:
		var e: Dictionary = _emotes[nm]
		e["t"] = float(e["t"]) + dt * speed_of(nm)
		var steps: Array = e["steps"]
		var i := int(float(e["t"]) * float(e["fps"]))
		if bool(e["loop"]) and i >= steps.size():
			var lf := clampi(int(e["loop_from"]), 0, steps.size() - 1)
			i = lf + (i - lf) % (steps.size() - lf)
		var tr2: FolkTree = units[nm]["tree"]
		tr2.set_fx(steps[mini(i, steps.size() - 1)] if i < steps.size() or bool(e["loop"]) else {})
	var F: Dictionary = UvFolk.R().get("combat", {}).get("float", {})
	var bob: Array = F.get("bob", [0, 0, 1, 1, 1, 1, 0, 0])
	var j := 0
	for nm: String in starmen:  # the float's slow bob: a phase every quarter second, each starman on its own beat
		var st: Dictionary = starmen[nm]
		(st["sprite"] as Sprite2D).position = (st["base"] as Vector2) - Vector2(0, int(bob[posmod(int(t * 4.0) + j * 3, bob.size())]))
		j += 1
	if manual:
		fx.advance(dt)
		rig.advance(dt)


# A unit's walks (WALKS): starting one plays the walk loop facing the way it goes; while it lasts the unit moves from cell to cell in
# whole pixels; at its end it stands (idle) where it got to, turned back the way it stood.
func _walk(nm: String, before: float, now: float, dt: float) -> void:
	if not WALKS.has(nm):
		return
	var u: Dictionary = units[nm]
	var tr: FolkTree = u["tree"]
	for w: Array in WALKS[nm]:
		var a := float(w[0])
		var b := float(w[1])
		var started := (before <= a and a < now) or (now < before and (a >= before or a < now))
		var ended := (before < b and b <= now) or (now < before and (b > before or b <= now))
		var from := Vector2((w[2] as Vector2i) * T) + FOOT
		var to := Vector2((w[3] as Vector2i) * T) + FOOT
		var left := to.x < from.x
		if started:
			tr.repeat = true
			tr.play("walk", FPS)
			tr.playing = false
			tr.scale = Vector2(-1, 1) if left else Vector2.ONE
		if now >= a and now < b:
			var at := from.lerp(to, (now - a) / (b - a)).floor()
			u["at"] = at
			tr.position = at + (Vector2(32, 0) if left else Vector2.ZERO)
			tr.z_index = int(at.y) + 32
		if ended:  # (it turns back to the way it stood)
			tr.repeat = false
			u["at"] = to
			var faced: bool = u.get("left", false)
			tr.scale = Vector2(-1, 1) if faced else Vector2.ONE
			tr.position = to + (Vector2(32, 0) if faced else Vector2.ZERO)
			tr.play("idle", FPS)
			tr.playing = false


# An emote (76-faces.json emotes) played on a tree: its steps as pose changes the tree lays over what it plays (as FolkFx does on a unit).
func _emote(nm: String, emote: String) -> void:
	var e := UvFolk.effect(emote)
	if e.is_empty():
		return
	var steps := FolkFx.scaled(e.get("steps", []), 1.0)
	var tr: FolkTree = units[nm]["tree"]
	_emotes[nm] = {"steps": steps, "fps": float(e.get("fps", 12)) * FolkRate.tempo_of(tr.fig, emote), "loop": bool(e.get("loop", false)),  # (the tempo, as FolkFx)
		"loop_from": FolkFx.scaled_index(e.get("steps", []), int(e.get("loop_from", 0)), 1.0), "t": 0.0}


func _process(delta: float) -> void:
	if not manual:
		advance(delta)
