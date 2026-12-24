extends Test

# Allforge (Scenes/Forges/allforge.tscn; docs/plans/w96-allforge.md): an armor item made of atoms (a slot, a rarity, an effect, a lent skill, an emblem) with parts and
# ramps from the appearance data there is publishes to user://, passes ContentCheck and item.py's rules, is worn by a unit in Try it, and its recipe replays to the same
# item; legendary rarity, a rank past 3 and the key slot are expanded options; the Appearance tab's mount seam; the hub's row. One test a seam.

const FORGE := "res://Scenes/Forges/allforge.tscn"
const TORSO := "res://Assets/parts-sample/duelist-torso-medium-ai.tres"
const SET := "res://Parts/sets/soldier-ai.tres"

var _debug := Expanded.debug
var _source := IconBuilder.source


func _forge() -> ForgeShell:
	var s: ForgeShell = load(FORGE).instantiate()
	s.back_scene = ""
	s.play_scene = ""
	b.get_parent().add_child(s)  # (the test's scene frees it: nothing left on the root, Tests/leaks.txt)
	await tree.process_frame
	return s


func _titles(b: Builder) -> Array:
	return b.history.events.map(func(e: Dictionary) -> String: return e.t)


func _diff(a: Object, b: Object) -> Array:
	var out := []
	for p in Form.properties(a):
		if not ForgeLog.same(ForgeLog.copy(a.get(p.name)), b.get(p.name)):
			out.append(p.name)
	return out


