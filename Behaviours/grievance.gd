extends Behaviour

# Grievance (a subtle, blurry curse): a foe it is aimed at, or up to rank of them (the aimed one and rank - 1 more its caster picks,
# else the nearest: Paranoia.others()), souring bonds (Bonds.dampen(): temporary, the bond itself untouched) for rank rounds.
# One unit: its bond with each of its teammates falls by a rung a rank (Bonds.STEP x rank). Several: the bonds among them, that
# amount shared out over the others (n - 1): a pair takes all of it, three units half on each of their three pairs, and so on.
# Each target makes a difficult wis save against the caster's cha (its mod adds to the DC); `blurry` (Check.blur()) turns the
# save into a share of the effect, a near miss either way half-working. A pair's share is the mean of its two units'.
# It is `subtle` (Perception.noticed()): the HUD tells it only to a viewer passing an easy wis/cha check; the others see a mood.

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


func describe(rank: int) -> String:
	return describe_as(Cast.at(rank))


func describe_as(c: Cast) -> String:
	var n := c.range_rank()
	var r := c.impact_rank()
	var rounds := c.skill.lasts(c.rank, c.caster) if c.skill else r
	return ("Sours the bonds of {r:%d} foe%s in range for {t:%d round%s}, subtly (an onlooker passing an easy wis/cha check sees only a mood): " + \
			"one, with each teammate; several you pick, with one another, the more the weaker (a pair the most): up to {r:%d} rung%s of bond. " + \
			"Each makes a %s %s save (DC %d + your %s); %s, a near miss either way half-works") % [
			n, "" if n == 1 else "s", rounds, "" if rounds == 1 else "s", r, "" if r == 1 else "s",
			Glossary.term(&"difficult"), Glossary.mod(&"wis", true), Difficulty.dc(&"difficult", r), c.mod_text(&"charisma"), Glossary.term(&"blurry")]
