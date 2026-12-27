class_name MapLight
extends Node

# A map lit as the Starnest demo is (docs/folk/demo.md, docs/plans/starnest-scenario.md): the moonlit ambient, a pool of light round every
# glowing tile and generator, each folk unit's own lights and rim, the lit props (LitProp) - one FolkLightRig, its numbers 78-demo.json's
# "light". A child of a map's Battle that reads the battle's map and units and lights them; the Battle knows nothing of it, so any map
# scene can carry one (the demo scene uses the same rig and the same tile_light rule).

var battle: Battle
var rig: FolkLightRig
var _trees := {}  # FolkTree -> true: lit by the rig
var _cells := {}  # Vector2i -> its tile light in rig.statics


func _ready() -> void:
	battle = get_parent() as Battle
	rig = FolkLightRig.new()
	rig.name = &"Rig"
	add_child(rig)
	if battle == null:
		return
	if battle.is_node_ready():
		_light_map()
	else:
		battle.ready.connect(_light_map, CONNECT_ONE_SHOT)
	battle.painted.connect(_light_cell)


# The ground's material and every tile's light, the props', and the units as they are now.
func _light_map() -> void:
	battle.map.material = rig.map_mat
	if battle.ground:
		battle.ground.material = rig.map_mat
	var covered := {}
	for p: Node in get_tree().get_nodes_in_group(LitProp.GROUP) if is_inside_tree() else []:
		if p is LitProp and battle.is_ancestor_of(p):
			(p as LitProp).lit(rig)
			covered[(p as LitProp).cell] = true  # (its own light stands for the tile's under it: the nest's for its generator)
	for c: Vector2i in battle.map.get_used_cells():
		if not covered.has(c):
			_light_cell(c)
	light_units()
	rig.update()


# A tile's light again (its ground changed: Battle.painted).
func _light_cell(c: Vector2i) -> void:
	if _cells.has(c):
		rig.statics.erase(_cells[c])
		_cells.erase(c)
	var l := tile_light(battle.ground_of(c))
	if l.is_empty():
		return
	rig.add_static(Vector2(c * battle.map.tile_set.tile_size) + Vector2(battle.map.tile_set.tile_size) / 2.0, l)
	_cells[c] = rig.statics[-1]


# Every unit's live tree lit by the rig (a new one as it appears: a summons, a look rebuilt into a new tree).
func light_units() -> void:
	for u: Unit in battle.units.values():
		var t := u.folk_tree
		if t and is_instance_valid(t) and not _trees.has(t):
			_trees[t] = true
			rig.add_tree(t)
			if not t.fig.is_empty():
				t.build(t.fig)  # drawn again with the rig's materials
				t.sync_host()


# How many trees it lights (a test reads it).
func lit_count() -> int:
	return _trees.size()


func _process(_delta: float) -> void:
	if battle and battle.is_node_ready():
		light_units()


# The light a tile gives off (light.tile_light, light.generator in 78-demo.json), or {}: a generator its own; a look with a glow part,
# its ground's ramp (the lighter end) lightened, radius and power stepped by the glow level. (The demo's FolkDemoDark.tile_light is the
# same rule; Tests/starnest_test.gd holds them together.)
static func tile_light(tr: Terrain) -> Dictionary:
	var C := FolkLight.C()
	if tr == null or tr.art == null:
		return {}
	if &"generator" in tr.tags:
		var G: Dictionary = C.get("generator", {})
		return {"color": String(G.get("color", "#ff9a48")), "radius": int(G.get("radius", 44)), "power": int(G.get("power", 80)),
			"flicker": int(G.get("flicker", 2))}
	var level := 0
	var ground_part: TilePart = null
	for p: TilePart in tr.art.parts:
		if p and p.kind == &"glow":
			level = maxi(level, p.glow_level)
		if p and p.kind == &"ground":
			ground_part = p
	if level == 0:
		return {}
	var K: Dictionary = C.get("tile_light", {})
	var tones: Array = TileCompose.ramp(ground_part, &"ground", tr.art) if ground_part else []
	var col := Color("#ffffff")
	if not tones.is_empty():
		var tn: Array = tones[tones.size() * 3 / 4]
		col = Color8(int(tn[0]), int(tn[1]), int(tn[2])).lightened(float(K.get("lift", 45)) / 100.0)
	return {"color": "#" + col.to_html(false), "radius": int(K.get("radius", 22)) + int(K.get("radius_step", 8)) * level,
		"power": int(K.get("power", 40)) + int(K.get("power_step", 15)) * level, "flicker": int(K.get("flicker", 1))}
