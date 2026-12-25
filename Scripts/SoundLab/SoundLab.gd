class_name SoundLab
extends Control

# The Sound Lab (./gsound, Util/god sound; Scenes/SoundLab/sound_lab.tscn): audition the sound library, shape a sound into a Cue
# (volume, pitch, variance, trim, fades, dead zones, loop, bus: all CueSound fields, so what Feedback plays is what this previews),
# hear it as a UI click, a hit or its cue's real firing, then save the Cue or export it (SoundExport: the .tres, a baked WAV, a player
# scene). Library sounds an agent picked are reviewed here (Keep, Reject: the manifest's "review"). A Control that works embedded
# (the forge hub hosts it): it never assumes it is the root, and asks to close by `closed`. How-to: docs/help/sounds.md.

signal closed

const DRAFT_EVERY := 0.5  # seconds after an edit before the working cue is saved as the draft
const DEAD_ZONE := 0.05  # seconds a D-key dead zone spans, centred on the playhead
const SWEEP := 5  # fires of a cue's preview across its pitch range...
const SWEEP_GAP := 0.18  # ...seconds apart (or its cooldown, if longer)
const WIDE_GRID := 440.0  # design px of screen from which the sliders sit in two columns (wide 480, mac 504, mac_big 512)
const FILTERS := ["All", "Cues", "Sounds", "Unreviewed", "Kept", "Rejected"]
const REVIEW_COLOR := {"unreviewed": Ui.GOLD, "kept": Ui.FRIEND, "rejected": Ui.FOE}

var dirs := {}  # SoundLibrary.dirs() unless set before _ready (a test, a host)
var undo := UndoRedo.new()
var cue: Cue
var sound: CueSound
var stream_i := 0
var origin := ""  # the file the working cue came from
var frames := PackedVector2Array()  # the source stream decoded (the wave draws it)
var entries: Array[Dictionary] = []

var _search: LineEdit
var _filter: OptionButton
var _list: Tree
var _name: LineEdit
var _wave: SoundWave
var _scroll: HScrollBar
var _play: Button
var _time: Label
var _loop: CheckButton
var _bus: OptionButton
var _streams: OptionButton
var _review: HBoxContainer
var _review_info: Label
var _status: Label
var _body: BoxContainer
var _grid: GridContainer
var _rows := {}  # field -> [HSlider, SpinBox, row]
var _player: AudioStreamPlayer
var _playing_from := 0.0  # source seconds the preview's stream starts at
var _syncing := false
var _dragging := ""  # the slider field mid-drag
var _gesture := 0
var _draft_timer: Timer
var _sweep_id := 0


func _ready() -> void:
	if dirs.is_empty():
		dirs = SoundLibrary.dirs()
	theme = Ui.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_player = AudioStreamPlayer.new()
	add_child(_player)
	_draft_timer = Timer.new()
	_draft_timer.one_shot = true
	_draft_timer.wait_time = DRAFT_EVERY
	_draft_timer.timeout.connect(save_draft)
	add_child(_draft_timer)
	_build()
	refresh_library()
	if not restore_draft():
		new_cue(null, "sound")
	undo.clear_history()
	_sync_ui()
	_layout()


func _exit_tree() -> void:
	if _draft_timer and not _draft_timer.is_stopped():
		save_draft()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and _body:
		_layout()
	elif what == NOTIFICATION_PREDELETE:
		undo.free()


# Side by side when there's width, the library over the editor when tall (portrait).
func _layout() -> void:
	_body.vertical = size.x < size.y
	_grid.columns = 6 if _body.vertical or size.x >= WIDE_GRID else 3  # two columns of sliders when the editor has the width


# --- Building the screen

