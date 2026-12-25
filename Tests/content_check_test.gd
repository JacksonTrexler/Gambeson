extends Test

# The game's content rules (Scripts/Forge/ContentCheck.gd, docs/plans/forges.md 4.3): every shipped file passes, as
# it passes the Python checks on main, and one in-memory mutation per rule is caught. Util/parity.sh holds the
# two rule sets to each other on real files.


func test_shipped_content_passes() -> void:
	var bad: Array = []
	var n := 0
	for kp: Array in ContentCheck.shipped():
		n += 1
		for p in ContentCheck.problems(kp[0], load(kp[1]), kp[1]):
			bad.append("%s: %s" % [kp[1], p])
	ok(n > 500 and bad.is_empty(), "%d shipped files, no problems (%s)" % [n, bad.slice(0, 5)])


# L8: a behaviour's hooks are what its script adds over the base: Kick's apply, not the base's own act().
func test_hooks_are_the_script_s_own() -> void:
	var h: PackedStringArray = (load("res://Behaviours/kick.gd") as Script).new().hooks()
	ok("apply" in h and "describe" not in h and "act" not in h, "Kick fills apply, not the base's describe or act (%s)" % [h])


func _words(a: Array) -> Array[StringName]:
	var out: Array[StringName] = []
	out.assign(a)
	return out


func _caught(kind: String, res: Variant, word: String, path := "", others: Array = []) -> void:
	var got := ContentCheck.problems(kind, res, path, others).map(func(p: ContentCheck.Problem) -> String: return p.word)
	ok(word in got, "%s mutation caught as \"%s\" (%s)" % [kind, word, got])


func _skill(id: String) -> Skill:
	return (load("res://Skills/%s.tres" % id) as Skill).duplicate(true)


# The first shipped skill p holds for, a deep copy, and its path.
func _first(p: Callable) -> Array:
	for kp: Array in ContentCheck.shipped(["skill"]):
		var s: Skill = load(kp[1])
		if p.call(s):
			return [s.duplicate(true), kp[1]]
	return [null, ""]


func _without(s: Skill, tag: String) -> Skill:
	s.tags = s.tags.filter(func(t: StringName) -> bool: return t != StringName(tag))
	return s


func test_skill_rules() -> void:
	var kick := "res://Skills/kick.tres"
	var s := _skill("kick")
	s.name = "Strike ??"
	_caught("skill", s, "name taken", kick)
	s = _skill("kick")
	s.name = "Mule Kick"
	_caught("skill", s, "name taken", kick, ["Mule Kick ??"])  # a player's skill
	s.name = ""
	_caught("skill", s, "no name", kick)
	s = _skill("kick")
	s.name = "Kick II"
	_caught("skill", s, "rank numeral", kick)
	s.name = "Kick of the six long words"
	_caught("skill", s, "name too long", kick)
	s = _skill("kick")
	s.tags = _words(s.tags + [&"zz_unheard"])
	_caught("skill", s, "unknown tag", kick)
	s = _skill("kick")
	s.tags = _words(s.tags + [&"Kick ??"])
	_caught("skill", s, "tag id is not lower_snake", kick)
	s = _skill("kick")
	var own: Array[Behaviour] = s.behaviours.duplicate()
	own.append(Behaviour.new())  # not a res://Behaviours script
	s.behaviours = own
	_caught("skill", s, "foreign behaviour", kick)
	var r := _first(func(x: Skill) -> bool: return x.behaviours.any(func(b: Behaviour) -> bool: return "react" in b.hooks()))
	_caught("skill", _without(r[0], "reaction"), "needs reaction", r[1])
	r = _first(func(x: Skill) -> bool: return x.tags.has(&"taps"))
	_caught("skill", _without(r[0], "taps"), "needs taps", r[1])
	r = _first(func(x: Skill) -> bool: return x.tags.has(&"execute") and x.behaviours.any(func(b: Behaviour) -> bool: return b.get_script().resource_path.ends_with("/slay.gd")))
	_caught("skill", _without(r[0], "execute"), "needs execute", r[1])
	s = _skill("wildfire")
	s.difficulty = &"zz_impossible"
	_caught("skill", s, "difficulty is not a known word", "res://Skills/wildfire.tres")
	s = _skill("kick")
	s.tags = _words(s.tags + [&"enchanted", &"honed"])
	_caught("skill", s, "enchanted and honed", kick)
	s = _skill("strike")
	s.ap = 0.0
	s.cost = 0
	s.costs = ""
	_caught("skill", s, "no cost", "user://content/skills/free_strike.tres")  # a player's active needs a price
	r = _first(func(x: Skill) -> bool: return x.no_density != "")
	r[0].no_density = ""
	_caught("skill", r[0], "no_density note missing", r[1])
	s = _skill("kick")
	s.no_density = "zz"
	_caught("skill", s, "no_density note not needed", kick)
	s = _skill("kick")
	s.scaling = {&"range": 1.0}  # 1 does nothing
	_caught("skill", s, "scaling or β/d tag with nothing to tune", kick)
	s = _skill("kick")
	s.gist = "Kicks for 3"
	_caught("skill", s, "gist is empty or has a number", kick)
	_caught("skill", _skill("kick"), "no icon", "res://Skills/zz_kick_copy.tres")
	_caught("skill", _skill("kick"), "unreachable", "res://Skills/zz_kick_copy.tres")


