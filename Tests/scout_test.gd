extends Test

# Scout (Skills/scout.tres, Behaviours/scout.gd): travel time = tiles travelled / (dex total + rank x dex mod), whole turns up,
# and the unit is off the field (Departure) for that many of its side's turns, back where it left, reporting rank squads as recalls.
# docs/plans/w30-scout-skill.md.

var scout: Skill = load("res://Skills/scout.tres")


func test_travel_time() -> void:
	var S = load("res://Behaviours/scout.gd")
	ok(S.travel_time(30.0, 10.0, 2.0, 2) == 3 and S.travel_time(28.0, 10.0, 2.0, 2) == 2, "30 tiles at 10 + 2 x 2 = 14 a turn: 3 turns up; 28: 2")
	ok(S.travel_time(30.0, 10.0, 2.0, 5) == 2 and S.travel_time(1.0, 10.0, 2.0, 1) == 1, "rank speeds it; never under min_turns")
	ok(S.tiles(Vector2i(0, 0), [Vector2i(3, 4), Vector2i(3, 10)] as Array[Vector2i]) == 5.0 + 6.0 + Vector2(3, 10).length(), "tiles: out through each stop and home")
	Game.starter = {faction = lancin, role = load("res://Roles/fighter.tres"), name = "Brick"}
	Game.difficulty = 0.0
	var m: Node = load("res://Scenes/meadows.tscn").instantiate()
	m.get_node("Battle/Meadows").seed = 7
	tree.root.add_child(m)
	await tree.process_frame
	var mb: Battle = m.get_node("Battle")
	var md: Meadows = mb.get_node("Meadows")
	md.spawns = false
	Formation.tuning().seek_tags = []  # plain packs of two squads' size, not predators' raised ones
	Formation._seeking.clear()
	var u := mb.player
	u.learned.append(slot(scout, 2))
	u.extra_slots += 4
	u._arrange()
	var near := md.muster(load("res://Formations/dog_pack.tres"))
	var far := md.muster(load("res://Formations/dog_pack.tres"))
	var behind := md.muster(load("res://Formations/dog_pack.tres"))
	near.cell = u.cell + Vector2i(20, 0)
	far.cell = u.cell + Vector2i(30, 5)
	behind.cell = u.cell + Vector2i(-25, 0)
	ok(S.squads_toward(mb, u, u.cell + Vector2i(5, 0)) == [near, far] and S.squads_toward(mb, u, u.cell + Vector2i(-5, 0)) == [behind], "the squads in a direction's cone, nearest first")
	var here := u.cell
	var rank := u.rank(scout)
	var want: int = S.travel_time(S.tiles(here, [near.cell, far.cell] as Array[Vector2i]), u.stat(&"dexterity"), u.mod(&"dexterity"), rank)
	ok(mb.cast_at(u, scout, here + Vector2i(5, 0)), "cast aimed east")
	ok(Departure.of(mb, u) != null and not u.is_inside_tree() and Departure.of(mb, u).turns == want and want >= 1, "it Departs: off the field for %d turns" % want)
	for i in want:  # the first tick is the end of the turn it left on
		Departure.tick(mb, u.faction)
		ok(Departure.of(mb, u) != null, "still away after tick %d" % (i + 1))
	Departure.tick(mb, u.faction)
	var long := Memories.recalled(u, Memories.FORCE, &"long")
	var short := Memories.recalled(u, Memories.FORCE, &"short")
	ok(Departure.of(mb, u) == null and u.is_inside_tree() and u.cell == here, "back where it left, after exactly its travel time")
	ok(long.size() == 2 and short.size() == 2 and long.all(func(f: Dictionary): return f.detail == rank and f.count == 4), "it reports 2 squads (rank 2) in both tiers, at detail rank")
	Formation.tuning().seek_tags = [&"predator"]
	Formation._seeking.clear()
	m.free()
