extends Test

# Journeyforge (Scenes/Forges/journeyforge.tscn; docs/plans/w98-journeyforge.md): a journey of two steps made in the Journey tab plays step 1 from Try it and
# Home's Venture on plays step 2, then goes where it did before; its recipe replays to the same journey and it publishes to user://; the Scenario tab's
# scenario publishes and joins the list, its objective held to goal words (the shipped ones too); the hub's row and the way back. One test a seam.

const FORGE := "res://Scenes/Forges/journeyforge.tscn"
const MUSEUM := "res://Scenarios/museum.tres"
const DUEL := "res://Arenas/duel.tres"

var _debug := Expanded.debug


func _forge() -> ForgeShell:
	var s: ForgeShell = load(FORGE).instantiate()
	s.back_scene = ""
	s.play_scene = ""
	tree.root.add_child(s)
	await tree.process_frame
	return s


func _done(forge: ForgeShell) -> void:
	Journey.active = null
	Journey.step = 0
	Arena.chosen = null
	Expanded.debug = _debug
	forge.free()


func test_a_two_step_journey_plays_step_one_then_venture_on_the_next() -> void:
	ForgeTuning.current().merge_ms = 0
	var forge := await _forge()
	ok(forge.tabs.get_tab_title(0) == "Journey" and forge.tabs.get_tab_title(1) == "Scenario", "two tabs: Journey, Scenario")
	var jb: JourneyBuilder = forge.current
	jb.name_box.text_changed.emit("Two Roads")
	ok(jb.problems().has("no steps"), "no steps: Try it waits")
	var picks := JourneyBuilder.step_entries()
	var kinds := {}
	for e in picks:
		for t in e.tags():
			kinds[t] = true
	ok(kinds.has(&"scenario") and kinds.has(&"arena") and kinds.has(&"dungeon"), "+ Step offers scenarios, arenas and maps, dungeons (%s)" % [kinds.keys()])
	jb.add_step(load(DUEL))
	jb.add_step(load(MUSEUM))
	jb.move_step(1, -1)
	jb.add_step(load("res://Scenarios/bedlam.tres"))
	jb.remove_step(2)
	var j: Journey = jb.item
	j.carry.append(&"pond")
	ok(j.steps.size() == 2 and j.steps[0].resource_path == MUSEUM and j.steps[1].resource_path == DUEL, "Museum then the duel arena")
	var ev := jb.history.events
	ok(ev[1].t == "Step" and ev[1].v == ["Duel"] and ev[3].t == "Move step" and ev[3].v == ["Museum", "1"] and ev[5].t == "Remove step", "each change is an event (%s)" % [ev.map(func(e: Dictionary) -> String: return "%s: %s" % [e.t, e.v])])
	jb.undo()
	ok(j.steps.size() == 3, "undo puts the removed step back")
	jb.redo()
	ok(jb.problems().is_empty(), "nothing bad now (%s)" % [jb.problems()])
	jb.try_it()
	ok(jb.tried == "res://Scenes/museum.tscn" and Journey.active != null and Journey.step == 1, "Try it begins the journey: step 1, the Museum (%s)" % jb.tried)
	var h: Home = load(Home.SCENE).instantiate()
	h.travels = false
	tree.root.add_child(h)
	Home.next_scene = "res://Scenes/bedlam.tscn"
	h.venture()
	ok(h.went == Scenario.ARENA_MAP and Arena.chosen != null and Arena.chosen.name == (load(DUEL) as ArenaSetup).name and &"pond" in Arena.chosen.modifiers,
			"Venture on: step 2, the duel arena, carrying pond (%s)" % h.went)
	ok(not &"pond" in (load(DUEL) as ArenaSetup).modifiers, "...on a copy: the preset is as it was")
	h.venture()
	ok(h.went == "res://Scenes/bedlam.tscn" and Journey.active == null, "after the last step Venture on goes where it did before")
	h.free()
	_done(forge)


