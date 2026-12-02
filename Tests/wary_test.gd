extends Test

# Wary (Effects/wary.tres, the wary stat; Glossary: wary): the Wary check as a side's turn starts (Battle._wary_check():
# high wis, or anything adding to Wary checks, at advantage vs d20 + the least concealment of a hidden foe in range; a
# pass makes it and its friends within cha mod tiles Wary); a Wary unit is never ambushed (Battle.ambushes()) and
# rests half as well (Unit.recover()). Hypervigilance: hidden neutrals and allies count too (false positives).
# Paranoia: rank units Wary and Hypervigilant at its rank for rank turns.

var hyper: Skill = load("res://Skills/hypervigilance.tres")
var paranoia: Skill = load("res://Skills/paranoia.tres")
var wanderers: Faction = load("res://Factions/wanderers.tres")
const WARY: Effect = preload("res://Effects/wary.tres")


# v(1) and v(2) side by side, v(3) a hidden foe off at a distance; v(4) far from v(1).
func setup() -> void:
	stage(lancin, {v(1): Vector2i(2, 3), v(2): Vector2i(3, 3), v(3): Vector2i(7, 3), v(4): Vector2i(8, 6)})
	v(3).afflict(effect("concealment", 1), 9)
	for u in [v(1), v(2), v(3), v(4)]:
		u.wisdom = 10
		u.charisma = 10


# A sure pass, whoever makes it (a check effect tagged wary: as the Wary passive's, which also lets it check at any wis).
func sure(u: Unit) -> void:
	u.afflict(effect("check", 40, [&"wary"]), 9)


func test_check() -> void:
	setup()
	var heard: Array = []
	b.wary_passed.connect(func(u: Unit, alerted: Array[Unit]): heard.append([u, alerted.size()]))
	b._wary_check(v(1))
	ok(not v(1).wary() and heard.is_empty(), "wis 10, nothing adding to Wary checks: no check")
	v(1).wisdom = 14
	v(3).timed.clear()
	b._wary_check(v(1))
	ok(not v(1).wary() and heard.is_empty(), "high wis, nothing hidden: nothing to check against")
	v(3).afflict(effect("concealment", 1), 9)
	v(1).afflict(effect("check", -40, [&"wary"]), 9)
	b._wary_check(v(1))
	ok(not v(1).wary(), "a hopeless check fails: not Wary")
	v(1).timed.clear()
	sure(v(1))
	v(1).wisdom = 10
	b._wary_check(v(1))
	ok(v(1).wary() and v(2).wary() and not v(4).wary() and not v(3).wary() and heard == [[v(1), 2]],
			"a pass (any wis, with a Wary check bonus): it and its friend within cha mod (1) tiles are Wary, not the far one, not the foe")
	b.end_turn()
	ok(v(1).wary(), "Wary through the foes' turn")
	v(3).timed.clear()  # nothing hidden: no pass to refresh it
	b.end_turn()
	ok(v(1).wary(), "and its own next turn")
	b.end_turn()
	ok(not v(1).wary(), "gone once that ends")


func test_no_ambush() -> void:
	setup()
	stage(lancin, {v(1): Vector2i(4, 3), v(3): Vector2i(5, 3)})
	v(1).afflict(effect("concealment", 9), 9)
	ok(b.ambushes(v(1), v(3)), "concealed: an ambush")
	v(3).afflict(WARY, 2)
	ok(v(3).wary() and not b.ambushes(v(1), v(3)) and &"ambush" not in Battle.hit_tags(v(1), strike, v(3), b), "Wary: no ambush, no ambush tag")


func test_rest_halved() -> void:
	setup()
	var u := v(1)
	u.constitution = 18
	u.wisdom = 18  # (4 + 4) / 2: 4 a resting turn
	u.energy = 0
	u.rest = 0.0
	var plain := u.recover()
	u.energy = 0
	u.rest = 0.0
	u.afflict(WARY, 2)
	var wary := u.recover()
	ok(plain == 4 and wary == 2, "resting: %d Energy back, Wary %d" % [plain, wary])


