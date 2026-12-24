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
	ok(st.history.events.any(func(e: Dictionary) -> bool: return e.t == "Scene" and e.v == ["Museum"]), "the scene pick is an event")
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
