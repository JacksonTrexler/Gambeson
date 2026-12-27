extends Test

# Forge keys and the Fibrous Tonic (w96-keys, docs/plans/w96-keys.md; forges.md 6.2, R32-R38, R52-R55). One test a seam: a key opens its own forge's
# expanded options in a release build (Expanded.debug injected off), and never used up; the Tonic puts `beard` on one unit and is used up; keys sit in
# no loot table (D4), the Tonic in humanoid ones.

const FORGES := {&"soulkey": &"soulforge", &"skillkey": &"skillforge", &"worldkey": &"worldforge", &"journeykey": &"journeyforge", &"allkey": &"allforge"}

var _debug := Expanded.debug


func key(id: StringName) -> Item:
	return load("res://Items/%s.tres" % id)


# Each forge's key opens that forge and no other (Stashkey none); the keys are legendary Key Items, never worn, never used up: they survive a use
# attempt and every query, and a debug build opens all with no key.
func test_keys_open() -> void:
	Expanded.debug = false
	Game.stash.clear()
	for f in FORGES.values():
		ok(not Expanded.open(f), "release, no key: %s shut" % f)
	for id in FORGES:
		var k := key(id)
		ok(k.slot == "key" and k.rarity == "legendary" and &"key" in k.tags and FORGES[id] in k.tags, "%s: a legendary Key Item tagged with its forge" % id)
		Game.stash.assign([k])
		for f in FORGES.values():
			ok(Expanded.open(f) == (f == FORGES[id]), "release, %s held: %s %s" % [id, f, "open" if f == FORGES[id] else "shut"])
	Game.stash.assign([key(&"stashkey")])
	ok(FORGES.values().all(func(f: StringName) -> bool: return not Expanded.open(f)) and &"stash" in key(&"stashkey").tags, "the Stashkey opens no forge")
	Game.stash.assign([key(&"allkey"), key(&"soulkey")])
	ok(Expanded.open(&"soulforge") and Expanded.open(&"allforge") and not Expanded.open(&"worldforge"), "two keys open two forges")
	stage(lancin, {v(1): Vector2i(1, 2), v(3): Vector2i(8, 2)})
	var k: Item = Game.stash[1]
	ok(not v(1).can_wear(k) and not b.use_item(v(1), k) and k in Game.stash and Game.stash.size() == 2 and Expanded.owns(&"soulforge"), "a key can't be worn or used, and stays in the stash")
	Expanded.debug = true
	Game.stash.clear()
	ok(FORGES.values().all(func(f: StringName) -> bool: return Expanded.open(f)), "debug build: every forge open without a key")
	Expanded.debug = _debug


# The Tonic puts the Bearded property (tag `beard`) on the one unit it is used on, and is used up; a second use does nothing; the scene's shared
# bio, and so a unit of the same scene, is left alone; a bio target (a roster entry) takes it too.
func test_tonic() -> void:
	var tonic := key(&"fibrous_tonic")
	ok(tonic.slot == "consumable" and tonic.rarity == "uncommon" and tonic.instils != null and &"beard" in tonic.instils.tags, "an uncommon consumable instilling a beard")
	stage(lancin, {v(1): Vector2i(1, 2), v(2): Vector2i(2, 2), v(3): Vector2i(8, 2)})
	var shared := Bio.new()  # a scene's bio is one resource shared by its units
	v(1).bio = shared
	v(2).bio = shared
	ok(not v(1).has_tag(&"beard") and not v(2).has_tag(&"beard"), "no beard to begin with")
	Game.stash.assign([tonic])
	ok(tonic.between_battles() and not b.use_item(v(1), tonic) and tonic in Game.stash and not v(1).has_tag(&"beard"), "in a battle the tonic is refused (it is for between battles), kept in the stash")
	ok(tonic.instil(v(1)) and v(1).has_tag(&"beard") and tonic not in Game.stash, "used on one unit: it has the tag, the tonic is used up")
	ok(not v(2).has_tag(&"beard") and v(2).bio == shared and v(1).bio != shared and tonic.instils not in shared.properties, "the other unit and the shared bio are untouched")
	Game.stash.assign([tonic])
	ok(not tonic.instil(v(1)) and tonic in Game.stash, "a unit that has it is refused, the tonic kept")
	var bio := Bio.new()
	ok(tonic.instil(bio) and tonic.instils in bio.properties and tonic not in Game.stash, "a roster entry's bio takes it too")
	Game.stash.clear()


# Where they drop: no loot table lists a key (D4: not yet), the Tonic is in the humanoid ones.
func test_loot() -> void:
	var tonic := key(&"fibrous_tonic")
	var found := 0
	for f in ResourceLoader.list_directory("res://Loot/"):
		var l: Loot = load("res://Loot/" + f)
		ok(not l.entries().any(func(it: Item) -> bool: return it.slot == "key"), "%s lists no key" % f)
		found += int(tonic in l.entries())
	ok(found >= 3, "the Tonic is in the humanoid tables (%d)" % found)
