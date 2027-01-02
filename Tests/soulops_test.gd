extends Test

# Soulforge's verbs (SoulOps over Ops, docs/plans/soulforge-2.md 2.1; docs/plans/ws1-soulops.md). One test a seam: words said (god build's path)
# and the same picks pressed in the forge make the same unit; the verbs' gates hold for words as for chips, a recipe's `say` included; one verb
# is one undo step whatever it writes.

const SOULFORGE := "res://Scenes/Forges/soulforge.tscn"
const WORDS := ["class cleric", "species dwarf", "figure folk battle-cleric", "style class", "build arms 1", "tint robe crimson", "beard short"]

var _debug := Expanded.debug


func _chip(look: UnitBuilder, row: String, word: String) -> Button:
	var r := look.form.find_child(row, true, false)
	return r.find_child(word, true, false) if r else null


func _press(s: ForgeShell, row: String, word: String) -> void:
	s.select(2)
	await tree.process_frame
	var b := _chip(s.current, row, word)
	ok(b != null and not b.disabled, "the %s chip %s is there and open" % [row, word])
	if b:
		b.pressed.emit()
	await tree.process_frame


# The unit as a scene's text, its hidden id and the ids a save makes up aside.
func _text(u: Unit, file: String) -> String:
	var p := PackedScene.new()
	p.pack(u)
	ResourceSaver.save(p, file)
	var t := FileAccess.get_file_as_string(file)
	DirAccess.remove_absolute(file)
	var ids := RegEx.create_from_string("(uid|unique_id|id)=(\"[^\"]*\"|\\d+)|(Ext|Sub)Resource\\(\"[^\"]*\"\\)")
	return ids.sub("\n".join(Array(t.split("\n")).filter(func(l: String) -> bool: return not l.contains("gid"))), "", true)


func test_words_and_the_look_tab_make_the_same_unit() -> void:
	Expanded.debug = false
	Game.stash.clear()
	var said := UnitBuilder.new()
	ok(said.rebuild(JSON.stringify({kind = "unit", say = WORDS})) and said.refused.is_empty(), "a words recipe replays with nothing refused (%s)" % [said.refused])
	var s: ForgeShell = load(SOULFORGE).instantiate()
	s.back_scene = ""
	s.play_scene = ""
	tree.root.add_child(s)
	await tree.process_frame
	var unit: UnitBuilder = s.current
	unit.form.fields[&"role"].write(load("res://Roles/cleric.tres"))  # (the Class row: the class verb)
	ok(unit.history.events[-1].get("verb") == &"class", "the Class row says the class verb")
	await _press(s, "Species", "Dwarf")
	await _press(s, "Figure", "Folk")
	await _press(s, "Preset", "battle cleric ??")
	await _press(s, "Style", "From class (Cleric)")
	s.select(2)
	await tree.process_frame
	(s.current.form.find_child("arms", true, false).get_child(1) as SpinBox).value = 1
	await tree.process_frame
	await _press(s, "Robe", "Crimson")
	await _press(s, "Facial hair", "Short")
	var u: Unit = unit.item
	ok(ForgeLog.same_state(said.item, u), "the same unit, said or pressed")
	ok(_text(said.item, "user://soulops_a.tscn") == _text(u, "user://soulops_b.tscn"), "and the same scene text")
	ok(u.doll is UvDoll and u.doll.species == &"dwarf" and u.doll.body == &"stout" and u.doll.garb["robe"]["color"] == "crimson" and u.doll.beard_spec.get("length") == "short", "a stout dwarf cleric figure in a crimson robe with a short beard")
	said.item.free()
	said.free()
	s.free()
	Expanded.debug = _debug


