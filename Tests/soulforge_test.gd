extends Test

# Soulforge (w95-soulforge, docs/plans/w95-soulforge.md): a ForgeShell of Unit, Persona and Look tabs on one unit and one history. A unit with a persona is
# published as a scene of the player's, passes ContentCheck and joins Army.scenes(); every pick is an event titled by its atom and the recipe replays to
# the same unit, across the tabs; expanded options (stats, level, a body) wait for the key and Key what they change; the Look tab asks only LookSeam.
# One test a seam.

const SOULFORGE := "res://Scenes/Forges/soulforge.tscn"

var _debug := Expanded.debug


func _forge() -> ForgeShell:
	var s: ForgeShell = load(SOULFORGE).instantiate()
	s.back_scene = ""
	s.play_scene = ""
	tree.root.add_child(s)
	await tree.process_frame
	s.current.to_project = false  # Add to game is the player's: user://content/units
	return s


func _tab(s: ForgeShell, i: int) -> UnitBuilder:
	s.select(i)
	await tree.process_frame
	return s.current


func _start(bl: Builder, label: String) -> void:
	for i in bl.start.item_count:
		if bl.start.get_item_text(i) == label:
			bl._start_from(i)
			return


func _words(a: Array) -> Array[String]:
	var out: Array[String] = []
	out.assign(a)
	return out


# A unit made across the three tabs: a class and a stat, a persona, a look; published, it passes ContentCheck and is in the pool as an instance of unit.tscn.
func _hob(s: ForgeShell) -> UnitBuilder:
	var unit: UnitBuilder = s.current
	unit.name_box.text_changed.emit("Hob Warden")
	unit.form.fields[&"role"].write(load("res://Roles/fighter.tres"))
	unit.form.fields[&"strength"].write(14)
	var persona := await _tab(s, 1)
	persona._give()
	persona.form.fields[&"behaviour"].write(&"brave")
	persona.form.fields[&"appearance"].write("Warden")
	persona.form.fields[&"adjectives"].write(_words(["Weathered"]))
	var look := await _tab(s, 2)
	look.form.fields[&"look"].write(load("res://Units/Bellows.png"))
	return unit


func test_a_unit_with_a_persona_publishes_checks_and_joins_the_pool() -> void:
	ok(load(SOULFORGE).instantiate().get("back_scene") == Crucible.SCENE and Crucible.FORGES.any(func(f: Dictionary) -> bool: return f.id == &"soulforge" and f.scene == SOULFORGE), "Soulforge is the Crucible's row, and its Back returns to the hub")
	var s := await _forge()
	var unit := await _hob(s)
	var live := await _tab(s, 1)
	ok(live.item == unit.item and live.history == unit.history, "the tabs edit one unit and one history")
	var line: RichTextLabel = live.preview.get_node("Afoereads") if live.preview.has_node("Afoereads") else null
	ok(line != null and line.text.contains("Brave") and line.text.contains("Weathered Warden"), "the persona line as a foe reads it, live: %s" % [line.text if line else "none"])
	ok(unit.problems().is_empty(), "nothing is wrong with it (%s)" % [unit.check()])
	unit._add()
	var path := Content.user_dir(&"unit") + "/hob_warden.tscn"
	ok(FileAccess.file_exists(path) and FileAccess.file_exists(path.get_basename() + ".recipe.json"), "Add to game publishes it to the player's content, its recipe beside it")
	var st := (load(path) as PackedScene).get_state()
	ok(st.get_node_instance(0) != null and st.get_node_instance(0).resource_path == "res://Scenes/unit.tscn", "written as an instance of unit.tscn")
	ok(ContentCheck.problems("unit", load(path), path).is_empty(), "it passes ContentCheck")
	ok(Army.scenes().any(func(p: PackedScene) -> bool: return p.resource_path == path), "and it joins Army.scenes()")
	var u: Unit = load(path).instantiate()
	ok(u.bio.behaviour == &"brave" and u.bio.appearance == "Warden" and u.strength == 14 and u.role.name == "Fighter" and str(u.get_meta(&"gid", "")).length() == 32, "with what it was given, and a hidden id")
	u.free()
	s.free()
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(path.get_basename() + ".recipe.json")
	Content.refresh()


