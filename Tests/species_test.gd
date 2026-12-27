extends Test

# Soulforge's species, body, animation style and facial hair (w97-soul-species, docs/plans/w97-soul-species.md; forges.md 6.1, R44-R51). One test a seam:
# the facial-hair table by species and presentation with its two unlocks (the `beard` tag, the Soulkey); a dwarf's default body and size; a style without
# frames greyed; a pick is an event titled by its atom.

const SOULFORGE := "res://Scenes/Forges/soulforge.tscn"

var _debug := Expanded.debug


func _unit(species: String, tags: Array[StringName] = []) -> Unit:
	var u := Unit.new()
	u.race = load("res://Races/%s.tres" % species)
	u.tags.assign(tags)
	return u


func _look() -> LookBuilder:
	var s: ForgeShell = load(SOULFORGE).instantiate()
	s.back_scene = ""
	s.play_scene = ""
	tree.root.add_child(s)
	await tree.process_frame
	s.current.to_project = false
	s.select(2)
	await tree.process_frame
	return s.current


func _start(bl: Builder, label: String) -> void:
	for i in bl.start.item_count:
		if bl.start.get_item_text(i) == label:
			bl._start_from(i)
			return


# A chip by its row's title and its own word.
func _chip(look: LookBuilder, row: String, word: String) -> Button:
	return look.form.find_child(row, true, false).find_child(word, true, false)


func _locked(look: LookBuilder, row: String, word: String) -> bool:
	var b := _chip(look, row, word)
	return b.disabled and b.get_parent().has_node("Lock")


func test_facial_hair_by_species_and_presentation() -> void:
	Expanded.debug = false
	Game.stash.clear()
	var rows := {"dwarf": [&"free", &"free", &"free"], "human": [&"free", &"locked", &"locked"], "halfling": [&"locked", &"locked", &"locked"],
			"elf": [&"locked", &"locked", &"locked"], "golem": [&"locked", &"locked", &"locked"]}
	for sp: String in rows:
		for i in 3:
			var u := _unit(sp, [[&"masculine", &"femme", &"neutral"][i]] as Array[StringName])
			ok(LookSeam.beard(u) == rows[sp][i], "%s %s: %s" % [sp, u.tags, LookSeam.beard(u)])
			u.free()
	var fd := _unit("dwarf", [&"femme"])
	ok(LookSeam.beard(fd) == &"free" and LookSeam.beard_allowed(fd), "a femme dwarf takes a beard with no unlock")
	var hf := _unit("halfling")
	ok(not LookSeam.beard_allowed(hf), "a halfling can't")
	hf.tags.append(&"beard")
	ok(LookSeam.beard(hf) == &"free" and LookSeam.bearded(hf), "until it has the `beard` tag (the Fibrous Tonic)")
	hf.tags.clear()
	Game.stash.assign([load("res://Items/soulkey.tres")])
	ok(LookSeam.beard(hf) == &"open", "or the Soulkey opens it")
	Game.stash.clear()
	Expanded.debug = true
	ok(LookSeam.beard(hf) == &"open", "or a debug build")
	Expanded.debug = false
	var odd := Race.new()
	odd.name = "Hill Folk"
	odd.beards = "free"
	hf.race = odd
	ok(LookSeam.beard(hf) == &"free", "a species' own `beards` rule wins over the table")
	fd.free()
	hf.free()
	Expanded.debug = _debug


func test_a_dwarf_is_stout_and_medium() -> void:
	var dwarf: Race = load("res://Races/dwarf.tres")
	var human: Race = load("res://Races/human.tres")
	ok(dwarf.name == "Dwarf" and dwarf.size == human.size and dwarf.size == 3, "a dwarf is medium, as a human is")
	ok(LookSeam.default_body(dwarf) == &"stout" and LookSeam.default_body(human) == &"medium" and &"stout" in LookSeam.bodies(), "its default body is stout; a human's follows its size")
	var u := _unit("dwarf")
	ok(LookSeam.body_of(u) == &"stout", "a dwarf unit with no figure is on the stout body")
	u.free()
	ok(load("res://Races/elf.tres").name == "Elf" and LookSeam.default_body(load("res://Races/elf.tres")) == &"medium", "an elf is on the body its size gives")


func test_a_style_without_frames_is_greyed() -> void:
	Expanded.debug = false
	Game.stash.clear()
	var look := await _look()
	_start(look, "Prefab Duelist")
	look = await _look_of(look)
	ok(LookSeam.figure_for(look.item, &"uv", "duelist") != null and LookSeam.figure_for(look.item, &"uv", "nobody") == null, "a UV doll for this art exists when Dolls/uv_duelist.tres does")
	ok(not _chip(look, "Figure", "Prefab doll").disabled and not _chip(look, "Figure", "UV doll").disabled, "prefab (its own) and UV (its sibling) are on offer")
	ok(_locked(look, "Figure", "Pose sheet"), "a pose sheet with no frames for this art is greyed, a lock beside it")
	look.shell.free()
	var other := await _look()
	_start(other, "Demonologist")
	other = await _look_of(other)
	ok(_locked(other, "Figure", "UV doll"), "a unit with no UV sibling can't take the UV doll")
	other.shell.free()
	Expanded.debug = _debug


# The Look tab again after the shell shows a unit started from (a form made again).
func _look_of(look: LookBuilder) -> LookBuilder:
	await tree.process_frame
	look.shell.select(2)
	await tree.process_frame
	return look.shell.current


func test_a_pick_is_an_event_titled_by_its_atom() -> void:
	Expanded.debug = false
	Game.stash.clear()
	var look := await _look()
	_start(look, "Prefab Duelist")
	look = await _look_of(look)
	var shell := look.shell
	var before := look.history.events.size()
	_chip(look, "Species", "Dwarf").pressed.emit()
	await tree.process_frame
	var ev: Array = look.history.events.slice(before)
	ok(ev.size() == 1 and ev[0].t == "Species" and ev[0].v == ["Dwarf"] and ev[0].g.map(func(w: Array) -> String: return w[0]) == ["race", "doll/body"], "Species: Dwarf, with the body it has by default, one event (the species verb) (%s)" % [ev])
	ok(look.item.race.name == "Dwarf" and look.item.doll.body == &"stout" and not look.lead()._keyed(), "the unit is a dwarf on a stout figure, and that default body is not Keyed")
	look = await _look_of(look)
	_chip(look, "Figure", "UV doll").pressed.emit()
	await tree.process_frame
	ev = look.history.events.slice(before + 1)
	ok(ev.size() == 1 and ev[0].t == "Figure" and ev[0].v == ["UV doll"] and look.item.doll is UvDoll and look.item.doll.body == &"stout", "Figure: UV doll, on the body it had")
	look = await _look_of(look)
	ok(LookSeam.style_of(look.item) == &"uv" and _chip(look, "Figure", "UV doll").button_pressed, "the chip shows it")
	_chip(look, "Facial hair", "Short").pressed.emit()
	await tree.process_frame
	ok(look.history.events[-1].t == "Facial hair" and look.history.events[-1].v == ["Short"] and LookSeam.bearded(look.item), "Facial hair: Short (a dwarf, no unlock)")
	for i in 3:
		look.undo()
	ok(look.item.race != load("res://Races/dwarf.tres") and look.item.doll is PrefabDoll and not LookSeam.bearded(look.item), "undo puts the beard, style, body and species back")
	look = await _look_of(look)
	ok(_locked(look, "Facial hair", "Short") == not LookSeam.beard_allowed(look.item), "a unit that can't wear one has the beard chips greyed")
	shell.free()
	Expanded.debug = _debug
