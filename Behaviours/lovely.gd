extends Behaviour

# Lovely Caster: its holder's love skills (tagged love, or carrying it for their caster: an Eros Smite) used on an adjacent ally
# also heal it `share` x rank of its max HP (at least 1). Its rank is rank impact, through its holder's modifiers.

@export var share := 0.1  # of the ally's max HP, a rank


func passive_moments(_p: CastPlan, _rank: int) -> Array[StringName]:
	return [&"mended"]


func passive_act(p: CastPlan, _moment: StringName, rank: int) -> void:
	aided(p.battle, p.caster, rank, p.skill, p.target)


func aided(b: Battle, holder: Unit, rank: int, skill: Skill, t: Unit) -> void:
	if t != holder and t.is_alive() and Battle.next_to(holder.cell, t.cell) and &"love" in Battle.hit_tags(holder, skill):
		t.healed_by = holder
		b.mend(t, maxi(roundi(share * holder_rank(holder, rank) * t.max_hp), 1), 0)


func describe_as(c: Cast) -> String:
	return "Lovely Caster: its {x:love} skills used on an adjacent ally also heal it %d%% of its max HP" % roundi(share * c.impact_rank() * 100.0)


func terms(t: SkillTerms) -> void:
	t.add(&"rank_impact", "effects")


func gist_parts(_c: Cast, p: Gist.Parts) -> void:
	p.add("healing allies beside it")


func impact() -> StringName:
	return &""  # priced as the Effect stat it was (no rider impact)