func test_every_pick_is_an_event_and_the_recipe_replays_to_the_same_unit() -> void:
	var s := await _forge()
	var unit := await _hob(s)
	var titles: Array = unit.history.events.map(func(e: Dictionary) -> String: return e.t)
	var temper := unit.history.events.filter(func(e: Dictionary) -> bool: return e.t == "Temper")
	ok(temper.size() == 1 and temper[0].v == ["Brave"] and temper[0].p == "bio/behaviour", "a pick is titled by its atom: \"Temper\": \"Brave\" (%s)" % [titles])
	for t in ["Name", "Class", "Strength", "Persona", "Appearance", "Adjective Weathered", "Look"]:
		ok(t in titles, "%s is an event" % t)
	var text := unit.history.recipe_text("unit")
	var fresh := unit.blank()
	ForgeLog.apply_recipe(fresh, text)
	ok(ForgeLog.same_state(fresh, unit.item), "its recipe replays on a blank to the same unit")
	var again := unit.rebuilt(unit.history)
	ok(ForgeLog.same_state(again, unit.item), "and so does the whole log")
	fresh.free()
	again.free()
	var persona := await _tab(s, 1)
	persona.undo()  # (the last event, the look's, from a tab that did not make it)
	ok(unit.item.look == null and persona.history.cursor == unit.history.cursor, "undo from another tab takes back the same history")
	persona.history.rewind(persona.item, titles.find("Persona"))
	ok(unit.item.bio == null and unit.item.strength == 14, "rewind goes to any event: before the persona, the stat stays")
	s.free()


func test_expanded_options_wait_for_the_key_and_key_what_they_change() -> void:
	Expanded.debug = false
	var shut := await _forge()
	var frozen: Fields.Field = shut.current.form.fields[&"strength"]
	ok(frozen.modulate.a < 1.0 and shut.current.form.fields[&"level"].modulate.a < 1.0 and shut.current.form.fields[&"nick" if false else &"god"].modulate.a == 1.0, "stats and level are greyed behind the key, the rest is open")
	shut.free()
	Expanded.debug = true
	var s := await _forge()
	var unit: UnitBuilder = s.current
	_start(unit, "Wolf")
	unit.name_box.text_changed.emit("Wolf Twin")
	ok(unit.form.fields[&"strength"].modulate.a == 1.0 and not unit._keyed(), "open in a debug build; a copy of Wolf with its own name is no more than Wolf")
	unit.form.fields[&"level"].write(unit.item.level + 3)
	ok(unit._keyed(), "a level off where it started is Keyed")
	unit._add()
	var path := Content.user_dir(&"unit") + "/wolf_twin.tscn"
	var u: Unit = load(path).instantiate()
	ok(Content.is_keyed(u), "and the published unit is marked Keyed")
	u.free()
	s.free()
	Expanded.debug = _debug
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(path.get_basename() + ".recipe.json")
	Content.refresh()


func test_the_look_tab_asks_only_the_seam() -> void:
	Expanded.debug = true
	var human: Race = load("res://Races/human.tres")
	var halfling: Race = load("res://Races/halfling.tres")
	var u := Unit.new()
	u.race = human
	ok(LookSeam.body_of(u) == &"medium" and LookSeam.default_body(halfling) == &"small" and LookSeam.bodies() == [&"small", &"medium", &"stout", &"lanky", &"large"], "a species' body by its size; the body types by name")
	Expanded.debug = false
	ok(LookSeam.beard(u) == &"locked" and not LookSeam.beard_allowed(u), "facial hair is locked without a rule, a tag or the key")
	u.tags.append(&"beard")
	ok(LookSeam.beard(u) == &"free", "a `beard` tag opens it")
	u.tags.clear()
	Expanded.debug = true
	ok(LookSeam.beard(u) == &"open", "the key opens it past the rule")
	u.free()
	var mounted := []
	var probe := func(_box: Control, unit: Unit, _b: LookBuilder) -> void: mounted.append(unit)
	LookSeam.mounts.append(probe)
	var s := await _forge()
	_start(s.current, "Prefab Duelist")
	var look: UnitBuilder = await _tab(s, 2)
	ok(mounted.size() >= 1 and look.item.doll.resource_path == "", "a mounted panel is called with the unit; a unit's doll is its own copy")
	look.form.find_child("Body", true, false).find_child("Stout", true, false).pressed.emit()  # (the Body chips: the body verb)
	var ev: Dictionary = look.history.events[-1]
	ok(look.item.doll.body == &"stout" and ev.t == "Body" and ev.v == ["Stout"] and ev.p == "doll/body", "a body is picked by name, an event \"Body\": \"Stout\" (%s)" % [ev])
	ok(load("res://Dolls/prefab_duelist.tres").body != &"stout", "the shared doll file is not edited")
	look.undo()
	ok(look.item.doll.body != &"stout", "undo puts the body back")
	LookSeam.mounts.erase(probe)  # (only its own: the dresser's mount stays)
	Expanded.debug = _debug
	s.free()


