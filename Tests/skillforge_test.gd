extends Test

# Skillforge (Scenes/Forges/skillforge.tscn; docs/plans/w95-skillforge.md): a skill composed of atoms (a damage type, an intensity with its price, a pattern an area
# behaviour lays, a status) publishes to user://, passes ContentCheck, lands in Try it, and its recipe replays to the same skill; the Icon tab draws the skill's
# icon; the hand price, knobs and `ai` are expanded options; the Catalogue reads Content's folders. One test a seam.

const FORGE := "res://Scenes/Forges/skillforge.tscn"
const ZONE := "res://Behaviours/zone.gd"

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


func test_a_composed_skill_publishes_tries_and_replays() -> void:
	ForgeTuning.current().merge_ms = 0
	IconBuilder.source = false  # (a player's run: icons go to the player's folder, never the game's Icons/)
	var forge := await _forge()
	ok(forge.builders.size() == 3 and forge.tabs.get_tab_title(0) == "Skill" and forge.tabs.get_tab_title(1) == "Status" and forge.tabs.get_tab_title(2) == "Icon", "three tabs: Skill, Status, Icon (%d %s %s %s)" % [forge.builders.size(), forge.tabs.get_tab_title(0), forge.tabs.get_tab_title(1), forge.tabs.get_tab_title(2)])
	# a status of its own, published to the player's folder
	forge.select(1)
	var fx: EffectBuilder = forge.current
	fx.name_box.text_changed.emit("Test Scorch")
	fx.set_stat("poison")
	fx.item.amount = 0.05
	fx.item.per_rank = true
	fx.item.tags.append(&"fire")
	ok(fx.problems().is_empty(), "a status with a name and a stat has nothing wrong (%s)" % [fx.check()])
	var fx_path := fx.publish()
	ok(fx_path == Content.user_dir(&"effect") + "/test_scorch.tres" and Content.find(&"effect", "user:test_scorch") != null, "the status is published to user://content/effects (%s)" % fx_path)
	ok(Catalogue.of(&"Effect").any(func(e: Catalogue.Entry) -> bool: return e.path == fx_path), "...and the Catalogue lists it beside the game's")
	# the skill: tags, an intensity, an area behaviour with a pattern, the status
	forge.select(0)
	var sb: SkillBuilder = forge.current
	var c := sb.compose
	sb.name_box.text_changed.emit("Ember Ring Test")
	c.toggle_damage(&"fire")
	c.set_intensity(&"strong")
	var zone := c.add_behaviour(ZONE)
	zone.set("kind", &"dark")
	var pat: Pattern = zone.get("pattern")
	pat.size = 2
	c.set_pattern_kind(zone, &"ring")  # (a pick records the behaviour as it is then)
	var listed: Array = Catalogue.of(&"Effect").filter(func(e: Catalogue.Entry) -> bool: return e.path == fx_path)
	sb.form.fields[&"effects"]._add(listed[0])
	ok(sb.item.effects.size() == 1 and sb.item.effects[0].resource_path == fx_path, "the status is picked from the list by its published file")
	var t := _titles(sb)
	ok(t.has("Damage type") and t.has("Intensity") and t.has("Behaviour") and t.has("Pattern"), "each pick is an event titled by its atom (%s)" % [t])
	var damage := sb.history.events[t.find("Damage type")]
	ok(damage.v == ["fire"], "...its values the words picked (%s)" % [damage.v])
	# the live pattern view at the rank picked
	var view: PatternView = c.blocks[0].view
	ok(view.pattern == pat and view.shown.size() > 0 and view.shown.values().all(func(l: int) -> bool: return l <= 1), "the pattern view draws the pattern, rank I (%d tiles)" % view.shown.size())
	sb.rank = 3
	sb._redraw()
	ok(view.rank == 3, "...at the rank the builder previews")
	# it passes the rules and publishes
	var bad := sb.problems()
	ok(bad.is_empty(), "nothing bad: %s" % [bad])
	var path := sb.publish()
	ok(path == Content.user_dir(&"skill") + "/ember_ring_test.tres", "published to user://content/skills (%s)" % path)
	var saved := Content.find(&"skill", "user:ember_ring_test") as Skill
	ok(saved != null and saved.behaviours.size() == 1 and saved.effects[0].stat == "poison" and fire_tagged(saved), "Content finds it as user:ember_ring_test with its behaviour and status")
	ok(ContentCheck.problems("skill", saved, path, []).all(func(p: ContentCheck.Problem) -> bool: return p.level != "bad"), "...and ContentCheck passes the file")
	ok(Catalogue.of(&"Skill").any(func(e: Catalogue.Entry) -> bool: return e.path == path), "...and the Catalogue lists it")
	var warned := func() -> bool: return ContentCheck.problems("skill", saved, path, []).any(func(p: ContentCheck.Problem) -> bool: return p.word == "no icon")
	var icon_file := Content.icon_path(&"skill", "user:ember_ring_test")
	ok(FileAccess.file_exists(icon_file) and not warned.call(), "publishing writes its icon too (a placeholder, where Content keeps it): no warning")
	# ...and the Icon tab's art goes with it, unsaved or not
	forge.jump(sb, &"icon", &"icon")
	var tab := forge.pages[2] as IconBuilder
	tab.canvas.image.set_pixel(0, 0, Color.RED)
	sb.publish()
	ok(Image.load_from_file(icon_file).get_pixel(0, 0).is_equal_approx(Color.RED), "Add to game saves the Icon tab's drawing with the skill")
	# Try it
	sb.try_it()
	var packed: PackedScene = Arena.chosen.sides[0].scenes[0]
	var u: Unit = packed.instantiate()
	ok(u.learned.any(func(s: Slot) -> bool: return s.skill.name == "Ember Ring Test"), "Try it puts a unit holding it in the arena")
	u.free()
	# the recipe replays to the same skill
	var again: Skill = sb.blank()
	ok(ForgeLog.apply_recipe(again, sb.history.recipe_text("skill")) and ForgeLog.same_state(again, sb.item), "the recipe replays to the same skill (%s)" % [_diff(again, sb.item)])
	IconBuilder.source = _source  # (the next test's icons go where it points them)


