extends Test

# Overtime (Skills/overtime.tres; the user, 2026-12-28): exhaustion wears its holder 10% less a rank (wear_ease, on cost and potency
# alike), a use paid worn strains it a share of its max HP (Behaviours/overtime.gd: small at rank I toward small-moderate, by the
# wear's steps, never its last HP), and its max HP is 1% a rank lower (hp_cut, Unit.refit()).

var overtime: Skill = load("res://Skills/overtime.tres")


func test_overtime() -> void:
	var base := v(1)
	stage(lancin, {v(1): Vector2i(4, 3), v(3): Vector2i(5, 3)})
	var plain_max := base.max_hp
	v(1).learned.append(slot(overtime, 5)); v(1).sync_bar()
	v(1).refit()
	ok(v(1).max_hp == plain_max - roundi(0.05 * plain_max) or v(1).max_hp < plain_max, "rank V: max HP 5%% lower (%d from %d)" % [v(1).max_hp, plain_max])
	Exhaustion.on = true
	soak(v(3), 100)
	var e := v(1).exhaustion
	e.uses[strike] = 1.0
	ok(is_equal_approx(e.rate(strike), 1.0 + Exhaustion.STEP * 0.5), "its 2nd Strike costs x1.25, not x1.5: half the wear at rank V (%s)" % e.rate(strike))
	ok(is_equal_approx(e.potency(strike), 1.0 - Exhaustion.DULL * 0.5), "and keeps more of what it does (%s)" % e.potency(strike))
	e.uses.clear()
	v(1).hp = v(1).max_hp
	ok(b.cast(v(1), strike, v(3)), "a fresh Strike")
	ok(v(1).hp == v(1).max_hp, "fresh: no strain")
	ok(b.cast(v(1), strike, v(3)), "a 2nd, worn")
	ok(v(1).hp < v(1).max_hp, "worn: it strains (%d of %d)" % [v(1).hp, v(1).max_hp])
	v(1).hp = 1
	var w := Exhaustion.Wear.new()
	w.skill = strike
	w.caster = v(1)
	e.begun[strike] = 2.0
	overtime.behaviours[0].wearing(b, v(1), 5, w)
	ok(v(1).hp == 1, "never its last HP")
	var ot: Script = overtime.behaviours[0].get_script()
	ok(ot.strain(1, 5, 1.0) < ot.strain(5, 5, 1.0) and is_equal_approx(ot.strain(1, 5, 1.0), 0.02) and is_equal_approx(ot.strain(5, 5, 1.0), 0.05), "small at rank I, small-moderate at V")
	ok(overtime.describe(2) != "" and "exhaustion" in overtime.describe(2).to_lower(), overtime.describe(2))