func test_an_armor_item_with_parts_and_ramps_publishes_wears_and_replays() -> void:
	ForgeTuning.current().merge_ms = 0
	Expanded.debug = false
	IconBuilder.source = false  # (a player's run: icons go to the player's folder, never the game's Icons/)
	var forge := await _forge()
	ok(forge.builders.size() == 3 and forge.tabs.get_tab_title(0) == "Item" and forge.tabs.get_tab_title(1) == "Appearance" and forge.tabs.get_tab_title(2) == "Icon", "three tabs: Item, Appearance, Icon")
	var ib: ItemBuilder = forge.current
	ib.name_box.text_changed.emit("Forge Probe Mail")
	ib.set_slot("armor")
	ib.set_rarity("rare")
	ib.set_rank(2)
	ib.add_effect(ItemBuilder._blank_effect())
	var strike: Skill = load("res://Skills/kick.tres")
	ib.lend(strike)
	ib.set_emblem(&"rho_up")
	ok(ib.item.rarity == "rare" and ib.item.rank == 2 and ib.item.effects.size() == 1 and strike in ib.item.skills and ib.item.emblem == &"rho_up" and ib.item.scope == &"insignia", "the atoms are on the item (an emblem takes a scope)")
	var t := _titles(ib)
	ok(t.has("Rarity") and t.has("Rank") and t.has("Effect") and t.has("Lends") and t.has("Emblem") and t.has("Scope"), "each pick is an event titled by its atom (%s)" % [t])
	ok(ib.history.events[t.find("Rarity")].v == ["Rare"], "...its values the words picked")
	# the Appearance tab: a component part, then a ramp on its metal
	forge.select(1)
	var ab: AppearanceBuilder = forge.current
	ok(ab.item == ib.item and ab.history == ib.history, "the tabs edit one item in one history")
	ab.set_part(&"torso", load(TORSO))
	var worn: SpritePart = ab.part_of(&"torso")
	ok(worn != null and worn.slot == &"torso" and worn.resource_path == TORSO, "a part of Parts/ or the samples fills its slot")
	ab.set_ramp("metal", "bronze")
	var baked: SpritePart = ab.part_of(&"torso")
	ok(baked != worn and baked.sidecar.get("from") == TORSO and baked.sidecar.get("ramps") == {"metal": "bronze"}, "a ramp bakes a part of its own that names its source and its ramps (%s)" % [baked.sidecar.get("ramps")])
	ok(baked.image().get_data() != worn.image().get_data(), "...its pixels are the ramp's (PartOps.recolor)")
	ab.set_ramp("metal", "")
	ok(ab.part_of(&"torso") == worn, "no ramp is the part as drawn again")
	ab.set_ramp("metal", "bronze")
	ab.set_armor_set(load(SET))
	ok(ab.item.parts.size() >= 4 and ab.part_of(&"torso") != null and ab.part_of(&"armor") != null, "an armor set fills its slots at once (%d parts)" % ab.item.parts.size())
	t = _titles(ab)
	ok(t.has("Torso") or t.has("Armor set") or t.has("Metal"), "...and the parts picks are events too (%s)" % [t])
	# it passes the rules and publishes
	var bad := ab.problems()
	ok(bad.is_empty(), "nothing bad: %s" % [bad])
	var path := ab.lead().publish()
	ok(path == Content.user_dir(&"item") + "/forge_probe_mail.tres", "published to user://content/items (%s)" % path)
	var saved := Content.find(&"item", "user:forge_probe_mail") as Item
	ok(saved != null and saved.parts.size() == ab.item.parts.size() and saved.rank == 2 and saved.skills.size() == 2, "Content finds it as user:forge_probe_mail with its parts and lend")
	ok(ContentCheck.problems("item", saved, path, []).all(func(p: ContentCheck.Problem) -> bool: return p.level != "bad"), "...and ContentCheck passes the file (%s)" % [ContentCheck.problems("item", saved, path, [])])
	ok(Catalogue.of(&"Item").any(func(e: Catalogue.Entry) -> bool: return e.path == path), "...and the Catalogue lists it")
	ok(not Content.is_keyed(saved), "a rare rank 2 item is not Keyed")
	var icon_file := Content.icon_path(&"item", "user:forge_probe_mail")
	ok(FileAccess.file_exists(icon_file), "publishing writes its icon too (a placeholder, where Content keeps it)")
	forge.jump(ib, &"icon", &"icon")  # ...and the Icon tab's art goes with it, unsaved or not
	var tab: IconBuilder = forge.pages[forge.icon_tab()]
	tab.canvas.image.set_pixel(0, 0, Color.RED)
	ab.lead().publish()
	ok(Image.load_from_file(icon_file).get_pixel(0, 0).is_equal_approx(Color.RED), "publish saves the Icon tab's drawing with the item")
	# Try it: a unit wears it, dressed in its parts
	ab.try_it()
	var packed: PackedScene = Arena.chosen.sides[0].scenes[0]
	var u: Unit = packed.instantiate()
	ok(u.armor != null and u.armor.name == "Forge Probe Mail", "Try it puts a unit wearing it in the arena")
	var shows := DollLook.worn(u).any(func(p: SpritePart) -> bool: return p.slot == &"torso" and p.sidecar.get("ramps") == {"metal": "bronze"})
	ok(shows and DollLook.frames(u).get_animation_names().size() > 0, "...its parts dress the unit's doll (DollLook)")
	u.free()
	# the recipe replays to the same item
	var again: Item = ib.blank()
	ok(ForgeLog.apply_recipe(again, ib.history.recipe_text("item")) and ForgeLog.same_state(again, ib.item), "the recipe replays to the same item (%s)" % [_diff(again, ib.item)])
	ib.history.rewind(ib.item, 0)
	ok(ib.item.parts.is_empty() and ib.item.rank == 1, "rewinding to the start undoes the parts and the atoms")
	Expanded.debug = _debug
	IconBuilder.source = _source
	for f in ["forge_probe_mail"]:
		DirAccess.remove_absolute("%s/items/%s.tres" % [Content.ROOT, f])
		DirAccess.remove_absolute(icon_file)


# Legendary and mythic rarity, a rank past 3 and the key slot are behind the forge's key (the key slot a debug build's alone); one held off the copy's own is Keyed.
func test_expanded_values_gate_and_key() -> void:
	Expanded.debug = false
	var forge := await _forge()
	var ib: ItemBuilder = forge.current
	ib.name_box.text_changed.emit("Keyed Item Probe")
	ib.set_rarity("legendary")
	ib.set_rank(5)
	ok(ib.item.rarity == "common" and ib.item.rank == 1, "legendary and a rank past 3 are refused without the key")
	ib.set_rank(3)
	ib.set_rarity("epic")
	ok(ib.item.rank == 3 and ib.item.rarity == "epic" and ib.chips["rarity:legendary"].disabled and not ib.chips["rarity:epic"].disabled, "the rest are open, the chips of the rest locked")
	ok(not ib.chips.has("slot:key"), "no key slot chip in a release build")
	ib.set_slot("key")
	ok(ib.item.slot == "armor", "...and the slot is refused")
	ib._save()
	ok(not Content.is_keyed(ib.item), "nothing expanded: not Keyed")
	Expanded.debug = true
	ib._make_form()
	ok(not ib.chips["rarity:legendary"].disabled and ib.chips.has("slot:key"), "open in a debug build, the key slot with them")
	ib.set_rarity("legendary")
	ib._save()
	ok(Content.is_keyed(ib.item), "a legendary item is Keyed")
	var copy := await _forge()
	var cb: ItemBuilder = copy.current
	for i in cb.start.item_count:
		if cb.start.get_item_text(i) == "Gambeson":
			cb._start_from(i)
	cb.name_box.text_changed.emit("Gambeson Copy Probe")
	cb.set_rank(5)
	cb._save()
	ok(Content.is_keyed(cb.item), "a rank past 3 is Keyed")
	cb.set_rank(1)
	var fresh := await _forge()
	var fb: ItemBuilder = fresh.current
	for i in fb.start.item_count:
		if fb.start.get_item_text(i) == "Gambeson":
			fb._start_from(i)
	fb.name_box.text_changed.emit("Gambeson Plain Probe")
	fb._save()
	ok(not Content.is_keyed(fb.item), "a copy of a shipped item, nothing moved, is not Keyed")
	Expanded.debug = _debug
	for f in ["keyed_item_probe", "gambeson_copy_probe", "gambeson_plain_probe"]:
		DirAccess.remove_absolute("%s/items/%s.tres" % [Catalogue.DRAFTS, f])
		DirAccess.remove_absolute("%s/items/%s.recipe.json" % [Catalogue.DRAFTS, f])