func _stage(b: UnitBuilder) -> UnitStage:
	for c in b.preview.get_children():
		if c is UnitStage and not c.is_queued_for_deletion():
			return c
	return null


# The stage (UnitStage ??): a copy of the edited folk dwarf plays its real animations (baked, then on the live part tree); rebuilt as the body changes, the edited unit never in the tree.
func test_the_stage_plays_a_copy_of_the_unit_anew_as_it_changes() -> void:
	Expanded.debug = true
	var live: Variant = ProjectSettings.get_setting("gambeson/folk/live_tree", false)
	for on in [false, true]:
		ProjectSettings.set_setting("gambeson/folk/live_tree", on)
		var s := await _forge()
		_start(s.current, "Prefab Duelist")
		var look: UnitBuilder = await _tab(s, 2)
		for pick in [["Species", "Dwarf"], ["Figure", "Folk"]]:
			look.form.find_child(pick[0], true, false).find_child(pick[1], true, false).pressed.emit()
			look = await _tab(s, 2)
		(look as LookBuilder).say_verb(&"figure", ["folk", "dwarf-warrior"])  # (the Presets chip: a folk dwarf)
		await tree.process_frame
		await tree.process_frame
		var st := _stage(look)
		st.build()
		var first := st.unit
		ok(first != null and first != look.item and not look.item.is_inside_tree() and first.is_inside_tree() and first.doll.body == &"stout" and (first.folk_tree != null) == on, "the stage plays a copy of the folk dwarf (live tree %s); the edited unit is never in the tree" % on)
		(look as LookBuilder).say_verb(&"body", ["medium"])
		await tree.process_frame
		await tree.process_frame
		st = _stage(look)
		st.build()
		ok(st.unit != first and st.unit.doll.body == &"medium" and not look.item.is_inside_tree(), "after a body change the stage's unit is a new instance with the new body")
		st.pick(&"walk")
		var seen := {st.unit.sprite.frame: true}
		var t := 0.0
		while t < 0.5:
			await tree.process_frame
			t += tree.root.get_process_delta_time()
			seen[st.unit.sprite.frame] = true
		ok(st.unit.sprite.animation.begins_with("walk") and seen.size() > 1, "animate(walk) plays the walk and its frames advance (%s, %s)" % [st.unit.sprite.animation, seen.keys()])
		s.free()
	ProjectSettings.set_setting("gambeson/folk/live_tree", live)
	Expanded.debug = _debug


# The Persona tab's tag lists hold words from their own vocabularies: a pick writes one (a temper, a god, a skill tag), a word outside is refused, and one a
# bio holds already but the vocabulary lacks is marked.
func test_persona_tag_lists_take_only_their_vocabulary() -> void:
	var s := await _forge()
	await _tab(s, 0)
	var persona := await _tab(s, 1)
	persona._give()
	var bio: Bio = persona.item.bio
	var also: Fields.TagList = persona.form.fields[&"also"]
	var favours: Fields.TagList = persona.form.fields[&"favours"]
	var prefers: Fields.TagList = persona.form.fields[&"prefers"]
	var p := also.open_picker()
	ok(p.entries.size() == Bio.BEHAVIOURS.size() and not p.allow_new, "also offers the tempers and no word of your own")
	p.take(p.shown.map(func(r) -> String: return r.id).find("loyal"))
	ok(bio.also == [&"loyal"], "a pick writes the temper")
	p.free()
	also.put(&"zesty")
	ok(bio.also == [&"loyal"], "a word outside the tempers is refused")
	var gods: Array[String] = []
	gods.assign(God.all().map(func(g: God) -> String: return String(g.id)))
	favours.put(StringName(gods[0]))
	favours.put(&"nobody")
	ok(bio.favours == [StringName(gods[0])], "favours takes a god's id and no other word")
	prefers.put(&"fire")
	prefers.put(&"offensive")
	prefers.put(&"gibberish")
	ok(bio.prefers == [&"fire", &"offensive"], "prefers takes a skill tag or a posture and no other word")
	bio.also.append(&"zesty")  # (a kept unit from before the vocabulary)
	also.refresh()
	ok(also.chips.get_children().any(func(b: Button) -> bool: return b.text == "zesty" and b.tooltip_text.begins_with("Not a known")), "a held word outside is marked")
	s.free()