# The recipe, replayed on a blank journey, makes the same one; published, it loads back from the player's folder; start level past 1 is a key's.
func test_the_recipe_replays_and_publishes() -> void:
	ForgeTuning.current().merge_ms = 0
	Expanded.debug = false
	var forge := await _forge()
	var jb: JourneyBuilder = forge.current
	ok(&"start_level" in jb.form.opts.get("expanded", []) and not jb.form.opts.get("unlocked", true), "start level is behind the Journeykey in release")
	jb.name_box.text_changed.emit("Recipe Road")
	jb.add_step(load(MUSEUM))
	jb.add_step(load(DUEL))
	(jb.item as Journey).party_size = 3
	jb.form.note(&"party_size")
	var fresh := Journey.new()
	ok(ForgeLog.apply_recipe(fresh, jb.history.recipe_text("journey")) and ForgeLog.same_state(fresh, jb.item), "the recipe replays to the same journey")
	ok(ForgeLog.same_state(jb.rebuilt(jb.history), jb.item), "and so does the whole log")
	var p := jb.publish()
	var back := Content.find(&"journey", Content.PREFIX + "recipe_road") as Journey
	ok(p.begins_with(Content.ROOT) and back != null and back.steps.size() == 2 and back.steps[1] is ArenaSetup and back.party_size == 3, "published to user://content/journeys and loaded back (%s)" % p)
	ok(jb.starts().any(func(e: Catalogue.Entry) -> bool: return e.label == "Recipe Road"), "Start from lists it")
	DirAccess.remove_absolute(p)
	_done(forge)


# The Scenario tab: a scenario on a map with goal words publishes and joins the list; a sentence is marked; Put in journey makes it a step. The shipped
# scenarios' objectives are goal words too (R18).
func test_a_scenario_publishes_and_goes_in_the_journey() -> void:
	ForgeTuning.current().merge_ms = 0
	var forge := await _forge()
	forge.select(1)
	var st: ScenarioTab = forge.current
	st.name_box.text_changed.emit("Night Museum")
	ok(st.check().any(func(q: ContentCheck.Problem) -> bool: return q.word == "nothing to play"), "no scene, no arena: nothing to play")
	st.set_scene("res://Scenes/museum.tscn")
	(st.item as Scenario).objective = "Go into the museum and then defeat every foe there."
	st.form.note(&"objective")
	ok(st.check().any(func(q: ContentCheck.Problem) -> bool: return q.prop == "objective" and q.word == "too wordy"), "a sentence for an objective is marked")
	(st.item as Scenario).objective = "Win it."
	st.form.note(&"objective")
	ok(st.check().any(func(q: ContentCheck.Problem) -> bool: return q.prop == "objective" and q.word == "too wordy"), "...a short one too")
	(st.item as Scenario).objective = "Defeat every foe"
	st.form.note(&"objective")
	ok(st.problems().is_empty() and st.check().is_empty(), "goal words, a scene: nothing marked (%s)" % [st.check().map(func(q: ContentCheck.Problem) -> String: return q.word)])
	ok(st.history.events.any(func(e: Dictionary) -> bool: return e.t == "Map" and e.v == ["Museum"]), "the map pick is an event")
	var shipped := Scenario.all().filter(func(s: Scenario) -> bool: return not Content.is_player(s))
	var wordy := shipped.filter(func(s: Scenario) -> bool: return s.objective.split(" ", false).size() > ScenarioTab.GOAL_WORDS or s.objective.ends_with("."))
	ok(shipped.size() >= 6 and wordy.is_empty(), "the shipped objectives are goal words (%s)" % [wordy.map(func(s: Scenario) -> String: return s.objective)])
	st.put_in_journey()
	var jb: JourneyBuilder = forge.page(0)
	ok((jb.item as Journey).steps.size() == 1 and (jb.item as Journey).steps[0].objective == "Defeat every foe", "Put in journey: a step of its own")
	var p := st.add_to_project() if not Catalogue.source_run() else Builder.write(st.item, Content.user_dir(&"scenario"), "night_museum")
	Content.refresh()
	ok(Scenario.all().any(func(s: Scenario) -> bool: return s.name == "Night Museum" and Content.is_player(s)), "published, it joins the scenarios (%s)" % p)
	DirAccess.remove_absolute(p)
	_done(forge)


