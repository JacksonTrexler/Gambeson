extends Test

# A cast resolves to a plan, then applies (Scripts/CastPlan.gd, Battle.plan_landing() / _apply(); docs/plans/w80-cast-a.md).
#   test_plan_is_pure     planning every damaging, healing or afflicting active draws no roll and writes nothing
#   test_forecast_is_plan the forecast (damage_range()) is the plan's Blow, and each landed hit falls in its span
# (apply(plan) == the old resolution: the combat and busy_fight digests, and every sweep active's outcome compared once: the plan.)

const BLUDGEON := preload("res://Behaviours/bludgeon.gd")
const SKILLS := ["strike", "spike", "bludgeon", "rake", "heal", "hex", "crushing_blow", "energy_missile", "shadow_bolt", "rejuvinate", "interdict", "savage_swing"]


func _sk(id: String) -> Skill:
	return load("res://Skills/%s.tres" % id)


# v(1) with s at rank 2 beside the unit it's for (a foe, v(3), or an ally, v(2)), both soaked; returns that unit.
func _ready_for(s: Skill) -> Unit:
	var t := v(3) if s.hostile and not s.dual else v(2)
	v(1).learned.clear(); v(1).sync_bar()
	v(1).learned.append(slot(s, 2)); v(1).sync_bar()
	stage(lancin, {v(1): Vector2i(4, 3), t: Vector2i(5, 3)})
	soak(t, 300)
	t.hp = 200
	v(1).refresh()
	v(1).energy = v(1).max_energy
	return t


func _plan(s: Skill, t: Unit) -> CastPlan:
	var u := v(1)
	var foe := not Faction.friends(t.faction, u.faction)
	var r := u.rank(s)
	var ri := u.mods(s).irank(r, &"rank_impact")
	var acts: Behaviour.Cast = b.cast_of(u, s, t, r, foe) if not s.behaviours.is_empty() else null
	return b.plan_landing(u, s, t, foe, r, ri, Battle.hit_tags(u, s, t if foe else null, b), Battle.passion(u, t), b.requirement(u, s, t, r), 1.0, acts)


func test_plan_is_pure() -> void:
	for id in SKILLS:
		var s := _sk(id)
		var t := _ready_for(s)
		var rng := b.rng.state
		var state := [t.hp, t.energy, t.timed.size(), v(1).hp, v(1).energy, v(1).ap_left(), t.cell, v(1).cell]
		var p := _plan(s, t)
		ok(b.rng.state == rng, "%s: planning draws no roll" % id)
		ok([t.hp, t.energy, t.timed.size(), v(1).hp, v(1).energy, v(1).ap_left(), t.cell, v(1).cell] == state, "%s: planning writes nothing" % id)
		ok(p.steps.has(&"settle") and p.legacy().has(&"land"), "%s: it lands its behaviours and settles (%s)" % [id, p.legacy()])
		ok((p.blow() != null) == (s.tier(p.ri) != null and not (s.dual and not p.foe)), "%s: a Blow exactly when it deals damage" % id)
		ok(p.afflicts().size() == s.effects.filter(func(e: Effect): return e.min_rank <= (p.ri if e.per_rank else p.r)).size() or (s.dual and p.foe), "%s: an Afflict for each effect it has the rank for" % id)


# The forecast reads the plan's Blow (damage_range() is blow_of()), so a change to the one formula (CastPlan.Blow.dealt())
# moves the forecast and the result together; and each hit that lands plain (no crit or glance) is inside the span.
func test_forecast_is_plan() -> void:
	for id in ["strike", "spike", "bludgeon", "rake", "crushing_blow", "savage_swing"]:
		var s := _sk(id)
		var t := _ready_for(s)
		var bl := _plan(s, t).blow()
		var d := Battle.damage_range(v(1), s, t, b)
		ok(bl != null and d.lo == bl.lo() and d.hi == bl.hi(), "%s: the forecast %s-%s is the plan's Blow %s-%s" % [id, d.get("lo"), d.get("hi"), bl.lo() if bl else -1, bl.hi() if bl else -1])
	var spike := _sk("spike")
	var t := _ready_for(spike)
	var plain := Battle.damage_range(v(1), spike, t, b)
	ok(_plan(spike, t).blow().bonus >= v(1).mods(spike).irank(2, &"rank_impact"), "Spike's + rank is in the forecast (it was missing: review-cast-composition finding 5)")
	var blud := _sk("bludgeon")
	t = _ready_for(blud)
	var bb := _plan(blud, t).blow()
	ok(bb.extra == ([BLUDGEON.BLUNT_DIE] as Array[Vector2i]) or not BLUDGEON.bludgeoning(v(1)), "Bludgeon's 1d4 is in the forecast as dice")
	# Each plain hit lands in the span: Strike-free skills of one hit, many seeds.
	var seen := 0
	for id in ["spike", "bludgeon", "crushing_blow"]:
		var s := _sk(id)
		for seed in 10:
			t = _ready_for(s)
			t.set(&"dexterity", 1)
			v(1).set(s.stat(), 30)
			v(1).refresh()
			b.rng.seed = seed
			var d := Battle.damage_range(v(1), s, t, b)
			var rolls: Array[Check.Roll] = []
			var hook := func(_a, _b, r: Check.Roll): rolls.append(r)
			b.attack_rolled.connect(hook)
			var hp := t.hp
			b.cast(v(1), s, t)
			b.attack_rolled.disconnect(hook)
			var took := hp - t.hp
			if rolls.is_empty() or not rolls[0].hit or rolls[0].crit or rolls[0].glance or took <= 0:
				continue
			ok(took <= d.hi, "%s seed %d: took %d, forecast %d-%d (mitigation only takes off)" % [id, seed, took, d.lo, d.hi])
			seen += 1
	ok(seen >= 12, "plain hits weighed: %d" % seen)
	ok(plain.hi > 0, "Spike forecasts damage")


# A skill whose dice grow with rank (dice_per_rank: Crushing Blow, Shadow Bolt...) at rank III rolls three times its tier's dice,
# in the forecast and in what lands, as Gist and Pricing say: the plan's Blow carries the scaled count, and seeded hits pass
# what the unscaled dice could ever deal.
func test_dice_per_rank() -> void:
	for id in ["crushing_blow", "shadow_bolt"]:
		var s := _sk(id)
		var t := _ready_for(s)
		v(1).learned.clear(); v(1).sync_bar()
		v(1).learned.append(slot(s, 3)); v(1).sync_bar()
		v(1).set(s.stat(), 30)
		v(1).refresh()
		var p := _plan(s, t)
		var tier := s.tier(p.ri)
		ok(p.blow().dice == Vector2i(tier.dice.x * p.ri, tier.dice.y), "%s: the Blow rolls %d dice at rank impact %d" % [id, tier.dice.x * p.ri, p.ri])
		var flat := p.blow().dealt(tier.dice.x * tier.dice.y)  # the most the unscaled dice could deal
		ok(Battle.damage_range(v(1), s, t, b).hi > flat, "%s: the forecast reads the scaled dice" % id)
		var most := 0
		for seed in 30:
			t.hp = 200
			t.set(&"dexterity", 1)
			v(1).refresh()
			v(1).energy = v(1).max_energy
			b.rng.seed = seed
			b.cast(v(1), s, t)
			most = maxi(most, 200 - t.hp)
		ok(most > flat, "%s: a hit lands more than the unscaled dice allow (%d > %d)" % [id, most, flat])
