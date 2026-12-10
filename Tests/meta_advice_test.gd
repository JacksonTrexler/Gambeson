extends Test

# The meta advice gates (Scripts/MetaAdvice.gd): a unit recommends only with the int to keep up (and names more with more), and has a hunch
# only with the wis plus skill stat to feel it, from a smaller edge the more it has; neither says anything on a thin or average row.


func _meta() -> Dictionary:
	var m := {}
	for pair in [["strike", 70, 30], ["favour", 62, 38], ["wary", 50, 50], ["hex", 40, 60], ["manifest", 3, 1]]:
		m["skill:" + pair[0]] = {games = pair[1] + pair[2], wins = pair[1], rate = float(pair[1]) / (pair[1] + pair[2])}
	return m


func test_gate() -> void:
	var m := _meta()
	var all := [strike, favour, wary, hex, manifest]
	var u := v(1)
	ok(absf(MetaAdvice.average(m) - 225.0 / 404.0) < 0.001, "the average is by games (%.3f)" % MetaAdvice.average(m))
	u.intelligence = 6
	ok(MetaAdvice.recommend(u, all, m).is_empty(), "a dull unit keeps up with nothing")
	u.intelligence = 12
	var few := MetaAdvice.recommend(u, all, m)
	u.intelligence = 20
	var many := MetaAdvice.recommend(u, all, m)
	ok(not few.is_empty() and few.size() <= MetaAdvice.picks(u) and many.size() >= few.size(), "more int names at least as many (%d, %d)" % [few.size(), many.size()])
	ok(many.all(func(r: Dictionary): return r.edge >= MetaAdviceTuning.current().min_edge and r.skill != manifest), "only what beats the average on a row with enough games")
	ok(not many.is_empty() and many[0].skill == strike, "best first")
	ok(MetaAdvice.line(u, all, m).begins_with("Recommends: "), "it says so")
	# hunch: wis feel plus the skill's stat over wis
	var s: Skill = strike
	u.wisdom = 6
	u.strength = 6
	ok(not MetaAdvice.hunch(u, s, m), "a dull wis and stat has no hunch")
	u.wisdom = 12
	var strong := MetaAdvice.hunch(u, s, m)
	ok(strong, "a feel for it, and a large edge: a hunch")
	for st in [&"strength", &"dexterity", &"constitution", &"charisma"]:
		u.set(st, 6)
	u.wisdom = 12
	ok(not MetaAdvice.hunch(u, favour, m), "a small edge is below a dull mind's margin")
	u.wisdom = 20
	ok(MetaAdvice.hunch(u, favour, m), "the same edge is felt by a sharper one")
	ok(not MetaAdvice.hunch(u, hex, m) and not MetaAdvice.hunch(u, manifest, m), "a losing or thin row gives none")


# The same gates on a build screen's rows (BuildChoice): a class row beating the average is recommended to a high-int unit and not a dull
# one, felt by a wise one; a tree reads as its skills' rows; a thin row says nothing.
func test_builds() -> void:
	var m := _meta()
	m["role:fighter"] = {games = 100, wins = 70, rate = 0.7}
	m["role:bard"] = {games = 100, wins = 30, rate = 0.3}
	m["role:rogue"] = {games = 2, wins = 2, rate = 1.0}
	var rows := [BuildChoice.of(&"role", &"fighter", "Fighter"), BuildChoice.of(&"role", &"bard", "Bard"), BuildChoice.of(&"role", &"rogue", "Rogue")]
	var u := v(1)
	u.intelligence = 6
	ok(MetaAdvice.recommend_builds(u, rows, m).is_empty() and MetaAdvice.line_builds(u, rows, m) == "", "a dull unit recommends no class")
	u.intelligence = 14
	var got := MetaAdvice.recommend_builds(u, rows, m)
	ok(got.size() == 1 and got[0].choice.id == &"fighter", "a sharp one names the class winning most, not a losing or thin row")
	ok(MetaAdvice.line_builds(u, rows, m).begins_with("Recommends: Fighter (+"), "and says so")
	u.wisdom = 6
	ok(not MetaAdvice.hunch_build(u, rows[0], m), "a dull wis has no hunch")
	u.wisdom = 14
	ok(MetaAdvice.hunch_build(u, rows[0], m) and not MetaAdvice.hunch_build(u, rows[1], m), "a wise one feels the winner only")
	var t := SkillTab.new()
	t.name = "Mix"
	t.core.assign([strike, hex])
	var tree := BuildChoice.tree(t)
	var e: Variant = MetaAdvice.edge_of(tree, m)
	ok(e != null and absf(e - (110.0 / 200.0 - MetaAdvice.average(m))) < 0.001, "a tree reads as its skills' rows together")
