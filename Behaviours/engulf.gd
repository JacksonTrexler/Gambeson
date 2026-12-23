extends Behaviour

# Coalescing: on a foe, a contest in its stat (theirs in the same) before anything else lands; won (or nearly, blurry), the caster
# moves into the foe's tile, sharing it (Battle.engulf()); lost, it misses. `mist_only`: usable only while its caster is a mist
# (Vaporize), and then the only kind of skill it can use (Skill.mist_only()). Was Skill.engulfs and Skill.mist_only
# (docs/plans/w82-cast-b1b.md).

@export var mist_only := false


func mist_form() -> bool:
	return mist_only


func foresees() -> bool:
	return false


func vies(c: Cast, o: Dictionary) -> Check.Contest:
	return c.battle.check(c.caster, c.skill.stat(), c.target, c.skill.stat(), o)


func won(c: Cast) -> void:
	c.battle.engulf(c.caster, c.target)


func impact() -> StringName:
	return &"impactful"


func gist_parts(_c: Cast, p: Gist.Parts) -> void:
	p.lead("engulfing it")
	p.key(&"cc")


func describe_as(c: Cast) -> String:
	var lines := ["%s (%s vs %s) in place of an attack. Won: moves into its tile, sharing it" % [Glossary.term(&"contest"), Glossary.mod(c.skill.stat()) if c.skill else "its stat", Glossary.mod(c.skill.stat(), true) if c.skill else "theirs"]]
	if mist_only:
		lines.append("Only as a mist (Vaporize)")
	return "\n".join(lines)
