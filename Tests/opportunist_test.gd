extends Test

# The Meadows' dogs (F127): packs of 2-6 by difficulty, Demon and Dark, an Opportunistic temper that keeps out of reach and dashes in
# only for a safe kill, bolder as it ages (AI._opportunist()), and grants a Curious persona and trickery that never stack; long-term
# memory (Scripts/Memories.gd): a trick seen through is a lesson that settles on rest, then eases the next check 1 rung.

var dog_scene: PackedScene = load("res://Scenes/meadows_dog.tscn")


func dog(cell: Vector2i) -> Unit:
	return b.bring(dog_scene.instantiate(), nemes, cell)


func test_pack_and_grant() -> void:
	var f: Formation = load("res://Formations/dog_pack.tres")
	Formation.tuning().seek_tags = []  # the dogs are predators (a raised pack); this counts the plain size
	Formation._seeking.clear()
	ok([f.count(0.5), f.count(1.0), f.count(1.5), f.count(3.0)] == [2, 4, 6, 6], "packs of 2 to 6 by difficulty (%d %d %d %d)" % [f.count(0.5), f.count(1.0), f.count(1.5), f.count(3.0)])
	Formation.tuning().seek_tags = [&"predator"]
	Formation._seeking.clear()
	ok((load("res://Scenes/meadows.tscn") as PackedScene).instantiate().get_node("Battle/Meadows").formations.has(f), "the Meadows spawns it")
	var d := dog(Vector2i(6, 3))
	ok(d.has_tag(&"demon") and d.has_tag(&"dark") and d.temper() == &"opportunistic", "a Demon, Dark, Opportunistic")
	ok(d.stat(&"persona") == 1.0 and d.stat(&"trickery") == 1.0 and d.shows_vibe == (["Curious"] as Array[String]), "it grants persona 1 and trickery 1, and it looks Curious")
	d.afflict(effect("persona", 1), 9)
	ok(d.stat(&"persona") == 1.0, "the grant never stacks with the same from elsewhere (%s)" % d.stat(&"persona"))
	d.afflict(effect("persona", 3), 9)
	ok(d.stat(&"persona") == 4.0, "what is on top of it still adds (%s)" % d.stat(&"persona"))


func test_boldness() -> void:
	var d := dog(Vector2i(6, 3))
	ok(Bio.boldness(d.bio, 0) == 0.25 and Bio.boldness(d.bio, 3) > Bio.boldness(d.bio, 1) and Bio.boldness(d.bio, 30) == 1.0, "bolder each turn it lives, to 1")
	d.bio = d.bio.duplicate()
	d.bio.ranks = {&"opportunistic": 3}
	ok(Bio.boldness(d.bio, 2) > 0.25 + 0.2, "a higher rank emboldens faster (%.2f)" % Bio.boldness(d.bio, 2))


# Young, it holds just out of reach of a healthy foe; a foe it would likely kill, with no one near it, it dashes in on; with another beside
# the foe, not yet; as it ages, it fights.
func test_opportunist_turns() -> void:
	var d := dog(Vector2i(9, 3))
	stage(nemes, {d: Vector2i(9, 3), v(1): Vector2i(1, 3)})
	v(1).movement = 3  # a pace of 3: a turn's AP buys 4 3/5 tiles, a reach of 6 as a movement of 5 gave before AP bought every tile (the dog keeps out of it on this small map)
	v(2).movement = 3
	sharp(d)
	soak(v(1), 300)
	var was := v(1).hp
	AI.act(b, d)
	ok(v(1).hp == was and Command.tiles(d.cell, v(1).cell) > 1, "a healthy foe far off: it waits out of reach, striking nothing (%s)" % d.cell)
	d.cell = Vector2i(9, 3)
	stage(nemes, {d: Vector2i(4, 3), v(1): Vector2i(1, 3)})
	AI.act(b, d)
	ok(Command.tiles(d.cell, v(1).cell) > ceili(v(1).walk_range()) + 1, "inside a foe's reach it backs off beyond it (%s)" % d.cell)
	v(1).hp = 1
	stage(nemes, {d: Vector2i(5, 3), v(1): Vector2i(3, 3), v(2): Vector2i(3, 4)})
	AI.act(b, d)
	ok(v(1).hp == 1 and v(1).is_alive(), "another foe beside the likely kill: too risky for a young dog")
	stage(nemes, {d: Vector2i(5, 3), v(1): Vector2i(3, 3), v(2): Vector2i(0, 9)})
	AI.act(b, d)
	ok(not v(1).is_alive(), "a likely kill with no one near: it dashes in and takes it")
	var old := dog(Vector2i(5, 3))
	old.turns_lived = 30
	soak(v(1), 300)
	stage(nemes, {old: Vector2i(5, 3), v(1): Vector2i(3, 3)})
	sharp(old)
	AI.act(b, old)
	ok(v(1).hp < 300, "grown bold it fights as any unit would")


# A trick seen through is only pending until the unit rests; then the same unit, or any with its look, is read 1 rung easier.
func test_memory() -> void:
	var d := dog(Vector2i(6, 3))
	stage(lancin, {v(1): Vector2i(5, 3), d: Vector2i(6, 3)})
	ok(not Memories.familiar(v(1), d) and Memories.ease(v(1), d, 3) == 0, "no lesson, no ease")
	Memories.learn(v(1), d)
	ok(v(1).memories.size() == 1 and not Memories.familiar(v(1), d), "a lesson is pending until it rests")
	Memories.settle(v(1))
	var other := dog(Vector2i(7, 3))
	ok(Memories.familiar(v(1), d) and Memories.familiar(v(1), other), "settled: the same trick on another unit is known too")
	ok(Memories.ease(v(1), other, 3) == Difficulty.dc(Memories.tuning().rung_at, 3) - Difficulty.shifted(Memories.tuning().rung_at, 3, 1) and Memories.ease(v(1), other, 3) > 0, "a known trick is a rung easier to see through")
	Memories.learn(v(1), other)
	ok(v(1).memories.size() == 1, "the same lesson isn't stored twice")
	ok(Memories.familiar(v(2), d) == false, "others have learned nothing")
