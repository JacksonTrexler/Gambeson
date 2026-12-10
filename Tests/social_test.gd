extends Test

# Social weights (Scripts/Social.gd, Tuning/social.tres; docs/plans/w39-social-weights.md): emotional intelligence (cha, wis) scales pro-social weights
# up and anti-social ones down; a clever unit sheds heroics when its planner reads the odds as hopeless; a dull one follows its nature.

func ready() -> void:
	stage(lancin, {v(1): Vector2i(4, 3), v(3): Vector2i(5, 3)})


func _mind(u: Unit, cha: int, wis: int, int_: int) -> void:
	u.charisma = cha
	u.wisdom = wis
	u.intelligence = int_
	u.refresh()


func test_social_weights() -> void:
	ready()
	var u := v(1)
	# [cha, wis, int]: weak, middling, sound
	var f := []
	for row in [[4, 4, 10], [10, 10, 10], [18, 18, 10]]:
		_mind(u, row[0], row[1], row[2])
		f.append([Social.factor(u, &"helpful"), Social.factor(u, &"vindictive"), Social.factor(u, &"stoic"), Social.weigh(u, &"loyal", 4.0)])
	ok(f[0][0] < f[1][0] and f[1][0] < f[2][0], "pro-social weights climb with cha and wis (%s)" % [f])
	ok(f[0][1] > f[1][1] and f[1][1] > f[2][1], "anti-social weights fall with them")
	ok(is_equal_approx(f[1][0], 1.0) and is_equal_approx(f[1][1], 1.0), "a middling mind is the baseline")
	ok(f[0][2] == 1.0 and f[2][2] == 1.0, "an untagged temper is not weighed")
	ok(f[2][3] > 4.0 and f[0][3] < 4.0, "the factor scales the weight itself")
	# one tuning row makes a temper join in: no code
	var t := SocialTuning.current()
	t.tags[&"stoic"] = [&"pro_social"]
	ok(Social.factor(u, &"stoic") > 1.0, "a temper joins by a tuning row")
	t.tags.erase(&"stoic")


func test_int_damps_hopeless_heroics() -> void:
	ready()
	var u := v(1)
	_mind(u, 10, 10, 18)
	ok(Social.heroics(u, 0.9) == 1.0, "fair odds: heroics kept")
	var hopeless := Social.heroics(u, 0.05)
	ok(hopeless < 0.7, "hopeless odds: a clever unit sheds its heroics (%s)" % hopeless)
	ok(Social.heroics(u, 0.3) > hopeless, "the worse the odds, the less")
	_mind(u, 10, 10, 10)
	ok(Social.heroics(u, 0.05) == 1.0, "int mod 0 follows its nature")
	_mind(u, 10, 10, 4)
	ok(Social.heroics(u, 0.05) == 1.0, "a dull unit follows its nature")
	# the planner's own read: a foe that can reach and kill it is a poor outlook; none, a fine one
	_mind(u, 10, 10, 18)
	var danger := Anticipation.danger(u, u.cell, [[Vector2i(5, 3), 1.0, 4.0, float(u.hp) * 2.0]])
	ok(danger > 0.9 and Social.success(u, []) == 1.0, "success reads the planner's danger (%s)" % danger)
	u.set_meta(&"heroics", Social.heroics(u, 1.0 - danger))
	u.bio = Bio.new()
	u.bio.behaviour = &"brave"
	ok(AI._heroics(u) < 1.0, "a brave unit's pull is shrunk by it")
	u.bio.behaviour = &"timid"
	ok(AI._heroics(u) == 1.0, "a temper that is not heroic is not")


# F210, F214: unease damps the good-temper weights through the one Social hook (an AI weight, a partner's control, an estimate skew's temper
# terms), and cuts foresight on top of the intelligence it costs; a calm twin keeps all of them. Cha and wis scale the tempers Bio.modifier() reads.
func test_anxious_weighs_good_less() -> void:
	ready()
	var calm := v(1)
	var twin := v(3)
	for u in [calm, twin]:
		_mind(u, 10, 10, 18)
	twin.unease = 4.0
	twin.refresh()
	ok(Social.weigh(twin, &"loyal", 4.0) < Social.weigh(calm, &"loyal", 4.0), "an anxious unit weighs a good temper below its calm twin")
	ok(Social.weigh(twin, &"vindictive", 4.0) == Social.weigh(calm, &"vindictive", 4.0), "...not a bad one (unease damps the good)")
	var bio := Bio.new()
	bio.behaviour = &"loyal"
	calm.bio = bio
	twin.bio = bio
	ok(Bio.modifier(bio, &"control", twin) < Bio.modifier(bio, &"control", calm) and Bio.modifier(bio, &"control", calm) == Bio.modifier(bio, &"control"), "Bio.modifier() weighs the temper by the unit: damped when anxious, as it is for a calm mid mind")
	var wise := Bio.new()
	wise.behaviour = &"arrogant"
	_mind(calm, 18, 18, 18)
	var dull := Bio.new()
	dull.behaviour = &"arrogant"
	_mind(twin, 4, 4, 18)
	twin.unease = 0.0
	ok(absf(Bio.modifier(dull, &"power_self", twin)) > absf(Bio.modifier(wise, &"power_self", calm)), "a low cha and wis unit is the more arrogant (anti-social weighs less with emotional intelligence)")
	_mind(calm, 10, 10, 18)
	_mind(twin, 10, 10, 18)
	twin.unease = 4.0
	ok(Anticipation.depth(twin) < Anticipation.depth(calm), "unease cuts its prediction depth (%d vs %d)" % [Anticipation.depth(twin), Anticipation.depth(calm)])