func _build() -> void:
	var bg := Panel.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 4)
	add_child(margin)
	var col := VBoxContainer.new()
	margin.add_child(col)

	var top := HBoxContainer.new()
	col.add_child(top)
	var title := Label.new()
	title.text = "Sounds"
	title.theme_type_variation = &"Title"
	top.add_child(title)
	_name = LineEdit.new()
	_name.placeholder_text = "name"
	_name.custom_minimum_size.x = 70
	_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name.text_submitted.connect(func(_t: String) -> void: _name.release_focus())
	top.add_child(_name)
	_status = Label.new()  # the last file written, or what failed
	_status.theme_type_variation = &"Muted"
	_status.custom_minimum_size.x = 40
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status.size_flags_stretch_ratio = 0.6
	_status.clip_text = true
	_status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	top.add_child(_status)
	_button(top, "Undo", undo_step, "Ctrl+Z")
	_button(top, "Redo", redo_step, "Ctrl+Shift+Z")
	_button(top, "Save", save_cue, "Ctrl+S")
	_button(top, "Export", export_all, "Ctrl+E").theme_type_variation = &"Primary"

	_body = BoxContainer.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(_body)

	var lib := VBoxContainer.new()
	lib.custom_minimum_size = Vector2(120, 60)
	lib.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lib.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lib.size_flags_stretch_ratio = 0.45
	_body.add_child(lib)
	var find := HBoxContainer.new()
	lib.add_child(find)
	_search = LineEdit.new()
	_search.placeholder_text = "search  /"
	_search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_search.clear_button_enabled = true
	_search.text_changed.connect(func(_t: String) -> void: _fill_list())
	_search.text_submitted.connect(func(_t: String) -> void: _activate_first())
	_search.gui_input.connect(_search_input)
	find.add_child(_search)
	_filter = OptionButton.new()
	for f in FILTERS:
		_filter.add_item(f)
	_filter.item_selected.connect(func(_i: int) -> void: _fill_list())
	find.add_child(_filter)
	_list = Tree.new()
	_list.hide_root = true
	_list.columns = 2
	_list.set_column_expand(1, false)
	_list.set_column_custom_minimum_width(1, 22)
	_list.select_mode = Tree.SELECT_ROW
	_list.add_theme_constant_override("item_margin", 0)  # a flat list: no indent under the hidden root
	_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list.item_selected.connect(_on_pick)
	_list.item_activated.connect(func() -> void: _open_selected())
	lib.add_child(_list)
	_review = HBoxContainer.new()
	lib.add_child(_review)
	_review_info = Label.new()
	_review_info.theme_type_variation = &"Muted"
	_review_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_review_info.clip_text = true
	_review_info.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_review.add_child(_review_info)
	_button(_review, "Keep", func() -> void: review_selected("kept"), "K")
	_button(_review, "Reject", func() -> void: review_selected("rejected"), "X")

	var ed := VBoxContainer.new()
	ed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ed.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_child(ed)
	_wave = SoundWave.new()
	_wave.custom_minimum_size = Vector2(160, 56)
	_wave.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_wave.size_flags_stretch_ratio = 0.6
	_wave.edited.connect(_edit)
	_wave.seeked.connect(seek)
	_wave.view_changed.connect(_sync_scroll)
	ed.add_child(_wave)
	_scroll = HScrollBar.new()
	_scroll.step = 0.0
	_scroll.value_changed.connect(func(v: float) -> void:
		if not _syncing:
			_wave.scroll_to(v))
	ed.add_child(_scroll)

	var transport := HBoxContainer.new()
	ed.add_child(transport)
	_play = _button(transport, "Play", toggle_play, "Space", true)
	_time = Label.new()
	_time.theme_type_variation = &"Muted"
	_time.custom_minimum_size.x = 50
	transport.add_child(_time)
	_button(transport, "As UI", func() -> void: preview(&"ui"), "1", true)
	_button(transport, "As hit", func() -> void: preview(&"hit"), "2", true)
	_button(transport, "As cue", func() -> void: preview(&"cue"), "3", true)
	_streams = OptionButton.new()
	_streams.item_selected.connect(func(i: int) -> void: _pick_stream(i))
	transport.add_child(_streams)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	transport.add_child(gap)
	_loop = CheckButton.new()
	_loop.text = "Loop"
	_loop.toggled.connect(func(on: bool) -> void:
		if not _syncing:
			_edit({loop = on}, ""))
	transport.add_child(_loop)
	_bus = OptionButton.new()
	for i in AudioServer.bus_count:
		_bus.add_item(AudioServer.get_bus_name(i))
	_bus.item_selected.connect(func(i: int) -> void:
		if not _syncing:
			_edit({bus = StringName(_bus.get_item_text(i))}, ""))
	transport.add_child(_bus)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	ed.add_child(scroll)
	var grid := GridContainer.new()
	_grid = grid
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(grid)
	_slider(grid, "volume_db", "Volume dB", -40.0, 12.0, 0.1)
	_slider(grid, "pitch_from", "Pitch", 0.25, 4.0, 0.01)
	_slider(grid, "pitch_to", "Pitch to", 0.25, 4.0, 0.01)
	_slider(grid, "pitch_variance", "Variance", 0.0, 0.5, 0.005)
	_slider(grid, "trim_start", "Trim in", 0.0, 1.0, 0.001)
	_slider(grid, "trim_end", "Trim out", 0.0, 1.0, 0.001)
	_slider(grid, "fade_in", "Fade in", 0.0, 1.0, 0.001)
	_slider(grid, "fade_out", "Fade out", 0.0, 1.0, 0.001)



