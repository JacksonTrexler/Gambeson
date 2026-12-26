extends Behaviour

# A check that puts a status on its failure, each part data: one component for the save-or-status family
# (review-cast-composition.md finding 6; docs/plans/w84-cast-b4.md). Was stun.gd, numbing.gd and brain_drain.gd.
# - status, stat, rung: the target rolls a `stat` check against Difficulty.dc(rung, rank impact) + Density's check shift
#   (Modifiers.check); failing, it gets `status`.
# - landing: a rider on a landed blow: foes only, rolled as a save carrying the hit's tags (`taps` among them, so whatever
#   helps with such checks helps here: Unit.check_bonus()). Off: the whole cast (Battle.cast(): no roll of its own), on
#   anyone but its caster, a plain check, shown as a contest.
# - blur: turns 1 to rank, the more the further it fell short (Check.blur() of the margin); off: rank turns.
# - already: not for a target already holding the status's stat; the reason shown ("" allows it).
# - note: the AI's forecast note for a rider ("Stuns it"), its odds after it; "" gives none. Off `landing`, the AI reads one
#   harm a turn for up to rank turns, as likely as the check fails (AI._debuff()), or, on a foe, what the status takes that the fight
#   can count (Battle.status_worth(): Brain Drain's memories, ?906) a turn instead.
# - says: its describe line, "$dc", "$rank", "$s" (plural of rank) and "$rung" (the rung's term) filled in.
# A status that leaves the target stopped breaks its attention too (Battle.interrupt(): a channel, hiding, a guard...).

@export var status: Effect
@export var stat := &"constitution"
@export var rung := &"difficult"
@export var landing := true
@export var blur := false
@export var already := ""
@export var note := ""
@export var impactful := false
@export var says := ""
@export var term := "DC, turns"
@export var gist := ""
@export var gist_key := &""


# Its check's DC for the cast `c`: the rung at rank impact, moved by Density's check shift (easier to overcome dense).
func dc(c: Cast) -> int:
	return Difficulty.dc(rung, c.impact_rank()) + c.check_shift()


# The helper's options for the target's roll (apply() rolls them, foresee() weighs them).
func save_opts(c: Cast) -> Dictionary:
	return {role = &"defensive", kind = Check.Kind.SAVE, tags = c.tags} if landing else {role = &"defensive"}


# Turns at `rank` for a roll `margin` off the DC (negative: failed): 1..rank, the nearer a pass the fewer.
static func blurred(rank: int, margin: int, bar: int) -> int:
	return clampi(ceili(Check.blur(margin, bar) * rank), 1, maxi(rank, 1))


func whole(_c: Cast) -> bool:
	return not landing


func fits(_b: Battle, caster: Unit, target: Unit) -> bool:
	return landing or (target != caster and (already == "" or target.stat(status.stat) <= 0.0))


func unfit() -> String:
	return already if already != "" else super()


func apply(c: Cast) -> void:
	var t := c.target
	if (landing and not c.foe) or not t.is_alive():
		return
	var bar := dc(c)
	var roll := c.battle.check(t, stat, null, bar, save_opts(c))
	if not landing:
		c.battle.contested.emit(c.caster, t, bar, roll.mine.total + 1)
	c.bag[&"afflicted"] = not roll.won
	if roll.won:
		return
	c.put(status, blurred(c.impact_rank(), roll.mine.total - bar, bar) if blur else c.impact_rank())
	if t.stopped():
		c.bag[&"interrupted"] = c.battle.interrupt(t)


func foresee(c: Cast) -> Dictionary:
	if landing:
		if not c.foe or note == "":
			return {}
		var p := 1.0 - Battle.odds(c.target, stat, null, dc(c), save_opts(c))
		return {notes = ["%s (%d%%)" % [note, roundi(p * 100.0)]] as Array[String], riders = 0.0, afflicts = p}  # all of its next turn
	if c.target == null or not fits(c.battle, c.caster, c.target):
		return {}
	var p := (1.0 - Battle.odds(c.target, stat, null, dc(c), save_opts(c))) * maxi(c.impact_rank(), 1)  # (its turns: rank, at most)
	var w := c.battle.status_worth(c.caster, c.target, status) if status and c.foe else -1.0  # what the status takes that the fight can count (Brain Drain's memories)
	return {harms = p} if w < 0.0 else {worth = p * w}


# A rider that leaves the foe helpless (Stun) breaks its concentration as it takes (apply()): as likely as its save fails.
func breaks(c: Cast) -> float:
	if not landing or status == null or status.stat != "helpless" or c.target == null:
		return 0.0
	return 1.0 - Battle.odds(c.target, stat, null, dc(c), save_opts(c))


func impact() -> StringName:
	return &"impactful" if impactful else &"tame"


func terms(t: SkillTerms) -> void:
	t.add(&"rank_impact", term)


func describe_as(c: Cast) -> String:
	var r := c.impact_rank()
	if says == "":  # composed from its parts
		return "%s makes a %s %s {k:check|check} against {r:%d}. Failing, it is %s for %s" % [
				"Landing, the foe" if landing else "The target", Glossary.term(Difficulty.word(rung)), Glossary.mod(stat, true), dc(c),
				status.describe(r) if status else "nothing worse", "1 to {t:%d turns}, the more the further it fell short" % r if blur else "{r:%d} turn%s" % [r, Prep.s(r)]]
	return says.format({dc = dc(c), rank = r, s = Prep.s(r), rung = Glossary.term(Difficulty.word(rung))}, "$_")


# Its part of its skill's gist (Gist.parts()).
func gist_parts(_c: Cast, p: Gist.Parts) -> void:
	if gist_key != &"":
		p.key(gist_key)
	if gist != "":
		p.add(gist)