func fire_tagged(s: Skill) -> bool:
	return &"fire" in s.tags and SkillTerms.of(s).intensity == &"strong"


# The magnitude words are the rank I dice they mean (what Pricing reads back), and a higher one costs more.
func test_intensity_words_and_their_price() -> void:
	var forge := await _forge()
	var sb: SkillBuilder = forge.current
	var c := sb.compose
	sb.name_box.text_changed.emit("Price Probe")
	var last := -1.0
	var back := []
	for w: StringName in SkillCompose.DICE:
		c.set_intensity(w)
		back.append(c.intensity() == w)
		var pts := Pricing.points(sb.item, 1)
		ok(pts > last, "%s costs more than the word before it (%s)" % [w, pts])
		last = pts
	ok(back.all(func(b: bool) -> bool: return b), "every word reads back from the dice it set (%s)" % [back])
	ok(c.price_label.text.begins_with("AP ") and c.price() == c.price_label.text, "the price is on the card (%s)" % c.price_label.text)


# The hand price, the knobs and `ai` are behind the forge's key; one off the copy's own is Keyed.
func test_expanded_options_gate_and_key() -> void:
	Expanded.debug = false
	var forge := await _forge()
	var sb: SkillBuilder = forge.current
	for p in [&"ap", &"cost", &"scaling", &"no_density", &"ai"]:
		ok(sb.form.fields[p].modulate.a < 1.0, "%s is greyed without the key" % p)
	ok(sb.form.fields[&"costs"].modulate.a == 1.0 and sb.form.fields[&"tags"].modulate.a == 1.0, "the cost profile and tags are open")
	Expanded.debug = true
	sb._make_form()
	ok(sb.form.fields[&"ap"].modulate.a == 1.0, "...open in a debug build")
	sb.name_box.text_changed.emit("Keyed Probe")
	sb._save()
	ok(not Content.is_keyed(sb.item), "a blank saved as it is is not Keyed")
	sb.form.fields[&"ap"].write(4.0)
	sb._save()
	ok(Content.is_keyed(sb.item), "a hand price off the default is Keyed")
	var copy := await _forge()
	var cb: SkillBuilder = copy.current
	for i in cb.start.item_count:
		if cb.start.get_item_text(i) == "Strike":
			cb._start_from(i)
	cb.name_box.text_changed.emit("Strike Copy Probe")
	cb._save()
	ok(not Content.is_keyed(cb.item), "a copy of a hand-priced skill (Strike: 3 AP) is not Keyed for the price it came with")
	cb.form.fields[&"ap"].write(cb.item.ap + 1.0)
	cb._save()
	ok(Content.is_keyed(cb.item), "...but is once the price moves off it")
	Expanded.debug = _debug
	for f in ["keyed_probe", "strike_copy_probe"]:
		DirAccess.remove_absolute("%s/skills/%s.tres" % [Drafts.drafts(), f])
		DirAccess.remove_absolute("%s/skills/%s.recipe.json" % [Drafts.drafts(), f])


