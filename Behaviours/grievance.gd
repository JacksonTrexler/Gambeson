extends Behaviour

# Grievance (a subtle, blurry curse): a foe it is aimed at, or up to rank of them (the aimed one and rank - 1 more its caster picks,
# else the nearest: Paranoia.others()), souring bonds (Bonds.dampen(): temporary, the bond itself untouched) for rank rounds.
# One unit: its bond with each of its teammates falls by a rung a rank (Bonds.STEP x rank). Several: the bonds among them, that
# amount shared out over the others (n - 1): a pair takes all of it, three units half on each of their three pairs, and so on.
# Each target makes a difficult wis save against the caster's cha (its mod adds to the DC); `blurry` (Check.blur()) turns the
# save into a share of the effect, a near miss either way half-working. A pair's share is the mean of its two units'.
# It is `subtle` (Perception.noticed()): the HUD tells it only to a viewer passing an easy vibe (wis + cha) check; the others see a mood.

const PARANOIA := preload("res://Behaviours/paranoia.gd")  # its pick of the rest of the units (others())


# Its save's DC at a cast: difficult at its rank, and the caster's cha mod on it (the opposed part), less Density's check shift.
static func dc(c: Cast) -> int:
	return Difficulty.dc(&"difficult", c.impact_rank()) + c.stat_mod(c.caster.mod(&"charisma")) + c.check_shift()


static func save_opts(c: Cast) -> Dictionary:
	return {role = &"defensive", kind = Check.Kind.SAVE, tags = c.tags}


# The units it lands on: the aimed one, and Paranoia's pick of the rest.
static func targets(c: Cast) -> Array[Unit]:
	var out: Array[Unit] = [c.target]
	out.append_array(PARANOIA.others(c))
	return out


# The amount a pair of n targets loses per rung scale (n of 1 reads as a pair: its bond with each teammate).
static func amount(c: Cast, n: int) -> float:
	return Bonds.STEP * c.impact_rank() / float(maxi(n - 1, 1))


const RUNG := 2.0  # the AI's price (Behaviour.foresee() `worth`), in HP, of a rung of a foe pair's bond lost for the rounds: a point of cha on their orders, a step aside (Bonds.mod())


# What it would do to a cast aimed here, for the AI: each target's chance its save fails (Battle.odds(): a near miss's half share ignored,
# as likely either way), the bonds it would take (apply()'s own amounts) in rungs, RUNG each; a bond already at the floor gives nothing.
func foresee(c: Cast) -> Dictionary:
	if not c.foe:
		return {}
	var b := c.battle
	var hit := targets(c).filter(func(u: Unit): return u.is_alive() and u.faction)
	var fail := {}  # unit -> the chance its save fails
	var odds := 0.0
	for u: Unit in hit:
		fail[u] = 1.0 - Battle.odds(u, &"wisdom", null, dc(c), save_opts(c))
		odds += fail[u] / hit.size()
	var per := amount(c, hit.size())
	var worth := 0.0
	if hit.size() == 1:
		var u: Unit = hit[0]
		for o: Unit in b.units.values():
			if o != u and o.is_alive() and Faction.friends(u.faction, o.faction):
				worth += _lost(b, u, o, per * fail[u])
	else:
		for i in hit.size():
			for j in range(i + 1, hit.size()):
				worth += _lost(b, hit[i], hit[j], per * (fail[hit[i]] + fail[hit[j]]) / 2.0)
	return {notes = ["Sours bonds (%d%%)" % roundi(odds * 100.0)] as Array[String], riders = 0.0, worth = worth}


# RUNG for each rung of a and o's bond (now, dampen()s running too) that `amount` takes off, none below -MAX.
static func _lost(b: Battle, a: Unit, o: Unit, amount: float) -> float:
	var now := b.bonds.of(a, o)
	return RUNG * (now - maxf(now - amount, -Bonds.MAX)) / Bonds.STEP


func picks(c: Cast) -> int:
	return maxi(c.range_rank() - 1, 0)


func apply(c: Cast) -> void:
	var b := c.battle
	var hit := targets(c).filter(func(u: Unit): return u.is_alive() and u.faction)
	var share := {}  # unit -> what its save let through, 0-1
	for u: Unit in hit:
		share[u] = Check.blurred(c.skill.tags, b.check(u, &"wisdom", null, dc(c), save_opts(c)))
	var rounds := c.skill.lasts(c.rank, c.caster)
	var per := amount(c, hit.size())
	if hit.size() == 1:
		var u: Unit = hit[0]
		for o: Unit in b.units.values():
			if o != u and o.is_alive() and Faction.friends(u.faction, o.faction):
				b.bonds.dampen(u, o, -per * share[u], rounds)
	else:
		for i in hit.size():
			for j in range(i + 1, hit.size()):
				b.bonds.dampen(hit[i], hit[j], -per * (share[hit[i]] + share[hit[j]]) / 2.0, rounds)
	b.strained.emit(c.caster, c.skill, hit)


func terms(t: SkillTerms) -> void:
	t.add(&"rank_range", "units")
	t.add(&"rank_impact", "bond lost, DC and rounds")



func describe_as(c: Cast) -> String:
	var n := c.range_rank()
	var r := c.impact_rank()
	var rounds := c.skill.lasts(c.rank, c.caster) if c.skill else r
	return ("Sours the bonds of {r:%d} foe%s in range for {t:%d round%s}, subtly (an onlooker passing an easy vibe (wis + cha) check sees only a mood): " + \
			"one, with each teammate; several you pick, with one another, the more the weaker (a pair the most): up to {r:%d} rung%s of bond. " + \
			"Each makes a %s %s save (DC %d + your %s); %s, a near miss either way half-works") % [
			n, Prep.s(n), rounds, Prep.s(rounds), r, Prep.s(r),
			Glossary.term(&"difficult"), Glossary.mod(&"wis", true), Difficulty.dc(&"difficult", r), c.mod_text(&"charisma"), Glossary.term(&"blurry")]


# Its part of its skill's gist (Gist.parts()).
func gist_parts(_c: Cast, p: Gist.Parts) -> void:
	p.key(&"curse")
	p.add("souring foes it picks")
