class_name ArmyCamp
extends Node

# A scenario's camp as an Army template (Armies/*.tres) instead of units placed by hand (the user, 2026-12-10: "Envoy as an army sounds great"):
# a child of its Battle, it musters the army as Squads once the Battle is ready and explodes them where they stand, a squad on each of `spots`
# in turn. Whom it draws is the army's own query by tags (Army.query()), so a unit added later with the right tags camps here too. `heads` stops
# the camp at about that many units (Army.muster()'s room), which keeps a camp the size the scene was drawn for.

@export var army: Army
@export var spots: Array[Vector2i] = []  # where each squad stands, in order (cycling); empty: the army's own spacing from `at`
@export var at := Vector2i.ZERO
@export_range(0.05, 1.0, 0.05) var scale := 0.5  # each squad's strength budget, as a share of the army's (Army.muster() `scale`)
@export var heads := 9  # most units the camp fields (one squad always comes)
@export var key: StringName = &"camp"  # its squads' ids and the units' Unit.army
@export var seed := 0  # 0: a fresh camp each time

var battle: Battle
var squads: Array[Squad] = []
var units: Array[Unit] = []


func _ready() -> void:
	battle = get_parent()
	battle.ready.connect(_muster, CONNECT_ONE_SHOT)


func _muster() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed if seed else randi()
	squads.assign(army.muster(battle.difficulty, null, at, key, rng, scale, heads))
	for i in squads.size():
		if not spots.is_empty():
			squads[i].cell = spots[i % spots.size()]
		units.append_array(squads[i].explode(battle))
	for u in units:  # each side knows where the others drew up in the open, as at the Battle's start
		for t: Unit in battle.units.values():
			if u.faction and t.faction and not Faction.friends(u.faction, t.faction) and Perception.cover(battle, t) == 0:
				battle.sighted(u.faction, t, t.cell)
				if Perception.cover(battle, u) == 0:
					battle.sighted(t.faction, u, u.cell)
