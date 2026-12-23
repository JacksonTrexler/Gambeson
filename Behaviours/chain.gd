extends Behaviour

# Strike: a hit at a time (chain_hits(), in place of the one attack roll: Battle._cast()): up to rank hits (one, with Brutal Strike's
# single), each rolling on its own - d20 + its attack mod (and bracing) - against Defense; a miss ends it, and each hit landed in a
# row takes 1 off the rolls and damage after it. Its caster's Strike passives (Behaviour.StrikeRider: Behaviours/strike_rider.gd,
# carried on the use as Volley.strike) shape it: decisive (after a critical the rest land; damage by the higher of dex and str mod),
# brutal (the first hit + its weapon's rank + this), steady (the first this hits: no penalty, and a miss doesn't end it), featured
# (the first this hits + cha mod, up to this), recording (the first this hits try to curse the foe's leftmost skill: record()), and
# its element (imbued, or Elemental Mastery: the element's tag, the first hit + its highest mental mod). Landing 12 hits with
# Strike! (restrike), it strikes again at once with restrike - 1 more (up to three times: a bowling game's strikes); 36 in all
# (Battle.PERFECT_HITS) is a Perfect: Battle.PERFECT_HEAL healed at once. Any skill carrying it chains the same way. Was Skill.chain
# and Battle._chain() (docs/plans/w83-cast-b1d.md, w87-cast-b-rest.md).

const RESTRIKE_AT := 12  # hits landed in one go that bowl a strike (Strike!)
const RESTRIKES := 3  # strikes in a row at most


func chains() -> bool:
	return true


func chain_hits(c: Cast, ri: int, req: Array) -> int:
	return hits(c, ri, c.tags, req)