func test_behaviour_rules() -> void:
	var sc := GDScript.new()
	sc.source_code = "extends \"res://Scripts/Behaviour.gd\"\n\nfunc helper() -> int:\n\treturn 1\n"
	sc.reload()
	_caught("behaviour", sc, "says nothing")
	_caught("behaviour", sc, "does nothing")
	for hook in ["cast_at(_c: Behaviour.Cast, _cell: Vector2i) -> bool:\n\treturn true", "unchanneled(_b: Battle, _u: Unit) -> void:\n\tpass"]:
		var only := GDScript.new()  # a behaviour with only a cast hook or a channel hook does something
		only.source_code = "extends \"res://Scripts/Behaviour.gd\"\n\nfunc describe(_r: int) -> String:\n\treturn \"x\"\n\nfunc " + hook + "\n"
		only.reload()
		ok("does nothing" not in ContentCheck.problems("behaviour", only, "").map(func(p: ContentCheck.Problem) -> String: return p.word), "only %s: it does something" % hook.get_slice("(", 0))


# A unit scene, edited: the edit gets the unit's own copy of what it changes, then the unit is packed as a scene of its own.
func _unit(id: String, edit: Callable) -> PackedScene:
	var u: Unit = (load("res://Scenes/%s.tscn" % id) as PackedScene).instantiate()
	u.bio = u.bio.duplicate(true)
	edit.call(u)
	u.scene_file_path = ""
	var ps := PackedScene.new()
	ps.pack(u)
	u.free()
	return ps


func test_unit_rules() -> void:
	var id := "distraction"
	_caught("unit", _unit(id, func(u: Unit) -> void: u.bio.behaviour = &"zz_moody"), "unknown behaviour")
	_caught("unit", _unit(id, func(u: Unit) -> void: u.bio.also = _words([&"zz_moody"])), "unknown behaviour")
	_caught("unit", _unit(id, func(u: Unit) -> void: u.bio.appearance = ""), "no appearance")
	_caught("unit", _unit(id, func(u: Unit) -> void: u.bio.spec = &"zz_lazy"), "unknown spec")
	_caught("unit", _unit(id, func(u: Unit) -> void: u.look = null), "no look")
	_caught("unit", _unit(id, func(u: Unit) -> void: u.faction = null), "no faction")
	_caught("unit", _unit(id, func(u: Unit) -> void: u.bio.clout = {Faction.new(): 1}), "clout key is not a faction")
	_caught("unit", _unit(id, func(u: Unit) -> void:
		u.level = 1
		u.extra_slots = 0
		var many: Array[Slot] = u.learned.duplicate()
		for i in 6:
			many.append(slot(load("res://Skills/kick.tres")))
		u.learned = many), "too many skills")


func _item(id: String) -> Item:
	return (load("res://Items/%s.tres" % id) as Item).duplicate(true)


