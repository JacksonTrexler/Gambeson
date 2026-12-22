extends Behaviour

# Brain Drain: the target makes an intelligence check against a Hard DC (Difficulty.dc(HARD, rank): rank is rank impact).
# Failing, it loses its memories (the tag: Effects/forgotten.tres, Unit.forgotten(); Battle._on_forgetting() sets the
# holders' state aside) for 1 to rank turns, longer the further it fell short (Check.blur of the margin): they come back.
# One generic hook: any new holder of memories joins Battle.MEMORIES.

const FORGOTTEN: Effect = preload("res://Effects/forgotten.tres")
const HARD := &"hard"
const STAT := &"intelligence"


func whole(_c: Cast) -> bool:
	return true


func fits(_b: Battle, caster: Unit, target: Unit) -> bool:
	return target != caster and not target.forgotten()


func unfit() -> String:
	return "already forgetting"


# Its check's DC at a rank (rank impact), as its caster's modifiers read it (m).
static func dc(rank: int, m := Modifiers.NONE) -> int:
	return Difficulty.dc(HARD, m.irank(rank, &"rank_impact")) + m.check


# Turns lost at `rank` by a roll `margin` off the DC (negative: failed): 1..rank, the nearer a pass the fewer.
static func turns(rank: int, margin: int, bar: int) -> int:
	return clampi(ceili(Check.blur(margin, bar) * rank), 1, maxi(rank, 1))


func apply(c: Cast) -> void:
	var t := c.target
	if not t.is_alive():
		return
	var bar := dc(c.rank, c.mods if c.mods else Modifiers.NONE)
	var roll := c.battle.check(t, STAT, null, bar, {role = &"defensive"})
	c.battle.contested.emit(c.caster, t, bar, roll.mine.total + 1)
	if roll.won:
		return
	c.put(FORGOTTEN, turns(c.impact_rank(), roll.mine.total - bar, bar))


# For the AI (AI._debuff()): the memories it takes, as one harm a turn for up to rank turns, as likely as the check fails.
func foresee(c: Cast) -> Dictionary:
	if c.target == null or c.target == c.caster or c.target.forgotten():
		return {}
	var bar := dc(c.rank, c.mods if c.mods else Modifiers.NONE)
	return {harms = (1.0 - Battle.odds(c.target, STAT, null, bar, {role = &"defensive"})) * maxi(c.impact_rank(), 1)}


func impact() -> StringName:
	return &"impactful"


func terms(t: SkillTerms) -> void:
	t.add(&"rank_impact", "DC, turns")



func describe_as(c: Cast) -> String:
	var r := c.impact_rank()
	return "The target makes an {d:int mod} {k:check|Check} against {r:%d} (%s). Failing, it loses its {k:memories} for 1 to {t:%d turns}, the more the further it fell short: ground it explored, foes it sighted and what it noticed are gone, then come back" % [
			Difficulty.dc(HARD, r), Glossary.term(Difficulty.word(HARD)), r]


# Its part of its skill's gist (Gist.parts()).
func gist_parts(_c: Cast, p: Gist.Parts) -> void:
	p.key(&"curse")
	p.add("draining its mind")
