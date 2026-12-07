class_name Gravity
extends Node

# Gravity (a child of its Battle; Tuning/void.tres): ground tagged gravity (a Void Pit: the core of a void cloud) pulls loose units
# toward it. As a side's turn opens, each of its units that is loose - standing on void without footing (a floater or a flier), or
# carrying a loose tag (VoidTuning.loose: floating) wherever it is - and within VoidTuning.radius of a gravity tile is drawn
# VoidTuning.pull tiles toward the nearest one, stopping beside it: forced movement (Battle.displace(), tagged gravity), so a pull can
# be blocked by a unit, is told to whoever listens (Battle.driven), and a unit with no footing where it ends falls (Battle._fall_through()).
# The host's guess, w33 (the user: "it creates gravity throughout the astral: astral platforms orbit around clouds of void").

var battle: Battle
var pulled := 0  # units drawn so far (tests)
var _cores: Array[Vector2i] = []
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
	for c in battle.map.get_used_cells():
		if &"gravity" in battle.terrain(c).tags:
			_cores.append(c)
	_scanned = true


# Whether u has nothing holding it: on void, or loose by tag.
func is_loose(u: Unit) -> bool:
	return &"void" in battle.terrain(u.cell).tags or VoidTuning.current().loose.any(func(t: StringName): return u.has_tag(t))


# The nearest of `cores` within the radius of c, or null.
func nearest(c: Vector2i, cores: Array[Vector2i]) -> Variant:
	var best: Variant = null
	var far := VoidTuning.current().radius
	for k in cores:
		var d := Vector2(c).distance_to(Vector2(k))
		if d <= far and d > 0.0:
			far = d
			best = k
	return best


# Draws u toward the nearest gravity tile if it is loose and within reach, and not already on one. Returns the tiles it went. The
# pull is aimed a tile past the core, so it carries a unit onto it rather than stopping it beside (displace() draws a unit up to its target).
func pull(u: Unit, cores: Array[Vector2i] = []) -> int:
	if not u.is_alive() or not is_loose(u) or &"gravity" in battle.terrain(u.cell).tags:
		return 0
	var at: Variant = nearest(u.cell, cores if not cores.is_empty() else sources())
	if at == null:
		return 0
	var aim: Vector2i = at + (at - u.cell).sign()
	var went := battle.displace(u, aim, -1, VoidTuning.current().pull, false, [&"gravity"] as Array[StringName])
	pulled += went
	return went
