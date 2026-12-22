class_name Knowledge
extends RefCounted

# What the player knows of each place (a dungeon, an encounter, a scenario), kept in the profile (Save: "knowledge"). Nothing about a place is
# listed by default (the user, 2026-12-10: "there are a lot of things listed statically that shouldn't be listed statically. monsters for each
# encounter should be silhouettes / hidden until discovered. same with drops. units may be able to discover knowledge via other means"):
# per place, four categories - drops, monsters, mechanics, secrets - each holds entries (ordered, by the place's data: Dungeon.entries()), which
# read as silhouettes or "???" until known. An entry is known when it has been found, or when it lies within the category's rank: the first
# `rank` entries are known, whatever found them. Found by meeting a thing, killing it, seeing it drop (watch()), by an investigation or a
# size-up that wins, a trap sprung, and by a consumable adding rank (Item.charts: Brochure, Guide, Atlas; use_chart()).
# A place's key is its Dungeon file's name (Dungeons/<key>.tres) or, outside Gamut's Tower, the scenario's scene file's.

const CATEGORIES: Array[StringName] = [&"drops", &"monsters", &"mechanics", &"secrets"]

# (Its state lives in Game.knowledge, and it names no Dungeon, Battle or Unit class: those scripts name it, and scripts that wait on each
# other to compile fail to load.)


static func reset() -> void:
	Game.knowledge = {}


# Where a battle starting now is: the dungeon just entered (Game.place, taken here), else its scene's own name.
static func place_now(b: Node) -> String:
	var k := Game.place
	Game.place = ""
	if k == "" and b.get_tree() and b.get_tree().current_scene:
		k = b.get_tree().current_scene.scene_file_path.get_file().get_basename()
	return k


# A place's shown name: its Dungeon's, else its key set out as words.
static func place_name(key: String) -> String:
	var d: Resource = dungeon(key)
	return d.name if d else key.replace("_", " ").capitalize()


# The Dungeon file of a place (Dungeons/<key>.tres), or null.
static func dungeon(key: String) -> Resource:
	var path := "res://Dungeons/%s.tres" % key
	return load(path) if key != "" and ResourceLoader.exists(path) else null


static func _cat(place: String, cat: StringName) -> Dictionary:
	var data: Dictionary = Game.knowledge
	if not data.has(place):
		data[place] = {}
	if not data[place].has(cat):
		data[place][cat] = {rank = 0, seen = []}
	return data[place][cat]


static func rank(place: String, cat: StringName) -> int:
	return Game.knowledge.get(place, {}).get(cat, {}).get("rank", 0)


# Whether `entry` (the index-th of its category, -1 if not listed) is known.
static func known(place: String, cat: StringName, entry: String, index := -1) -> bool:
	var c: Dictionary = Game.knowledge.get(place, {}).get(cat, {})
	return (index >= 0 and index < c.get("rank", 0)) or entry in c.get("seen", [])


# Found: true when it was new.
static func learn(place: String, cat: StringName, entry: String) -> bool:
	if place == "" or entry == "" or known(place, cat, entry):
		return false
	_cat(place, cat).seen.append(entry)
	return true


# n more ranks: that many more of the category's entries known, from the first.
static func add_rank(place: String, cat: StringName, n: int) -> void:
	if place != "" and n > 0:
		_cat(place, cat).rank += n


# The first entry of cat not yet known learns itself (a place's data lists them in order): what a clue, not a name, gives. True when there was one.
static func learn_next(place: String, cat: StringName, n := 1) -> bool:
	var d: Resource = dungeon(place)
	var found := false
	for e in (d.entries(cat) if d else []):
		if n <= 0:
			break
		if learn(place, cat, e):
			n -= 1
			found = true
	return found


static func unknown() -> String:
	return KnowledgeTuning.current().unknown


# Which of a place's category are known, in order, and how many entries it lists.
static func revealed(d: Resource, cat: StringName) -> Array[bool]:
	var out: Array[bool] = []
	var key: String = d.key()
	var all: Array[String] = d.entries(cat)
	for i in all.size():
		out.append(known(key, cat, all[i], i))
	return out


# A chart (Item.charts) read at `at` (its own place, else this one): adds its rank to each category it charts. False if it isn't one.
static func use_chart(it: Item, at: String) -> bool:
	if it == null or it.charts.is_empty():
		return false
	var where := it.place if it.place != "" else at
	for cat in it.charts:
		add_rank(where, cat, it.ranked())
	return true


# base (a Brochure, Guide or Atlas file) as a copy of this place's.
static func chart(base: Item, place: String) -> Item:
	var it: Item = base.duplicate()
	it.place = place
	return it


# An enemy's id in a place's list: its scene's file name.
static func id_of(u) -> String:
	return u.scene_file_path.get_file().get_basename()


# --- Finding things in a battle

# Listens to b from here on: what its player's side meets, kills, sees drop, investigates and sets off is learned in `place`.
static func watch(b, place: String) -> void:
	var mine := func(f) -> bool: return b.player != null and Faction.friends(f, b.player.faction)
	var foe := func(u) -> bool: return b.player != null and u.faction != null and not Faction.friends(u.faction, b.player.faction) and not u.faction.neutral
	for f in b.sightings:  # whom the sides made out as the battle drew up
		for t in b.sightings[f]:
			if mine.call(f) and foe.call(t):
				learn(place, &"monsters", id_of(t))
				Bestiary.note(t, &"seen")
	b.met.connect(func(by, u) -> void:
		if mine.call(by) and foe.call(u):
			learn(place, &"monsters", id_of(u))
			Bestiary.note(u, &"seen"))
	b.neutralized.connect(func(u, _by, how: StringName) -> void:
		if how == &"killed" and foe.call(u):
			learn(place, &"monsters", id_of(u))
			Bestiary.note(u, &"beaten"))
	b.dropped.connect(func(_u, it) -> void: learn(place, &"drops", it.name))
	b.investigated.connect(func(by, of, _sk, total: int, against: int, _close: bool) -> void:
		if total >= against and mine.call(by.faction):
			learn(place, &"monsters", id_of(of))
			learn_next(place, &"monsters", KnowledgeTuning.current().investigate_ranks - 1))
	b.inspected.connect(func(by, _at, total: int, against: int) -> void:
		if total >= against and mine.call(by.faction):
			learn_next(place, &"secrets", KnowledgeTuning.current().investigate_ranks))
	b.sprung.connect(func(_c, _by) -> void: learn_next(place, &"mechanics", KnowledgeTuning.current().mechanic_ranks))
	b.phase_changed.connect(func(_was, now) -> void:
		if now == b.Phase.OVER and b.player and b.won(b.player.faction):
			for it in b.winnings(b.player.faction):
				learn(place, &"drops", it.name))


# --- The profile

static func pack() -> Dictionary:
	return Game.knowledge.duplicate(true)


static func unpack(d: Variant) -> void:
	Game.knowledge = {}
	if not d is Dictionary:
		return
	for place in d:
		if not d[place] is Dictionary:
			continue
		for cat in d[place]:
			var c: Variant = d[place][cat]
			if StringName(cat) in CATEGORIES and c is Dictionary:
				var got := _cat(str(place), StringName(cat))
				got.rank = maxi(int(c.get("rank", 0)), 0)
				for e in (c.get("seen", []) if c.get("seen") is Array else []):
					got.seen.append(str(e))
