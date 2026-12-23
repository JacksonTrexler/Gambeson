extends Behaviour

# Level Down: on a foe, in place of an attack roll, rank-impact rolls of d20 + the caster's mod in its stat, each beating (not
# meeting) the higher of the foe's average stat mod + level and its last stand, one rolled for them all. Each that does takes a level
# off it, for as many turns (rank - misses): the skill's level effect at that rank, brittle (easily cleansed). Was Skill.levels_down
# and Battle._level_down() (docs/plans/w82-cast-b.md).


func foresees() -> bool:
	return false


func stands_in() -> bool:
	return true


func takes(c: Cast, ri: int, req: Array) -> int:
	c.bag[&"dealt"] = 0  # (a drained level's lost max HP is no blow: `used` reports none)
	return take(c.battle, c.caster, c.skill, c.target, ri, req)


# Its rolls by caster on t at rank impact r, req its contingency's payoff (+ to each roll, its edge). How many levels it took.
func take(b: Battle, caster: Unit, skill: Skill, t: Unit, r: int, req: Array = [0, 0, 0, 0, 0.0]) -> int:
	var bar := maxi(floor_of(t), b.last_stand(t))
	var hits := 0
	for i in r:
		var roll := b.check(caster, skill.stat(), null, bar, opts(caster, skill, req, r))
		b.contested.emit(caster, t, roll.mine.total, bar)
		if roll.won:  # beating the bar, not meeting it
			hits += 1
	b._lose_cover(caster)
	b._lose_cover(t)
	if hits > 0:
		for e in skill.effects:
			var a := t.afflict(e, hits + (1 if t.faction == b.turn else 0), hits)
			a.total = hits
			a.skill = skill
			a.by = caster
			a.since = b.turns_begun
	b.leveled.emit(caster, t, hits)
	return hits


# What its bar never falls below: t's average stat mod + its level (the rest is its last stand).
static func floor_of(t: Unit) -> int:
	return t.average_mod() + t.lv()


# The helper's options for one of its rolls at rank impact ri: its contingency's + hit and edge, the skill's own roll bonus
# (Skill.roll_bonus + roll_per_rank x ri, as Death's slay.gd reads it), the caster's skill tags; a roll must beat the bar.
static func opts(caster: Unit, skill: Skill, req: Array, ri: int) -> Dictionary:
	return {bonus = int(req[0]) + skill.roll_bonus + skill.roll_per_rank * ri, edge = int(req[2]), tags = caster.skill_tags(skill), ties = false}


# The chance (0-1) it takes at least a level off t: the bar is one last stand rolled for all `ri` rolls, so each of its totals is
# weighed in turn and the rolls, each its odds against that bar, are independent after it (Battle.hit_chance(): the HUD, the AI).
func odds(u: Unit, s: Skill, t: Unit, ri: int, b: Battle) -> float:
	var req: Array = b.requirement(u, s, t, u.rank(s)) if b else [0, 0, 0, 0, 0.0]
	var o := opts(u, s, req, ri)
	var p := 0.0
	for f in Check.totals(Battle.stand_roll(t)):
		var each := Battle.odds(u, s.stat(), null, maxi(floor_of(t), f[0]), o)
		p += f[1] * (1.0 - pow(1.0 - each, ri))
	return p


func impact() -> StringName:
	return &"impactful"


func terms(t: SkillTerms) -> void:
	t.add(&"rank_impact", "levels_down")


func gist_parts(_c: Cast, p: Gist.Parts) -> void:
	p.lead("draining its levels")
	p.key(&"curse")


func describe_as(c: Cast) -> String:
	var ri := c.impact_rank()
	var me := Glossary.mod(c.skill.stat()) if c.skill else "the caster's mod in its stat"
	if c.skill and c.skill.roll_bonus != 0:
		me += " %s %d" % ["+" if c.skill.roll_bonus > 0 else "-", absi(c.skill.roll_bonus)]
	return "{r:%d} %s (%s), each against the higher of the foe's {d:average stat mod} + level and its %s. Each that wins takes a level off it, for {t:%d turn%s} less one a miss" \
			% [ri, Glossary.term(&"check", "check" if ri == 1 else "checks"), me, Glossary.term(&"last_stand"), ri, Prep.s(ri)]
