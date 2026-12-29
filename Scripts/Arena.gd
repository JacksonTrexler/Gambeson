class_name Arena
extends Node

# Arena (Scenes/arena.tscn), a child of its Battle: sides (ArenaSetup, from Game.arena or `setup`) fight on generated ground. The user,
# 2026-12-10: "new scenario Arena. player and opponent or two + highly configurable opposing factions battle in a highly configurable
# arena composed of combatants and modifiers (tags?) the arena may be flooded to a certain level ... playground to test setpiece
# generation / procedural generation using tags". generate() is the playground: a callable that lays heights, modifier pieces
# (set-piece Locales and scatters, by tag: SetPieces.make()) and the flood on any Battle; the node fields the combatants.

static var GRASS: Terrain:
	get: return load("res://Terrain/grass.tres")

@export var setup: ArenaSetup  # used when Game.arena is empty

static var chosen: ArenaSetup:  # what the setup screen picked (set by ArenaScreen; used up by the next Arena)
	set(v):
		chosen = v
		if v:
			GroundLayer.warm_first(Scenario.terrains_in(v))  # (the prewarm, if still running, takes this arena's ground next)

var battle: Battle
var tuning: ArenaTuning
var rng := RandomNumberGenerator.new()
var result := {}  # generate()'s
var fielded: Dictionary[ArenaSide, Array] = {}
var _stances: Dictionary[ArenaSide, Faction] = {}  # the side as fielded (the Olent are aloof and neutral elsewhere; here they fight)


func _ready() -> void:
	battle = get_parent()
	battle.map = battle.get_node("Map")  # (its own @onready is not set until after this _ready)
	tuning = ArenaTuning.current()
	if chosen:
		setup = chosen
		chosen = null
	elif ForgeEditor.has_try():  # the editor's Try it (ForgeEditor.play_try): its setup waits in user://forge/try.tres
		setup = ForgeEditor.take_try()
	rng.seed = setup.seed if setup.seed else randi()
	result = generate(battle, setup, rng)
	var taken := {}
	battle.spawns.clear()
	for i in setup.sides.size():
		var side := setup.sides[i]
		var at: Vector2i = result.anchors[i]
		var f := _side(side)
		battle.spawns[f] = at - _forward(i, result.anchors) * 2
		taken[battle.spawns[f]] = true
		if side.player and Game.starter:
			Game.starter.faction = f
	for i in setup.sides.size():
		fielded[setup.sides[i]] = _field(i, taken)


# --- The generator (reusable: battle needs a Map TileMapLayer; no node of this class required)

# Lays an arena's ground on `battle` from `setup`: grass at the planned heights (plan()), the ground painted by hand over it (setup.ground), the
# pieces its modifiers call for, then the flood.
# Returns {heights: Dictionary[Vector2i, int], anchors: Array[Vector2i] (a side's cell each), pieces: Array[Locale], scatters: int}.
static func generate(battle: Battle, setup: ArenaSetup, rng: RandomNumberGenerator, tuning: ArenaTuning = null) -> Dictionary:
	tuning = tuning if tuning else ArenaTuning.current()
	var p := plan(setup, rng, tuning)
	for c: Vector2i in p.heights:
		battle.paint(c, GRASS)
	if setup.ground:
		setup.ground.lay(battle, Rect2i(Vector2i.ZERO, setup.size))
	var placed := SetPieces.current().make(battle, setup.modifiers, rng, {bounds = Rect2i(Vector2i.ZERO, setup.size), keep_clear = p.anchors, clear = tuning.clear})
	battle.heights = p.heights
	_flood(battle, setup, p.heights, tuning)
	return {heights = p.heights, anchors = p.anchors, pieces = placed.pieces, scatters = placed.scatters}


# The ground an arena will have, as data and nothing laid: heights from noise (a side's own ground kept dry), the sides' anchors and
# the water's depth per cell (flooded()). It draws from `rng` exactly as generate() does, so a preview (the scenario builder's map) shows
# the very heights a battle of the same seed gets. A painted ground's heights (setup.ground) take the noise's place tile by tile (the noise is drawn
# all the same, so the rest of the map is the one the seed always gave). Returns {heights: Dictionary[Vector2i, int], anchors: Array[Vector2i], depths}.
static func plan(setup: ArenaSetup, rng: RandomNumberGenerator, tuning: ArenaTuning = null) -> Dictionary:
	tuning = tuning if tuning else ArenaTuning.current()
	var anchors := anchors_for(setup, tuning)
	var noise := FastNoiseLite.new()
	noise.seed = rng.randi()
	noise.frequency = tuning.hill_scale
	var heights: Dictionary[Vector2i, int] = {}
	for x in setup.size.x:
		for y in setup.size.y:
			var c := Vector2i(x, y)
			var h := clampi(roundi((noise.get_noise_2d(x, y) * tuning.hill_gain * 0.5 + 0.5) * tuning.max_height), 0, tuning.max_height)
			var near := anchors.any(func(a: Vector2i) -> bool: return Vector2(a).distance_to(Vector2(c)) <= tuning.clear)
			if near:
				h = maxi(h, setup.flood_level)  # a side stands on dry ground
			var drawn := setup.ground.height_at(c) if setup.ground else -1
			if drawn >= 0:
				h = mini(drawn, tuning.max_height)  # (a painted height is the author's, dry or not)
			heights[c] = h
	return {heights = heights, anchors = anchors, depths = flooded(setup, heights, tuning)}


