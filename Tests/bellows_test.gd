extends Test

# Bellows (Scenes/bellows.tscn) and the rules its skills ride on: Surge (Effect first_use: the first skill of a turn rises in rank,
# costs a rung more AP and exhausts x rank; Unit.uses_turn, Pricing.rungs_of(), Exhaustion.weight), Dark Form (boon: rank on a
# dark support skill used on it; mitigate -light) and Lurch (dex_lost: the dex part of armor stops counting; Unit.armor_defense()).
# docs/plans/w30-bellows.md.

var surge: Skill = load("res://Skills/surge.tres")
var dark_form: Skill = load("res://Skills/dark_form.tres")
var lurch: Skill = load("res://Skills/lurch.tres")


func test_surge_the_first_skill_of_a_turn() -> void:
	var u := v(1)
	u.learned.append(slot(surge, 2)); u.sync_bar()
	stage(lancin, {u: Vector2i(4, 3), v(3): Vector2i(5, 3)})
	u.refresh()
	var rank := u.rank(strike)
	var ap := u.ap_cost(strike, u.funding(strike))
	var plain := Pricing.ap_at(v(2), strike, rank - 2)  # (what a unit without it pays at the rank it started at)
	ok(rank == 1 + 2 and u.rank(surge) == 2, "the first skill: Surge's rank added to it (%d)" % rank)
	ok(ap > plain - 0.001 and Pricing.rungs_of(u, strike) == 2.0, "and each rung of Skill Cost Efficiency lost costs a rung of its price more (x%s)" % Pricing.rungs_of(u, strike))
	roomy(u)
	Exhaustion.on = true
	ok(b.cast(u, strike, v(3)), "cast (AP %s, cost %s)" % [ap, u.price(strike)])
	ok(u.uses_turn == 1 and u.rank(strike) == 1 and Pricing.rungs_of(u, strike) == 1.0, "afterwards it is spent: rank, price back as they were")
	ok(is_equal_approx(u.exhaustion.uses.get(strike, 0.0), 2.0), "the use counted as its rank in uses (%s)" % u.exhaustion.uses.get(strike, 0.0))
	Exhaustion.on = false
	u.refresh()
	ok(u.rank(strike) == 3, "a new turn brings it back")


func test_dark_form() -> void:
	var u := v(2)
	u.learned.append(slot(dark_form, 2)); u.sync_bar()
	stage(lancin, {v(1): Vector2i(4, 3), u: Vector2i(5, 3)})
	ok(u.has_tag(&"dark") and u.has_tag(&"gaseous") and u.has_tag(&"floating"), "dark, gaseous and floating")
	ok(u.stat(&"mitigate", [&"light"] as Array[StringName]) < 0.0 and is_equal_approx(u.stat(&"mitigate", [&"fire"] as Array[StringName]), 0.0), "weak to light, only light")
	var dark := Skill.new()
	dark.tags = [&"dark", &"support"] as Array[StringName]
	var holy := Skill.new()
	holy.tags = [&"light"] as Array[StringName]
	ok(b.cast_of(v(1), dark, u, 1, false).rank == 3, "a dark support skill used on it gains its rank")
	ok(b.cast_of(v(1), holy, u, 1, false).rank == 1 and b.cast_of(v(1), dark, v(3), 1, false).rank == 1 and b.cast_of(v(1), dark, u, 1, true).rank == 1, "not a light one, not on others, not against it")


# Dark Form's frail: each rank, a rung (CheckTuning.rung_dc) harder on its defensive checks and saves against light, only light.
func test_dark_form_is_frail_to_light() -> void:
	var u := v(2)
	var plain := v(3)
	u.learned.append(slot(dark_form, 2)); u.sync_bar()
	stage(lancin, {v(1): Vector2i(4, 3), u: Vector2i(5, 3), plain: Vector2i(6, 3)})
	var light: Array[StringName] = [&"light"]
	var fire: Array[StringName] = [&"fire"]
	var rung := CheckTuning.rung()
	ok(u.check_bonus(&"wisdom", &"defensive", light) == -2 * rung, "a defensive check against light: 2 ranks x %d less (%d)" % [rung, u.check_bonus(&"wisdom", &"defensive", light)])
	ok(u.check_bonus(&"wisdom", &"defensive", fire) == 0 and u.check_bonus(&"wisdom", &"offensive", light) == 0 and plain.check_bonus(&"wisdom", &"defensive", light) == 0, "not another tag, not its own rolls, not others")
	ok(Battle.odds(v(1), &"wisdom", u, &"wisdom", {tags = light}) > Battle.odds(v(1), &"wisdom", plain, &"wisdom", {tags = light}), "so the odds against it are better")


func test_lurch_takes_the_dex_part_of_armor() -> void:
	var t := v(3)
	t.dexterity = 16  # mod +3, unarmored: its dex part
	var s := v(1)
	s.learned.append(slot(lurch, 1)); s.sync_bar()
	stage(lancin, {s: Vector2i(4, 3), t: Vector2i(5, 3)})
	var armor := t.armor_defense()
	ok(t.armor_dex() == 3, "unarmored: the dex mod is the dex part (%d)" % t.armor_dex())
	sure_save_fail(s, lurch, t)
	t.wisdom = 1
	t.dexterity = 16
	b.cast(s, lurch, t)
	ok(t.armor_dex() == 0 and t.armor_defense() == armor - 3, "failing the wis save: no dex part, and its armor is 3 less (%d, %d)" % [t.armor_dex(), t.armor_defense()])
	t.timed.clear()
	ok(t.armor_defense() == armor, "it wears off")


func test_the_unit_and_its_spawn() -> void:
	var m: Unit = (load("res://Scenes/bellows.tscn") as PackedScene).instantiate()
	b.get_node("Units").add_child(m)
	m.uses_turn = 1  # (Surge, spent)
	ok(m.has_tag(&"dark") and m.has_tag(&"gaseous") and m.rank(strike) == 3 and m.rank(load("res://Skills/heavy_strike.tres")) == 1, "dark, gaseous, Strike III and Heavy Strike ")
	ok(m.strength > m.constitution - 4 and m.constitution >= 18 and m.wisdom <= 8 and m.intelligence <= 8, "very high strength, great constitution, low wis and int")
	var f: Formation = load("res://Formations/bellows.tres")
	ok((load("res://Scenes/meadows.tscn") as PackedScene).instantiate().get_node("Battle/Meadows").formations.has(f), "the Meadows spawns it")
	m.queue_free()