# Roster mode (ws3-roster, R6, R79): a party member opened from the Party screen (or Home's Tavern door) is dressed in Soulforge by words, Save writes
# what changed into its roster entry (the rest kept: its bar), the forge goes Back where it came from, and the next battle fields it wearing the look.
func test_roster_mode_dresses_a_member_who_fights_in_it() -> void:
	var was := [Game.roster.duplicate(true), Game.party.duplicate(), Game.hero.duplicate(), Game.level]
	Game.level = 8  # (room for two in the party)
	var cleric := "res://Roles/cleric.tres"
	Game.hero = {faction = lancin, role = load("res://Roles/fighter.tres"), name = "Brann"}
	Game.roster.assign([{faction = lancin.resource_path, role = "res://Roles/fighter.tres", name = "Brann", level = 1},
			{faction = lancin.resource_path, role = cleric, name = "Dag", level = 2, bar = ["strike"]}])
	Game.party.assign([0, 1])
	var party := PartyPanel.new()
	party.travels = false
	tree.root.add_child(party)
	var press: Button = party.find_child("Soulforge1", true, false)
	press.pressed.emit()
	ok(press.text == "Soulforge ??" and party.went == UnitBuilder.SOULFORGE, "the Party screen's row opens Soulforge")
	party.free()
	UnitBuilder.open_roster(null, 1, WalkHall.ENTRY)  # (what that press does, travelling)
	var s := await _forge()
	ok(s.back_scene == WalkHall.ENTRY and ForgeShell.back_to == "" and UnitBuilder.roster_next == -1, "Back goes where it came from")
	s.back_scene = ""
	var unit: UnitBuilder = s.current
	ok(unit.member == 1 and unit.item.nick == "Dag" and unit.item.role.resource_path == cleric and not unit.project_button.visible, "on the member, as a battle fields it (no Add to game)")
	var look: LookBuilder = await _tab(s, 2)
	for line in ["figure folk", "hair curly ember", "garb robe cleric-white", "wear boots boots-tall-ai"]:
		var pw := Ops.parse(line)
		ok(look.say_verb(pw[0], pw[1]).ok, line)
	var dressed: Dictionary = (look.item.doll as UvDoll).to_dict()
	ok(not Game.roster[1].has("figure"), "nothing reaches the roster unsaved")
	unit.save_button.pressed.emit()
	ok(Game.roster[1].get("figure") == dressed and Game.roster[1].bar == ["strike"] and int(Game.roster[1].level) == 2, "Save: the look into its entry, the rest kept")
	ok(not Game.roster[0].has("figure"), "the other members untouched")
	s.free()
	b.player = b.starter(Game.hero)
	b.get_node("Units").add_child(b.player)
	b.move(b.player, b.free_near(b.player.cell))
	b._field_party()
	var f: Unit = Game.fielded.get(1)
	ok(f != null and f.doll is UvDoll and (f.doll as UvDoll).to_dict() == dressed and (f.doll as UvDoll).garb.get("robe", {}).get("id") == "cleric-white", "the next battle fields it wearing it")
	Game.fielded = {}
	Game.roster.assign(was[0])
	Game.party.assign(was[1])
	Game.hero = was[2]
	Game.level = was[3]


func _item(o: OptionButton, text: String) -> int:
	for i in o.item_count:
		if o.get_item_text(i).begins_with(text):
			return i
	return -1


