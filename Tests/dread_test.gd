extends Test

# Panic and Dread (Anxiety.judge(), Behaviours/dread.gd; docs/plans/w47-garbulon.md, the user's F255): a unit with more unease than the higher of its wis
# and con mods has a panic attack - rest-locked (no walking, no skill that is not a `rest` one) - until its unease is down to the lower; Dread stirs
# its caster's unease on purpose; Torment and Catharsis pay off on unease and on the panic.

var dread: Skill = load("res://Skills/dread.tres")


func test_panic_rest_lock() -> void:
	var u := v(1)
	u.learned.append(slot(dread, 2)); u.sync_bar()
	u.wisdom = 14; u.constitution = 10; u.charisma = 10  # (cha 10: not anxious, Temperament) mods +2 and 0: engages above 2, releases at 0
	stage(lancin, {u: Vector2i(2, 3), v(2): Vector2i(8, 6), v(3): Vector2i(3, 3)})
	u.refresh()
	u.unease = 0.0
	ok(Anxiety.panic_at(u) == 2.0 and Anxiety.calm_at(u) == 0.0, "the higher and the lower of wis and con mods: %s, %s" % [Anxiety.panic_at(u), Anxiety.calm_at(u)])
	b.anxiety.unsettle(u, 2.0)
	ok(not u.panicked() and b.cast(u, strike, v(3)), "unease 2, not above the higher mod: no panic, it may act")
	u.refresh()
	b.anxiety.unsettle(u, 1.0)
	ok(u.panicked() and u.stat(&"unease") == 3.0, "unease 3 is above 2: a panic attack")
	ok(not b.cast(u, strike, v(3)) and not b.cast(u, dread, u), "rest-locked: no skill that is not a rest one")
	var at := u.cell
	b.travel(u, at + Vector2i(1, 0))
	ok(u.cell == at, "and no walk")
	u.unease = 1.0  # between the two thresholds: a panicked unit stays panicked
	b.anxiety.judge(u)
	ok(u.panicked(), "unease 1, above the lower of the two: still resting")
	u.unease = 0.0
	b.anxiety.judge(u)
	ok(not u.panicked(), "down to the lower: released")
	u.refresh()
	ok(b.cast(u, dread, u) and u.unease == 2.0, "Dread rank 2 stirs 2 unease (no panic at 2): %s" % u.unease)


# Garbulon's passives read unease and the panic as stats (per_stat = unease, per_stat = panicked): data only, no hook of their own.
func test_pay_off() -> void:
	var u := v(1)
	u.learned.append(slot(load("res://Skills/torment.tres"), 2)); u.learned.append(slot(load("res://Skills/catharsis.tres"), 1)); u.sync_bar()
	u.wisdom = 10; u.constitution = 10
	stage(lancin, {u: Vector2i(2, 3), v(3): Vector2i(8, 6)})
	u.refresh()
	u.unease = 0.0
	ok(is_zero_approx(u.stat(&"damage")) and is_zero_approx(u.stat(&"regen")), "calm: no bonus damage, no mending")
	b.anxiety.unsettle(u, 1.0)  # above the floor of 1? no: exactly 1, not above it
	ok(not u.panicked() and is_equal_approx(u.stat(&"damage"), 0.1) and is_zero_approx(u.stat(&"regen")), "unease 1: Torment II gives +0.1 damage, no panic yet (%s)" % u.stat(&"damage"))
	b.anxiety.unsettle(u, 1.0)
	ok(u.panicked() and is_equal_approx(u.stat(&"damage"), 0.2) and is_equal_approx(u.stat(&"regen"), 0.1), "unease 2 above the 1 mod: panic, Torment 20% and Catharsis mends 10% a turn")


# Valuation (docs/plans/w48-valuation.md, the user's F248/F260): a unit's `values` effects re-price a change for it in its planning (Valuation.price). A Torment
# holder counts unease a gain and the AI plans Dread through it (AI._radiate -> Dread.foresee); a plain unit counts it a cost and never does; Resolute makes it
# neutral; a Catharsis holder does not mind the panic Dread tips it into, a plain one does.
func test_ai_values_unease() -> void:
	var u := v(1)
	u.learned.append(slot(dread, 2)); u.sync_bar()
	u.wisdom = 14; u.constitution = 10; u.charisma = 10  # (cha 10: not anxious, Temperament) panics above 2: Dread rank 2 stops at it
	u.energy = 99
	stage(lancin, {u: Vector2i(2, 3), v(2): Vector2i(5, 3)})
	v(2).faction = nemes
	u.unease = 0.0
	u.refresh(); sharp(u)
	var log: Array[String] = []
	u.ap[0].amount = 99.0
	ok(not AI._radiate(b, u, AI._reads(b, u), log) and u.unease == 0.0, "a plain unit prices unease a cost: it does not plan Dread (%s)" % [log])
	ok(is_equal_approx(Valuation.price(u, &"unease", -1.0), -1.0), "no effect values it: the default price")
	u.learned.append(slot(load("res://Skills/torment.tres"), 1)); u.sync_bar(); u.refresh()
	ok(Valuation.price(u, &"unease", -1.0) > 0.0, "Torment values unease above 0")
	u.ap[0].amount = 99.0
	ok(AI._radiate(b, u, AI._reads(b, u), log) and u.unease == 2.0, "a Torment holder plans Dread (%s)" % [log])
	u.unease = 0.0
	var worth := func(rank: int) -> float: return float(dread.behaviours[0].foresee(b.cast_of(u, dread, u, rank, false)).worth)
	ok(worth.call(3) < worth.call(2), "Dread III would tip it into a panic, a cost: %s < %s" % [worth.call(3), worth.call(2)])
	u.learned.pop_back()  # Torment out (the bar is full), Catharsis in: unease a cost again, the panic worth having
	u.learned.append(slot(load("res://Skills/catharsis.tres"), 1)); u.sync_bar(); u.refresh()
	ok(worth.call(3) > worth.call(2), "Catharsis welcomes the panic: %s > %s" % [worth.call(3), worth.call(2)])
	var r := v(3)
	r.learned.append(slot(load("res://Skills/resolute.tres"), 1)); r.sync_bar(); r.refresh()
	ok(Valuation.has(r, &"unease") and is_zero_approx(Valuation.price(r, &"unease", -1.0)), "Resolute values unease at 0: neutral")


# F260: the Garbulon priest (Scenes/garbulon_priest.tscn) has the domain's skills and, through Valuation, plans Dread on its own: its Torment prices unease
# a gain, so on a calm turn it stirs its own unease on purpose and then fights the harder for it.
func test_garbulon_priest_plans_dread() -> void:
	stage(nemes, {v(1): Vector2i(1, 3)})
	var p := b.summon(load("res://Scenes/garbulon_priest.tscn"), nemes, Vector2i(5, 3))
	ok(p != null and p.has_tag(&"evil") and [dread, load("res://Skills/torment.tres"), load("res://Skills/catharsis.tres")].all(func(s: Skill): return p.rank(s) > 0), "a priest of Garbulon: evil, with Dread, Torment and Catharsis")
	p.refresh()
	sharp(p)
	p.energy = p.max_energy
	var log := AI.act(b, p)
	ok(Valuation.price(p, &"unease", -1.0) > 0.0 and p.unease > 0.0 and " ".join(log).contains("casts Dread"), "it plans Dread: its unease rises (%s)" % [log])
