class_name Incursion
extends Node

# The Olentian Incursion (Scenes/olentian_incursion.tscn), a child of its Battle: a field of the void (the user, 2026-12-07: "building off army
# squad used for astral envoy, new scenario Olentian Incursion to test out squads / armies ... players defend, then return to material portals in
# the void. The void has no stars, it creates gravity throughout the astral: astral platforms orbit around clouds of void. No light escapes the
# void: sky / pit tiles are nebulous and shapeless"). It lays itself out in its _ready, before the Battle's:
#  - clouds of Void Pit (VoidTuning.clouds), each ringed by a platform of stone with a moat of Void Sky between, the rings joined by
#    causeways, Void Sky everywhere else; a permanent darkness over all the void (a dark zone no side's turns wear off) and a gloomier map;
#    Gravity (a sibling node) draws loose and floating units to the clouds;
#  - the Olent, who are neutral and aloof everywhere else, fielded here as a copy of their side at war (Faction.stance()), the
#    shared resource untouched.
# Phase 1, defend: an Army (VoidTuning.army, Armies/olent_vanguard.tres) musters at the far cloud as Squads off screen; each of the Olent's turns
# they close on the party and explode into their units when one perceives them (Squad). Phase 2, exit: once every one is down, the material
# portals (dormant marks from the start) open; a unit of the player's side stepping onto one wins (Battle.escape()). The battle's objective
# panel lists both (Battle.objectives).

signal phase_changed(phase: StringName)

const FLOOR: Terrain = preload("res://Terrain/stone.tres")
const SKY: Terrain = preload("res://Terrain/void_sky.tres")
const PIT: Terrain = preload("res://Terrain/void_pit.tres")
const STONE := Vector2i(4, 0)  # a platform's tile in the scene's set (source 0); the void's own are sources 1 (sky) and 2 (pit)
const LINE := 0.35  # a causeway takes the cells whose centre lies within half its width and this of its line: one wide on the axes, 4-connected slanting
const FOREVER := 99999  # turns a dark zone lasts

@export var seed := 0  # 0: a fresh field each time
@export var olent: Faction  # the side that attacks, as it is elsewhere

var battle: Battle
var map: TileMapLayer  # the battle's (its own @onready isn't set until after this one's _ready)
var tuning: VoidTuning
var rng := RandomNumberGenerator.new()
var invaders: Faction  # the Olent, at war
var platforms: Array[Vector2i] = []
var rings: Array = []  # per cloud: its ring's cells (Array[Vector2i])
var landing := Vector2i.ZERO  # where the party lands, on the first ring
var base := Vector2i.ZERO  # where the army arrives, on the last
var portals: Array[Vector2i] = []
var marks: Array[PortalMark] = []
var squads: Array[Squad] = []  # the army not yet exploded into units
var total := 0  # the army's head count
var heads: Array[Unit] = []  # the army's units once exploded: what it counts, not whoever else fights for the Olent
var phase := &"defend"  # &"defend", then &"exit"


func _ready() -> void:
	battle = get_parent()
	map = battle.get_node("Map")
	tuning = VoidTuning.current()
	if Game.difficulty > 0.0:  # through Gamut's Tower: its floor's difficulty and the dungeon's rewards, as the Meadows and the Nexus
		battle.difficulty = Game.difficulty
		Game.difficulty = 0.0
	if Game.dungeon:
		battle.rewards = Game.dungeon.rewards_at(battle.difficulty)
		Game.dungeon = null
	rng.seed = seed if seed else randi()
	invaders = olent.stance(false, false)
	battle.lasting.append(invaders)  # in the order with nobody standing, and the fight goes on while the army is in the void
	battle.gloom = tuning.gloom
	_lay()
	battle.ready.connect(_begin, CONNECT_ONE_SHOT)


# --- The field

# What c is: 0 void sky, 1 a platform (a ring or a causeway), 2 a cloud's pit.
func kind(c: Vector2i) -> int:
	var p := Vector2(c)
	var d := INF
	for k in tuning.clouds:
		d = minf(d, p.distance_to(Vector2(k)))
	if d <= tuning.core:
		return 2
	var inner := tuning.core + tuning.moat
	if d <= inner:
		return 0
	if d <= inner + tuning.ring:
		return 1
	for i in tuning.clouds.size() - 1:  # a causeway between one ring and the next
		var a := Vector2(tuning.clouds[i])
		var b := Vector2(tuning.clouds[i + 1])
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)) < tuning.causeway * 0.5 + LINE:
			return 1
	return 0


