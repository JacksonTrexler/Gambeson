extends Smite

# Garbulon (illusion, pain; F255: "skills reward anxiety gain"): the hit stirs unease in the foe, no check (Anxiety.unsettle(): Resolute turns it to
# Resolve, a Cool foe sheds some), unease_per_rank x r, and pain_unease more for each pain_share of its max HP the blow dealt. Settings on the
# Smite resource in Gods/garbulon.tres.

@export var unease_per_rank := 0.5  # unease a hit stirs, per rank of the Smite
@export var pain_share := 0.25  # ...and pain_unease more for each this share of the foe's max HP the hit's gross damage came to (0: none)
@export var pain_unease := 0.5


# The unease a hit at rank r doing gross damage stirs in t.
func unease(t: Unit, r: int, gross: int) -> float:
	var pain := floorf(gross / (pain_share * t.max_hp)) if pain_share > 0.0 and t.max_hp > 0 else 0.0
	return unease_per_rank * r + pain_unease * pain


func hit(b: Battle, _caster: Unit, t: Unit, r: int, gross: int) -> void:
	if t.is_alive():
		b.anxiety.unsettle(t, unease(t, r, gross))


func describe(_skill: Skill, n: int) -> String:
	var out := "stirs {r:%s} {k:unease} in it, no check" % Skill.num(unease_per_rank * n)
	if pain_share > 0.0 and pain_unease > 0.0:
		out += ", %s more for each %s%% of its max HP dealt" % [Skill.num(pain_unease), Skill.num(pain_share * 100.0)]
	return out