func test_hypervigilance() -> void:
	setup()
	v(3).faction = wanderers  # a neutral side, hidden
	sure(v(1))
	b._wary_check(v(1))
	ok(not v(1).wary(), "a hidden neutral: nothing to be Wary of")
	v(1).learned.append(slot(hyper, 2)); v(1).sync_bar()
	ok(v(1).check_bonus(&"wisdom", &"offensive", [&"wary"]) == 42, "Hypervigilance II: + 2 to Wary checks")
	b._wary_check(v(1))
	ok(v(1).wary(), "Hypervigilant: Wary of the hidden neutral all the same (a false positive)")


func test_paranoia() -> void:
	setup()
	stage(lancin, {v(1): Vector2i(2, 3), v(3): Vector2i(4, 3), v(4): Vector2i(4, 4)})
	v(1).learned.append(slot(paranoia, 2)); v(1).sync_bar()
	var before := v(3).check_bonus(&"wisdom", &"offensive", [&"wary"])  # (a villager knows the Wary passive)
	b.cast(v(1), paranoia, v(3))
	var both := func() -> bool: return [v(3), v(4)].all(func(u: Unit): return u.wary() and u.stat(&"hypervigilance") > 0.0)
	ok(both.call() and v(3).check_bonus(&"wisdom", &"offensive", [&"wary"]) == before + 2, "Paranoia II: the aimed foe and the next nearest, Wary and Hypervigilant II")
	for i in 3:
		b.end_turn()
	ok(both.call(), "still on through their second turn")
	b.end_turn()
	ok(not v(3).wary() and not v(4).wary() and v(3).stat(&"hypervigilance") == 0.0, "gone after rank (2) of their turns")


# Hypervigilance's price and perks (Vigil): Rest Efficiency -1 halves resting recovery (Energy and HP), Wary on top
# quarters it; never ambushed, every other side a foe (Read.attitude()), no one trusted, allies included (teammates()).
func test_hypervigilance_price() -> void:
	setup()
	var u := v(1)
	u.constitution = 18
	u.wisdom = 18  # 4 Energy a resting turn
	u.max_hp = 100
	var t := Vigil.tuning()
	t.hp_base = 0.05  # flat 5%: con 18 would add its own
	t.hp_per_con = 0.0
	t.hp_max = 1.0
	var back := func() -> Array:
		u.energy = 0
		u.rest = 0.0
		u.hp = 50
		u.hp_rest = 0.0
		return [u.recover(), u.hp - 50]
	var plain: Array = back.call()
	ok(plain[0] == 4 and plain[1] == 5, "rested: %s (4 Energy, 5 HP)" % [plain])
	u.learned.append(slot(hyper, 1)); u.sync_bar()
	var hv: Array = back.call()
	ok(hv[0] == 2 and hv[1] == 2, "Rest Efficiency -1: %s (half; 2.5 HP rounds down)" % [hv])
	u.afflict(WARY, 2)
	var both: Array = back.call()
	ok(both[0] == 1 and both[1] == 1, "Wary too: %s (a quarter)" % [both])
	v(3).faction = wanderers
	v(3).stance = &"passive"
	v(3).timed.clear()  # out of its concealment: its side shows
	t.hp_base = RestTuning.new().hp_base
	t.hp_per_con = RestTuning.new().hp_per_con
	t.hp_max = RestTuning.new().hp_max
	ok(Vigil.rest_hp(0) == 0.01 and Vigil.rest_hp(4) == 0.03 and Vigil.rest_hp(-5) == 0.0 and Vigil.rest_hp(20) == 0.05, "rest HP share by con mod, clamped: 1% at 0, 3% at +4")
	ok(b.read(u, v(3)).attitude(u) == &"foe" and not b.teammates(u, v(2)) and not b.ambushes(v(3), u), "a passive neutral is a foe, an ally no teammate, no ambush")
