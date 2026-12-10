extends Test

# The Librarium (Scenes/librarium.tscn, Librarium.gd, Tuning/librarium.tres): a seeded maze of shelves with atriums cut out of it, set pieces
# and guards in the atriums, a Golem Exhibit of statues; every atrium (and the exit) reachable on foot, whatever the seed.


func library(seed: int) -> Node:
	Game.starter = {faction = lancin, role = load("res://Roles/fighter.tres"), name = "Brick"}
	var m: Node = load("res://Scenes/librarium.tscn").instantiate()
	m.get_node("Battle/Librarium").seed = seed
	tree.root.add_child(m)
	await tree.process_frame
	return m


func test_maze() -> void:
	for seed in [1, 2, 3, 4, 5, 6]:
		var m: Node = await library(seed)
		var mb: Battle = m.get_node("Battle")
		var lib: Librarium = mb.get_node("Librarium")
		ok(lib.atria.size() >= 3 and lib.exhibit.size != Vector2i.ZERO, "seed %d: atriums and the exhibit hall found room" % seed)
		ok(lib.connected(), "seed %d: every atrium, the exhibit and the exit reachable on foot from the landing, set pieces and all" % seed)
		ok(mb.player.cell == lib.landing and lib.walkable(lib.exit), "seed %d: the party lands in the first atrium, the exit stands on floor" % seed)
		if seed == 1:
			ok(mb.terrain(lib.landing + Vector2i(0, 0)).name == "Stone" and &"shelf" in mb.terrain(Vector2i.ZERO).tags, "stone underfoot, shelves between")
			var kinds := {}
			for u in lib.made:
				kinds[u.has_tag(&"statue")] = true
			ok(kinds.has(true) and lib.made.any(func(u: Unit) -> bool: return u.has_tag(&"golem")), "golems and statues of them keep the place")
			var inside := lib.made.filter(func(u: Unit) -> bool: return lib.exhibit.has_point(u.cell))
			ok(inside.filter(func(u: Unit) -> bool: return u.has_tag(&"statue")).size() >= 4 and inside.any(func(u: Unit) -> bool: return u.has_tag(&"golem")), "the Golem Exhibit: a hall of statues with a golem or two among them")
			var books := lib.made.filter(func(u: Unit) -> bool: return u.has_tag(&"stacking"))
			ok(books.size() >= 2 and books.any(func(u: Unit) -> bool: return mb.stack_at(u.cell).size() > 1) and books.all(func(u: Unit) -> bool: return u.slots.size() > 1 and u.loot == lib.tuning.stack_loot), "battlestacks ride one another in the atriums, each with a skill or two besides Strike, on the thin drop pool")
			ok(mb.locales.any(func(l: Locale) -> bool: return &"atrium" in l.tags), "an atrium took a set piece through SetPieces")
		m.free()


func test_rung() -> void:
	var t := LibrariumTuning.current()
	ok(t.rung(0.5) == 0 and t.rung(1.0) == 1 and t.rung(1.5) == 2 and t.rung(9.0) == t.golems.size() - 2, "the floor's difficulty picks the golem rung, one kept above it for the exhibit")