# Water to flood_level: each tile lower than it is as deep as the gap (capped at max_depth). Only the wet tiles.
static func flooded(setup: ArenaSetup, heights: Dictionary[Vector2i, int], tuning: ArenaTuning) -> Dictionary[Vector2i, int]:
	var out: Dictionary[Vector2i, int] = {}
	if setup.flood_level <= 0:
		return out
	for c in heights:
		var depth := setup.flood_level - heights[c]
		if depth > 0:
			out[c] = mini(depth, tuning.max_depth)
	return out


# Side i's anchor: the cell it was given (ArenaSide.anchor, kept on the map), else its cell on a ring round the middle (two sides face each other along x).
static func anchors_for(setup: ArenaSetup, tuning: ArenaTuning) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var mid := Vector2(setup.size) * 0.5
	var r := Vector2(setup.size) * tuning.spread
	var n := setup.sides.size()
	for i in n:
		var a := PI + TAU * i / maxf(n, 1.0) if n != 1 else 0.0
		var at := Vector2i((mid + Vector2(cos(a) * r.x, sin(a) * r.y)).round())
		var given := setup.sides[i].anchor
		if given.x >= 0 and given.y >= 0:
			at = given.clamp(Vector2i.ZERO, setup.size - Vector2i.ONE)
		out.append(at)
	return out


# Lays the water flooded() works out: a Flood on each wet tile, as deep as its gap.
static func _flood(battle: Battle, setup: ArenaSetup, heights: Dictionary[Vector2i, int], tuning: ArenaTuning) -> void:
	var depths := flooded(setup, heights, tuning)
	for c in depths:
		battle.flood(c, depths[c], 0)  # 0 turns: it never drains


# --- Combatants

func _side(side: ArenaSide) -> Faction:
	if side not in _stances:
		_stances[side] = side.faction.stance(false, false) if (side.faction.neutral or side.faction.aloof) else side.faction
	return _stances[side]


func _forward(i: int, anchors: Array[Vector2i]) -> Vector2i:
	var d := Vector2(Vector2(setup.size) * 0.5 - Vector2(anchors[i]))
	return Vector2i(d.normalized().round()) if d.length() > 0.0 else Vector2i.RIGHT


# Side i's combatants, named scenes first, then the pool by tags, then class units; a line across its anchor, rows back. A player side
# with no starter to join it is led by its first.
func _field(i: int, taken: Dictionary) -> Array[Unit]:
	var side := setup.sides[i]
	var out: Array[Unit] = []
	var pool: Array[PackedScene] = []
	for s in Army.scenes():
		var p := Army.profile(s)
		if p.faction == side.faction and side.tags.all(func(t: StringName) -> bool: return t in p.tags):
			pool.append(s)
	var squad := StringName("arena_%d" % i)
	var fwd := _forward(i, result.anchors)
	var across := Vector2i(-fwd.y, fwd.x)
	for k in side.count:
		var u: Unit
		if k < side.scenes.size() and side.scenes[k]:
			u = side.scenes[k].instantiate()
			u.faction = _side(side)
		else:
			var s := Army.pick(pool, rng) if not pool.is_empty() else null
			if s:
				u = s.instantiate()
				u.faction = _side(side)
			else:
				u = Bedlam.class_unit(BedlamTuning.current(), rng, _side(side), side.level, "%s %d" % [side.faction.name, k + 1])
		u.squad = squad
		var want: Vector2i = result.anchors[i] + across * ((k % 5 - 2) * tuning.gap) - fwd * (k / 5) * tuning.gap
		_place(u, want, taken)
		out.append(u)
	if side.player and Game.starter.is_empty() and not out.is_empty():
		out[0].player_unit = true  # no starter to join it (a builder's Try it): the side's first, named ones first, is the player's own and leads (HUD._stand_in())
	return out


func _place(u: Unit, want: Vector2i, taken: Dictionary) -> void:
	var c := want
	var tries := 0
	while (c in taken or not Rect2i(Vector2i.ZERO, setup.size).has_point(c)) and tries < 200:
		tries += 1
		c = want + Vector2i(rng.randi_range(-tries / 8 - 1, tries / 8 + 1), rng.randi_range(-tries / 8 - 1, tries / 8 + 1))
	taken[c] = true
	u.cell = c
	battle.get_node("Units").add_child(u, true)
