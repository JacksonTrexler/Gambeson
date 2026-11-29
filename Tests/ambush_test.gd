extends Test

# The ambush (Battle.ambushes(), the ambush hit tag): the first attack roll out of concealment since its
# side's turn began (Unit.ambush_rolls, counted by Battle.roll_attack(), a miss too); later rolls aren't,
# but for Ambush Fusillade's rank more (Effect stat fusillade). Ambush (Skills/ambush.tres): a blow with a
# a plain blow now: advantage comes with the ambush itself (Battle.attack_check()), whatever the skill, from
# concealment or a disguise (Read.deceived). Sally: + 20% damage a rank on one. The AI's forecast prices it
# (AI.score() reads hit_tags() and attack_odds()).

var ambush: Skill = load("res://Skills/ambush.tres")
var sally: Skill = load("res://Skills/sally.tres")
var fusillade: Skill = load("res://Skills/ambush_fusillade.tres")


func setup(skills: Array) -> void:
	for pair in skills:
		v(1).learned.append(slot(pair[0], pair[1])); v(1).sync_bar()
	stage(lancin, {v(1): Vector2i(4, 3), v(3): Vector2i(5, 3)})
	v(1).dexterity = 14
	v(1).refresh()
	soak(v(3), 900)
	v(1).afflict(effect("concealment", 9), 9)  # deep: still concealed after its blows erode it


# The edge a roll of s by v(1) on v(3) is made at: what cast() hands attack_check() (skill, behaviours, contingency),
# then attack_check()'s own (the ambush tag's advantage).
func edge(s: Skill) -> int:
	var tags := Battle.hit_tags(v(1), s, v(3), b)
	var c := b.cast_of(v(1), s, v(3), 1, true)
	return Battle.attack_check(v(1), s, 0, 10, Battle.edge_of(s, c) + int(b.requirement(v(1), s, v(3), 1)[2]), tags).advantage


func test_first_roll_only() -> void:
	setup([[ambush, 1], [sally, 3]])
	ok(b.ambushes(v(1), v(3)) and &"ambush" in Battle.hit_tags(v(1), ambush, v(3), b), "concealed, no roll yet: an ambush")
	ok(edge(ambush) == 1, "an ambush: advantage, the Ambush skill's own contingency no longer what gives it")
	ok(is_equal_approx(v(1).stat(&"damage", Battle.hit_tags(v(1), ambush, v(3), b)), 0.6) and v(1).stat(&"damage") == 0.0,
			"Sally III: + 60% damage on an ambush, none otherwise")
	var p := AI.score(v(1), ambush, b.read(v(1), v(3)), b, v(3))
	b.cast(v(1), ambush, v(3))
	ok(v(1).ambush_rolls == 1 and b.read(v(3), v(1)).concealed, "one roll spent it, still concealed")
	ok(not b.ambushes(v(1), v(3)) and edge(ambush) == 0 and v(1).stat(&"damage", Battle.hit_tags(v(1), ambush, v(3), b)) == 0.0,
			"the next blow is no ambush: no advantage, no Sally")
	ok(AI.score(v(1), ambush, b.read(v(1), v(3)), b, v(3)) < p, "the AI prices the ambush, then its loss")
	b.end_turn()
	b.end_turn()
	v(3).timed.erase(Battle.WARY)  # its Wary passive's check as its turn began may have caught a presence (wary_test): not this rule
	ok(v(1).ambush_rolls == 0 and b.ambushes(v(1), v(3)), "its side's turn again, still hidden: a fresh one")


# A chain's later blows (Strike) aren't ambushes: the tag comes off the use's cast after the first roll.
func test_chain() -> void:
	setup([[strike, 3]])
	v(3).afflict(effect("defense", -40), 9)
	var seen: Array[bool] = []
	b.attack_rolled.connect(func(_u, _t, _r): seen.append(&"ambush" in b._resolving.back().tags))
	b.cast(v(1), strike, v(3))
	ok(seen == ([true, false, false] as Array[bool]), "first blow only (%s)" % [seen])


func test_fusillade() -> void:
	setup([[strike, 3], [fusillade, 1]])
	v(3).afflict(effect("defense", -40), 9)  # its blows land: the chain runs all 3
	b.cast(v(1), strike, v(3))
	ok(v(1).ambush_rolls == 2, "Fusillade I: the first roll and one more ambush, the third doesn't (%d)" % v(1).ambush_rolls)
	ok(not b.ambushes(v(1), v(3)), "spent")
	v(1).learned.clear(); v(1).sync_bar()
	v(1).learned.append(slot(fusillade, 3)); v(1).sync_bar()
	v(1).refresh()
	ok(b.ambushes(v(1), v(3)), "Fusillade III: two rolls in, the next still ambushes, seen or not")


func test_who() -> void:
	var slayer: SkillRoot = load("res://Trees/slayer.tres")
	ok(slayer.branches.any(func(x: Branch): return x.skill == sally) and slayer.branches.any(func(x: Branch): return x.skill == fusillade), "on the Slayer tree")
	ok((load("res://Roles/rogue.tres") as Role).trees()[0].offers(sally), "on the Rogue's own tree (Blade)")
	ok([ambush, sally, fusillade].all(func(s: Skill): return not s.ai and s.stub == ""), "the user's, built")


# The one rule: an attack that ambushes (its tags carry ambush) is at advantage, whatever skill makes it,
# and only then - concealment or a disguise (Read.deceived) makes it, plain view or a doubted lie doesn't.
func test_base_advantage() -> void:
	setup([[strike, 1]])
	var tags := Battle.hit_tags(v(1), strike, v(3), b)
	ok(&"ambush" in tags and edge(strike) == 1, "concealed: a plain Strike ambushes, at advantage, no Ambush skill")
	var plain: Array[StringName] = [&"physical"]
	ok(Battle.attack_check(v(1), strike, 0, 10, 0, plain).advantage == 0 and Battle.attack_check(v(1), strike, 0, 10, 0, [&"ambush"] as Array[StringName]).advantage == 1, "the tag alone decides, at the one place a roll is built")
	ok(Battle.attack_check(v(1), strike, 0, 10, -1, [&"ambush"] as Array[StringName]).advantage == 0 and Battle.attack_check(v(1), strike, 0, 10, 1, [&"ambush"] as Array[StringName]).advantage == 1, "it sums with a skill's edge, held to one: disadvantage cancels it, a skill's own advantage doesn't double")
	# out of a disguise: seen, but its lie fools the foe
	v(1).timed.clear()
	v(1).afflict(effect("trickery", 99), 9)
	ok(not b.read(v(3), v(1)).concealed and b.read(v(3), v(1)).deceived and b.ambushes(v(1), v(3)), "visible but disguised (its lie fools the foe): an ambush")
	ok(edge(strike) == 1, "...at advantage")
	v(1).timed.clear()
	ok(not b.ambushes(v(1), v(3)) and edge(strike) == 0, "in plain view, no lie: no ambush, no advantage")
