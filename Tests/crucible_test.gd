extends Test

# The Crucible (w94-crucible, docs/plans/w94-crucible.md): Home's anvil opens the hub of forges, a forge's gate dims its tile in a release build and
# never in a debug one, every way back returns to the hub and the hub's to the anvil, and the Sound Lab's audition buttons sound only what they play.

var TMP := "user://crucible_test_%d/" % OS.get_process_id()  # (a folder per run: concurrent suites share user://)


func _home() -> Home:
	var h: Home = load("res://Scenes/home.tscn").instantiate()
	h.travels = false
	tree.root.add_child(h)
	h.pace = 0.0
	return h


func _hub() -> Crucible:
	var c: Crucible = load(Crucible.SCENE).instantiate()
	c.travels = false
	tree.root.add_child(c)
	return c


func _back(e := &"ui_cancel") -> InputEventAction:
	var a := InputEventAction.new()
	a.action = e
	a.pressed = true
	return a


# Home lists its options in one table, and stepping onto the anvil's cell leaves for the Crucible.
func test_door() -> void:
	var h := _home()
	var cells: Array = h.features().map(func(f: Dictionary) -> Vector2i: return f.cell)
	ok(cells.size() == 6 and Home.NOTICES in cells and Home.CRUCIBLE in cells and Home.TAVERN in cells and Home.ARENA in cells and cells.all(h.feature) and h.features().all(func(f: Dictionary) -> bool: return f.label != "" and f.mark.is_valid() and f.open.is_valid()),
			"one table: the Library, the bench, the anvil, the Arena's banner, the Tavern's door, the journeys board (%s)" % [cells])
	h.place(Home.CRUCIBLE + Home.inward(Home.CRUCIBLE))
	h.step(-Home.inward(Home.CRUCIBLE))
	ok(h.went == Crucible.SCENE, "the anvil opens the Crucible (%s)" % h.went)
	h.free()


# A forge's tile shows once its scene exists (the UI builder, in debug builds); a gate or the door's lock dims it in a release build and never in a debug one,
# and a press on a locked tile opens nothing.
func test_lock() -> void:
	var c := _hub()
	var fine := true
	for f in Crucible.FORGES:
		var shows: bool = ResourceLoader.exists(f.scene) and (c.debug or not f.get("debug", false))
		fine = fine and (c.tile(f.id) != null) == shows
	ok(fine and c.tile(&"skillforge") != null and c.tile(&"sound") != null, "a tile for each forge whose scene exists")
	var t := CrucibleTuning.current()
	c.debug = false
	c.build()
	ok(c.tile(&"ui") == null and c.grid.get_children().all(func(x: Crucible.Tile) -> bool: return not x.locked), "release: every default is open, the UI builder not shown")
	t.gates[&"skillforge"] = &"level_5"
	c.build()
	ok(c.tile(&"skillforge").locked and not c.tile(&"soulforge").locked, "a gate with no rule met: that forge's tile is locked, release")
	c.tile(&"skillforge").pressed.emit()
	ok(c.went == "", "and a press opens nothing")
	c.debug = true
	c.build()
	ok(c.tile(&"skillforge") != null and not c.tile(&"skillforge").locked and c.tile(&"ui") != null, "debug: open all the same")
	t.gates.erase(&"skillforge")
	t.locked = true
	c.debug = false
	c.build()
	ok(c.grid.get_children().all(func(x: Crucible.Tile) -> bool: return x.locked), "the door's lock: every tile")
	t.locked = false
	c.free()


# Every way back: the hub's goes to Home beside the anvil (a button, Esc or B), a hosted Sound Lab's closes into the hub, and each forge's scene
# names the hub as its own.
func test_back() -> void:
	var c := _hub()
	c._unhandled_input(_back())
	ok(c.went == Home.SCENE and Home.arrive == Home.CRUCIBLE + Home.inward(Home.CRUCIBLE), "B or Esc: Home, with the walker beside the anvil")
	var h := _home()
	ok(h.cell == Home.CRUCIBLE + Home.inward(Home.CRUCIBLE), "and there it stands (%s)" % h.cell)
	h.free()
	c.went = ""
	c.open_forge(&"sound")
	ok(c.lab != null and not c._main.visible and c.went == "", "the Sound Lab opens in place")
	c.lab.closed.emit()
	ok(c.lab == null and c._main.visible, "its close brings the tiles back")
	c.free()
	var strays := []
	for f in Crucible.FORGES:
		if f.get("hosted", false) or not ResourceLoader.exists(f.scene):
			continue
		var s: Node = load(f.scene).instantiate()
		if s.get("back_scene") != Crucible.SCENE:
			strays.append(f.id)
		s.free()
	ok(strays.is_empty(), "each forge returns to the hub: %s" % [strays])


# The Sound Lab's audition buttons make the sound they audition, with no press click over it; any other button of the Lab still clicks.
func test_audition() -> void:
	var h := UiFeel.hub
	var mine := h == null
	if mine:
		h = UiFeel.new()
		tree.root.add_child(h)
	var lab: SoundLab = load("res://Scenes/SoundLab/sound_lab.tscn").instantiate()
	lab.dirs = {}
	for k in ["audio", "cues", "scenes", "library", "user", "user_cues", "draft"]:
		lab.dirs[k] = TMP + k + "/"
	lab.dirs.manifest = TMP + "library/manifest.json"
	tree.root.add_child(lab)
	var press := func(text: String) -> Array:
		h._at.clear()
		Feedback.fired.clear()
		for b: Button in lab.find_children("*", "Button", true, false):
			if b.text == text:
				b.pressed.emit()
		return Feedback.fired.map(func(f: Dictionary) -> StringName: return f.cue)
	var quiet := true
	for text in ["Play", "As UI", "As hit", "As cue"]:
		quiet = quiet and press.call(text).is_empty()
		lab.stop()
	ok(quiet, "Play, As UI, As hit and As cue fire no UI cue")
	ok(press.call("Undo") == [&"ui_press"], "Undo still clicks")
	lab.free()
	if mine:
		h.free()
	clean()


func clean(dir := TMP) -> void:
	if not DirAccess.dir_exists_absolute(dir):
		return
	for sub in DirAccess.get_directories_at(dir):
		clean(dir + sub + "/")
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir + f)
	DirAccess.remove_absolute(dir)