# The tab's seam for PR 8: a mount puts a panel in the Appearance tab's body, as LookSeam.mounts does the Look tab's; the doll is the existing one.
func test_the_appearance_tab_mounts_and_shows_the_doll() -> void:
	var seen := []
	var mount := func(box: Control, it: Item, _b: AppearanceBuilder) -> void:
		var l := Label.new()
		l.name = &"Mounted"
		box.add_child(l)
		seen.append(it)
	AppearanceBuilder.mounts.append(mount)
	var forge := await _forge()
	forge.select(1)
	var ab: AppearanceBuilder = forge.current
	ok(seen.size() >= 1 and seen[0] == ab.item and ab.form.find_child("Mounted", true, false) != null, "a mount adds its panel to the tab")
	AppearanceBuilder.mounts.erase(mount)
	ab.set_part(&"torso", load(TORSO))
	ab._redraw()
	var doll: TextureRect = ab.preview.find_child("Doll", true, false)
	ok(doll != null and doll.texture != null and (ab.wearer().doll is PrefabDoll), "the preview is the prefab doll wearing it")
	ab.set_part(&"torso", null)
	ok(ab.item.parts.is_empty() and AppearanceBuilder.slots().has(&"torso") and AppearanceBuilder.slots().has(&"armor"), "a slot picked None is bare; the slots are the ones with parts")
	var old := ItemBuilder.preview_doll([load("res://Parts/armor/tunic_cloth-ai.tres")])
	ok(old is Paperdoll and not old is PrefabDoll, "an older part is shown on the older paperdoll")


# The hub lists Allforge by its scene and its kind of draft, and the scene's way back is the hub.
func test_the_hub_row_and_way_back() -> void:
	var row: Dictionary = Crucible.FORGES.filter(func(f: Dictionary) -> bool: return f.id == &"allforge")[0]
	var forge: ForgeShell = load(row.scene).instantiate()
	ok(row.scene == FORGE and row.kinds == ["item"] and forge.back_scene == Crucible.SCENE and forge.forge == &"allforge", "the row points at allforge.tscn, kinds item, back to the hub")
	forge.free()


# An AI-made item, set piece or tile keeps its ` ??` when it is adopted to edit, until its name is edited (CLAUDE.md: ?? marks only an AI's names).
func test_adopting_keeps_an_ais_mark_until_the_name_is_edited() -> void:
	var item := Item.new()
	item.name = "Probe Thing ??"
	var piece := SetPiece.new()
	piece.locale = Locale.new()
	piece.locale.name = "Probe Hut ??"
	var tile := Terrain.new()
	tile.name = "Probe Slate ??"
	for row in [[ItemBuilder.new(), item, "Probe Thing ??"], [SetPieceBuilder.new(), piece, "Probe Hut ??"], [TerrainBuilder.new(), tile, "Probe Slate ??"]]:
		var bd: Builder = row[0]
		bd.item = bd.adopt(row[1])
		var shown: String = row[2]
		ok(bd.item_name() == shown, "%s: adopting keeps the ?? (%s)" % [bd.kind(), bd.item_name()])
		bd.set_item_name(shown.trim_suffix(" ??"))
		ok(bd.item_name() == shown.trim_suffix(" ??"), "%s: the name as a person types it has none (%s)" % [bd.kind(), bd.item_name()])
		bd.free()
