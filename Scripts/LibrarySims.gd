class_name LibrarySims
extends Control

# The Library's sim desk (open at Library level LibraryTuning.sim_level; BuildSim): pick a saved build and how many of it, how many of each
# bestiary entry it faces, and how many seeded fights; Run plays them a frame at a time (the screen stays live; Stop, and the time cap, end it)
# and shows the win rate and the build side's hit points left. Back is `closed`.

signal closed

var pick: OptionButton  # the saved build
var mates: SpinBox  # how many of it
var seeds: SpinBox
var foe_level: SpinBox  # the level the foes are brought to (set to the build's on picking one)
var arena: OptionButton  # the ground, one of BuildSim.ARENAS
var counts: Array[SpinBox] = []  # per bestiary entry, how many it fields (0: none)
var entries: Array[Dictionary] = []
var sim: BuildSim
var run_button: Button
var result: VBoxContainer  # the tally, once there is one
var _col: VBoxContainer


func _ready() -> void:
	name = &"LibrarySims"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var t := LibraryTuning.current()
	_col = LibraryDesk.frame(self, "Sims")
	var saved := Builds.all()
	var head := HBoxContainer.new()
	head.add_theme_constant_override(&"separation", 6)
	pick = OptionButton.new()
	pick.name = "Build"
	for b in saved:
		pick.add_item("%s  Lv %d" % [b.get("name", ""), int(b.get("level", 1))])
	head.add_child(pick)
	mates = _spin("Mates", 1, t.sim_side_max, 1, head, "Units of the build")
	foe_level = _spin("FoeLevel", 1, Unit.MAX_LEVEL, 1, head, "The foes' level")
	foe_level.prefix = "Foe Lv"
	pick.item_selected.connect(func(i: int) -> void: foe_level.value = int(saved[i].get("level", 1)))
	if not saved.is_empty():
		foe_level.value = int(saved[0].get("level", 1))
	arena = OptionButton.new()
	arena.name = "Arena"
	arena.tooltip_text = "The ground"
	for a in BuildSim.ARENAS:
		arena.add_item(String(a).capitalize())
	head.add_child(arena)
	_col.add_child(head)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 120)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var list := VBoxContainer.new()
	list.name = "Foes"
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	_col.add_child(scroll)
	entries = Bestiary.entries()
	for i in entries.size():
		var row := HBoxContainer.new()
		var look := Bestiary.look(entries[i])
		row.add_child(LibraryDesk.icon_rect(look.icon, 22.0))
		var nm := Label.new()
		nm.text = look.name
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(nm)
		counts.append(_spin("Foe%d" % i, 0, t.sim_side_max, 0, row, "How many fight"))
		list.add_child(row)
	if entries.is_empty() or saved.is_empty():
		var none := Label.new()
		none.theme_type_variation = &"Muted"
		none.text = "No builds" if saved.is_empty() else "No bestiary"
		list.add_child(none)
	var bar := HBoxContainer.new()
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_theme_constant_override(&"separation", 6)
	seeds = _spin("Seeds", 1, t.sim_seeds_max, t.sim_seeds, bar, "Fights, one seed each")
	run_button = Button.new()
	run_button.name = "Run"
	run_button.text = "Run"
	run_button.theme_type_variation = &"Primary"
	run_button.disabled = saved.is_empty() or entries.is_empty()
	run_button.pressed.connect(run)
	bar.add_child(run_button)
	var back := Button.new()
	back.name = "Back"
	back.text = "Back"
	back.pressed.connect(func() -> void:
		if sim:
			sim.stop()
		closed.emit())
	bar.add_child(back)
	_col.add_child(bar)
	(run_button if not run_button.disabled else back).grab_focus.call_deferred()


func _spin(id: String, lo: int, hi: int, at: int, into: Control, tip: String) -> SpinBox:
	var s := SpinBox.new()
	s.name = id
	s.min_value = lo
	s.max_value = hi
	s.value = at
	s.tooltip_text = tip
	if id == "Seeds":
		s.suffix = "fights"
	else:
		s.prefix = "x"
	into.add_child(s)
	return s


