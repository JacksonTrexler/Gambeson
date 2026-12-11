extends Behaviour

# Doom (the user's, an evil spell: docs/plans/w44-doom.md): its caster radiates anxiety, itself and every unit near it, friend and foe
# alike (`friendly_fire`, `dangerous`). A unit at distance d (tiles, Command.tiles()) is unsettled by rank - d points of unease
# (Anxiety.unsettle(): it dulls intelligence, so prediction depth, and the weight of good behaviours), the caster at distance 0 the most; at
# rank tiles away or more, none. Each makes a very difficult wis save first (AnxietyTuning.doom_difficulty, doom_check: a stat or a hybrid
# word), and `blurry` (Check.blurred()) makes it a share of the unease rather than all or none: a clear fail takes all of it, a clear pass none,
# a near miss either way part. Rank is rank impact (reach, unease and the DC). Prices: AnxietyTuning.doom_worth per point of unease in the
# AI's eyes (a foe's is a gain, its own side's and its caster's a cost).


func whole(_c: Cast) -> bool:
	return true


# The unease a unit d tiles from the caster would take at most, at rank r (before its save).
static func unease(r: int, d: int) -> float:
	return maxf(float(r - d), 0.0)


# The DC of each unit's save at rank r (and the caster's shift, Density).
static func dc(r: int, shift := 0) -> int:
	return Difficulty.dc(AnxietyTuning.current().doom_difficulty, r) + shift


static func save_opts(c: Cast) -> Dictionary:
	return {role = &"defensive", kind = Check.Kind.SAVE, tags = c.tags}


# Every living unit it reaches (the caster too), nearest first.
static func reached(c: Cast) -> Array[Unit]:
	var r := c.impact_rank()
	var out: Array[Unit] = []
	for o: Unit in c.battle.units.values():
		if o.is_alive() and unease(r, Command.tiles(o.cell, c.caster.cell)) > 0.0:
			out.append(o)
	out.sort_custom(func(x: Unit, y: Unit): return Command.tiles(x.cell, c.caster.cell) < Command.tiles(y.cell, c.caster.cell))
	return out


func apply(c: Cast) -> void:
	var b := c.battle
	var t := AnxietyTuning.current()
	var bar := dc(c.impact_rank(), c.check_shift())
	for o: Unit in reached(c):
		var vs := b.check(o, t.doom_check, null, bar, save_opts(c))
		var share := Check.blurred(c.skill.tags, vs)
		b.anxiety.unsettle(o, unease(c.impact_rank(), Command.tiles(o.cell, c.caster.cell)) * share)


# What it would take, for the AI: each unit's expected unease (its save's odds, a near miss's share ignored) in its worth, a foe's a gain
# and its own side's, the caster's too, a cost (each unit's own price of unease: Valuation, Torment makes it a gain); none where its holder is Resolute (its conversions left) or a clear save holds it off.
func foresee(c: Cast) -> Dictionary:
	var t := AnxietyTuning.current()
	var bar := dc(c.impact_rank(), c.check_shift())
	var worth := 0.0
	var notes: Array[String] = []
	for o: Unit in reached(c):
		var got := unease(c.impact_rank(), Command.tiles(o.cell, c.caster.cell)) * (1.0 - Battle.odds(o, t.doom_check, null, bar, save_opts(c)))
		if Resolve.shielded(o):
			got = 0.0  # Resolute takes it (a stack of Resolve in its place, a gain: not counted)
		var mine := Valuation.price(o, &"unease", -t.doom_worth)  # what a point is worth to o itself: a cost unless it values it (Torment) or not at all (Resolute)
		worth += got * mine * (1.0 if Faction.friends(o.faction, c.caster.faction) else -1.0)
	notes.append("Unsettles all near it")
	return {notes = notes, riders = 0.0, worth = worth}


func impact() -> StringName:
	return &"impactful"


func terms(t: SkillTerms) -> void:
	t.add(&"rank_impact", "reach, unease, DC")
	t.check = true
	t.penalty = &"major"  # it unsettles its caster and its own side with the foe


func describe(rank: int) -> String:
	return describe_as(Cast.at(rank))


func describe_as(c: Cast) -> String:
	var r := c.impact_rank()
	var t := AnxietyTuning.current()
	return ("Radiates anxiety from its caster: itself and every unit near it, friend and foe, take {r:%d} unease less a point for each tile away (none from {r:%d} tiles). " + \
			"Each makes a %s %s save first; %s, a near miss either way takes part of it (DC %d)") % [
			r, r, Glossary.term(&"unfair", "very difficult"), Glossary.mod(&"wis", true), Glossary.term(&"blurry"), dc(r, c.check_shift())]