# Cell c's ring number, or -1.
func ring_of(c: Vector2i) -> int:
	var inner := tuning.core + tuning.moat
	for i in tuning.clouds.size():
		var d := Vector2(c).distance_to(Vector2(tuning.clouds[i]))
		if d > inner and d <= inner + tuning.ring:
			return i
	return -1


func _lay() -> void:
	var levels: Dictionary[Vector2i, int] = {}
	rings.clear()
	for k in tuning.clouds:
		rings.append([] as Array[Vector2i])
	for x in tuning.size.x:
		for y in tuning.size.y:
			var c := Vector2i(x, y)
			match kind(c):
				1:
					map.set_cell(c, 0, STONE)
					platforms.append(c)
					var r := ring_of(c)
					if r >= 0:
						rings[r].append(c)
				2:
					map.set_cell(c, 2, Vector2i.ZERO)
					levels[c] = tuning.pit_dark
					battle.tile_ranks[c] = tuning.cloud_rank
				_:
					map.set_cell(c, 1, Vector2i.ZERO)
					levels[c] = tuning.sky_dark
	battle.zones.append(Battle.Zone.new(&"dark", levels, FOREVER, null))  # no side's turns wear it off: no light escapes the void
	var first := tuning.clouds[0]
	var last := tuning.clouds[-1]
	landing = _ring_cell(0, Vector2(first - tuning.clouds[1]) if tuning.clouds.size() > 1 else Vector2.LEFT)
	base = _ring_cell(rings.size() - 1, Vector2(last - tuning.clouds[-2]) if tuning.clouds.size() > 1 else Vector2.RIGHT)
	var near: Array = rings[0].duplicate()  # the party stands round its landing
	near.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return Vector2(a).distance_to(Vector2(landing)) < Vector2(b).distance_to(Vector2(landing)))
	near.erase(landing)
	for f in battle.spawns:
		battle.spawns[f] = landing
	var cells: Array[Vector2i] = []
	cells.assign(near.slice(0, battle.companion_cells.size()))
	battle.companion_cells = cells
	var far: Array = rings[-1].duplicate()  # the portals lie on the last ring, the far side of it from where the army arrives
	far.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return Vector2(a).distance_to(Vector2(base)) > Vector2(b).distance_to(Vector2(base)))
	for c: Vector2i in far:
		if portals.size() >= tuning.portals:
			break
		if portals.all(func(o: Vector2i) -> bool: return Vector2(o).distance_to(Vector2(c)) >= tuning.spread):
			portals.append(c)


# The ring cell of cloud i nearest the point `toward` the ring's side away from (the direction `away` points from the neighbour cloud).
func _ring_cell(i: int, away: Vector2) -> Vector2i:
	var mid := tuning.core + tuning.moat + tuning.ring * 0.5
	var want := Vector2(tuning.clouds[i]) + away.normalized() * mid
	var best: Vector2i = rings[i][0]
	for c: Vector2i in rings[i]:
		if Vector2(c).distance_to(want) < Vector2(best).distance_to(want):
			best = c
	return best


# --- The two phases

# The Battle's ready: the army musters off screen, the portals are marked dormant.
func _begin() -> void:
	squads.assign(tuning.army.muster(battle.difficulty, invaders, base, &"incursion", rng, tuning.army_scale))
	total = 0
	for s in squads:
		total += s.scenes.size()
	battle.reserves[invaders] = total
	for c in portals:
		var m := PortalMark.new()
		m.turns = -1  # dormant: it opens when the army is beaten
		battle.add_child(m)
		battle.move_child(m, map.get_index() + 1)
		m.position = map.map_to_local(c)
		marks.append(m)
	for u in hostile_to(invaders):
		if u.squad == &"":
			u.squad = &"party"  # the party is a squad
	battle.turn_changed.connect(_on_turn)
	battle.traveled.connect(func(u: Unit, _from: Vector2i, path: Array[Vector2i]) -> void: _step(u, path))
	battle.driven.connect(func(u: Unit, _by: Unit, _tags: Array[StringName], _went: int, _hit: bool) -> void: _step(u, [] as Array[Vector2i]))
	battle.scried.connect(_on_scried)
	battle.objectives.append(objective)
	battle.objective_changed.emit()