func _button(parent: Node, text: String, then: Callable, keys := "", silent := false) -> Button:
	var b := Button.new()
	b.text = text
	if silent:
		b.set_meta(UiFeel.SILENT, true)  # an audition: the press click would cover the sound it plays
	if keys != "":
		b.tooltip_text = keys
	b.pressed.connect(then)
	parent.add_child(b)
	return b


func _slider(grid: GridContainer, field: String, text: String, lo: float, hi: float, step: float) -> void:
	var l := Label.new()
	l.text = text
	grid.add_child(l)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.custom_minimum_size.x = 60
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	grid.add_child(s)
	var n := SpinBox.new()
	n.min_value = lo
	n.max_value = hi
	n.step = step
	n.allow_greater = field == "volume_db"
	n.custom_minimum_size.x = 48
	n.select_all_on_focus = true
	grid.add_child(n)
	_rows[field] = [s, n, l]
	s.drag_started.connect(func() -> void:
		_dragging = field
		_gesture += 1)
	s.drag_ended.connect(func(_changed: bool) -> void: _dragging = "")
	s.value_changed.connect(func(v: float) -> void: _field_changed(field, v, true))
	n.value_changed.connect(func(v: float) -> void: _field_changed(field, v, false))


func _field_changed(field: String, v: float, from_slider: bool) -> void:
	if _syncing:
		return
	_syncing = true
	(_rows[field][1 if from_slider else 0] as Range).set_value_no_signal(v)
	_syncing = false
	if field == "trim_end" and v >= _wave.length - 0.0005:
		v = 0.0  # the whole way out reads as no trim
	_edit({field: v}, "%s#%d" % [field, _gesture] if from_slider and _dragging == field else "")


# --- The working cue

# A fresh cue around a stream (null: none yet), named.
func new_cue(stream: AudioStream, name: String) -> void:
	cue = Cue.new()
	sound = CueSound.new()
	sound.bus = &"SFX"
	if stream:
		sound.streams = [stream] as Array[AudioStream]
	cue.components = [sound] as Array[CueComponent]
	_set_name(name)
	origin = stream.resource_path if stream else ""
	_load_source(0)


# Opens a library entry into the editor: a cue as it is (a copy: the game's stays untouched until saved), a sound in a new cue.
func open(e: Dictionary) -> void:
	stop()
	if e.kind == &"cue":
		var c: Cue = load(e.path)
		if c == null:
			return
		cue = c.duplicate(true)
		sound = SoundExport.sound_of(cue)
		_set_name(e.name)
		origin = e.path
		_load_source(0)
	else:
		new_cue(SoundLibrary.stream(e.path), e.name)
		origin = e.path
	undo.clear_history()
	_sync_ui()
	_dirty()


func _set_name(n: String) -> void:
	if _name:
		_name.text = n


func cue_name() -> String:
	return SoundExport.id(_name.text)


func current_stream() -> AudioStream:
	return sound.streams[stream_i] if sound and stream_i < sound.streams.size() else null


func _load_source(i: int) -> void:
	stream_i = clampi(i, 0, maxi(sound.streams.size() - 1, 0))
	frames = SoundShape.decode(current_stream())
	_wave.set_source(frames)
	_wave.set_shaping(sound.shaping())
	_streams.clear()
	for k in sound.streams.size():
		var st := sound.streams[k]
		_streams.add_item(st.resource_path.get_file().get_basename() if st and st.resource_path != "" else "stream %d" % (k + 1))
	_streams.visible = sound.streams.size() > 1
	if sound.streams.size() > 0:
		_streams.select(stream_i)
	var len := maxf(_wave.length, 0.001)
	for f in ["trim_start", "trim_end", "fade_in", "fade_out"]:
		for r: Range in [_rows[f][0], _rows[f][1]]:
			r.max_value = len
	seek(0.0)


func _pick_stream(i: int) -> void:
	stop()
	_load_source(i)


# The fields an edit can touch, as they stand.
func state() -> Dictionary:
	return {volume_db = sound.volume_db, pitch_from = sound.pitch_from, pitch_to = sound.pitch_to, pitch_variance = sound.pitch_variance,
		trim_start = sound.trim_start, trim_end = sound.trim_end, fade_in = sound.fade_in, fade_out = sound.fade_out,
		dead_zones = sound.dead_zones.duplicate(), loop = sound.loop, bus = sound.bus}