# The hub lists Journeyforge by its scene and its kinds of draft, and the scene's way back is the hub.
func test_the_hub_row_and_way_back() -> void:
	var row: Dictionary = Crucible.FORGES.filter(func(f: Dictionary) -> bool: return f.id == &"journeyforge")[0]
	var forge: ForgeShell = load(row.scene).instantiate()
	ok(row.scene == FORGE and row.kinds == ["journey", "way"] and forge.back_scene == Crucible.SCENE and forge.forge == &"journeyforge", "the row points at journeyforge.tscn, its kinds, back to the hub")
	forge.free()


# wt3-scenario (ScenarioOps, docs/plans/wt3-scenario.md): a scenario on a painted map made by the Scenario tab's controls and the same one said in words
# (what `god build scenario --say` replays) are one Scenario with one recipe, and it plays from Journeyforge: Try it hands the painted arena on.
const SAID := ["name Hold Fast", "map moat_test", "unside nemes", "side olent 3 7", "side lancin 5 4 you", "goal Hold the shrine", "objective 12,8", "objective 3,3", "unobjective 3,3"]


func test_a_scenario_on_a_painted_map_plays_and_words_make_the_same_one() -> void:
	ForgeTuning.current().merge_ms = 0
	var dir := Content.user_dir(&"arena")
	DirAccess.make_dir_recursive_absolute(dir)
	var moat := (load("res://Arenas/duel.tres") as ArenaSetup).copy()
	moat.name = "Moat Test"
	moat.ground = Locale.new()
	moat.ground.rows = PackedStringArray(["     ", "  ###"])
	moat.ground.key = {"#": load("res://Terrain/stone.tres")}
	ResourceSaver.save(moat, dir + "/moat_test.tres")
	Content.refresh()
	var forge := await _forge()
	forge.select(1)
	var st: ScenarioTab = forge.current
	st.name_box.text_changed.emit("Hold Fast")
	ok(st.say_verb(&"map", ["moat_test"]).ok and (st.item as Scenario).arena.ground.rows == moat.ground.rows and (st.item as Scenario).scene == "", "the Map pick copies the painted arena")
	ok((st.item as Scenario).arena.resource_path == "", "...a copy: the preset is as it was")
	st.say_verb(&"unside", ["nemes"])
	st.say_verb(&"side", ["olent", "3", "7"])
	st.say_verb(&"side", ["lancin", "5", "4", "you"])
	(st.item as Scenario).objective = "Hold the shrine"
	st.form.note(&"objective")
	st.mark_cell(Vector2i(12, 8))
	st.mark_cell(Vector2i(3, 3))
	st.mark_cell(Vector2i(3, 3))
	var sides := (st.item as Scenario).arena.sides
	ok(sides.size() == 2 and sides[1].faction.name == "Olent" and sides[1].count == 3 and sides[0].level == 4 and sides[0].player and (st.item as Scenario).marks == [Vector2i(12, 8)], "sides, goal and marks are set (%s)" % [sides.map(func(x: ArenaSide) -> String: return x.label())])
	var tab_lines := st.history.events.filter(func(e: Dictionary) -> bool: return e.has("verb")).map(func(e: Dictionary) -> String: return "%s %s" % [e.verb, " ".join(PackedStringArray(e.w))])
	var made := ScenarioTab.new()
	ok(made.rebuild(JSON.stringify({kind = "way", say = SAID})) and made.refused.is_empty(), "the words are all taken (%s)" % [made.refused])
	ok(ForgeLog.same_state(made.item, st.item), "the words make the same Scenario as the clicks")
	var rebuilt_lines := made.history.events.filter(func(e: Dictionary) -> bool: return e.has("verb")).map(func(e: Dictionary) -> String: return "%s %s" % [e.verb, " ".join(PackedStringArray(e.w))])
	ok(rebuilt_lines == tab_lines and tab_lines.size() >= 7, "...and the same lines (%s)" % [tab_lines])
	ok(made.history.recipe_text("way") == st.history.recipe_text("way"), "...and the same recipe")
	made.free()
	st.put_in_journey()
	var jb: JourneyBuilder = forge.page(0)
	jb.name_box.text_changed.emit("Moat Road")
	jb.try_it()
	ok(jb.tried == Scenario.ARENA_MAP and Arena.chosen != null and Arena.chosen.ground.rows == moat.ground.rows and Arena.chosen.sides.size() == 2 and Journey.active.steps[0].marks == [Vector2i(12, 8)] and Journey.active.steps[0].objective == "Hold the shrine",
			"Journeyforge plays it: the painted arena handed on, its marks and goal kept on the step (%s)" % jb.tried)
	DirAccess.remove_absolute(dir + "/moat_test.tres")
	Content.refresh()
	_done(forge)


