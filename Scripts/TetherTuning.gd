class_name TetherTuning
extends Resource

# The summon tether (Scripts/Tether.gd; Tuning/tether.tres: edit it in the Inspector). The user, 2026-12-22: "any effect that may summon many
# strong units is tempered by a tumultuous entrancr / thin connection to this world: a druid summoning an enhanced pack of squirrels should be
# able to go toe to toe with an equivalent level necromancer summoning legions of the dead." Its weight is what a summoner holds in hand
# (count x strength); past what it can bear, every one of them is Dazed (Effects/dazed*.tres), a step for each `per_step` of weight over.
# First pass set by the ai_sim `tether` scenario (docs/plans/w79-summon-tether.md).
@export var enabled := true  # off: no summon is ever Dazed by its tether (Portitis still is its own)
@export_range(0.0, 4.0, 0.05) var per_level := 1.0  # weight a summon adds for each of its levels
@export_range(0.0, 4.0, 0.05) var per_body := 0.0  # weight a summon adds whatever its level (count alone)
@export_range(0.0, 4.0, 0.05) var ease_per_rank := 1.0  # weight a summoner bears for each rank of the summoning skill, untethered
@export_range(0.25, 8.0, 0.25) var per_step := 2.0  # weight over what it bears for each step of Dazed
@export_range(0, 8) var max_steps := 4  # the most steps of Dazed (each: Effects/dazed*.tres, per rank)

static var _current: TetherTuning


static func current() -> TetherTuning:
	if _current == null:
		_current = load("res://Tuning/tether.tres")
	return _current