func set_state(s: Dictionary) -> void:
	for k: String in s:
		sound.set(k, s[k].duplicate() if s[k] is PackedVector2Array else s[k])
	_sync_ui()
	_dirty()


# One edit, undoable; edits sharing a gesture (a drag) merge into one step.
func _edit(patch: Dictionary, gesture: String) -> void:
	var was := state()
	var old := {}
	for k: String in patch:
		old[k] = was[k]
	undo.create_action("edit " + gesture, UndoRedo.MERGE_ENDS if gesture != "" else UndoRedo.MERGE_DISABLE)
	undo.add_do_method(set_state.bind(patch.duplicate(true)))
	undo.add_undo_method(set_state.bind(old))
	undo.commit_action()


func undo_step() -> void:
	undo.undo()


func redo_step() -> void:
	undo.redo()


func _sync_ui() -> void:
	if sound == null or _wave == null:
		return
	_syncing = true
	var s := state()
	for f: String in _rows:
		var v: float = s[f]
		if f == "trim_end" and v <= 0.0:
			v = _wave.length
		if f == "pitch_variance":
			v = sound.variance()  # -1 shows as the game's own jitter, its label dimmed till set
			_rows[f][2].modulate = Color(1, 1, 1, 0.55) if sound.pitch_variance < 0.0 else Color.WHITE
		for r: Range in [_rows[f][0], _rows[f][1]]:
			r.set_value_no_signal(v)
	for k in 3:
		_rows.pitch_to[k].visible = sound.pitch_by != &""
	_loop.set_pressed_no_signal(sound.loop)
	for i in _bus.item_count:
		if _bus.get_item_text(i) == String(sound.bus):
			_bus.select(i)
	_wave.set_shaping(sound.shaping())
	_syncing = false
	_sync_time()


func _sync_scroll() -> void:
	_syncing = true
	_scroll.max_value = maxf(_wave.length, 0.001)
	_scroll.page = _wave.view_len
	_scroll.value = _wave.view_from
	_scroll.visible = _wave.view_len < _wave.length - 0.0001
	_syncing = false


func _sync_time() -> void:
	_time.text = "%.3f / %.3f" % [_wave.playhead, _wave.length]


# --- Playing

# What plays: the cue's sound shaped exactly as Feedback would play it.
func preview_stream() -> AudioStream:
	return sound.shaped(current_stream())


func toggle_play() -> void:
	if _player.playing:
		stop()
	else:
		play()


func play(bus := &"", pitch := -1.0) -> void:
	var st := preview_stream()
	if st == null:
		return
	var f := SoundShape.fields(sound.shaping(), _wave.length)
	var from: float = _wave.playhead if _wave.playhead >= f.trim_start and _wave.playhead < f.trim_end - 0.001 else f.trim_start
	_playing_from = f.trim_start if sound.is_shaped() else 0.0
	_player.stream = st
	_player.bus = bus if bus != &"" else sound.bus
	_player.volume_db = sound.volume_db
	_player.pitch_scale = maxf(pitch if pitch > 0.0 else sound.pitch_from, 0.05)
	_player.play(from - _playing_from)
	_play.text = "Stop"


func stop() -> void:
	_sweep_id += 1
	if _player:
		_player.stop()
	if _play:
		_play.text = "Play"


func seek(t: float) -> void:
	_wave.set_playhead(clampf(t, 0.0, _wave.length))
	_sync_time()
	if _player.playing:
		play(_player.bus, _player.pitch_scale)


func _process(_delta: float) -> void:
	if _player.playing and _playing_from >= 0.0:
		_wave.set_playhead(_playing_from + _player.get_playback_position())
		_sync_time()
	elif _play.text == "Stop":
		_play.text = "Play"


# Hears it in context: as a UI click (UI bus, no variance), as a hit (SFX bus, the variance), or as its cue really fires (the
# working Cue through the FeedbackHub's pool, swept across its pitch range: the ctx a real trigger hands it).
func preview(as_what: StringName) -> void:
	stop()
	match as_what:
		&"ui":
			seek(0.0)
			play(&"UI", sound.pitch_from)
		&"hit":
			var v := sound.variance()
			seek(0.0)
			play(&"SFX", sound.pitch_from * randf_range(1.0 - v, 1.0 + v))
		&"cue":
			_sweep()


