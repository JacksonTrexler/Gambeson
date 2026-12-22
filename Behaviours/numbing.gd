extends Behaviour

# Numbing: an easy blow (its roll_bonus) of the lowest damage; landing, the foe makes a very difficult (unfair)
# con check at its rank (a `blurry` save: Check.blur() of the margin, so a near pass leaves less). Failing, it is
# Numbed (Effects/numbed.tres: `information` -1 per rank, so it reads others, and itself, less well) for 1 to rank
# turns, longer the further it fell short. Self-perception (HUD) reads that penalty: Perception.blur_of().

const NUMBED: Effect = preload("res://Effects/numbed.tres")
const HARD := &"unfair"
const STAT := &"constitution"


# Its save's DC at a rank (rank impact), as its caster's modifiers read it (m).
static func dc(rank: int, m := Modifiers.NONE) -> int:
	return Difficulty.dc(HARD, m.irank(rank, &"rank_impact")) + m.check


# Turns at `rank` for a roll `margin` off the DC (negative: failed): 1..rank, the nearer a pass the fewer.
static func turns(rank: int, margin: int, bar: int) -> int:
	return clampi(ceili(Check.blur(margin, bar) * rank), 1, maxi(rank, 1))


func apply(c: Cast) -> void:
	if not c.foe or not c.target.is_alive():
		return
	var bar := dc(c.rank, c.mods if c.mods else Modifiers.NONE)
	var roll := c.battle.check(c.target, STAT, null, bar, {role = &"defensive", kind = Check.Kind.SAVE, tags = c.tags})
	if roll.won:
		return
	c.put(NUMBED, turns(c.impact_rank(), roll.mine.total - bar, bar))


func impact() -> StringName:
	return &"impactful"


func terms(t: SkillTerms) -> void:
	t.add(&"rank_impact", "DC, turns, penalty")



func describe_as(c: Cast) -> String:
	var r := c.impact_rank()
	return "Landing, the foe makes a {d:con mod} {k:check|Check} against {r:%d} (%s), a {k:blurry} one. Failing, it is Numbed for 1 to {t:%d turns}, the more the further it fell short: it takes in {r:%d} less (information), so it reads what befalls others, and its own health and ailments, badly" % [
			Difficulty.dc(HARD, r), Glossary.term(Difficulty.word(HARD)), r, r]


# Its part of its skill's gist (Gist.parts()).
func gist_parts(_c: Cast, p: Gist.Parts) -> void:
	p.add("numbing its mind")