# A refusal is words and the nearest ones; a side needs an arena, a mark a map and a cell on it; a scene is a map too (marks on it, no sides).
func test_scenario_verbs_refuse_with_words() -> void:
	var s := Scenario.new()
	var ops := ScenarioOps.new(s, ForgeLog.new())
	ok(ops.run(&"side", ["lancin"]).why == &"no_room" and ops.run(&"objective", ["1,1"]).why == &"no_room", "no map: no side, no mark")
	var r := ops.run(&"map", ["duell"])
	ok(not r.ok and r.why == &"bad_word" and "duel" in r.near, "an unknown map: the nearest (%s)" % [r.near])
	ops.say("map duel")
	ok(ops.run(&"objective", ["99,99"]).why == &"bad_word" and ops.run(&"side", ["nemez"]).near.has("nemes") and ops.run(&"unobjective", ["1,1"]).why == &"bad_word", "off the map, an unknown faction and an unmarked cell are refused")
	ops.say("map museum")
	ok(ops.run(&"side", ["lancin"]).why == &"no_room" and ops.run(&"objective", ["5,5"]).ok and s.marks == [Vector2i(5, 5)] and s.arena == null, "a scene takes marks, not sides")
	ops.say("map duel")
	ok(s.marks.is_empty(), "a new map takes the old one's marks away")


# wt4-journeys: pick a journey on Home's board, play step 1 (Venture on, a headless win), save, forget, load: Continue lands on step 2; the last step
# ends it. The shipped journey is on the list; a saved journey whose file is gone is dropped.
func test_a_picked_journey_is_saved_and_continue_resumes_it() -> void:
	Game.hero = {faction = lancin, role = load("res://Roles/fighter.tres"), name = "Brann"}
	var h: Home = load(Home.SCENE).instantiate()
	h.travels = false
	tree.root.add_child(h)
	h.pace = 0.0
	var all := Journey.all()
	var wet := all.filter(func(j: Journey) -> bool: return j.resource_path == "res://Journeys/wet_road.tres")
	ok(wet.size() == 1 and wet[0].name.ends_with(" ??") and wet[0].steps.size() == 3, "the shipped journey is listed, its name made up (??)")
	ok(h.feature(Home.NOTICES) and h.feature(Home.TAVERN), "Home has the Journeys board (and the Tavern's row as it was)")
	h.place(Home.NOTICES + Home.inward(Home.NOTICES))
	h.step(Vector2i.DOWN)
	var b: Button = h.menu.find_child("Journey_wet_road", true, false) if h.menu else null
	ok(b != null, "the board lists it")
	b.pressed.emit()
	ok(Journey.active == wet[0] and Journey.step == 0 and h.menu == null, "a pick takes it up at step 1")
	h.venture()  # step 1 played (a headless win: the next thing is Home again)
	ok(h.went == Scenario.ARENA_MAP and Arena.chosen.name == (load(DUEL) as ArenaSetup).name and Journey.step == 1, "Venture on: step 1")
	Save.save()
	Journey.active = null
	Journey.step = 0
	ok(Save.load_game() and Journey.active == wet[0] and Journey.step == 1, "the save keeps the journey and its next step")
	var e: Control = load("res://Scenes/entry.tscn").instantiate()
	Arena.chosen = null
	ok(e.journey_scene() == Scenario.ARENA_MAP and Arena.chosen.name == (load("res://Arenas/flooded_ruins.tres") as ArenaSetup).name, "Continue lands on step 2")
	e.free()
	Journey.step = 3
	Save.save()
	Journey.step = 0
	Save.load_game()
	ok(Journey.active == null, "a journey past its last step is not kept")
	var d := Save.pack()
	d.journey = {path = "res://Journeys/gone.tres", step = 1}
	Save.unpack(d)
	ok(Journey.active == null, "a journey whose file is gone is dropped")
	Journey.active = null
	Journey.step = 0
	Arena.chosen = null
	h.free()