# A draft resumed remembers the skill it was copied from, so Keyed is still measured against that skill (the autosave's ref, Drafts.ref_path).
func test_a_resumed_copy_remembers_its_origin() -> void:
	Expanded.debug = true
	Drafts.clear("skill")
	var forge := await _forge()
	var sb: SkillBuilder = forge.current
	for i in sb.start.item_count:
		if sb.start.get_item_text(i) == "Strike":
			sb._start_from(i)
	sb.name_box.text_changed.emit("Resume Probe")
	sb.flush()
	var ref := Drafts.load_ref("skill")
	ok(ref.get("came") == "Strike" and ref.get("from") == "res://Skills/strike.tres", "the autosave keeps what it was copied from (%s)" % [ref])
	var again := await _forge()
	var rb: SkillBuilder = again.current
	ok(rb.item.name == "Resume Probe" and rb._came_from == "Strike" and rb._origin != null and rb._origin.ap == strike.ap, "a resumed copy is measured against Strike (%s)" % rb._came_from)
	rb._save()
	ok(not Content.is_keyed(rb.item), "...so Strike's own 3 AP is not Keyed")
	Drafts.clear("skill")
	Expanded.debug = _debug
	for f in ["resume_probe"]:
		DirAccess.remove_absolute("%s/skills/%s.tres" % [Drafts.drafts(), f])
		DirAccess.remove_absolute("%s/skills/%s.recipe.json" % [Drafts.drafts(), f])


# The Icon tab opens on the icon of what the Skill tab makes, with its tags; the forge's own top bar steps aside for it.
func test_the_icon_tab_draws_the_skills_icon() -> void:
	var forge := await _forge()
	var sb: SkillBuilder = forge.current
	sb.name_box.text_changed.emit("Glyph Probe")
	sb.compose.toggle_damage(&"fire")
	ok(forge.donor.top.visible, "the Skill tab has the top bar")
	forge.jump(sb, &"icon", &"icon")
	var icons := forge.pages[2] as IconBuilder
	ok(forge.tabs.current_tab == 2 and icons != null and icons.kind == &"skill" and icons.id.trim_prefix(Content.PREFIX) == "glyph_probe" and &"fire" in icons.tags, "the icon button opens the Icon tab on this skill (%s %s)" % [icons.kind if icons else "", icons.id if icons else ""])
	ok(icons.embedded and not forge.donor.top.visible, "...its own header, the forge's top bar away")
	forge.back()
	ok(forge.tabs.current_tab == 0 and forge.donor.top.visible, "Back returns to the Skill tab and its bar")
	# a tab with nothing named has no icon: the Icon tab holds no owner (not the last one's art to draw on) and cannot save
	forge.select(1)
	forge.select(2)
	ok(icons.kind == &"" and icons.id == "" and icons.save_button.disabled and icons.save() == "", "an Icon tab on a tab with no name has no owner and no Save (%s)" % [icons.kind])
	forge.select(0)
	forge.select(2)
	ok(icons.kind == &"skill" and not icons.save_button.disabled, "...and comes back to the skill's icon on its tab")


# Catalogue's folders are Content's: a player skill, a player status and the cues are listed, and a behaviour's hooks are its tags.
func test_the_catalogue_reads_content() -> void:
	var s := Skill.new()
	s.name = "Listed Probe"
	DirAccess.make_dir_recursive_absolute(Content.user_dir(&"skill"))
	ResourceSaver.save(s, Content.user_dir(&"skill") + "/listed_probe.tres")
	var paths := Catalogue.paths(&"Skill")
	ok(paths.has(Content.user_dir(&"skill") + "/listed_probe.tres") and paths.has("res://Skills/kick.tres"), "skills: the game's and the player's")
	ok(Catalogue.of(&"Cue").size() >= 10 and Catalogue.of(&"Cue")[0].path.begins_with("res://Cues/"), "cues are listed")
	ok(Catalogue.inline(&"Pattern"), "a pattern can be made in place")
	var zone: Catalogue.Entry = Catalogue.behaviours().filter(func(e: Catalogue.Entry) -> bool: return e.path == ZONE)[0]
	ok(zone.tags().has("apply_at"), "a behaviour's tags are its hooks (%s)" % [zone.tags()])
	ok(SkillCompose.areas().any(func(e: Catalogue.Entry) -> bool: return e.path == ZONE), "the area behaviours are the ones that take a pattern")


func _diff(a: Object, b: Object) -> Array:
	var out := []
	for p in Form.properties(a):
		if not ForgeLog.same(ForgeLog.copy(a.get(p.name)), b.get(p.name)):
			out.append(p.name)
	return out