# The foes asked for: [{scene, count}] of the entries with a count.
func asked() -> Array:
	var out := []
	for i in counts.size():
		if int(counts[i].value) > 0:
			out.append({scene = entries[i].scene, count = int(counts[i].value)})
	return out


# Runs the sim as set (a coroutine; the tally shows when it ends). Nothing to run without a build and a foe.
func run() -> Dictionary:
	var saved := Builds.all()
	var foes := asked()
	if sim or saved.is_empty() or foes.is_empty() or pick.selected < 0:
		return {}
	sim = BuildSim.new()
	sim.build = saved[pick.selected]
	sim.mates = int(mates.value)
	sim.foes = foes
	sim.seeds = int(seeds.value)
	sim.foe_level = int(foe_level.value)
	sim.arena = BuildSim.ARENAS[arena.selected]
	add_child(sim)
	run_button.disabled = true
	_clear_result()
	var wait := Label.new()
	wait.name = "Wait"
	wait.text = "0 / %d" % sim.seeds
	sim.progress.connect(func(done: int, of: int) -> void: wait.text = "%d / %d" % [done, of])
	_col.add_child(wait)
	var r: Dictionary = await sim.run()
	sim.queue_free()
	sim = null
	wait.free()
	run_button.disabled = false
	_show(r, saved[pick.selected] if pick.selected >= 0 and pick.selected < saved.size() else {}, foes)
	return r


func _clear_result() -> void:
	if result:
		result.free()
		result = null


# The tally as numbers: wins of fights and their share, the hit points left, the rounds it took; the build and its foes as pictures.
func _show(r: Dictionary, b: Dictionary, foes: Array) -> void:
	result = VBoxContainer.new()
	result.name = "Result"
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", 8)
	result.add_child(row)
	var role: Role = load(b.role) if b.has("role") and ResourceLoader.exists(b.role) else null
	row.add_child(LibraryDesk.icon_rect(role.look if role else null, 24.0))
	var vs := Label.new()
	vs.text = "x%d  vs" % int(mates.value)
	vs.theme_type_variation = &"Muted"
	row.add_child(vs)
	for f in foes:
		var look := Bestiary.look({scene = f.scene, id = f.scene.get_file().get_basename()})
		row.add_child(LibraryDesk.icon_rect(look.icon, 24.0))
		var n := Label.new()
		n.text = "x%d" % f.count
		n.theme_type_variation = &"Muted"
		row.add_child(n)
	var nums := HBoxContainer.new()
	nums.name = "Numbers"
	nums.alignment = BoxContainer.ALIGNMENT_CENTER
	nums.add_theme_constant_override(&"separation", 14)
	for pair in [["Wins", "Won %d / %d" % [r.wins, r.fights], "Fights won"], ["Rate", "Rate %d%%" % roundi(r.rate * 100.0), "Win rate"],
			["Hp", "HP %d%%" % roundi(r.hp * 100.0), "Hit points the build side has left, over every fight"], ["Rounds", "Rounds %.1f" % r.rounds, "Rounds a fight took"]]:
		var l := Label.new()
		l.name = pair[0]
		l.text = pair[1]
		l.tooltip_text = pair[2]
		l.add_theme_color_override(&"font_color", Ui.GOLD if pair[0] == "Rate" else Color.WHITE)
		nums.add_child(l)
	if r.capped:
		var cut := Label.new()
		cut.name = "Capped"
		cut.text = "%d of %d" % [r.fights, r.wanted]
		cut.tooltip_text = "Stopped at the time limit"
		cut.theme_type_variation = &"Muted"
		nums.add_child(cut)
	result.add_child(nums)
	_col.add_child(result)
	_col.move_child(result, _col.get_child_count() - 2)  # (above the buttons)
