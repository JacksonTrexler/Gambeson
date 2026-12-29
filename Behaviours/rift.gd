extends Behaviour

# The rift verb (Rift): aimed at free dry ground in sight within range (over walls from rank III: Battle.can_rift()), it opens a
# door both ways to a domain (Battle.open_rift()), kept open while its caster channels it - or not (Alt-click: Cast.held false) -
# its count starting once the channel stops (unchanneled()). Used again while channeled, the channel stops (cast_at()).
# Was Skill.rifts (w95-verbs-a, docs/plans/forges.md L4).


func tile_target() -> StringName:
	return &"tile"


func impact() -> StringName:
	return &"impactful"


func fits_at(b: Battle, caster: Unit, cell: Vector2i, _fall := false) -> bool:
	var s := _skill(caster)
	return s != null and b.can_rift(caster, s, cell)


# Used again while its caster channels it: the channel stops, and the rift's count starts.
func cast_at(c: Cast, _cell: Vector2i) -> bool:
	var u := c.caster
	if u.channel and u.channel.skill == c.skill:
		c.battle.end_channel(u)
		return true
	return false


func apply_at(c: Cast, cell: Vector2i) -> void:
	c.battle.open_rift(c.caster, c.skill, cell, c.held)


func unchanneled(b: Battle, holder: Unit) -> void:
	b.close_rift(holder)


func terms(t: SkillTerms) -> void:
	t.add(&"rank_impact", "domain")  # Battle.open_rift(): its domain's difficulty and its count of turns


func gist_parts(_c: Cast, p: Gist.Parts) -> void:
	p.verb = "Opens"
	p.target = "rift"
	p.add("to a demon domain")


# The rank it reads (rank impact) shows beside the cap it stops at (Battle.rift_difficulty()): a modifier past it changes nothing.
func describe_as(c: Cast) -> String:
	var ri := c.impact_rank()
	return "Opens a rift on a tile in sight (over walls from {r:III}): a door both ways to a domain, an 8x8 diamond of grass with demons of its own (difficulty by rank {r:%s}, at most %s; the caster's level). %s, it stays open while the caster keeps channeling (shown as infinite); used again, the channel stops. Its {t:%d turns} start once the channel stops, or at once if it's cast unchanneled (Alt-click); then the caster's side comes back and the domain goes" % [Skill.roman(ri), Skill.roman(roundi(Battle.RIFT_CAP / Battle.RIFT_STEP)), Glossary.term(&"channeled", "Channeled"), Battle.rift_turns(ri)]


# The skill it is on among u's actives (fits_at() is told no skill).
func _skill(u: Unit) -> Skill:
	for s in u.actives:
		if self in s.behaviours:
			return s
	return null
