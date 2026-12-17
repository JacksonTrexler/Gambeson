extends Behaviour

# Venomous Sting: a use of any skill carrying the `sting` tag (Sting, and whatever joins it) that lands on a foe
# also poisons it: Effects/venom.tres (`poison`, a share of its max HP each turn, per rank) for rank turns, once per
# use however many hits landed. Read through the generic `striking` hook at the use's end, by tag, not skill id.

const VENOM: Effect = preload("res://Effects/venom.tres")
const TAG := &"sting"


func striking(_b: Battle, holder: Unit, rank: int, v: Volley) -> void:
	if v.stage != &"end" or v.landed <= 0 or TAG not in v.tags or not v.target.is_alive() or v.target == holder:
		return
	var r := holder_rank(holder, rank)
	v.target.afflict(VENOM, r + (1 if v.target.faction == _b.turn else 0), r)


func terms(t: SkillTerms) -> void:
	t.add(&"rank_impact", "poison, turns")
	t.impact = &"tame"



func describe_as(c: Cast) -> String:
	var r := c.impact_rank()
	return "A use of a {k:sting} skill that lands also poisons the foe: it loses %d%% of its max HP at each turn's start, for {t:%d turns}" % [roundi(VENOM.amount * r * 100.0), r]


# Its part of its skill's gist (Gist.parts()).
func gist_parts(_c: Cast, p: Gist.Parts) -> void:
	p.add("envenoming its stings")
