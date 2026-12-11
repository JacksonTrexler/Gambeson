extends Test

# Panic and Dread (Anxiety.judge(), Behaviours/dread.gd; docs/plans/w47-garbulon.md, the user's F255): a unit with more unease than the higher of its wis
# and con mods has a panic attack - rest-locked (no walking, no skill that is not a `rest` one) - until its unease is down to the lower; Dread stirs
# its caster's unease on purpose; Torment and Catharsis pay off on unease and on the panic.

var dread: Skill = load("res://Skills/dread.tres")


func test_panic_rest_lock() -> void:
	var u := v(1)
	u.learned.append(slot(dread, 2)); u.sync_bar()
	u.wisdom = 14; u.constitution = 10  # mods +2 and 0: engages above 2, releases at 0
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
