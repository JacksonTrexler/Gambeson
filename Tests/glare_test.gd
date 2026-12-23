extends Test

# Glare (Scripts/Glare.gd, Battle._cast(); the user, 2026-12-21/22; docs/plans/w79-death-skills.md), through Dread, the glare that stacks Dread.
# One test per seam: no armor roll to land; the dex dodge only when the cast was noticed; the mental save gates the buildup; armor Dampens the
# con check only when it beats the check's DC (its sturdy part).

var dread: Skill = load("res://Skills/dread.tres")


# Caster v(1) with Dread at rank r beside target v(3); the target's wis and con as given (its dodge out of it: dex mod -15).
func _glared(r := 2, wis := -30, con := -30) -> Unit:
	var u := v(1)
	u.learned.append(slot(dread, r)); u.sync_bar()
	stage(lancin, {u: Vector2i(2, 3), v(3): Vector2i(3, 3)})
	u.refresh()
	u.energy = 99
	var t := v(3)
	t.timed.clear()
	t.afflict(effect("wisdom", wis), 9)
	t.afflict(effect("constitution", con), 9)
	t.afflict(effect("dexterity", -30), 9)
	return t


func _again(u: Unit) -> void:
	u.unease = 0.0  # (glaring works it up: kept calm, out of a panic's rest-lock)
	b.anxiety.judge(u)
	u.refresh()
	u.energy = 99
	u.ap[0].amount = 99.0


# A glare never rolls against armor, even on a skill that would (rolls on): behind a Defense no roll could meet (a Bulwark's 20 and 99 more), with
# its save and impact check lost, it lands whole (rank II: dread_per_rank x 2 stacks); the forecast's chance is its dodge and save, not the Defense.
func test_no_armor_roll() -> void:
	var t := _glared()
	t.armor = bulwark()
	t.afflict(effect("defense", 99), 9)
	var rolling: Skill = dread.duplicate()
	rolling.rolls = true
	rolling.name = "Rolling Dread"
	v(1).learned.append(slot(rolling, 2)); v(1).sync_bar(); _again(v(1))
	ok(rolling.attacks(), "(a skill that would roll to hit)")
	var rolled := [0]
	b.attack_rolled.connect(func(_a: Unit, _t: Unit, _r: Check.Roll): rolled[0] += 1)
	ok(Battle.hit_chance(v(1), rolling, t, b) > 0.9, "the forecast reads past the Defense: %s" % Battle.hit_chance(v(1), rolling, t, b))
	ok(b.cast(v(1), rolling, t) and rolled[0] == 0, "no attack roll")
	ok(CertainDeath.dread(t) == roundi(RiskTuning.current().dread_per_rank * 2.0), "it lands whole: %d stacks" % CertainDeath.dread(t))


# The very hard dex dodge is tried only by a target that noticed the cast (Perception.noticed(): a `subtle` glare it doesn't make out can't be
# dodged) and can react (Jammed can't).
func test_dodge_only_if_noticed() -> void:
	var t := _glared()
	var tries := [0]
	b.evaded.connect(func(o: Unit, _total: int, _dc: int, _share: float): tries[0] += 1 if o == t else 0)
	b.cast(v(1), dread, t)
	ok(tries[0] == 1, "noticed: it tries to dodge (%d)" % tries[0])
	var hush: Skill = dread.duplicate()
	hush.tags = dread.tags + ([&"subtle"] as Array[StringName])
	hush.name = "Hushed Dread"  # (noticed() weighs its odds against a die fixed by the names)
	v(1).learned.append(slot(hush, 2)); v(1).sync_bar()
	t.afflict(effect("charisma", -30), 9)  # (its wis is already gone: no vibe to catch it)
	ok(not Perception.noticed(t, v(1), hush), "a subtle glare it does not make out")
	_again(v(1))
	tries[0] = 0
	b.cast(v(1), hush, t)
	ok(tries[0] == 0 and Glare.odds(v(1), hush, t, 2)[0] > 0.99, "unnoticed: no dodge at all")
	t.afflict(effect("jammed", 1), 2)
	_again(v(1))
	tries[0] = 0
	b.cast(v(1), dread, t)
	ok(tries[0] == 0, "Jammed: no dodge either")


