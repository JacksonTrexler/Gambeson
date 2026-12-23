extends Behaviour

# Jam: a blow that breaks the foe's concentration, each part a switch: one component for Jam and Slam Jam (review-cast-composition.md
# finding 6; docs/plans/w84-cast-b4.md: slam_jam.gd, which extended this, folded in). Landing, it interrupts the foe
# (Battle.interrupt(): its channel, hiding, guard, a primed Chant, its resting watch all end) and, the instant stun, leaves it
# Jammed - no reactions (no dodging, guarding or obstructing) - until its next turn is over.
# - drains: its damage comes off the foe's Focus too, as much as the HP it took (dealt()): Jam.
# - contests: only if it wins a contest - d20 + its str check mod + rank against the foe's con save (Slam Jam).
# - gives_back: a hit gives back 1 / (rank + 2) of its AP and cost (Unit.refund()): a hit costs (rank + 1) / (rank + 2) of its
#   price (Slam Jam).

const JAMMED_TURN := 0.25  # the share of a foe's turn losing its reactions takes: what the AI counts (Behaviour.foresee() `afflicts`)
const JAMMED: Effect = preload("res://Effects/jammed.tres")
const FOCUS: Reserve = preload("res://Reserves/focus.tres")

@export var drains := false
@export var contests := false
@export var gives_back := false


func apply(c: Cast) -> void:
	if not c.foe:
		return
	if gives_back:
		c.caster.refund(c.skill, rebate(c).y)
	if not c.target.is_alive():
		return
	if contests:
		var b := c.battle
		var vs := b.check(c.caster, &"strength", c.target, &"constitution", contest(c))
		b.contested.emit(c.caster, c.target, vs.mine.total, vs.theirs.total)
		c.bag[&"slammed"] = vs.won
		if not vs.won:
			return
	c.bag[&"interrupted"] = c.battle.interrupt(c.target)
	c.put(JAMMED, 1)


# The contest's helper options (apply() rolls them, foresee() weighs them): + rank, the caster's tags on its
# side and the skill's on the foe's, rolled as a save.
static func contest(c: Cast) -> Dictionary:
	return {bonus = c.impact_rank() + c.check_shift(), tags = c.tags, their_tags = c.stags(), kind = Check.Kind.SAVE}


# For the AI and the forecast: the interrupt and Jammed it puts on a foe, one rider (as likely as its contest, if it makes one).
func foresee(c: Cast) -> Dictionary:
	if not c.foe:
		return {}
	if not contests:
		return {notes = ["Interrupts it, Jammed"] as Array[String], riders = 0.0, afflicts = JAMMED_TURN}
	var p := Battle.odds(c.caster, &"strength", c.target, &"constitution", contest(c))
	return {notes = ["Interrupts it, Jammed (%d%%)" % roundi(p * 100.0)] as Array[String], riders = 0.0, afflicts = p * JAMMED_TURN}


# The chance its landing breaks the foe's concentration: its contest's odds, or sure (the blow's own hit is the caller's).
func breaks(c: Cast) -> float:
	return Battle.odds(c.caster, &"strength", c.target, &"constitution", contest(c)) if contests and c.target else 1.0


func rebate(c: Cast) -> Vector2:  # on a hit only: a refund after paying
	return Vector2(0.0, 1.0 / (c.impact_rank() + 2)) if gives_back else Vector2.ZERO


# The Jammer hunts channelers and casters first (F251): DroneTuning.jam_pull for a held channel (Situation.casting()), jam_caster of it for a foe that holds a magical skill.
func pulls(_holder: Unit, t: Unit, r: Read) -> float:
	var c := Situation.casting(t, r)
	var tune := DroneTuning.current()
	return tune.jam_pull * (1.0 if c >= 1.0 else (tune.jam_caster if c > 0.0 else 0.0))


func dealt(c: Cast, n: int) -> void:
	if drains and c.foe and n > 0 and c.target.store(FOCUS) > 0:
		c.target.set_store(FOCUS, c.target.store(FOCUS) - n)


# Its terms: + rank on its interrupting contest, the interrupt impactful.
func terms(t: SkillTerms) -> void:
	if contests:
		t.check = true
		t.hit_per_rank += 1.0
		t.add(&"rank_impact", "contest")
		t.impact = &"impactful"


func describe_as(c: Cast) -> String:
	if contests:
		return ("A hit: a %s, {o:str mod} + {r:%d} vs the foe's {d:con mod}; won, it interrupts it and leaves it %s, as Jam does.%s" % [
				Glossary.term(&"contest"), c.impact_rank(), Glossary.term(&"jammed", "Jammed"), " A hit gives back 1/%d of its AP and cost" % (c.impact_rank() + 2) if gives_back else ""]).trim_suffix(".")
	return ("Interrupts it: what it keeps up by constant attention ends - a %s, hiding, a guard, a primed Chant, its watch from resting. Then %s (no reactions: it can't dodge, guard or obstruct) through its next turn.%s" % [
			Glossary.term(&"channeled", "channel"), Glossary.term(&"jammed", "Jammed"), " The HP its blow takes comes off the foe's Focus too" if drains else ""]).trim_suffix(".")


# Its part of its skill's gist (Gist.parts()).
func gist_parts(_c: Cast, p: Gist.Parts) -> void:
	p.add("interrupting it")
