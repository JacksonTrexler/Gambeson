class_name DroneKind
extends Resource

# One drone a Request can call (Behaviours/request.gd): its unit, the name it is asked for by, and what it is worth in each situation the
# AI reads (Situation: hidden, channels, unreadable, converging) - HP per unit of that signal, so a later drone, or any later summon that
# lists kinds, joins by data alone. All guesses until tuned in play.
@export var label := ""  # what it is asked for as (the choice the HUD's picker lists)
@export var scene: PackedScene
@export var fits: Dictionary[StringName, float] = {}  # situation signal -> HP its job is worth, per unit of that signal
@export_multiline var job := ""  # what it does, in Glossary markup (Request's description)


# What it is worth in this situation (Situation.read()): each signal times its fit.
func worth(now: Dictionary) -> float:
	var n := 0.0
	for k: StringName in fits:
		n += fits[k] * float(now.get(k, 0.0))
	return n