# The very hard mental save stops it whole: passed, nothing builds (and no con check); failed, the con check's blurry margin sets the stacks.
func test_save_gates_buildup() -> void:
	var t := _glared(2, 60, -30)
	ok(b.cast(v(1), dread, t) and CertainDeath.dread(t) == 0, "a sure save: no Dread")
	ok(Glare.odds(v(1), dread, t, 2)[0] < 0.01, "and the forecast says so")
	t.timed.clear()
	t.afflict(effect("wisdom", -30), 9)
	t.afflict(effect("dexterity", -30), 9)
	t.afflict(effect("constitution", 60), 9)  # a con no impossible check can trouble: past the blurry band, nothing builds
	_again(v(1))
	b.cast(v(1), dread, t)
	ok(CertainDeath.dread(t) == 0, "save failed, but a clean con check: nothing builds")
	t.timed.erase(t.timed.keys().filter(func(e: Effect): return e.stat == "constitution").front())
	t.afflict(effect("constitution", -30), 9)
	_again(v(1))
	b.cast(v(1), dread, t)
	ok(CertainDeath.dread(t) == 4, "save and con check both failed: all of it (%d)" % CertainDeath.dread(t))


# Dampens: armor's sturdy part (Defense less its dex part) above the impact check's DC cuts the DC by a blurred share of the gap; at or below it,
# nothing; a nimble unit's dex part doesn't count.
func test_dampens() -> void:
	var t := _glared(1, 0, 0)
	var dc := RiskTuning.current().glare_impact_dc
	t.armor = null
	ok(Glare.armor(t) <= dc and Glare.impact(v(1), dread, t, 1).cut == 0, "unarmored, below the DC (%d vs %d): no cut" % [Glare.armor(t), dc])
	t.armor = bulwark()  # Defense 20, no dex part
	var gap := Glare.armor(t) - dc
	var imp := Glare.impact(v(1), dread, t, 1)
	ok(gap > 0 and imp.cut > 0 and imp.cut < gap and imp.dc == dc - imp.cut, "a Bulwark %d over the DC: cut by part of the gap (%d of %d)" % [gap, imp.cut, gap])
	ok(Glare.impact(v(1), dread, t, 6).cut == imp.cut, "the same at rank VI: the DC is flat")
	t.armor = load("res://Items/half_plate.tres")
	ok(Glare.armor(t) <= dc and Glare.impact(v(1), dread, t, 1).cut == 0, "half plate, no higher than the DC (%d): none" % Glare.armor(t))
	t.armor = null
	t.afflict(effect("dexterity", 60), 9)
	ok(t.armor_defense() > dc and Glare.impact(v(1), dread, t, 1).cut == 0, "nimble (Defense %d) is no sturdier: no cut" % t.armor_defense())


# The user (12-22): "units are expected to not quite make it even with sturdy armor". Past the save, at rank I and III alike: unarmored, something
# almost always builds and a lot of it; in sturdy armor (a Bulwark, Dampened to the cap) less, yet something still usually builds (a clean pass
# uncommon). Numbers in docs/plans/w79-death-skills.md.
func test_sturdy_falls_short() -> void:
	var t := _glared(1, -30, 0)  # a villager's own con (+1)
	var rows: Array[String] = []
	for r in [1, 3]:
		t.armor = null
		var bare := Glare.odds(v(1), dread, t, r)
		t.armor = bulwark()
		var heavy := Glare.odds(v(1), dread, t, r)
		rows.append("rank %d: bare %.2f share, %.2f builds; heavy %.2f, %.2f" % [r, bare[1], bare[2], heavy[1], heavy[2]])
		ok(bare[2] >= 0.9 and bare[1] >= 0.5, "unarmored, rank %d: a lot builds, nearly always (%s)" % [r, rows[-1]])
		ok(heavy[2] >= 0.7 and heavy[1] < bare[1] and heavy[1] >= 0.2, "sturdy armor, rank %d: less, yet still usually some (%s)" % [r, rows[-1]])
	print("glare table: ", " | ".join(rows))


# ?817: a glare's share scales a damage tier like the effects: a glared Strike lands at half its mult on a half share, a plain one unscaled.
func test_tier_scaled() -> void:
	stage(lancin, {v(1): Vector2i(2, 3), v(3): Vector2i(3, 3)})
	var gaze: Skill = strike.duplicate()
	gaze.tags = strike.tags.duplicate()
	gaze.tags.append(Glare.TAG)
	var mult := func(s: Skill, k: float) -> float:
		var tags: Array[StringName] = v(1).skill_tags(s)
		for st: Variant in b.plan_landing(v(1), s, v(3), true, 1, 1, tags, 0, [0, 0, 0, 0, 0.0], k).steps:
			if st is CastPlan.Blow:
				return st.mult
		return -1.0
	var whole: float = mult.call(gaze, 1.0)
	ok(whole > 0.0 and is_equal_approx(mult.call(gaze, 0.5), whole * 0.5), "a glare's half share halves its damage tier (%s)" % mult.call(gaze, 0.5))
	ok(is_equal_approx(mult.call(strike, 0.5), mult.call(strike, 1.0)), "a plain skill's tier is not scaled by strength")
