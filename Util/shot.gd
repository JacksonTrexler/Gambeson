extends SceneTree
# A screenshot driver for the HUD (not part of the game): the first class's battle on a window of a given size, saved once the picture has settled.
#   godot --path . -s Util/shot.gd -- <out.png> <WxH> [turn] [log] [bottom] [mobile] [uses] [skills=N] [pan=x,y] [entry|settings:<Tab>|entrysave|party]
# prep (default): the preparation phase. turn: waits out the opening (preparation, the roll, the allies' own moves) until it is the player's
# turn with End turn lit and the HUD quiet for a second, so no turn shot catches it greyed. log: the log window open. bottom: the skills bar
# along the bottom. mobile: the mobile input scheme. skills=N: the leader's hotbar filled up to N skills (the rows wrapping and shrinking).
const QUIET := 60  # frames the turn's conditions must hold in a row


func _initialize() -> void:
	load("res://Scripts/Prefs.gd").SAVE = "user://settings_shot.cfg"  # never the player's own settings
	change_scene_to_file.call_deferred("res://Scenes/entry.tscn")
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var wh := args[1].split("x")
	var want := Vector2i(int(wh[0]), int(wh[1]))
	await create_timer(1.5).timeout
	for k in 200:  # full screen settles first; then a borderless window of the size asked
		if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_WINDOWED:
			break
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		await create_timer(0.3).timeout
	await create_timer(0.5).timeout
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
	DisplayServer.window_set_size(want)
	DisplayServer.window_set_position(Vector2i.ZERO)
	await create_timer(0.5).timeout
	var entry := current_scene
	for a in args:  # a screen of the entry scene instead of a battle: entry (the Choice screen), settings[:Tab], entrysave, party
		if a == "entry" or a.begins_with("settings"):
			if a.begins_with("settings"):
				entry.options.pressed.emit()
				var tabs: TabContainer = entry.settings.find_child("Tabs", true, false)
				for i in tabs.get_tab_count():
					if a.contains(":") and tabs.get_child(i).name == a.get_slice(":", 1):
						tabs.current_tab = i
			await _save(args[0])
			return
		if a == "entrysave" or a == "party":
			entry.role.pick(entry.roles[0])
			entry.next_scene = ""
			entry._play()
			entry._show_save()
			for i in 3:
				await process_frame
			if a == "party":
				entry.open_party()
			await _save(args[0])
			return
	entry.role.pick(entry.roles[0])
	entry._play()
	var hud: Node = null
	while hud == null:
		await process_frame
		hud = get_first_node_in_group(&"hud")
	for i in 40:
		await process_frame
	if args.has("uses"):  # the leader holds Surveys, Evaluates and Inquisitions (the preparation box's rows)
		var u: Unit = hud.command.leader
		for id in ["surveyor", "evaluator", "inquisitor"]:
			var sl := Slot.new()
			sl.skill = load("res://Skills/%s.tres" % id)
			sl.rank = 2
			u.learned.append(sl)
			u.extra_slots += 1
			u.hotbar.append(sl.skill)
		u.sync_bar()
		hud._mark()
		hud._refresh()
		print("USES ", hud.phase_box.said(), " ", u.learned.size(), " ", Prep.total(u, &"survey"))
	if args.has("mobile"):
		var t := InputEventScreenTouch.new()
		t.pressed = true
		root.get_node("Controls")._input(t)
	if args.has("bottom"):
		var pick: OptionButton = hud.settings.layout_picker
		pick.select(2)
		pick.item_selected.emit(2)
	for a in args:
		if a.begins_with("skills="):
			_fill(hud, int(a.get_slice("=", 1)))
	if args.has("turn"):
		hud.begin_battle()
		var held := 0
		var n := 0
		while held < QUIET and n < 3000:
			await process_frame
			n += 1
			var ready: bool = hud.my_turn() and not hud.busy and not hud.get_node("%Initiative").visible and not hud.end_button.disabled and not hud._opening and not hud.beat_hold
			held = held + 1 if ready else 0
		for i in 120:  # the turn band has gone
			await process_frame
		hud.select(null)
	for a in args:
		if a.begins_with("pan="):  # the camera pushed by x,y world pixels (the map's far edge, clear of the bars?)
			var v := a.get_slice("=", 1).split(",")
			root.get_viewport().get_camera_2d().pan(Vector2(float(v[0]), float(v[1])))
	if args.has("log"):
		hud.toggle_log()
	await _save(args[0], hud)


func _save(path: String, hud: Node = null) -> void:
	for i in 20:
		await process_frame
	root.get_texture().get_image().save_png(path)
	print("SHOT ", path, " win ", root.size, " vis ", root.get_visible_rect().size, " end disabled ", hud.end_button.disabled if hud else "-")
	quit()


# Gives the leader skills until its hotbar holds n, and selects it (the bar shows the selected unit's).
func _fill(hud: Node, n: int) -> void:
	var u: Unit = hud.command.leader
	u.extra_slots += maxi(n - u.bar_size(), 0)
	var all := DirAccess.get_files_at("res://Skills")
	for f in all:
		if u.hotbar.filter(func(x): return x != null).size() >= n:
			break
		if not f.ends_with(".tres"):
			continue
		var s := load("res://Skills/" + f) as Skill
		if s and s.fits_bar() and not u.hotbar.has(s):
			var i := u.hotbar.find(null)
			if i >= 0:
				u.hotbar[i] = s
			else:
				u.hotbar.append(s)
	hud.select(u)
