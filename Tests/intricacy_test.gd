extends Test

# The complexity count (Unit.complexity(): distinct conditions, an Effect's group by label one) and the rule that reads it,
# Intricacy ?? (Behaviours/intricacy.gd): each hit its holder lands deals +1 per condition on the target and itself, up
# to rank, through the striking hook (and the AI's forecasting).

var intricacy: Skill = load("res://Skills/intricacy.tres")


func test_complexity_counts_conditions() -> void:
	stage(lancin, {v(1): Vector2i(4, 3), v(3): Vector2i(5, 3)})
	ok(v(3).complexity() == 0, "nothing on it: 0")
	var haste_ap := effect("ap", 1.0)
	haste_ap.name = "Haste"
	var haste_dex := effect("dex_ap", 1.0)
	haste_dex.name = "Haste"
	v(3).afflict(haste_ap, 3)
	v(3).afflict(haste_dex, 3)
	ok(v(3).complexity() == 1, "one condition of two effects counts once: %d" % v(3).complexity())
	v(3).afflict(effect("luck", -1.0), 3)
	v(3).afflict(effect("fret", 1.0), 3)
	ok(v(3).complexity() == 3, "and each other status counts: %d" % v(3).complexity())


func test_intricacy_adds_per_condition() -> void:
	v(1).learned.append(slot(intricacy, 2))
	v(1).sync_bar()
	stage(lancin, {v(1): Vector2i(4, 3), v(3): Vector2i(5, 3)})
	ok(intricacy.describe(2).contains("status"), "it says what it does: %s" % intricacy.describe(2))
	ok(_hit(10) == 10, "nothing going on: the hit as it was")
	v(3).afflict(effect("luck", -1.0), 3)
	ok(_hit(10) == 11, "one status on the target: +1 (%d)" % _hit(10))
	v(1).afflict(effect("movement", 1.0), 3)
	ok(_hit(10) == 12, "and one on itself: +2 (%d)" % _hit(10))
	v(3).afflict(effect("fret", 1.0), 3)
	ok(_hit(10) == 12, "rank II caps it at +2 (%d)" % _hit(10))
	ok(_hit(0) == 0, "a hit that deals nothing stays nothing")


# What a landed hit of `dealt` by v(1) on v(3) deals once its passives have struck (Battle's &"hit" stage).
func _hit(dealt: int) -> int:
	var vo := Behaviour.Volley.new()
	vo.battle = b
	vo.caster = v(1)
	vo.target = v(3)
	vo.stage = &"hit"
	vo.dealt = dealt
	for h in v(1).hooks():
		h[0].striking(b, v(1), h[1], vo)
	return vo.dealt