func test_gates_hold_for_words() -> void:
	Expanded.debug = false
	Game.stash.clear()
	var u := Unit.new()
	u.race = load("res://Races/human.tres")
	var ops := SoulOps.new(u, ForgeLog.new())
	var r := ops.say("species halfling")
	ok(not r.ok and r.why == &"locked" and u.race.name == "Human" and ops.log.events.is_empty(), "a halfling is locked in a release build, nothing recorded")
	var text := JSON.stringify({kind = "unit", events = [{t = "Species", say = "species halfling", p = "race", a = ForgeLog.encode(load("res://Races/halfling.tres")), v = ["Halfling"]}]})
	ForgeLog.apply_recipe(u, text, SoulOps.new(u))
	ok(u.race.name == "Human", "a recipe's `say` meets the same lock (its path's value is not written past it)")
	r = ops.say("species dwarff")
	ok(r.why == &"bad_word" and "dwarf" in r.near, "a word that names nothing is refused with the nearest (%s)" % [r.near])
	r = ops.say("species qqzx")
	ok(r.why == &"bad_word" and not r.near.is_empty() and r.near.size() <= Ops.NEAR_MAX, "nothing near: some allowed words anyway (%s)" % [r.near])
	Game.stash.assign([load("res://Items/soulkey.tres")])
	ok(ops.say("species halfling").ok and u.race.name == "Halfling", "the Soulkey opens it")
	Game.stash.clear()
	u.race = load("res://Races/human.tres")
	u.tags.assign([&"femme"])
	ok(ops.say("beard short").why == &"locked" and not u.has_tag(&"beard"), "a femme human's beard is locked")
	u.race = load("res://Races/dwarf.tres")
	ok(ops.say("beard short").ok and u.has_tag(&"beard"), "a femme dwarf's is free")
	u.race = load("res://Races/human.tres")
	ok(ops.say("tag beard").why == &"locked" and ops.say("tag -beard").why == &"locked" and u.has_tag(&"beard"), "a typed tag can neither add nor drop the table's `beard`")
	ok(ops.say("tag marked").ok and u.has_tag(&"marked") and ops.say("tag -marked").ok and not u.has_tag(&"marked"), "other tags are typed freely")
	u.tags.erase(&"beard")
	ok(SoulOpsUnit.lines(ops, &"tag", [&"femme", &"beard", &"x"]) == [[&"tag", ["beard"]], [&"tag", ["x"]]] and ops.say("tag beard").why == &"locked" and not u.has_tag(&"beard"), "the Unit tab's tag row goes through it")
	u.free()
	Expanded.debug = _debug


func test_one_verb_is_one_undo_step() -> void:
	Expanded.debug = true
	var u := Unit.new()
	var log := ForgeLog.new()
	var ops := SoulOps.new(u, log)
	ops.say("figure folk")
	var n := log.events.size()
	ok(ops.say("species dwarf").events.size() == 1 and log.events.size() == n + 1, "species dwarf is one event")
	ok(u.race.name == "Dwarf" and u.doll.species == &"dwarf" and u.doll.body == &"stout", "race, the figure's species and body")
	log.undo(u)
	ok(u.race == null and u.doll.species == &"" and u.doll.body == &"medium", "one undo puts all three back")
	log.redo(u)
	var line: Dictionary = JSON.parse_string(log.recipe_text("unit")).events[-1]
	ok(line.get("say") == "species dwarf", "its recipe line is the words (%s)" % [line])
	u.free()
	Expanded.debug = _debug


# --- ws2-unitverbs (SoulOps_unit.gd): a unit's skills, stats, temper and persona, by words or in the Unit and Persona forms.

const WORDS_UNIT := ["name Hob", "class cleric", "learn strike", "learn heal 2", "learn kick", "temper brave", "adjective beautiful", "adjective horrific",
		"property aquatic", "clout nemes 1", "appearance warden", "grudge astral", "fancy bard", "look bellows", "vibe smouldering", "aura -1"]


