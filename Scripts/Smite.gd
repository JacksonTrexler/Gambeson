class_name Smite
extends Resource

# What a god adds to a Smite (Behaviours/god_rider.gd) that hits, on the God resource (God.smite): hit() does it, describe()
# says it, side by side, so a god adds no Battle or Skill code. The base does nothing more (Ramut). Scripts in Gods/smites/.

@export var mends := false  # used on an ally, Smite heals instead (heal(): Eros)


# A Smite at rank r hit foe t, gross its damage before the target's mitigation.
func hit(_b: Battle, _caster: Unit, _t: Unit, _r: int, _gross: int) -> void:
	pass


# A Smite (skill) on ally t at rank r, when `mends`: what it does for them.
func heal(_b: Battle, _caster: Unit, _skill: Skill, _t: Unit, _r: int) -> void:
	pass


# What it adds, at rank n of skill (the line's tail, after the god's name and tag).
func describe(_skill: Skill, _n: int) -> String:
	return "nothing more"