# The Tavern and Soulforge's roster mode save the same `figure` for the same picks (one save format: Unit.from_dict reads either).
func test_tavern_and_soulforge_save_the_same_figure() -> void:
	var was := Game.roster.duplicate(true)
	var entry := {faction = lancin.resource_path, role = "res://Roles/fighter.tres", name = "Brann", level = 1}
	Game.roster.assign([entry.duplicate(true)])
	var t: Tavern = load(Tavern.SCENE).instantiate()
	t.travels = false
	tree.root.add_child(t)
	t.species_pick.select(_item(t.species_pick, "Human"))
	t.species_pick.item_selected.emit(t.species_pick.selected)  # (Kin: Human, as Soulforge's figure takes the unit's Race)
	t.pick_spec("hair", t._spec_for("hair", "curly"))
	var alb: Dictionary = (FolkGarb.samples("robes")["cleric-white"] as Dictionary).duplicate(true)
	alb["id"] = "cleric-white"
	t.pick_garb("robe", alb)
	t.pick("boots", load("res://Assets/uv/pieces/folk/boots-tall-ai.tres"))
	t.save_look()
	var tavern: Dictionary = Game.roster[0].figure
	t.free()
	Game.roster.assign([entry.duplicate(true)])
	var s := await _forge()
	ok((s.current as UnitBuilder).edit_roster(0) and s.current.member == 0, "roster mode on the member")
	var look: LookBuilder = await _tab(s, 2)
	for line in ["figure folk", "hair curly", "garb robe cleric-white", "wear boots boots-tall-ai"]:
		var pw := Ops.parse(line)
		look.say_verb(pw[0], pw[1])
	look.save_button.pressed.emit()
	var kept := func(d: Variant) -> Variant: return JSON.parse_string(JSON.stringify(d))  # (as the save keeps them: whole numbers or not)
	ok(kept.call(Game.roster[0].get("figure")) == kept.call(tavern), "the same figure dict (%s vs %s)" % [Game.roster[0].get("figure"), tavern])
	s.free()
	Game.roster.assign(was)


# --- The Starter tab (ws3-starter, R79): a new game's starter made in Soulforge, begun with Starter.begin

const LANCIN := "res://Factions/lancin.tres"
const NEMES := "res://Factions/nemes.tres"


func _game_state() -> Dictionary:
	return {starter = Game.starter.duplicate(), hero = Game.hero.duplicate(), outfit = Game.outfit.duplicate(), level = Game.level, xp = Game.xp, hearts = Game.hearts,
			equipped = Game.equipped.duplicate(), roster = Game.roster.duplicate(true), party = Game.party.duplicate(), stash = Game.stash.duplicate()}


# Entry's Play as it was before Starter.begin was lifted out of it: the oracle the Starter tab is held to.
func _old_play(f: Faction, r: Role, nick: String, lv: int, roles: Array) -> void:
	Game.reset()
	Game.roster = []
	Game.party = []
	Game.starter = {faction = f, role = r, name = nick, prep = true}
	Game.hero = {faction = f, role = r, name = nick}
	Game.outfit = r.outfit()
	Game.hearts = 0
	Game.level = clampi(lv, 1, Unit.MAX_LEVEL)
	Game.xp = 0
	Game.equipped = []
	var recruit := func(fc: Faction, rl: Role, n: String, worn: Dictionary) -> Dictionary:
		var out := {}
		for slot in worn:
			out[slot] = Save.item_out(worn[slot])
		return {faction = fc.resource_path, role = rl.resource_path, name = n, level = Game.level, outfit = out}
	Game.roster.assign([recruit.call(f, r, nick, Game.outfit)])
	for x: Role in roles:
		if x != r:
			Game.roster.append(recruit.call(f, x, x.name, x.outfit()))
	Game.party.assign(range(Game.roster.size()))
	Game.party = Game.party_now()
	var ring: Item = load("res://Items/red_spinel_ring.tres")
	if not Game.stash.any(func(it: Item): return it == ring):
		Game.stash.append(ring)


func _chip(b: UnitBuilder, row: String, label: String) -> void:
	var r := b.form.find_child(row, true, false)
	var c: Button = r.find_child(label, true, false) if r else null
	ok(c != null and not c.disabled, "the %s row has a %s chip" % [row, label])
	if c:
		c.pressed.emit()
	await tree.process_frame
	await tree.process_frame


func _begin(st: StarterBuilder) -> void:
	var b: Array = st.preview.find_children("*", "Button", true, false).filter(func(c: Button) -> bool: return c.text == "Begin" and not c.is_queued_for_deletion())
	ok(b.size() == 1 and not b[0].disabled, "Begin is on the tab")
	if not b.is_empty():
		b[0].pressed.emit()


func _starter_tab(s: ForgeShell) -> StarterBuilder:
	s.select(s.builders.find(StarterBuilder))
	await tree.process_frame
	return s.current