func test_unit_words_and_the_unit_and_persona_forms_make_the_same_unit() -> void:
	Expanded.debug = false
	Game.stash.clear()
	var said := UnitBuilder.new()
	ok(said.rebuild(JSON.stringify({kind = "unit", say = WORDS_UNIT})) and said.refused.is_empty(), "a words recipe for a full unit replays with nothing refused (%s)" % [said.refused])
	var s: ForgeShell = load(SOULFORGE).instantiate()
	s.back_scene = ""
	s.play_scene = ""
	tree.root.add_child(s)
	await tree.process_frame
	var unit: UnitBuilder = s.current
	unit.item.nick = "Hob"  # (the name verb's, as the box would set it)
	unit.form.snapshot()
	unit.form.fields[&"role"].write(load("res://Roles/cleric.tres"))
	var slots: Array[Slot] = []
	for w: Array in [["strike", 1], ["heal", 2], ["kick", 1]]:
		var sl := Slot.new()
		sl.skill = load("res://Skills/%s.tres" % w[0])
		sl.rank = w[1]
		slots.append(sl)
	unit.form.fields[&"learned"].write(slots)
	ok(unit.history.events[-1].get("verb") == &"learn" and unit.history.events.filter(func(e: Dictionary) -> bool: return e.get("verb") == &"learn").size() == 3, "the Skills row says the learn verb, a line a skill")
	s.select(1)
	await tree.process_frame
	var persona: UnitBuilder = s.current
	persona._give()
	persona.form.fields[&"behaviour"].write(&"brave")
	persona.form.fields[&"appearance"].write("Warden")
	persona.form.fields[&"grudges"].write(Array(["astral"], TYPE_STRING, &"", null))
	persona.form.fields[&"fancies"].write(Array(["bard"], TYPE_STRING, &"", null))
	ok(persona.history.events.slice(-2).map(func(e: Dictionary) -> Variant: return e.get("verb")) == [&"grudge", &"fancy"], "the Persona tab's grudges and fancies rows say their verbs too")
	persona.form.fields[&"adjectives"].write(Array(["Beautiful", "Horrific"], TYPE_STRING, &"", null))
	var props: Array[Property] = [load("res://Properties/aquatic.tres")]
	persona.form.fields[&"properties"].write(props)
	var clout: Dictionary[Faction, int] = {load("res://Factions/nemes.tres"): 1}
	persona.form.fields[&"clout"].write(clout)
	s.select(2)
	await tree.process_frame
	var lk: UnitBuilder = s.current
	var before := lk.history.events.size()
	lk.form.fields[&"look"].write(load("res://Units/Bellows.png"))
	lk.form.fields[&"vibe"].write("Smouldering")
	lk.form.fields[&"aura"].write(-1)
	var verbs := lk.history.events.slice(before).map(func(e: Dictionary) -> Variant: return e.get("verb"))
	ok(verbs == [&"look", &"vibe", &"aura"], "the Look tab's sprite, vibe and aura rows each say their verb, one event a change (%s)" % [verbs])
	var u: Unit = unit.item
	ok(ForgeLog.same_state(said.item, u), "the same unit, said or made in the forms")
	said.item.name = u.name
	ok(_text(said.item, "user://soulops_c.tscn") == _text(u, "user://soulops_d.tscn"), "and the same scene text")
	ok(u.bio.also.is_empty() and u.bio.adjectives == ["Beautiful", "Horrific"] and u.learned[1].rank == 2 and u.bio.clout.size() == 1, "a class, three skills (one at rank II), a temper, two adjectives, a property, a clout")
	ok(said.problems().is_empty() and ContentCheck.problems("unit", _pack(said.item), "user://x.tscn").is_empty(), "ContentCheck passes on it (%s)" % [said.check()])
	# list verbs take away, and name nothing they don't know
	var ops := SoulOps.new(u, unit.history)
	ok(ops.say("adjective -horrific").ok and u.bio.adjectives == ["Beautiful"] and ops.say("forget strike").ok and u.learned.size() == 2, "a leading - and forget take away")
	var r := ops.say("learn stirke")
	ok(r.why == &"bad_word" and "strike" in r.near, "a skill that is none is refused with the nearest (%s)" % [r.near])
	ok(ops.say("adjective -rotting").why == &"bad_word" and ops.say("temper brav").why == &"bad_word", "so is a word not held, a temper that is none")
	# expanded verbs wait for the key and Key what they change
	var lock := SoulOps.new(u, ForgeLog.new())
	ok(lock.say("stat str 9").why == &"locked" and lock.say("level 5").why == &"locked" and lock.say("hp 30").why == &"locked" and u.strength == 5, "stat, level and hp are locked in a release build")
	ok(lock.say("learn acceptance 9").why == &"locked" and lock.say("learn acceptance 1").ok, "a rank past the skill's cap too")
	Game.stash.assign([load("res://Items/soulkey.tres")])
	var keyed := UnitBuilder.new()
	ok(keyed.rebuild(JSON.stringify({kind = "unit", say = ["stat str 9", "level 3", "hp 30"]})) and keyed.refused.is_empty() and keyed.item.strength == 9 and keyed.item.level == 3 and keyed.item.max_hp == 30, "the Soulkey opens them")
	ok(keyed._keyed() and Content.is_keyed(keyed.item), "and what they changed is Keyed")
	Game.stash.clear()
	for b in [said, keyed]:
		b.item.free()
		b.free()
	s.free()
	Expanded.debug = _debug


func _pack(u: Unit) -> PackedScene:
	var p := PackedScene.new()
	p.pack(u)
	return p