# Its hits by c's caster on c's target at rank r (rank impact) with the hit's tags, req its contingency's payoff (+ to hit, damage,
# edge); extra more than rank (a restrike's), depth the restrikes so far. How many hits landed (a restrike's pooled in).
func hits(c: Cast, r: int, tags: Array[StringName], req: Array, extra := 0, depth := 0) -> int:
	var b := c.battle
	var caster := c.caster
	var skill := c.skill
	var t := c.target
	var tier := skill.tier(r)
	if not tier:
		return 0
	var sr := Behaviour.StrikeRider.of(caster)
	var v := b.use_of(caster)
	if v:
		v.strike = sr
	var n := (1 if sr.single else r) + extra
	var m := caster.mods(skill)
	var steady := roundi(sr.steady)
	var featured := roundi(sr.featured)
	var recording := roundi(sr.recording)
	var decisive := sr.decisive
	var brutal := roundi(sr.brutal)
	var elemental := sr.elemental
	var element := caster.element if caster.element else God.tag_of(caster.deity(), &"fire")
	var imbued := caster.imbued > 0
	var blow := tags.duplicate()
	if (imbued or elemental) and element not in blow:
		blow.append(element)
	var mental := m.stat(maxi(maxi(caster.mod(&"intelligence"), caster.mod(&"wisdom")), caster.mod(&"charisma")), &"stat_impact")  # the element's bonus: stat impact
	var zeal := Battle.passion(caster, t)  # Impassioned Fighter
	var landed := 0
	var gross := 0
	var row := 0  # hits in a row so far
	var sure := false
	for i in n:
		if not t.is_alive():
			break
		if &"ambush" in blow and not b.ambushes(caster, t):  # spent on an earlier blow (Battle.ambushes()): this one isn't
			blow.erase(&"ambush")
			c.tags.erase(&"ambush")
			req = b.requirement(caster, skill, t, caster.rank(skill))
		var penalty := 0 if i < steady else row
		var bonus := caster.attack_mod(skill) + zeal + caster.check_bonus(caster.attack_stat(skill), &"offensive") + Battle.discipline_hit(caster) + int(req[0])
		var defense := t.defense(blow) + Battle.guard_of(c)
		var edge := Battle.edge_of(skill, c) + int(req[2])
		var hit := b.roll_attack(caster, t, Battle.attack_check(caster, skill, bonus - penalty, defense, edge, blow).sure(sure))
		b.evaluate(caster, skill, hit.d20, hit.total)
		var blow_tier := tier
		if not hit.hit and b.near_miss(c, skill, hit.margin(), hit.target):
			hit.hit = true  # a near miss of a blurry strike still lands, as the tier of very low rank (?442)
			blow_tier = skill.tier(Check.NEAR_RANK) if skill.tier(Check.NEAR_RANK) else tier
		if hit.hit and skill.hostile and t != caster:  # hit: reactions before its damage (Interject)
			var rh := b.react(&"hit", t, caster, c)
			if b.swapped(c, rh):
				t = c.target
				c.bag[&"hp_before"] = t.hp
				blow = c.tags.duplicate()
				if (imbued or elemental) and element not in blow:
					blow.append(element)
				zeal = Battle.passion(caster, t)
				if not hit.against(t.defense(blow) + Battle.guard_of(c) + rh.guard).hit:
					b.attacked.emit(caster, t, hit.d20, hit.total, hit.target)
					b.attack_rolled.emit(caster, t, hit)
		if not hit.hit:
			row = 0
			if i < steady:
				continue
			break
		if hit.crit and decisive:
			sure = true
		var stat := blow_tier.stat
		if decisive and stat and caster.mod(&"dexterity", tags) > caster.mod(caster.wielded(stat, tags), tags):
			stat = &"dexterity"
		var power := blow_tier.power + b.damage_dice(caster, blow_tier.dice, blow) - penalty + int(req[1])
		if stat:
			power += m.stat(caster.mod(caster.wielded(stat, tags), tags), &"stat_impact") + caster.weapon_bonus(stat) + (zeal if stat == skill.stat() else 0)
		power += b.impact_of(caster)
		for bh in skill.behaviours:
			power += bh.bonus(c)
			var d := bh.bonus_dice(c)  # Bludgeon (rolled after the hit's dice here, as bonus() rolled it before)
			if d.x > 0:
				power += b.roll(d)
		if i < featured:
			power += clampi(caster.mod(&"charisma"), 0, featured)
		if i == 0:
			power += (brutal + (caster.wielding().ranked() + caster.weapon_rank() if caster.wielding() else 0)) if brutal > 0 else 0
			power += mental * (int(imbued) + int(elemental))
		var dealt := Battle.as_rolled(maxi(roundi(power * (1.0 + caster.stat(&"damage", blow) + Battle.discipline_damage(caster, skill))), 1), hit)
		dealt = b.strike_hit(caster, skill, t, hit, dealt, blow, bonus, defense, edge)  # Heavy Strike holds it back
		if dealt > 0:
			t.hit(dealt, blow, caster)
		gross += dealt
		landed += 1
		row += 1
		if i < recording and t.is_alive():
			record(b, caster, t)
	if gross > 0 and Battle.next_to(caster.cell, t.cell):
		b.blown(caster, t, gross)  # (Starblade)
	if imbued and depth == 0:
		caster.imbued -= 1
	var again := roundi(sr.restrike)
	if landed >= RESTRIKE_AT and again > 0 and depth < RESTRIKES and t.is_alive():  # Strike!: a strike, bowled
		landed += hits(c, r, tags, req, again - 1, depth + 1)  # the same use: its hits pool with these (Heavy Strike)
	if depth == 0 and landed >= Battle.PERFECT_HITS:  # three strikes in a row: a perfect game
		caster.heal(Battle.PERFECT_HEAL)
		b.perfect.emit(caster)
	return landed


# Record Striker: the foe's wis (and bracing) against the striker's highest mental mod; failing, the skill in its leftmost hotbar
# slot goes a rank down for its next turn (a curse).
static func record(b: Battle, caster: Unit, t: Unit) -> void:
	var first: Skill = null
	for s in t.hotbar:
		if s:
			first = s
			break
	if not first:
		return
	var mind: StringName = [&"intelligence", &"wisdom", &"charisma"].reduce(func(best: StringName, x: StringName): return x if caster.mod(x) > caster.mod(best) else best, &"intelligence")
	var vs := b.check(caster, mind, t, &"wisdom")
	b.contested.emit(caster, t, vs.mine.total, vs.theirs.total)
	if not vs.won:
		return
	var e := Effect.new()
	e.stat = "rank"
	e.amount = -1.0
	e.name = "Recorded"
	e.skills = [first] as Array[Skill]
	var a := t.afflict(e, 1 + (1 if t.faction == b.turn else 0))
	a.by = caster
	a.since = b.turns_begun


func foresees() -> bool:
	return false


func impact() -> StringName:
	return &""  # priced as the field was: the chain is the skill's own rule, not an extra effect


func describe(_rank: int) -> String:
	return "Attacks cease on a miss. -1 to hit and damage for each hit in a row"