# Whoever is at war with side f and alive: what the army closes on.
func hostile_to(f: Faction) -> Array[Unit]:
	var out: Array[Unit] = []
	for u: Unit in battle.units.values():
		if u.is_alive() and u.faction and not Faction.friends(u.faction, f) and not u.faction.neutral:
			out.append(u)
	return out


# As the Olent's turn opens, each squad off screen closes on the nearest of the party and explodes where one perceives it.
func _on_turn(_was: Faction, now: Faction) -> void:
	if now == invaders and phase == &"defend":
		advance()
	if phase == &"exit":
		for u in hostile_to(invaders):
			_step(u, [] as Array[Vector2i])


func advance() -> void:
	var eyes := hostile_to(invaders)
	for s in squads.duplicate():
		var goal: Vector2i = s.cell
		var best := INF
		for u in eyes:
			var d := Vector2(u.cell).distance_to(Vector2(s.cell))
			if d < best:
				best = d
				goal = u.cell
		s.step(goal)
		if s.near(battle, eyes):
			arrive(s)


# Squad s explodes into its units on the platform nearest where it is, those the offsets left on void moved to footing.
func arrive(s: Squad) -> void:
	squads.erase(s)
	var eyes := hostile_to(invaders)
	var reach := 0  # how far its offsets spread the units from its cell
	for o in s.offsets:
		reach = maxi(reach, maxi(absi(o.x), absi(o.y)))
	var nearest := platforms[0]
	var best := INF
	for c in platforms:
		var d := Vector2(c).distance_to(Vector2(s.cell))
		if d < best and eyes.all(func(u: Unit) -> bool: return Vector2(u.cell).distance_to(Vector2(c)) >= tuning.standoff + reach * 1.5 + 1.0):
			nearest = c
			best = d
	if best == INF:  # no platform far enough (a small map): the nearest
		for c in platforms:
			if Vector2(c).distance_to(Vector2(s.cell)) < Vector2(nearest).distance_to(Vector2(s.cell)):
				nearest = c
	s.cell = nearest
	var made := s.explode(battle)
	total -= s.scenes.size() - made.size()  # a unit with no room to stand was never one of the army
	for u in made:
		heads.append(u)
		u.died.connect(_on_slain)
		if not battle.footing(u, u.cell):
			var spot: Variant = battle.free_near(u.cell, func(x: Vector2i) -> bool: return battle.footing(u, x) and eyes.all(func(p: Unit) -> bool: return Vector2(p.cell).distance_to(Vector2(x)) >= tuning.standoff))
			if spot == null:
				spot = battle.free_near(u.cell, func(x: Vector2i) -> bool: return battle.footing(u, x))
			if spot != null:
				battle.move(u, spot)
	for p in hostile_to(invaders):
		battle.sighted(invaders, p, p.cell)  # they arrive knowing where the living are
	battle.objective_changed.emit()


func _on_scried(by: Unit, reach: int) -> void:
	for s in squads.duplicate():
		if not Faction.friends(by.faction, s.faction) and Vector2(by.cell).distance_to(Vector2(s.cell)) <= reach:
			arrive(s)


func _on_slain(_u: Unit) -> void:
	battle.objective_changed.emit()
	_check.call_deferred()


# The army's heads still to beat: those off screen and those standing.
func left() -> int:
	var n := 0
	for s in squads:
		n += s.scenes.size()
	return n + heads.filter(func(u: Unit) -> bool: return is_instance_valid(u) and u.is_alive()).size()


func _check() -> void:
	if phase == &"defend" and left() == 0:
		open()


# The army is beaten: the portals open.
func open() -> void:
	phase = &"exit"
	for m in marks:
		m.turns = 0
	phase_changed.emit(phase)
	battle.objective_changed.emit()
	for u in hostile_to(invaders):
		_step(u, [] as Array[Vector2i])


# A unit of the player's side that stands on an open portal, or walked over one, escapes.
func _step(u: Unit, path: Array[Vector2i]) -> void:
	if phase != &"exit" or not battle.player or not Faction.friends(u.faction, battle.player.faction):
		return
	if u.cell in portals or portals.any(func(c: Vector2i) -> bool: return c in path):
		battle.escape(u)


func objective(_f: Faction) -> String:
	if phase == &"defend":
		return "Hold against the Olent: %d / %d down" % [maxi(total - left(), 0), total]
	return "The portals are open\nReach a material portal"