# ws2-dress (docs/plans/ws2-dress.md): wear, hair and garb said as words, and the same picks pressed in the Look tab's dresser (its cells, a
# garment's pick and hex, each through its `apply`), make the same unit; the dressed unit's saved figure comes back the same; `hold` is
# refused cleanly while the game has no FolkItems (PR 18), and takes any item in either hand once it has.
func test_dress_words_and_the_dresser_make_the_same_unit() -> void:
	Expanded.debug = false
	Game.stash.clear()
	var probe := Unit.new()
	var po := SoulOps.new(probe)
	po.say("figure folk")
	var piece := po.words_for(&"wear", 1, ["boots"])[1]  # a piece the folk rig offers (the catalogue's, not a list kept here)
	probe.free()
	var rows := [["wear boots " + piece, "boots"], ["hair curly ember", ""], ["garb robe cleric-white", "robe"], ["garb robe cleric-white sleeves long", "robe"],
		["garb robe cleric-white color #3a7bd5", "robe"], ["garb hat mitre-white-gold", "hat"], ["hair wild", "hair"]]
	var words := ["class cleric", "species dwarf", "figure folk"] + rows.map(func(r: Array) -> String: return r[0])
	var said := UnitBuilder.new()
	ok(said.rebuild(JSON.stringify({kind = "unit", say = words})) and said.refused.is_empty(), "a dress recipe replays with nothing refused (%s)" % [said.refused])
	var s: ForgeShell = load(SOULFORGE).instantiate()
	s.back_scene = ""
	s.play_scene = ""
	tree.root.add_child(s)
	await tree.process_frame
	var unit: UnitBuilder = s.current
	unit.form.fields[&"role"].write(load("res://Roles/cleric.tres"))
	await _press(s, "Species", "Dwarf")
	await _press(s, "Figure", "Folk")
	for r: Array in rows:
		var line: String = r[0]
		var w := line.split(" ")
		if line == "hair curly ember":  # (a ramp with the style is words only: the dresser says the style, the Colours row the ramp)
			s.select(2)
			await tree.process_frame
			var dr: SoulDresser = s.current.form.find_child("Dresser", true, false)
			ok(dr.apply.call(&"hair", ["curly", "ember"]), "the dresser's apply says hair curly ember")
			await tree.process_frame
			continue
		s.select(2)
		await tree.process_frame
		var d: SoulDresser = s.current.form.find_child("Dresser", true, false)
		ok(d != null, "the Look tab mounts the dresser")
		if d == null:
			break
		d.show_slot(r[1] if r[1] != "" else w[1])
		if w.size() > 3:  # a garment's choice (an option) or colour (its hex box)
			var key: String = w[3]
			var o: OptionButton = d.picks.find_child(key, true, false) as OptionButton
			if o:
				for i in o.item_count:
					if str(o.get_item_metadata(i)) == w[4]:
						o.select(i)
						o.item_selected.emit(i)
			else:
				var row := d.picks.find_child("Color", true, false)
				ok(row != null, "the robe's colour row is there")
				if row:
					(row.get_node("Hex") as LineEdit).text_submitted.emit(w[4])
		else:
			var b: Button = null
			for c: Node in d.grid.get_children():
				if c.get_meta(&"say", "") == line:
					b = c
			ok(b != null and not b.disabled, "the dresser offers %s" % line)
			if b:
				b.pressed.emit()
		await tree.process_frame
	var u: Unit = unit.item
	ok(ForgeLog.same_state(said.item, u), "the same unit, said or dressed")
	ok(_text(said.item, "user://soulops_c.tscn") == _text(u, "user://soulops_d.tscn"), "and the same scene text")
	var dl := u.doll as UvDoll
	ok(dl.garb.get("robe", {}).get("sleeves") == "long" and dl.garb["robe"].get("color") == "#3a7bd5" and dl.garb.get("hat", {}).get("id") == "mitre-white-gold" and dl.hair_spec.get("style") == "wild", "a long-sleeved blue cleric robe, a mitre, wild hair")
	var fig: Dictionary = u.to_dict().get("figure", {})
	var back := UvDoll.from_dict(fig)
	ok(back != null and back.to_dict() == fig and back.spec() == dl.spec(), "its saved figure comes back the same")
	# hold: refused cleanly without FolkItems (PR 18), any item in either hand with it
	var ho := SoulOps.new(u, ForgeLog.new())
	if SoulOps.folk_items() == null:
		var r := ho.say("hold main staff")
		ok(not r.ok and r.why == &"no_room" and ho.log.events.is_empty() and ho.words_for(&"hold", 0).is_empty(), "hold is refused no_room before FolkItems, nothing recorded")
	else:
		Expanded.debug = true
		ok(ho.say("species halfling").ok and ho.say("hold main staff").ok, "a halfling holds a staff")
		ok(ho.say("species orc").ok and ho.say("hold off holy_symbol").ok, "an orc holds a holy symbol in the off hand")
		ok(ho.say("hold off claymore").why == &"no_room", "a two-hander (the claymore) won't go in the off hand")
		ok(ho.say("hold off none").ok and ho.say("hold main claymore").ok and ho.say("hold off holy_symbol").why == &"no_room", "an off-hand item is refused while a two-hander is held (FolkItems.fits, what the Tavern greys)")
		ok(ho.say("hold main none").ok and ho.say("hold main staff").ok and ho.say("hold off holy_symbol").ok and ho.say("hold main claymore").why == &"no_room", "and a two-hander is refused in the main hand beside an off-hand item")
	said.item.free()
	said.free()
	s.free()
	Expanded.debug = _debug