func sweep_ctx() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for k in SWEEP:
		var x := float(k) / (SWEEP - 1)
		var ctx := {}
		if sound.pitch_by != &"":
			ctx[sound.pitch_by] = sound.pitch_keys[mini(int(x * sound.pitch_keys.size()), sound.pitch_keys.size() - 1)] if not sound.pitch_keys.is_empty() else lerpf(sound.by_from, sound.by_to, x)
		if sound.pick_by != &"" and not sound.pick_keys.is_empty():
			ctx[sound.pick_by] = sound.pick_keys[k % sound.pick_keys.size()]
		out.append(ctx)
	return out


func _sweep() -> void:
	var id := _sweep_id
	var gap := maxf(SWEEP_GAP, sound.cooldown + 0.02)
	for ctx in sweep_ctx():
		if id != _sweep_id or not is_inside_tree():
			return
		cue.fire(Feedback.hub, ctx, Feedback.now())
		await get_tree().create_timer(gap).timeout


# --- Library

func refresh_library() -> void:
	entries = SoundLibrary.entries(dirs)
	_fill_list()


func shown() -> Array[Dictionary]:
	var words := Array(_search.text.to_lower().split(" ", false))
	var f: String = FILTERS[_filter.selected] if _filter.selected >= 0 else "All"
	var out: Array[Dictionary] = []
	for e in entries:
		var r := SoundLibrary.review(e)
		match f:
			"Cues":
				if e.kind != &"cue":
					continue
			"Sounds":
				if e.kind != &"sound":
					continue
			"Unreviewed", "Kept", "Rejected":
				if r != f.to_lower():
					continue
		var hay: String = (e.name + " " + e.path + " " + String(e.record.get("name", ""))).to_lower()
		if words.all(func(w: String) -> bool: return hay.contains(w)):
			out.append(e)
	return out


func _fill_list() -> void:
	_list.clear()
	var root := _list.create_item()
	for e in shown():
		var it: TreeItem = root.create_child()
		it.set_text(0, e.name)
		it.set_text(1, "cue" if e.kind == &"cue" else e.path.get_extension())
		it.set_custom_color(1, Ui.MUTED)
		it.set_tooltip_text(0, e.path)
		var r := SoundLibrary.review(e)
		if r != "":
			it.set_custom_color(0, REVIEW_COLOR[r])
		it.set_metadata(0, e)
	_on_pick(false)


func selected_entry() -> Dictionary:
	var it := _list.get_selected()
	return it.get_metadata(0) if it else {}


# A row picked (arrows, a click): heard as it is, and its review shown.
func _on_pick(hear := true) -> void:
	var e := selected_entry()
	_review.visible = not e.is_empty() and not e.record.is_empty()
	if _review.visible:
		var rec: Dictionary = e.record
		_review_info.text = "%s · %s · %s" % [SoundLibrary.review(e), rec.get("username", "?"), rec.get("license", "?")]
		_review_info.tooltip_text = "%s\n%s" % [rec.get("name", ""), rec.get("source_url", "")]
	if hear and not e.is_empty() and e.kind == &"sound":
		audition(e)


func audition(e: Dictionary) -> void:
	stop()
	var st := SoundLibrary.stream(e.path)
	if st:
		_player.stream = st
		_player.bus = &"SFX"
		_player.volume_db = 0.0
		_player.pitch_scale = 1.0
		_playing_from = -1000.0  # not the working sound: the playhead stays put
		_player.play()


func _open_selected() -> void:
	var e := selected_entry()
	if not e.is_empty():
		open(e)
		_wave.grab_focus()


func _activate_first() -> void:
	var first := _list.get_root().get_first_child() if _list.get_root() else null
	if first:
		first.select(0)
		_open_selected()


func _search_input(e: InputEvent) -> void:
	if e.is_action_pressed(&"ui_down") and _list.get_root() and _list.get_root().get_first_child():
		_list.grab_focus()
		_list.get_root().get_first_child().select(0)
		_search.accept_event()


# Keep or Reject on the picked library sound: written into the manifest's record.
func review_selected(value: String) -> void:
	var e := selected_entry()
	if e.is_empty() or e.record.is_empty():
		return
	if SoundLibrary.set_review(dirs.manifest, String(e.record.filename), value):
		e.record.review = value
		_status.text = "%s: %s" % [e.name, value]
		var it := _list.get_selected()
		it.set_custom_color(0, REVIEW_COLOR[value])
		_on_pick(false)


# --- Saving

func save_cue() -> void:
	var path := SoundExport.save_cue(cue, cue_name(), dirs)
	_status.text = path if path != "" else "not saved"


