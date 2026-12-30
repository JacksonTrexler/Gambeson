extends Test

# Disposition (Scripts/Disposition.gd; the user, 2026-12-28): a unit's character bends the worth of what it chooses. A skill's groups come from
# its fields; tempers lean on groups through TemperTuning.modifiers (lean_*, spite_* toward a foe it dislikes); a composed unit sets most of
# its lean aside; a fight it reads as hopeless daunts any unit but a fanatic or a composed one; faith adds worth to a prayer.

var pray: Skill = load("res://Skills/pray.tres")
var heal: Skill = load("res://Skills/heal.tres")
var hide: Skill = load("res://Skills/hide.tres")


func tempered(u: Unit, t: StringName) -> Unit:
	u.bio = Bio.new()
	u.bio.behaviour = t
	return u


func test_groups() -> void:
	ok(&"divine" in Disposition.groups(pray), "Pray, tagged divine: divine")
	ok(&"hinder" in Disposition.groups(hex) and not &"support" in Disposition.groups(hex), "Hex lays effects on a foe: hinder (%s)" % [Disposition.groups(hex)])
	ok(&"blow" in Disposition.groups(strike) and not &"hinder" in Disposition.groups(strike), "Strike deals damage and lays nothing: blow")
	ok(Disposition.groups(heal) == [&"divine", &"support"], "Heal, tagged divine and kindly: divine, support (%s)" % [Disposition.groups(heal)])
	ok(Disposition.groups(hide) == [&"escape"], "Hide, kindly and on itself: escape")


func test_lean() -> void:
	stage(lancin, {v(1): Vector2i(4, 3), v(3): Vector2i(5, 3), v(4): Vector2i(8, 3)})
	ok(is_equal_approx(Disposition.lean(v(1), pray, v(1)), 1.0) and is_equal_approx(Disposition.lean(v(1), hex, v(3)), 1.0), "no temper: no lean")
	tempered(v(1), &"pious")
	ok(Disposition.lean(v(1), pray, v(1)) > 1.5 and is_equal_approx(Disposition.lean(v(1), strike, v(3)), 1.0), "pious leans on a prayer, not a blow (%s)" % Disposition.lean(v(1), pray, v(1)))
	ok(Disposition.faith(v(1)) > 0.0, "and adds faith to it")
	tempered(v(1), &"spiteful")
	ok(is_equal_approx(Disposition.lean(v(1), hex, v(3)), 1.0), "spiteful, toward a foe it has nothing against: Hex as it is")
	v(1).last_hit_by = v(3)
	var spited := Disposition.lean(v(1), hex, v(3))
	ok(spited > 1.5 and Disposition.lean(v(1), strike, v(3)) < 1.0, "toward the foe that struck it: Hex more (%s), a plain blow less" % spited)
	ok(Disposition.lean(v(1), hex, v(4), null, v(4)) > 1.5, "and toward the foe it fears most")
	v(1).intelligence = 18
	v(1).wisdom = 18
	v(1).unease = 0.0
	ok(Disposition.composure(v(1)) >= 0.99 and Disposition.lean(v(1), hex, v(3)) < spited, "composed (int and wis 18): it leans far less, playing to win (%s)" % Disposition.lean(v(1), hex, v(3)))
	v(1).unease = 3.0
	ok(Disposition.composure(v(1)) < 0.01, "unease takes its composure away")


func test_daunted() -> void:
	stage(lancin, {v(1): Vector2i(4, 3), v(3): Vector2i(5, 3), v(4): Vector2i(5, 4)})
	var reads: Dictionary[Unit, Read] = {v(3): b.read(v(1), v(3)), v(4): b.read(v(1), v(4))}
	v(1).hp = v(1).max_hp
	ok(not Disposition.hopeless(b, v(1), reads), "at full HP beside two villagers: still hale, not hopeless")
	v(1).hp = 1
	ok(Disposition.hopeless(b, v(1), reads) and Disposition.daunted(b, v(1), reads), "at 1 HP, alone with two foes in reach: hopeless, and daunted")
	b.move(v(2), Vector2i(3, 3))
	ok(not Disposition.hopeless(b, v(1), reads), "an ally beside it: not outnumbered, not hopeless")
	b.move(v(2), Vector2i(-20, -20))
	ok(Disposition.lean(v(1), strike, v(3), null, null, true) < 1.0 and Disposition.lean(v(1), heal, v(1), null, null, true) > 1.0, "daunted: a blow weighs less, support more")
	ok(is_equal_approx(Disposition.lean(v(1), hex, v(3), null, null, true), 1.0), "a skill that hinders is not damped")
	tempered(v(1), &"fanatic")
	ok(not Disposition.daunted(b, v(1), reads), "a fanatic presses on")
	tempered(v(1), &"pious")
	v(1).intelligence = 18
	v(1).wisdom = 18
	v(1).unease = 0.0
	ok(not Disposition.daunted(b, v(1), reads), "a composed unit plays to win")
