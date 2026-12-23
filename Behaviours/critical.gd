extends Behaviour

# What its attack's criticals do (Jugular): `sure`, every hit it lands is a critical (a glance stays one: crits()); `recast`, a
# natural critical goes again at once on the same foe, free (Battle.again(), up to Battle.RECAST_LIMIT in a row; friction makes each
# past the first worse). Was Skill.sure_crit and Skill.recast_on_crit (docs/plans/w82-cast-b.md).

@export var sure := false
@export var recast := false


func crits() -> bool:
	return sure


func foresees() -> bool:
	return false


func moments(p: CastPlan) -> Array[StringName]:
	return [&"settled"] if recast and p.foe else []


func act(p: CastPlan, _moment: StringName) -> void:
	if p.natural:
		p.battle.again(p.caster, p.skill, p.target, p.ri)


# The AI's reckoning of its use (AI._forecast()): a recast follows each natural crit, up to the limit.
func forecast(f: Forecast, ri: int) -> void:
	if recast:
		f.loops = Battle.RECAST_LIMIT
		f.grace = ri


# It only shapes its attack's crits (SkillTerms: no impact of its own).
func impact() -> StringName:
	return &""


func gist_parts(_c: Cast, p: Gist.Parts) -> void:
	if recast:
		p.add("striking again on a perfect roll")


func describe(_rank: int) -> String:
	var lines: PackedStringArray = []
	if sure:
		lines.append("A hit is a %s" % Glossary.term(&"critical"))
	if recast:
		lines.append("A natural 20 casts it again at once on the same foe, free")
	return "\n".join(lines) if not lines.is_empty() else "Its criticals are plain ones"