func test_item_rules() -> void:
	var it := _item("gambeson")
	it.slot = "zz_hat"
	_caught("item", it, "slot is not a known slot")
	it = _item("gambeson")
	it.rarity = "zz_unique"
	_caught("item", it, "rarity is not a known rarity")
	it.tags = _words([&"zz_unheard"])
	_caught("item", it, "unknown tag")
	it.tags = _words([&"enchanted", &"honed"])
	_caught("item", it, "enchanted and honed")
	it = _item("gambeson")
	it.temper = &"zz_moody"
	_caught("item", it, "not a book")
	_caught("item", it, "unknown temper")
	it.favours = &"zz_nobody"
	_caught("item", it, "no such god")
	it.study = &"zz_nothing"
	_caught("item", it, "no such tree")
	_caught("item", it, "not consumable")
	it = _item("gambeson")
	it.emblem = &"fire"
	_caught("item", it, "emblem and scope need each other")
	it.emblem = &"zz_glyph"
	it.scope = &"zz_all"
	_caught("item", it, "emblem is not a symbol or colour tag")
	_caught("item", it, "scope is not a known scope")
	it = _item("gambeson")
	var lent: Array[Skill] = [Skill.new()]  # no Skills/ file
	it.skills = lent
	_caught("item", it, "not a skill")
	it = _item("gambeson")
	it.optional = [load("res://Skills/kick.tres")]
	_caught("item", it, "optional skill is not lent")
	it.optional = it.skills.duplicate()
	_caught("item", it, "optional equipment")
	var trait_skill: Skill = _first(func(x: Skill) -> bool: return x.tags.has(&"trait"))[0]
	var with_trait: Array[Skill] = it.skills.duplicate()
	with_trait.append(trait_skill)
	it.skills = with_trait
	it.optional = [trait_skill]
	_caught("item", it, "optional trait")
	it = _item("gambeson")
	it.skills = []
	_caught("item", it, "no equipment")
	it = _item("gambeson")
	it.picks = &"zz_tricky"
	_caught("item", it, "difficulty is not a known word")
	_caught("item", _item("gambeson"), "no icon", "res://Items/zz_none.tres")


func test_terrain_effect_property_rules() -> void:
	var t := (load("res://Terrain/grass.tres") as Terrain).duplicate(true)
	var art := PlaceholderTexture2D.new()
	art.set_path_cache("res://Tiles/zz_none.png")  # named as a file that is not there, as a broken look loads
	t.look = art
	_caught("terrain", t, "look file not found")
	t.tags = _words([&"zz_uncoloured"])
	_caught("terrain", t, "tag has no colour")
	var e := (load("res://Effects/blinded.tres") as Effect).duplicate(true)
	e.stat = "zz_luckier"
	_caught("effect", e, "stat is not an Effect stat")
	e.stat = "luck"
	e.bears = _words([&"Blind ??"])
	_caught("effect", e, "tag id is not lower_snake")
	var p := Property.new()
	_caught("property", p, "does nothing")
	p.effects = [e.duplicate()]
	p.effects[0].stat = "zz_luckier"
	_caught("property", p, "stat is not an Effect stat")


func test_missing_file() -> void:
	_caught("item", null, "won't load")


# The known tags a source run uses are computed live from the scripts' text; skill.py's grep is the other copy. They must agree on this tree.
func test_known_tags_live_equal_python() -> void:
	var out := []
	var code := OS.execute("python3", ["-c", "import sys,json; sys.path.insert(0, sys.argv[1]); import skill; print(skill.known_json(), end='')", ProjectSettings.globalize_path("res://Util")], out)
	if code != 0:
		ok(true, "python3 is not here (exit %d): parity is run by Util/parity.sh" % code)
		return
	var py: Dictionary = JSON.parse_string(out[0])
	var live := ContentCheck._live_known()
	var same := true
	for k in ["skills", "scripts"]:
		var a := Array(live[k].keys())
		a.sort()
		var b: Array = py[k]
		same = same and a == b
	ok(same and live.skills.size() > 300, "the live grep and skill.py known-tags list the same words (%d)" % live.skills.size())
