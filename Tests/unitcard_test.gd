extends Test

# The unit card (w98-unitcard, docs/plans/w98-unitcard.md): one UnitCard.info_for(unit, viewer, battle, command) and one card scene. The HUD shows what it
# says, through its viewer's eyes; Soulforge's Unit tab shows the same card for the unit in hand, with no battle. One test a seam.

const SOULFORGE := "res://Scenes/Forges/soulforge.tscn"


# The HUD's card is info_for with its own eyes: a friend, and a foe it makes out less of, read the same either way; and what the card draws is that.
func test_the_hud_card_is_info_for_through_its_eyes() -> void:
	stage(lancin, {v(1): Vector2i(1, 2), v(2): Vector2i(2, 2), v(3): Vector2i(5, 2)})
	v(2).hp = 5
	v(3).hp = 7
	var h := await hud(v(1))
	for u: Unit in [v(1), v(2), v(3)]:
		var want := UnitCard.info_for(u, h.eyes(), b, h.command)
		ok(h._info(u) == want, "%s: the HUD's card is info_for through its eyes (%s)" % [u.name, want.get("name")])
		ok(want.get("name", "") != "" and not want.get("rows", []).is_empty(), "%s: a name and rows" % u.name)
	ok(h._info(v(3)) != h._info(v(2)), "a foe reads differently from a friend")
	h.select(v(2))
	h._refresh()
	await tree.process_frame
	var info := UnitCard.info_for(v(2), h.eyes(), b, h.command)
	ok(h.card.title.text == info.name and h.card.rows.get_child_count() >= info.rows.size(), "the card draws it: %s with %d rows" % [h.card.title.text, h.card.rows.get_child_count()])
	h.free()


func _card_of(bl: Builder) -> UnitCard:
	for c in bl.preview.get_children():
		if c is UnitCard and not c.is_queued_for_deletion():
			return c
	return null


# Soulforge's preview holds the HUD's own card for the unit in hand, no battle, and follows its edits.
func test_soulforge_shows_the_real_card() -> void:
	var s: ForgeShell = load(SOULFORGE).instantiate()
	s.back_scene = ""
	s.play_scene = ""
	tree.root.add_child(s)
	await tree.process_frame
	var unit: UnitBuilder = s.current
	unit.name_box.text_changed.emit("Hob Warden")
	unit.form.fields[&"role"].write(load("res://Roles/fighter.tres"))
	await tree.process_frame
	var card: UnitCard = _card_of(unit)
	ok(card != null and card.scene_file_path == "res://Scenes/UI/unit_card.tscn", "the preview holds the card's scene")
	var want := UnitCard.info_for(unit.item)
	ok(card != null and card.title.text == want.name and "Hob Warden" in card.title.text, "named as the card names the unit: %s" % [card.title.text if card else "none"])
	ok(card != null and card.rows.get_child_count() >= want.rows.size() and want.rows.any(func(r: Array) -> bool: return r[0] == "HP"), "with its rows (HP among them)")
	unit.form.fields[&"max_hp"].write(33)
	await tree.process_frame
	var now: UnitCard = _card_of(unit)
	ok(now != null and UnitCard.info_for(unit.item).rows.any(func(r: Array) -> bool: return r[0] == "HP" and r[1] == 33 and r[2] == 33), "and follows an edit, fielded at full (HP 33/33)")
	s.free()


# The Persona and Look previews hold the same card scene as the Unit tab (no head drawing of their own), and it follows a field change.
func test_persona_and_look_previews_mount_the_card() -> void:
	var s: ForgeShell = load(SOULFORGE).instantiate()
	s.back_scene = ""
	s.play_scene = ""
	tree.root.add_child(s)
	await tree.process_frame
	s.select(1)
	await tree.process_frame
	var persona: UnitBuilder = s.current
	persona._give()
	persona.name_box.text_changed.emit("Orla Vane")
	await tree.process_frame
	var card := _card_of(persona)
	ok(card != null and "Orla Vane" in card.title.text, "Persona: the card, named for the unit (%s)" % [card.title.text if card else "none"])
	s.select(2)
	await tree.process_frame
	var look: UnitBuilder = s.current
	look.name_box.text_changed.emit("Orla Vane II")
	await tree.process_frame
	card = _card_of(look)
	ok(card != null and "Orla Vane II" in card.title.text, "Look: the card, and it follows the name (%s)" % [card.title.text if card else "none"])
	s.free()