# Begin from the Starter tab gives the Game that Entry's Play gave for the same picks (three classes, both sides); the same words, said as a recipe,
# begin the same Game, a figure and a temper included; the tab edits a unit of its own and keeps no draft.
func test_the_starter_tab_begins_the_game_entry_played_and_a_words_recipe_begins_it_too() -> void:
	var lineup := Starter.lineup()
	var roles: Array = lineup.roles
	var s := await _forge()
	var st := await _starter_tab(s)
	st.enters = false
	ok(st is StarterBuilder and st.lead() == st and not st.keeps_drafts() and st.item != s.pages[0].item, "the Starter tab holds a unit of its own, apart from the Unit tab's")
	ok(st.item.role == lineup.role and st.item.nick == lineup.name and st.item.faction == lineup.side, "it starts on the entry screen's defaults")
	for pick in [["fighter", LANCIN, 1], ["cleric", NEMES, 3], ["rogue", LANCIN, 7], ["bard", NEMES, 2], ["warlock", LANCIN, 5], ["druid", NEMES, 20]]:
		var r: Role = load("res://Roles/%s.tres" % pick[0])
		var f: Faction = load(pick[1])
		_old_play(f, r, "Hob %s" % pick[0], pick[2], roles)
		var want := _game_state()
		Game.reset()
		Game.roster = []
		Game.party = []
		await _chip(st, "Side", f.name)
		await _chip(st, "Class", r.name)
		st.name_box.text_changed.emit("Hob %s" % pick[0])
		st.form.find_child("Level", true, false).get_child(1).value = pick[2]
		await tree.process_frame
		await tree.process_frame
		_begin(st)
		ok(_game_state() == want, "%s on %s at level %d: Begin leaves Game as Entry's Play did" % [pick[0], f.name, pick[2]])
		ok(st.history.events.any(func(e: Dictionary) -> bool: return e.get("verb") == &"class"), "a pick is a verb's event")
	# the same words as a recipe, a dwarf cleric with a folk figure and a temper: the tab's chips and the recipe begin one Game
	var says := ["side nemes", "class cleric", "name Brin Ash", "level 4", "species dwarf", "figure folk", "style class", "temper brave"]
	for pw in says:
		var w := Ops.parse(pw)
		await _verb_chip_or_say(st, w)
	Game.reset()
	await tree.process_frame
	await tree.process_frame
	_begin(st)
	var by_tab := _game_state()
	var fig: Dictionary = by_tab.roster[0].get("figure", {})
	ok(not fig.is_empty() and str(fig.get("species")) == "dwarf" and by_tab.roster[0].get("bio", {}).get("behaviour") == "brave" and by_tab.level == 4, "the starter's figure and temper ride in its roster entry")
	Game.reset()
	Game.roster = []
	Game.party = []
	var rb := StarterBuilder.new()
	ok(rb.rebuild(JSON.stringify({kind = "starter", say = says})) and rb.refused.is_empty(), "the words recipe replays")
	Starter.begin(rb.item, rb.item.level)
	ok(_game_state() == by_tab, "and begins the same Game as the Starter tab's picks")
	rb.item.free()
	rb.free()
	for refused in ["class mage", "side nowhere", "level 21", "stat str 9", "learn heal"]:  # (not a lineup class, not a side, not a level, no verb)
		var rr := StarterBuilder.new()
		var ok_: bool = rr.rebuild(JSON.stringify({kind = "starter", say = [refused]}))
		ok(ok_ and rr.refused.size() == 1, "%s is refused (%s)" % [refused, rr.refused.map(func(r: Dictionary) -> String: return str(r.why))])
		rr.item.free()
		rr.free()
	var was := tree.current_scene
	var opened := Starter.open(tree)
	ok(opened.current is StarterBuilder and opened.back_scene == Starter.ENTRY, "Entry's New game opens Soulforge on the Starter tab, Back to Entry")
	tree.current_scene = was
	opened.free()
	s.free()
	Game.reset()
	Game.roster = []
	Game.party = []


# Says a line through the tab's own control where it has one (a chip, the name box), else as the tab says a verb.
func _verb_chip_or_say(st: StarterBuilder, w: Array) -> void:
	var r := st.say_verb(w[0], w[1])
	ok(r.ok, "%s %s" % [w[0], " ".join(PackedStringArray(w[1]))])
	await tree.process_frame
