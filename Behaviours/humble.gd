extends Behaviour

# Humble: the target's max HP is capped at its HP now less 1% of its max (a max_hp effect of minus the cut), for
# rank x 4 x (1 - the share cut) turns, at least 1 - the less it loses, the longer it lasts. No roll: it
# lands as it's used. Its rank is rank impact.


# Tuning (T0): the HP the cap takes at once. The cap is the target's HP now less this share of its max HP (at least `cut_min`),
# so a cast takes that much off it; 0 and 0 caps at its HP as it stands (a heal lock that takes nothing) and does nothing to a
# foe at full HP. Set per skill in Skills/humble.tres. (w86-dominance.)
@export_range(0.0, 0.2) var cut_share := 0.01
@export_range(0, 10) var cut_min := 1


func _cut_of(t: Unit) -> int:
	return maxi(ceili(cut_share * t.max_hp), cut_min)


func whole(_c: Cast) -> bool:
	return true


func apply(c: Cast) -> void:
	var b := c.battle
	var t := c.target
	var r := c.impact_rank()
	var cap := maxi(t.hp - _cut_of(t), 1)
	var cut := t.max_hp - cap
	if cut <= 0:
		return
	var e := Effect.new()
	e.stat = "max_hp"
	e.name = "Humbled"
	e.amount = -cut  # max HP adds are whole numbers: refit() rounds the sum as it rounded them and the cut apart
	var n := maxi(ceili(r * 4.0 * (1.0 - float(cut) / t.max_hp)), 1)
	var a := t.afflict(e, n + (1 if t.faction == b.turn else 0), r)
	a.skill = c.skill
	a.by = c.caster
	a.since = b.turns_begun
	t.refit()
	if not Faction.friends(t.faction, c.caster.faction):
		b.cursed(c.caster, t)  # (Breathtaking)


# For the AI (AI._debuff()): the HP it locks out of a foe's healing (the share of its max it cuts, doubled, up to 1) a turn it lasts.
func foresee(c: Cast) -> Dictionary:
	var t := c.target
	if t == null or c.foe == false or t.max_hp <= 0:
		return {}
	var cut := 1.0 - float(maxi(t.hp - _cut_of(t), 1)) / t.max_hp
	return {harms = minf(2.0 * cut, 1.0) * maxi(ceili(c.impact_rank() * 4.0 * (1.0 - cut)), 1)}


func impact() -> StringName:
	return &"impactful"


func terms(t: SkillTerms) -> void:
	t.add(&"rank_impact", "humbles")



func describe_as(c: Cast) -> String:
	var less := ""
	if cut_share > 0.0:
		less = " less %s%%%%" % String.num(cut_share * 100.0, 1).trim_suffix(".0")
	elif cut_min > 0:
		less = " less %d" % cut_min
	return ("Caps its max HP at its HP now" + less + ", for {r:%d} x 4 x (1 - the share cut) turns: the less it cuts, the longer") % c.impact_rank()


# Its part of its skill's gist (Gist.parts()).
func gist_parts(_c: Cast, p: Gist.Parts) -> void:
	p.key(&"curse")
	p.add("capping its max HP")