func export_all() -> Dictionary:
	var out := SoundExport.write_all(cue, cue_name(), dirs, stream_i)
	_status.text = "  ".join([out.cue, out.wav, out.scene].filter(func(p: String) -> bool: return p != "")) if out.wav != "" else "not exported"
	refresh_library()
	return out


func _dirty() -> void:
	if _draft_timer and _draft_timer.is_inside_tree():
		_draft_timer.start()


# The working cue kept in user:// (a crash, a closed window: nothing lost), restored on the next open.
func save_draft() -> void:
	if cue == null:
		return
	DirAccess.make_dir_recursive_absolute(dirs.draft)
	ResourceSaver.save(cue.duplicate(true), dirs.draft + "draft.tres")
	var f := FileAccess.open(dirs.draft + "draft.json", FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({name = _name.text, origin = origin, stream = stream_i, playhead = _wave.playhead}))


func restore_draft() -> bool:
	var path: String = dirs.draft + "draft.tres"
	if not FileAccess.file_exists(path):
		return false
	var c := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as Cue
	var meta: Variant = JSON.parse_string(FileAccess.get_file_as_string(dirs.draft + "draft.json")) if FileAccess.file_exists(dirs.draft + "draft.json") else {}
	if c == null or not meta is Dictionary:
		return false
	cue = c
	sound = SoundExport.sound_of(cue)
	_set_name(String(meta.get("name", "sound")))
	origin = String(meta.get("origin", ""))
	_load_source(int(meta.get("stream", 0)))
	seek(float(meta.get("playhead", 0.0)))
	return true


# --- Keys (pad: the ui_* actions move focus and press; these are the power keys)

func _typing() -> bool:
	var f := get_viewport().gui_get_focus_owner()
	return f is LineEdit or f is TextEdit


func _input(e: InputEvent) -> void:
	if not is_visible_in_tree() or not e is InputEventKey or not e.pressed:
		return
	var k := e as InputEventKey
	var cmd := k.ctrl_pressed or k.meta_pressed
	var handled := true
	if cmd and k.keycode == KEY_Z and not _typing():
		redo_step() if k.shift_pressed else undo_step()
	elif cmd and k.keycode == KEY_Y and not _typing():
		redo_step()
	elif cmd and k.keycode == KEY_S:
		save_cue()
	elif cmd and k.keycode == KEY_E:
		export_all()
	elif cmd or k.alt_pressed or _typing():
		handled = k.keycode == KEY_ESCAPE and _typing()
		if handled:
			get_viewport().gui_get_focus_owner().release_focus()
	else:
		match k.keycode:
			KEY_SLASH:
				_search.grab_focus()
				_search.select_all()
			KEY_SPACE:
				toggle_play()
			KEY_I:
				_edit({trim_start = minf(_wave.playhead, _wave.shaping.trim_end - SoundWave.MIN_ZONE)}, "")
			KEY_O:
				_edit({trim_end = maxf(_wave.playhead, _wave.shaping.trim_start + SoundWave.MIN_ZONE)}, "")
			KEY_D:
				var z := sound.dead_zones.duplicate()
				z.append(Vector2(maxf(_wave.playhead - DEAD_ZONE * 0.5, 0.0), minf(_wave.playhead + DEAD_ZONE * 0.5, _wave.length)))
				_edit({dead_zones = z}, "")
			KEY_DELETE, KEY_BACKSPACE:
				handled = _wave.delete_selected()
			KEY_ENTER, KEY_KP_ENTER:
				handled = _list.has_focus() and not selected_entry().is_empty()
				if handled:
					_open_selected()
			KEY_K:
				review_selected("kept")
			KEY_X:
				review_selected("rejected")
			KEY_1:
				preview(&"ui")
			KEY_2:
				preview(&"hit")
			KEY_3:
				preview(&"cue")
			KEY_EQUAL, KEY_PLUS, KEY_KP_ADD:
				_wave.zoom(SoundWave.ZOOM_STEP, _wave.x_at(_wave.playhead))
			KEY_MINUS, KEY_KP_SUBTRACT:
				_wave.zoom(1.0 / SoundWave.ZOOM_STEP, _wave.x_at(_wave.playhead))
			KEY_ESCAPE:
				stop()
				closed.emit()
				if closed.get_connections().is_empty() and get_tree().current_scene == self:
					get_tree().quit()
			_:
				handled = false
	if handled:
		get_viewport().set_input_as_handled()
