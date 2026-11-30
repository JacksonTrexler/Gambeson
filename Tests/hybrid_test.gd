extends Test

# Hybrid checks (Scripts/Hybrid.gd): each stat past the first eases a check a rung (a DC point at the bottom), and the bonus is the
# weakest link, so balanced stats make an impossible str-con-dex check approachable and a lopsided unit not.

func test_rungs() -> void:
	var at := func(t: StringName, n: int) -> int: return Difficulty.dc(t, 0, n)
	ok(at.call(&"hard", 3) == Difficulty.dc(&"approachable"), "a hard dex-int-wis check lands on approachable (medium-easy): two rungs down")
	ok(at.call(&"impossible", 3) == Difficulty.dc(&"difficult") and at.call(&"standard", 1) == 12, "impossible x3 stats is difficult; one stat is no ease")
	ok(at.call(&"easy", 3) == Difficulty.dc(&"trivial") - 1 and at.call(&"trivial", 3) == 0, "past the lowest rung, 1 off the DC a stat more (to 0)")
	ok(Difficulty.dc(&"hard", 4, 2) == Difficulty.dc(&"standard", 4), "ranked checks ease the same")
	ok(Hybrid.stats(&"fitness") == Hybrid.stats(&"str_dex_con") and Hybrid.name_of(&"con-str") == "endurance" and Hybrid.name_of(&"dex_int") == "dex-int"
			and Hybrid.all().size() == 57, "every group has an id; the user's names are some")


func test_weakest_link() -> void:
	var balanced := v(1)
	var lopsided := v(2)
	for s in [&"strength", &"dexterity", &"constitution"]:
		balanced.set(s, 15)
	lopsided.strength = 20
	lopsided.constitution = 14
	lopsided.dexterity = 8
	lopsided.intelligence = 16
	var dc := Difficulty.dc(&"impossible", 0, 3)
	var low := Battle._side_mod(lopsided, &"fitness", &"offensive", [] as Array[StringName])
	ok(Battle._side_mod(balanced, &"fitness", &"offensive", [] as Array[StringName]) == 2 and low == -1, "fitness counts the lowest mod: +2 balanced, -1 for 20 / 14 / 8 (%d)" % low)
	ok(Battle.odds(balanced, &"fitness", null, dc) > Battle.odds(lopsided, &"fitness", null, dc), "the balanced unit has better odds")
	ok(Battle._side_mod(lopsided, &"fitness", &"offensive", [] as Array[StringName], &"mean") > low, "the mean mode lifts the lopsided one")
	ok(Hybrid.label(&"fitness", null) == "fitness" and Hybrid.label(&"fitness", lopsided) == "fitness (str, dex, con)", "int 15+ sees the stats")
	Glossary.viewer = lopsided
	ok(Glossary.mod(&"fitness") == "fitness (str, dex, con) mod", "a readout names no viewer reads by the HUD's one")
	Glossary.viewer = null
