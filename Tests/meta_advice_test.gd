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