# JourneyOps: the Journey tab's buttons and the same journey in words are one Journey with one recipe; refusals name the nearest words.
const SAID_JOURNEY := ["name Two Roads", "step duel", "step museum", "step bedlam", "move 3 1", "unstep 2", "party 3", "level 2", "carry pond shrine"]


func test_journey_words_make_the_same_journey_as_the_tab() -> void:
	ForgeTuning.current().merge_ms = 0
	var forge := await _forge()
	var jb: JourneyBuilder = forge.current
	jb.name_box.text_changed.emit("Two Roads")
	jb.add_step(load(DUEL))
	jb.add_step(load(MUSEUM))
	jb.add_step(load("res://Scenarios/bedlam.tres"))
	jb.move_step(2, -2)
	jb.remove_step(1)
	(jb.item as Journey).party_size = 3
	jb.form.note(&"party_size")
	(jb.item as Journey).start_level = 2
	jb.form.note(&"start_level")
	(jb.item as Journey).carry.assign([&"pond", &"shrine"])
	jb.form.note(&"carry")
	var said := Journey.new()
	var h := ForgeLog.new()
	var ops := JourneyOps.new(said, h)
	for l in SAID_JOURNEY:
		ok(ops.say(l).ok, "says: " + l)
	ok(ForgeLog.same_state(said, jb.item), "clicks and words are one journey (%s)" % [(said.steps.map(func(r: Resource) -> String: return Journey.step_name(r)))])
	ok(h.recipe_text("journey") == jb.history.recipe_text("journey"), "...with one recipe")
	var r := ops.say("step musem")
	ok(not r.ok and r.why == &"bad_word" and "museum" in r.near, "a misspelt step names the nearest (%s)" % [r.near])
	ok(not ops.say("party 99").ok and not ops.say("unstep 9").ok and not ops.say("sprint").ok, "out of range and unknown verbs are refused")
	ok(said.steps.size() == 2 and said.party_size == 3, "a refusal changes nothing")
	_done(forge)


# Every shipped Scenario has an icon that loads (placeholder art at Icons/Scenarios/<id>.png, Util/icon.py scenario), and the start screen's list shows it.
func test_every_scenario_has_an_icon_and_the_list_shows_it() -> void:
	var all := Scenario.all()
	ok(all.size() >= 6, "the shipped scenarios (%d)" % all.size())
	for s: Scenario in all:
		ok(s.icon != null and s.icon.get_width() > 0, "%s has an icon that loads" % s.name)
	var e: Control = load("res://Scenes/entry.tscn").instantiate()
	e.next_scene = ""
	tree.root.add_child(e)
	var shown := 0
	for b: Button in (e.get_node("%Scenario") as Choice).get_node("%Options").get_children():
		if b.icon != null:
			shown += 1
	ok(shown >= all.size(), "the list's rows show them (%d of %d)" % [shown, all.size()])
	e.free()
