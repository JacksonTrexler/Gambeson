class_name Arena
extends Node

# Arena (Scenes/arena.tscn), a child of its Battle: sides (ArenaSetup, from Game.arena or `setup`) fight on generated ground. The user,
# 2026-12-10: "new scenario Arena. player and opponent or two + highly configurable opposing factions battle in a highly configurable
# arena composed of combatants and modifiers (tags?) the arena may be flooded to a certain level ... playground to test setpiece
# generation / procedural generation using tags". generate() is the playground: a callable that lays heights, modifier pieces
# (set-piece Locales and scatters, by tag) and the flood on any Battle; the node fields the combatants.

const GRASS: Terrain = preload("res://Terrain/grass.tres")

@export var setup: ArenaSetup  # used when Game.arena is empty

static var chosen: ArenaSetup  # what the setup screen picked (set by ArenaScreen; used up by the next Arena)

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

# Lays an arena's ground on `battle` from `setup`: grass at heights from noise, the pieces its modifiers call for, then the flood.
# Returns {heights: Dictionary[Vector2i, int], anchors: Array[Vector2i] (a side's cell each), pieces: Array[Locale], scatters: int}.
static func generate(battle: Battle, setup: ArenaSetup, rng: RandomNumberGenerator, tuning: ArenaTuning = null) -> Dictionary:
	tuning = tuning if tuning else ArenaTuning.current()
	var anchors := anchors_for(setup, tuning)
	var noise := FastNoiseLite.new()
	noise.seed = rng.randi()
	noise.frequency = tuning.hill_scale
	var heights: Dictionary[Vector2i, int] = {}
	var free: Array[Vector2i] = []
	for x in setup.size.x:
		for y in setup.size.y:
			var c := Vector2i(x, y)
			var h := clampi(roundi((noise.get_noise_2d(x, y) * tuning.hill_gain * 0.5 + 0.5) * tuning.max_height), 0, tuning.max_height)
			var near := anchors.any(func(a: Vector2i) -> bool: return Vector2(a).distance_to(Vector2(c)) <= tuning.clear)
			if near:
				h = maxi(h, setup.flood_level)  # a side stands on dry ground
			else:
				free.append(c)
			heights[c] = h
			battle.paint(c, GRASS)
	var made: Array[Locale] = []
	var scatters := 0
	var used: Array[Rect2i] = []
	for p in tuning.pieces:
		if not p.tags.any(func(t: StringName) -> bool: return t in setup.modifiers):
			continue
		if p.terrain and p.share > 0.0:
			for c in free:
				if rng.randf() < p.share and not used.any(func(r: Rect2i) -> bool: return r.has_point(c)):
					battle.paint(c, p.terrain)
					scatters += 1
		if p.locale:
			for n in rng.randi_range(p.count.x, p.count.y):
				var l := _set_piece(battle, p.locale, setup, anchors, used, tuning, rng)
				if l:
					made.append(l)
	_flood(battle, setup, heights, tuning)
	return {heights = heights, anchors = anchors, pieces = made, scatters = scatters}


# Side i's anchor: its cell on a ring round the middle (two sides face each other along x).
static func anchors_for(setup: ArenaSetup, tuning: ArenaTuning) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var mid := Vector2(setup.size) * 0.5
	var r := Vector2(setup.size) * tuning.spread
	var n := setup.sides.size()
	for i in n:
		var a := PI + TAU * i / maxf(n, 1.0) if n != 1 else 0.0
		out.append(Vector2i((mid + Vector2(cos(a) * r.x, sin(a) * r.y)).round()))
	return out


# Water to flood_level: each tile lower than it gets a Flood as deep as the gap (capped).
static func _flood(battle: Battle, setup: ArenaSetup, heights: Dictionary[Vector2i, int], tuning: ArenaTuning) -> void:
	if setup.flood_level <= 0:
		return
	for c in heights:
		var depth := setup.flood_level - heights[c]
		if depth > 0:
			battle.flood(c, mini(depth, tuning.max_depth), 0)  # 0 turns: it never drains


# Copies `proto` to a free spot (clear of anchors, the map's edge and earlier pieces), lays it and lists it as a Locale. Null if none fits.
static func _set_piece(battle: Battle, proto: Locale, setup: ArenaSetup, anchors: Array[Vector2i], used: Array[Rect2i], tuning: ArenaTuning, rng: RandomNumberGenerator) -> Locale:
	var sz := proto.footprint()
	if sz.x >= setup.size.x or sz.y >= setup.size.y:
		return null
	for i in 60:
		var at := Vector2i(rng.randi_range(1, setup.size.x - sz.x - 1), rng.randi_range(1, setup.size.y - sz.y - 1))
		var box := Rect2i(at, sz)
		if used.any(func(r: Rect2i) -> bool: return r.grow(1).intersects(box)):
			continue
		if anchors.any(func(a: Vector2i) -> bool: return Vector2(a).distance_to(Vector2(box.get_center())) <= tuning.clear + maxf(sz.x, sz.y) * 0.5):
			continue
		var l: Locale = proto.duplicate()
		l.area = box
		l.lay(battle)
		battle.locales.append(l)
		used.append(box)
		return l
	return null


# --- Combatants

func _side(side: ArenaSide) -> Faction:
	if side not in _stances:
		_stances[side] = side.faction.stance(false, false) if (side.faction.neutral or side.faction.aloof) else side.faction
	return _stances[side]


func _forward(i: int, anchors: Array[Vector2i]) -> Vector2i:
	var d := Vector2(Vector2(setup.size) * 0.5 - Vector2(anchors[i]))
	return Vector2i(d.normalized().round()) if d.length() > 0.0 else Vector2i.RIGHT


# Side i's combatants, named scenes first, then the pool by tags, then class units; a line across its anchor, rows back.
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
