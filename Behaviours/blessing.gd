extends Behaviour

# A god's blessing as its worshipper prays (Pray), beside what its god's prayer does (Battle.pray(), Behaviours/pray.gd): for a caster
# serving `god` (Unit.deity()), `effect` goes on every ally within rank tiles, itself too, or with `on_foes` on every foe there, for `turns`
# of their side's turns, a per-rank one at rank impact. Any other god's worshipper: nothing. So a level 1 prayer always has something to act
# on, for the gods whose prayer needs a thing near to do anything (suspicion, darkness, debuffs, foes beside it) or does nothing yet
# (docs/plans/w85-pray-rank-one.md; ?850). One per god on Pray, each set by data: a god's blessing is its Effect, not code.

@export var god := &""  # the god whose worshippers it blesses (Unit.deity(): a Paladin's Eros by default)
@export var effect: Effect  # what it puts on: a status of the god's domain (Eros regen, Sol damage, Vetruvis Defense, Drael move AP)
@export var on_foes := false  # on foes within its reach rather than allies (Garbulon's Unnerved ??: unease is its gift to its enemies)
@export_range(1, 5, 1) var turns := 1  # how many of their side's turns it lasts (precedent: Flamedance, 1)
@export_range(0.0, 10.0, 0.1) var bless_worth := 1.0  # the AI's worth for each unit it lands on, x rank impact for a per-rank effect, in AI.gd's HP scale (foresee(); AiTuning.pray_worth is the god's prayer's)


func _serves(u: Unit) -> bool:
	return u != null and effect != null and u.deity() == god


# The units it lands on for c, nearest first: its caster's side (itself too), or the other sides', within its rank range.
func _blessed(c: Cast) -> Array[Unit]:
	var caster := c.caster
	var near := c.battle.units_in(caster.cell, c.range_rank(), func(o: Unit): return o.is_alive() and Faction.friends(o.faction, caster.faction) != on_foes)
	return Command.nearest_first(near, caster.cell)


func apply(c: Cast) -> void:
	if not _serves(c.caster):
		return
	var b := c.battle
	for o: Unit in _blessed(c):
		var a := o.afflict(effect, turns + (1 if o.faction == b.turn else 0), c.impact_rank() if effect.per_rank else c.rank)
		a.total = turns
		a.scale = c.strength
		a.skill = c.skill
		a.by = c.caster
		a.since = b.turns_begun
		b.drive(o, effect, a)


# What it would land on now, for the AI (AI._radiate() sums it with the god's prayer's): `bless_worth` a unit, x rank impact for a per-rank effect.
func foresee(c: Cast) -> Dictionary:
	if not _serves(c.caster) or c.battle == null:
		return {}
	return {worth = bless_worth * _blessed(c).size() * (c.impact_rank() if effect.per_rank else 1)}


# It carries out what its effect says (SkillTerms: no impact of its own; its reach is Pray's radius_per_rank, its price Pray's own, hand-set).
func impact() -> StringName:
	return &""


# Its god's line: said for that god's worshipper, or for no one (a skill's page lists every god's, as Pray's own lines do).
func describe_as(c: Cast) -> String:
	var rr := c.range_rank()
	if effect == null:  # (unset: a bare one, as the sweep reads every behaviour)
		return "A god's blessing on its worshippers' %s within {r:%d} tile%s, for {t:%d turn%s}" % ["foes" if on_foes else "allies", rr, Prep.s(rr), turns, Prep.s(turns)]
	if c.caster and c.caster.deity() != god:
		return ""
	return "%s also: %s within {r:%d} tile%s%s gain %s for {t:%d turn%s}" % [
			String(god).capitalize(), "foes" if on_foes else "allies", rr, Prep.s(rr), "" if on_foes else ", itself too,",
			effect.markup(c.impact_rank() if effect.per_rank else c.rank), turns, Prep.s(turns)]
