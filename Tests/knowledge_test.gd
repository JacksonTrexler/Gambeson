extends Test

# Knowledge (Scripts/Knowledge.gd): per place, four categories of entries, "???" until found; found by meeting a thing, killing it or seeing it
# drop (a battle's signals), by a won investigation or a trap sprung, and by a chart (Item.charts: Brochure, Guide, Atlas) adding rank; kept in the save.


func test_knowledge() -> void:
	var d: Dungeon = load("res://Dungeons/infernal_meadows.tres")
	var k := d.key()
	var mons := d.entries(&"monsters")
	ok(k == "infernal_meadows" and mons.size() == 2 and Knowledge.revealed(d, &"monsters").all(func(r: bool): return not r) and Knowledge.revealed(d, &"drops").all(func(r: bool): return not r), "a place starts unknown: every entry hidden")
	# what a battle's player side finds
	b.player = v(1)
	Knowledge.watch(b, k)
	Game.knowledge = {}  # (the museum drew up with sides in sight of each other: that was learned too)
	v(3).scene_file_path = "res://Scenes/%s.tscn" % mons[0]
	v(4).scene_file_path = "res://Scenes/%s.tscn" % mons[1]
	b.met.emit(nemes, v(3))
	ok(not Knowledge.known(k, &"monsters", mons[0]), "a foe seen by its own side is no news")
	b.sightings.clear()
	b.sighted(lancin, v(3), v(3).cell)
	ok(Knowledge.known(k, &"monsters", mons[0]) and not Knowledge.known(k, &"monsters", mons[1]), "met: that monster is known, the other is not")
	b.neutralized.emit(v(4), v(1), &"killed")
	ok(Knowledge.known(k, &"monsters", mons[1]), "killed: known")
	b.dropped.emit(v(4), d.rewards[0])
	ok(Knowledge.known(k, &"drops", d.rewards[0].name) and not Knowledge.known(k, &"drops", d.rewards[1].name), "a drop seen: known, the others not")
	b.sprung.emit(Vector2i.ZERO, v(1))
	ok(Array(Knowledge.revealed(d, &"mechanics")) == [true, false, false], "a trap sprung: the first mechanic")
	# charts: one item, any place
	var guide: Item = load("res://Items/exploration_guide.tres")
	var mine := Knowledge.chart(guide, k)
	ok(mine.place == k and mine.title() == "Infernal Meadows Dungeoneering Guide" and guide.place == "", "a chart is a copy with a place: the item itself is any place's")
	Knowledge.use_chart(mine, "")
	ok(Knowledge.use_chart(mine, "") and Array(Knowledge.revealed(d, &"mechanics")) == [true, true, false] and Knowledge.rank(k, &"monsters") == 2, "the Guide adds a rank to monsters and mechanics, each read")
	ok(Knowledge.revealed(d, &"secrets").all(func(r: bool): return not r) and Knowledge.rank(k, &"drops") == 0, "and no other category")
	Knowledge.use_chart(load("res://Items/atlas.tres"), k)  # no place of its own: where it's read
	ok(Knowledge.revealed(d, &"secrets").all(func(r: bool): return r) and Knowledge.revealed(d, &"drops")[0], "the Atlas, all four")
	ok(not Knowledge.use_chart(load("res://Items/health_potion.tres"), k), "a potion is no chart")
	# the profile
	var back := Save.item_in(Save.item_out(mine))
	Knowledge.unpack(JSON.parse_string(JSON.stringify(Knowledge.pack())))
	ok(back.place == k and Knowledge.known(k, &"monsters", mons[0]) and Knowledge.rank(k, &"mechanics") == 3, "kept in the save, a chart with its place")
	Game.knowledge = {}
	# drops: by rarity, chart_chance
	var tune := KnowledgeTuning.current()
	ok(d.chart_drop(tune.chart_chance + 0.01) == null and d.chart_drop(0.0).name == "Brochure" and d.chart_drop(tune.chart_chance - 0.001).name == "Atlas" and d.chart_drop(0.0).place == k, "a win may bring a chart of its own place, the rarer the less often")
