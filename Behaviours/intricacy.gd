extends Behaviour

# Intricacy ?? (Luun's): the more going on, the harder its holder hits. Each hit it lands deals `per_condition` more
# for each distinct condition on the target (Unit.complexity(): statuses, good and bad) and, with `counts_self`, on
# itself, counting up to rank of them. Luun "takes great joy in the complications and complexities of life": a fight
# full of statuses pays it, whoever put them there. Read through the generic `striking` hook; the AI sees it in
# `forecasting`.

@export var per_condition := 1  # damage added per condition counted, each hit (Intricacy: 1)
@export var counts_self := true  # its holder's own conditions count too ("complicated" characters), not just the target's


# The conditions it counts on a hit by holder on t, at most rank (rank_impact) of them.
func counted(holder: Unit, rank: int, t: Unit) -> int:
	var n := t.complexity() + (holder.complexity() if counts_self and t != holder else 0)
	return mini(n, holder_rank(holder, rank))


func striking(_b: Battle, holder: Unit, rank: int, v: Volley) -> void:
	if v.stage != &"hit" or v.dealt <= 0 or v.target == null or v.target == holder:
		return
	v.dealt += per_condition * counted(holder, rank, v.target)


func forecasting(_b: Battle, holder: Unit, rank: int, f: Forecast) -> void:
	if f.target != null and f.target != holder and f.per > 0.0:
		f.per += per_condition * counted(holder, rank, f.target)


func terms(t: SkillTerms) -> void:
	t.add(&"rank_impact", "conditions counted")
	t.impact = &"tame"


func describe_as(c: Cast) -> String:
	return "Each hit it lands deals +%d for each status on the target%s ({k:complexity}), up to {r:%d}." \
			% [per_condition, " and on itself" if counts_self else "", c.impact_rank()]


func gist_parts(_c: Cast, p: Gist.Parts) -> void:
	p.add("hitting harder the more statuses are in play")
