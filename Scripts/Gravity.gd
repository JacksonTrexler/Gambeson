class_name Gravity
extends Node

# Gravity (a child of its Battle; Tuning/void.tres): ground tagged gravity (a Void Pit: the core of a void cloud) pulls loose units
# toward it. As a side's turn opens, each of its units that is loose - standing on void without footing (a floater or a flier), or
# carrying a loose tag (VoidTuning.loose: floating) wherever it is - and within its rank (Terrain.gravity_rank: the reach, in tiles) of a gravity tile is drawn
# VoidTuning.pull tiles toward the nearest one, stopping beside it: forced movement (Battle.displace(), tagged gravity), so a pull can
# be resisted (a str-dex hybrid save, VoidTuning.resist, F163: the user "rank radius, unit gets a dex-strength check"), blocked by a unit, is told to whoever listens (Battle.driven), and a unit with no footing where it ends falls (Battle._fall_through()).
# The host's guess, w33 (the user: "it creates gravity throughout the astral: astral platforms orbit around clouds of void").

var battle: Battle
var pulled := 0  # units drawn so far (tests)
var _cores: Array[Vector2i] = []
var _ranks := {}  # core -> its rank
var _scanned := false


func _ready() -> void:
	battle = get_parent()
	battle.turn_changed.connect(_on_turn)


func _on_turn(_was: Faction, now: Faction) -> void:
	var cores := sources()
	if cores.is_empty():
		return
	for u in battle.members(now):
		pull(u, cores)


# The gravity tiles on the map, scanned once (a cloud's pit is not laid or lifted in play; rescan() if a map does).
func sources() -> Array[Vector2i]:
	if not _scanned:
		rescan()
	return _cores


func rescan() -> void:
	_cores.clear()
	_ranks.clear()
	for c in battle.map.get_used_cells():
		var t := battle.terrain(c)
		if &"gravity" in t.tags:
			_cores.append(c)
			_ranks[c] = battle.tile_ranks.get(c, t.gravity_rank)
	_scanned = true


# Whether u has nothing holding it: on void, or loose by tag.
func is_loose(u: Unit) -> bool:
	return &"void" in battle.terrain(u.cell).tags or VoidTuning.current().loose.any(func(t: StringName): return u.has_tag(t))


# A source's rank: its reach in tiles.
func rank_of(k: Vector2i) -> int:
	return _ranks.get(k, battle.tile_ranks.get(k, battle.terrain(k).gravity_rank))


# The nearest of `cores` within its own rank of c, or null.
func nearest(c: Vector2i, cores: Array[Vector2i]) -> Variant:
	var best: Variant = null
	var far := INF
	for k in cores:
		var d := Vector2(c).distance_to(Vector2(k))
		if d <= rank_of(k) and d < far and d > 0.0:
			far = d
			best = k
	return best


# Whether u holds fast against the source at k: a str-dex hybrid save at the tuned difficulty, its rank eased by the source's.
func resists(u: Unit, k: Vector2i) -> bool:
	var t := VoidTuning.current()
	var dc := Hybrid.dc(t.resist, t.resist_stat, roundi(rank_of(k) * t.resist_rank))
	return battle.check(u, t.resist_stat, null, dc, {role = &"defensive", kind = Check.Kind.SAVE}).won


# Draws u toward the nearest gravity tile if it is loose and within reach, and not already on one. Returns the tiles it went. The
# pull is aimed a tile past the core, so it carries a unit onto it rather than stopping it beside (displace() draws a unit up to its target).
func pull(u: Unit, cores: Array[Vector2i] = []) -> int:
	if not u.is_alive() or not is_loose(u) or &"gravity" in battle.terrain(u.cell).tags:
		return 0
	var at: Variant = nearest(u.cell, cores if not cores.is_empty() else sources())
	if at == null:
		return 0
	if resists(u, at):
		return 0
	var aim: Vector2i = at + (at - u.cell).sign()
	var went := battle.displace(u, aim, -1, VoidTuning.current().pull, false, [&"gravity"] as Array[StringName])
	pulled += went
	return went
