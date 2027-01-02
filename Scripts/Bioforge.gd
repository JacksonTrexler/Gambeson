class_name Bioforge
extends Control

# Bioforge (the user, 2026-12-23: "create a gambeson unit frame/animation editor so devs/agents/animators can specify which movement
# frames do what to which body parts", "drag and drop / click rotate unit leg and knee positioning for each frame", and "a simple pixel /
# composable part editor to craft armor for torso, arms, legs"). Pick a style, a weapon set and an animation; step its frames; drag a
# joint's handle (elbow, wrist, knee, ankle, neck) to turn the bone above it, or type the angles; try modifiers and live effects over it;
# save the frame into Assets/rigs/folk.d/50-bioforge.json, merged over folk.json (then python3 Util/folk.py bake), or export it as a Godot Animation for an AnimationPlayer
# driving a FolkBody. The Paint tab paints armour texels on the folk layout, slot by slot, in the ten colour materials, live on the body.
# Agents edit the same data: folk.json styles, weapons and modifiers (docs/sprite-components.md section 15).

const SCENE := "res://Scenes/bioforge.tscn"
const RIG_PATH := "res://Assets/rigs/folk.json"
const OVERLAY := "res://Assets/rigs/folk.d/50-bioforge.json"  # what Save writes: the edits only, merged over folk.json (UvRig.rig)
const PIECES := "res://Assets/uv/pieces/folk/"
const ZERO := ["lean", "turn", "x", "air"]  # pose keys a frame may leave out, meaning 0
const RECIPE := "user://builders/bioforge.recipe.json"  # the session's lines, written at each Save frame
const ZOOM := 5  # the game draws at 480 x 270
const PAINT_ZOOM := 9
const COLUMN := 150  # the Animate tab's side columns, design px
const HANDLES := {"elbow_l": ["shoulder_l", "arm_l_upper"], "wrist_l": ["elbow_l", "arm_l_fore"], "elbow_r": ["shoulder_r", "arm_r_upper"],
		"wrist_r": ["elbow_r", "arm_r_fore"], "knee_l": ["hip_l", "leg_l_thigh"], "ankle_l": ["knee_l", "leg_l_shin"],
		"knee_r": ["hip_r", "leg_r_thigh"], "ankle_r": ["knee_r", "leg_r_shin"]}

var travels := true  # off in a test: nothing is written, and Back stays here
var back_scene := Crucible.SCENE  # Back, Esc or B: the Crucible it opens from
var went := ""  # the scene it left for (travels off: where it would have gone)
var overlay_path := OVERLAY  # where Save writes (a test points it at a file of its own)
var body: FolkBody
var stage: Control
var overlay: Control  # the joints' handles, over the body
var doc := BioDoc.new()  # what is edited (Scripts/Forge/BioDoc.gd): every control changes it through ops, a line at a time (say())
var ops := BioOps.new(doc, ForgeLog.new())  # its verbs and its one history (Undo, Redo, the recipe)
var style: String:
	get:
		return doc.style
	set(v):
		doc.style = v
var wset: String:
	get:
		return doc.wset
	set(v):
		doc.wset = v
var anim: String:
	get:
		return doc.anim
	set(v):
		doc.anim = v
var frame_k: int:
	get:
		return doc.frame_k
	set(v):
		doc.frame_k = v
var poses: Array:  # the animation's frames being edited (full poses)
	get:
		return doc.poses
	set(v):
		doc.poses = v
var dragging := ""
var status: Label
var fields := {}  # joint -> SpinBox
var frame_row: HFlowContainer
var style_pick: OptionButton
var set_pick: OptionButton
var anim_pick: OptionButton
var playing := false
var preview: FolkTree  # Play: the live tree playing the animation at its draw rate (BioforgeRate)
var rate_mode := "default"  # the animation's draw rate (BioforgeRate): default, auto or fixed (rate_value drawings a second)
var rate_value := 10.0
var rate_path := BioforgeRate.RATE_OVERLAY  # where Save rate writes (a test points it at a file of its own)
var tempo_mode := "default"  # the animation's tempo (BioforgeRate, docs/folk/runtime.md "Tempo"): default or fixed (tempo_value)
var tempo_value := FolkRate.TEMPO_DEFAULT
var hair_pick: OptionButton
var wind_pick: OptionButton
var stage_label: Label
var moves_ui: BioforgeMoves  # a move every style plays and its keys (Scripts/BioforgeMoves.gd, docs/folk/moves.md)
var body_ui: BioforgeBody  # species, build, frame tags and motion, build from idioms (Scripts/BioforgeBody.gd)
var mat_pick: OptionButton
var mat_row: HFlowContainer
var mat_key := "boots"
# paint
var paint_img: Image:  # the painting (the doc's: the body draws this very image)
	get:
		return doc.paint
var paint_slot := "torso"
var paint_mat := "armor"
var paint_tone := 2
var canvas: Control
var paint_preview: TextureRect
var paint_erase := false  # the Erase toggle: a stroke clears texels instead
var paint_at := Vector2i.ZERO  # the keyboard and pad's cursor on the canvas
var _stroke: PackedStringArray = []  # the texels of the stroke under way ("x,y"), said as one line when it ends
var _stroke_erase := false
var _drag_line := ""  # the drag's last line, said when the button comes up
var _figure_shown := ""
var _stroke_head := ""  # the stroke's verb and brush ("paint torso armor base", "erase torso")
var _play_k := 0
var paint_first: OptionButton  # the Paint tab's first control (a pad starts there)


func _ready() -> void:
	theme = Ui.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	load_anim()
	_preview_paint()


func _build() -> void:
	var bg := ColorRect.new()
	bg.color = Ui.BACKDROP
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var tabs := TabContainer.new()
	tabs.name = "Tabs"
	tabs.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(tabs)
	var back := Button.new()  # in the tab bar's free corner
	back.name = "Back"
	back.text = "Back"
	back.theme_type_variation = &"SmallButton"
	add_child(back)
	var bs := back.get_combined_minimum_size()
	back.anchor_left = 1.0
	back.anchor_right = 1.0
	back.offset_left = -bs.x - 3
	back.offset_right = -3
	back.offset_top = 2
	back.offset_bottom = 2 + bs.y
	back.pressed.connect(leave)
	var anim_tab := HBoxContainer.new()
	anim_tab.name = "Animate"
	tabs.add_child(anim_tab)
	var left_scroll := ScrollContainer.new()
	left_scroll.custom_minimum_size = Vector2(COLUMN, 0)  # the scrollbar takes its own share: nothing under it
	left_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left_scroll.follow_focus = true  # a pad or Tab walking down brings each control into view
	anim_tab.add_child(left_scroll)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_scroll.add_child(left)
	style_pick = _picker(left, "Style", UvFolk.styles(), func(v: String) -> void: say("style " + v))
	var figs := Tavern.presets()  # the look it poses: any preset (the runtime looks too: the orc with a sword and an orb)
	var fig_names := PackedStringArray(["wanderer"])
	for f: String in figs:
		fig_names.append(f.get_file().get_basename().trim_suffix("-ai"))
	_picker(left, "Figure", fig_names, func(v: String) -> void: say("figure " + v))
	var sets := PackedStringArray([""] + (UvFolk.R().get("weapons", {}) as Dictionary).keys())
	set_pick = _picker(left, "Weapon", sets, func(v: String) -> void: say("weapon " + (v if v != "" else "none")))
	anim_pick = _picker(left, "Animation", PackedStringArray(BioDoc.anims_of(style, wset).keys()), func(v: String) -> void: say("anim " + v))  # (the moves too: docs/folk/moves.md)
	anim_pick.select(maxi(0, PackedStringArray(BioDoc.anims_of(style, wset).keys()).find(anim)))
	frame_row = HFlowContainer.new()  # 8 frames wrap to a second row
	frame_row.name = "Frames"
	left.add_child(frame_row)
	var play := CheckButton.new()
	play.text = "Play"
	play.name = "Play"
	play.tooltip_text = "the live tree plays the animation as saved, at its draw rate"
	play.toggled.connect(func(on: bool) -> void:
		playing = on
		BioforgeRate.play(self, on))
	left.add_child(play)
	BioforgeRate.build(self, left)  # the draw rate: Default, Auto or a number, live in Play, saved to the rig
	var ml := Label.new()
	ml.text = "Modifiers"
	ml.theme_type_variation = &"Muted"
	left.add_child(ml)
	for m: String in UvFolk.R().get("modifiers", {}):
		var cb := CheckBox.new()
		cb.name = m
		cb.text = m.capitalize()
		cb.theme_type_variation = &"Small"
		cb.tooltip_text = String(UvFolk.R()["modifiers"][m].get("title", m))
		cb.toggled.connect(func(on: bool) -> void: say("modifier %s %s" % [m, "on" if on else "off"]))
		left.add_child(cb)
	var fl := Label.new()
	fl.text = "Live effects"
	fl.theme_type_variation = &"Muted"
	left.add_child(fl)
	var fx_row := HFlowContainer.new()
	left.add_child(fx_row)
	for e: String in UvFolk.R().get("effects", {}):
		var b := Button.new()
		b.text = e.replace("_", " ").capitalize()
		b.theme_type_variation = &"SmallButton"
		b.pressed.connect(func() -> void: say("effect " + e))
		fx_row.add_child(b)
	_materials(left)
	stage = Control.new()
	stage.name = "Stage"
	stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage.custom_minimum_size = Vector2(32 * ZOOM, 32 * ZOOM)
	stage.clip_contents = true
	stage.gui_input.connect(_stage_input)
	anim_tab.add_child(stage)
	body = FolkBody.new()
	body.scale_px = ZOOM
	body.doll = _doll()
	stage.add_child(body)
	overlay = Control.new()
	overlay.name = "Handles"
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.draw.connect(_draw_stage)
	stage.add_child(overlay)
	body.posed.connect(overlay.queue_redraw)
	stage.resized.connect(func() -> void:
		body.position = Vector2(stage.size.x / 2.0, stage.size.y / 2.0)
		overlay.queue_redraw())
	var right_scroll := ScrollContainer.new()
	right_scroll.custom_minimum_size = Vector2(COLUMN, 0)
	right_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right_scroll.follow_focus = true
	anim_tab.add_child(right_scroll)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_scroll.add_child(right)
	for j: String in FolkBody.JOINTS:
		var v: Variant = body.get(j)
		if not (v is float or v is int):
			continue
		var line := HBoxContainer.new()
		right.add_child(line)
		var l := Label.new()
		l.text = j.replace("_", " ")
		l.custom_minimum_size = Vector2(56, 0)
		l.clip_text = true
		l.theme_type_variation = &"Small"
		line.add_child(l)
		var sb := SpinBox.new()
		sb.name = j
		sb.min_value = -360
		sb.max_value = 360
		sb.step = 0.5 if v is float else 1
		sb.custom_minimum_size = Vector2(64, 0)
		sb.value_changed.connect(func(x: float) -> void:  # a typed angle: the line a drag says (arrows held: one undo step, ForgeLog.fold_last)
			var said := "hair %s %d" % [body.hair_dir, int(x)] if j == "hair_degree" else "angle %s %s" % [j, x]
			if j == "hair_degree" and body.hair_dir == "none":
				_sync_fields()
				return
			if not ForgeLog.same(body.get(j), x):
				say(said)
				ops.log.fold_last())
		line.add_child(sb)
		fields[j] = sb
	var hl := Label.new()
	hl.text = "hair jostle"
	hl.theme_type_variation = &"Small"
	right.add_child(hl)
	hair_pick = OptionButton.new()
	hair_pick.name = "Hair"
	for d: String in ["none", "up", "down", "left", "right"]:
		hair_pick.add_item(d)
	hair_pick.item_selected.connect(func(i: int) -> void: say("hair " + hair_pick.get_item_text(i)))
	right.add_child(hair_pick)
	wind_pick = OptionButton.new()
	wind_pick.name = "Wind"
	for d: String in ["none", "up", "down", "left", "right"]:
		wind_pick.add_item("wind " + d if d != "none" else "no wind")
	wind_pick.item_selected.connect(func(i: int) -> void: say("wind " + BioOps.DIRS[i]))
	right.add_child(wind_pick)
	BioforgeFace.build(self, left, right)  # eyes, mouth and nose pickers, emotes to play (Scripts/BioforgeFace.gd)
	stage_label = Label.new()
	stage_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right.add_child(stage_label)
	var ur := HBoxContainer.new()
	right.add_child(ur)
	for b: Array in [["Undo", undo], ["Redo", redo]]:
		var btn := Button.new()
		btn.name = b[0]
		btn.text = b[0]
		btn.theme_type_variation = &"SmallButton"
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(b[1])
		ur.add_child(btn)
	for b: Array in [["Save frame", func() -> void: say("save frame")], ["Export animation", func() -> void: say("export anim")], ["Export sheet", func() -> void: say("export sheet")], ["Copy pose", copy_pose]]:
		var btn := Button.new()
		btn.text = b[0]
		btn.pressed.connect(b[1])
		right.add_child(btn)
	status = Label.new()
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.theme_type_variation = &"Muted"
	right.add_child(status)
	body_ui = BioforgeBody.new(self, left, right)
	moves_ui = BioforgeMoves.new(self, left, right)
	_build_paint(tabs)
	_wire_focus(tabs, back)


# A pad starts in the tab's first picker, Down from the tab bar goes there (not to the nearest spin box across the screen) and Up comes back;
# Back is one step right of the tabs.
func _wire_focus(tabs: TabContainer, back: Button) -> void:
	var bar := tabs.get_tab_bar()
	var firsts: Array[Control] = [style_pick, paint_first]
	for f in firsts:
		f.focus_neighbor_top = f.get_path_to(bar)
	style_pick.set_meta(Pad.FIRST, true)
	var aim := func(i: int) -> void:
		bar.focus_neighbor_bottom = bar.get_path_to(firsts[clampi(i, 0, firsts.size() - 1)])
	aim.call(tabs.current_tab)
	tabs.tab_changed.connect(aim)
	bar.focus_neighbor_right = bar.get_path_to(back)
	back.focus_neighbor_left = back.get_path_to(bar)
	back.focus_neighbor_bottom = back.get_path_to(bar)
	Pad.watch(self, func() -> Control: return self)  # the first visible control marked Pad.FIRST: the tab's first picker


func leave() -> void:
	went = back_scene
	if travels and back_scene != "" and is_inside_tree():
		get_tree().change_scene_to_file(back_scene)


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed(&"ui_redo"):
		get_viewport().set_input_as_handled()
		redo()
	elif e.is_action_pressed(&"ui_undo"):
		get_viewport().set_input_as_handled()
		undo()
	elif Pad.back(e):
		get_viewport().set_input_as_handled()
		leave()


func _picker(parent: Control, label: String, items: PackedStringArray, on: Callable) -> OptionButton:
	var l := Label.new()
	l.text = label
	l.theme_type_variation = &"Muted"
	parent.add_child(l)
	var o := OptionButton.new()
	o.name = label
	o.clip_text = true
	o.custom_minimum_size = Vector2(60, 0)
	for it in items:
		o.add_item(it if it != "" else "(the style's own arms)")
		o.set_item_metadata(o.item_count - 1, it)
	o.item_selected.connect(func(i: int) -> void: on.call(String(o.get_item_metadata(i))))
	parent.add_child(o)
	return o


# Material tags on the previewed body (docs/folk/materials.md): pick a slot, part or colour material, tick what it's made of.
func _materials(parent: Control) -> void:
	var keys := ops.material_keys()
	mat_key = "boots"
	mat_pick = _picker(parent, "Materials", keys, func(k: String) -> void:
		mat_key = k
		_sync_materials())
	mat_pick.name = "MaterialKey"
	mat_pick.select(keys.find(mat_key))
	mat_row = HFlowContainer.new()
	mat_row.name = "MaterialTags"
	parent.add_child(mat_row)
	var names := FolkMaterials.names()
	for t: String in names:
		var cb := CheckBox.new()
		cb.name = t
		cb.text = t.capitalize()
		cb.theme_type_variation = &"Small"
		cb.tooltip_text = String(names[t].get("title", t))
		cb.toggled.connect(func(on: bool) -> void: tag_material(mat_key, t, on))
		mat_row.add_child(cb)


# Tag `tag` on or off for key (a slot, part, colour material or *) on the previewed body.
func tag_material(key: String, tag: String, on: bool) -> void:
	say("material %s %s %s" % [key, tag, "on" if on else "off"])


func _sync_materials() -> void:
	var ts: Array = body.doll.material_tags.get(mat_key, []) if body and body.doll else []
	for cb: Node in mat_row.get_children():
		(cb as CheckBox).set_pressed_no_signal(String(cb.name) in ts)


# Pose and export another look (a preset's figure; "" the wanderer): its style is taken up too. A preset is said by name (the figure verb).
func use_figure(path: String) -> void:
	var n := path.get_file().get_basename().trim_suffix("-ai") if path != "" else "wanderer"
	if path == "" or BioOps.figures().get(n, "") == path:
		say("figure " + n)
		return
	var st := String(UvFigure.json(path).get("style", ""))
	doc.view = doc.view_for(st if UvFolk.styles().has(st) else style, wset, anim, path)
	_flush()


func _doll() -> UvDoll:
	return doc.doll()


# ---- the verbs: every control's way in

# Says a line through the verbs (BioOps: the gates, one event, one undo step) and shows what changed. A refusal says why on the status line.
# A drag or a stroke under way ends first (its own lines go through _live_say).
func say(line: String) -> Dictionary:
	_end_live()
	return _live_say(line)


func _live_say(line: String) -> Dictionary:
	var r := ops.say(line)
	if not r.ok and status and r.why != &"no_room":
		status.text = "%s: %s%s" % [line, r.why, (" (%s)" % ", ".join(r.near)) if not r.near.is_empty() else ""]
	_flush()
	return r


func undo() -> bool:
	_end_live()
	var e := ops.log.undo(doc)
	_flush()
	if status and not e.is_empty():
		status.text = "Undid " + (ForgeLog.line_of(e) if e.has("verb") else String(e.get("t", "")))
	return not e.is_empty()


func redo() -> bool:
	_end_live()
	var e := ops.log.redo(doc)
	_flush()
	return not e.is_empty()


# A drag or a stroke under way said as its one line.
func _end_live() -> void:
	if not ops.live():
		return
	var line := _drag_line
	if not _stroke.is_empty():
		var seen := {}
		for t in _stroke:
			seen[t] = true
		line = _stroke_head + " " + " ".join(PackedStringArray(seen.keys()))
	_stroke.clear()
	_drag_line = ""
	ops.end(line)
	_flush()


# What changed in the doc, shown: the frames, the body, the pickers, the canvas (BioDoc.dirty).
func _flush() -> void:
	var d := doc.dirty
	doc.dirty = {}
	if d.is_empty() or not body:
		return
	if d.has("view"):
		if doc.figure != _figure_shown:
			_figure_shown = doc.figure
			body.doll = _doll()
			d["paint"] = true
		body.anim = anim
		_frame_buttons()
		_sync_pickers()
	if d.has("view") or d.has("frame") or d.has("pose"):
		_show(frame_k)
		if moves_ui:
			moves_ui.refresh()
	if d.has("body") and body.doll:  # species, build: the body redraws from them
		doc.apply_body(body.doll)
		if body_ui:
			body_ui.refresh()
	if d.has("out"):  # the file actions said (save, export): done here, as their buttons did
		var outs := doc.outs.duplicate()
		doc.outs.clear()
		for o: Array in outs:
			_file(o)
	if d.has("modifiers"):
		body.modifiers = doc.modifiers.duplicate()
		body._dirty()
		for m: String in UvFolk.R().get("modifiers", {}):
			var cb := find_child(m, true, false) as CheckBox
			if cb:
				cb.set_pressed_no_signal(m in doc.modifiers)
	if d.has("materials") and body.doll:
		body.doll.material_tags = doc.material_tags.duplicate(true)
		body.doll = body.doll  # drawn anew
		_sync_materials()
		d["paint"] = true
	if d.has("wind"):
		body.wind = doc.wind
		if wind_pick:
			wind_pick.select(BioOps.DIRS.find(doc.wind))
	if d.has("paint"):
		if canvas:
			canvas.queue_redraw()
		_preview_paint()
	if d.has("play"):
		var pl: Array = d["play"]
		if pl[2]:  # a live effect: its first step, a moment
			body.fx = UvFolk.effect(pl[0]).get("steps", [{}])[0]
			body._dirty()
			if is_inside_tree():
				get_tree().create_timer(0.4).timeout.connect(func() -> void:
					body.fx = {}
					body._dirty())
		else:
			BioforgeFace.play(self, pl[0], pl[1])


func _sync_pickers() -> void:
	for pair: Array in [[style_pick, style], [set_pick, wset]]:
		var o: OptionButton = pair[0]
		if not o:
			continue
		for i in o.item_count:
			if String(o.get_item_metadata(i)) == pair[1]:
				o.select(i)
	if anim_pick:
		anim_pick.clear()
		for n: String in BioDoc.anims_of(style, wset).keys():
			anim_pick.add_item(n)
			anim_pick.set_item_metadata(anim_pick.item_count - 1, n)
			if n == anim:
				anim_pick.select(anim_pick.item_count - 1)


# ---- the animation being edited

# Opens style, wset and anim as set (unrecorded: the verbs style, weapon and anim are the recorded way), its unsaved edits kept.
func load_anim() -> void:
	doc.view = doc.view_for(style, wset, anim, doc.figure)
	_flush()


func _frame_buttons() -> void:
	_clear(frame_row)
	for i in poses.size():
		var b := Button.new()
		b.text = str(i + 1)
		b.toggle_mode = true
		b.theme_type_variation = &"SmallButton"
		b.pressed.connect(func() -> void: say("frame %d" % (i + 1)))
		frame_row.add_child(b)
	if has_meta(&"rate_ui"):  # (the frame shown is the doc's own: BioOps' frame verb; review-14)
		BioforgeRate.load_saved(self)


static func _clear(n: Node) -> void:
	for c in n.get_children():
		n.remove_child(c)
		c.queue_free()


func show_frame(i: int) -> void:
	frame_k = clampi(i, 0, maxi(0, poses.size() - 1))
	_flush()


# Frame k on the body (the one edited, or Play's), its button lit.
func _show(k: int) -> void:
	if poses.is_empty() or not body:
		return
	k = clampi(k, 0, poses.size() - 1)
	body.frame_k = k
	var p: Dictionary = (poses[k] as Dictionary).duplicate()
	for z: String in ZERO:  # a frame without them has none (set_pose keeps what the last frame had)
		if not p.has(z):
			p[z] = 0
	body.set_pose(p)
	for i in frame_row.get_child_count():
		(frame_row.get_child(i) as Button).set_pressed_no_signal(i == k)
	_sync_fields()


func _sync_fields() -> void:
	for j: String in fields:
		(fields[j] as SpinBox).set_value_no_signal(float(body.get(j)))
	if hair_pick:
		hair_pick.select(["none", "up", "down", "left", "right"].find(body.hair_dir))
	BioforgeFace.sync(self)
	if stage_label and frame_k < poses.size():
		var p: Dictionary = poses[frame_k]
		stage_label.text = "%s: weight %s, %s point" % [p.get("stage", "frame %d" % (frame_k + 1)), p.get("weight", "both"), p.get("gravity", "mid")]
	if body_ui:
		body_ui.sync()


# ---- dragging joints: a handle turns the bone that ends at it, toward the pointer

# A drag is one event: its moves change the frame live, unrecorded; the button coming up says its last angle (BioOps.begin/end).
func _stage_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			_end_live()
			dragging = handle_at(e.position)
			if dragging != "":
				ops.begin()
		else:
			dragging = ""
			_end_live()
	elif e is InputEventMouseMotion and dragging != "":
		drag_to(dragging, e.position)


func handle_at(p: Vector2) -> String:
	var J := body.joints()
	var best := ""
	var near := 8.0 * ZOOM / 4.0
	for h: String in HANDLES:
		if J.has(h) and (J[h] + body.position).distance_to(p) < near:
			near = (J[h] + body.position).distance_to(p)
			best = h
	return best


# Turn the bone above handle h so it points at p (stage coordinates): its angle from straight down, positive toward screen right.
func drag_to(h: String, p: Vector2) -> void:
	var J := body.joints()
	var root: Vector2 = J[HANDLES[h][0]] + body.position
	var d := p - root
	if d.length() < 1.0:
		return
	var line := "angle %s %s" % [HANDLES[h][1], snappedf(rad_to_deg(atan2(d.x, d.y)), 0.5)]
	if ops.live():
		_drag_line = line
		_live_say(line)
	else:
		say(line)
	status.text = "%s: %.1f" % [HANDLES[h][1].replace("_", " "), body.get(HANDLES[h][1])]


func _draw_stage() -> void:
	var J := body.joints()
	for h: String in HANDLES:
		if J.has(h):
			overlay.draw_circle(J[h] + body.position, 2.0, Ui.GOLD if h == dragging else Color(1, 1, 1, 0.7))
	if J.has("neck"):
		overlay.draw_circle(J["neck"] + body.position, 1.5, Color(0.6, 0.8, 1, 0.7))


# ---- saving

# A file action said (BioOps save/export: [verb, what, animation]).
func _file(o: Array) -> void:
	match "%s %s" % [o[0], o[1]]:
		"save frame":
			save_frame()
		"save anim":
			body_ui.save_anim()
		"export anim":
			export_animation(String(o[2]))
		"export sheet":
			export_sheet()


# The frame shown into the overlay (BioDoc.anim_edit: what a recipe replayed headless writes for every frame it changed). The session's
# recipe goes beside the builders' drafts (RECIPE): `god build bioforge --recipe <it>` makes the same edits again.
func save_frame() -> void:
	_end_live()
	var edit := BioDoc.move_edit(anim, poses, doc.fps, doc.loop) if doc.shared else BioDoc.anim_edit(style, wset, anim, {frame_k: (poses[frame_k] as Dictionary).duplicate(true)})  # a move: the whole move (docs/folk/moves.md)
	if travels:
		save_rig_edit(edit, overlay_path)
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(RECIPE.get_base_dir()))
		var f := FileAccess.open(RECIPE, FileAccess.WRITE)
		if f:
			f.store_string(ops.log.recipe_text("bioforge"))
			f.close()
	status.text = "Saved %s frame %d of %s. Run python3 Util/folk.py bake to refresh the reference strips." % [anim, frame_k + 1, style]


# Lays `edit` (a piece of the rig, nested as folk.json nests it) into the overlay at `path` (folk.d/: merged over folk.json by both
# runtimes), so folk.json itself is never rewritten; whole numbers written as ints (Godot reads every JSON number as a float, and Python's
# image sizes and ranges want ints). Then forgets the rig and everything built from it.
static func save_rig_edit(edit: Dictionary, path := OVERLAY) -> void:
	var o := UvRig.merge(UvFigure.json(path), edit)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(_whole(o), " ", false) + "\n")
	f.close()
	forget_rig()


# Every cache built from the folk rig: the merged rig, idiom routines, layout rects, composed dolls.
static func forget_rig() -> void:
	UvRig._rigs.erase(UvFolk.RIG)
	FolkIdiom._routines.clear()
	UvFolk._rects.clear()
	UvFolk._skins.clear()
	UvDoll._made.clear()
	FolkTree.forget()
	FolkRuntime.forget()


static func _whole(v: Variant) -> Variant:
	if v is float and is_equal_approx(v, roundf(v)) and absf(v) < 1e15:
		return int(roundf(v))
	if v is Array:
		return (v as Array).map(_whole)
	if v is Dictionary:
		var out := {}
		for k: Variant in v:
			out[k] = _whole(v[k])
		return out
	return v


# The animation open (or an: another of the style's) as an Animation keying a FolkBody's joints (the export verb's, its button's).
func export_animation(an := "") -> String:
	var fig := body._fig().duplicate()
	fig["style"] = style
	if wset != "":
		fig["weapon_set"] = wset
	var path := anim_path(style, wset, an if an != "" else anim)
	if travels:
		write_animation(fig, an if an != "" else anim, path)
	status.text = "Exported %s (an AnimationPlayer keys a FolkBody's joints with it)" % path
	return path


# Where an exported animation goes under root (res:// in the game; the CLI's --to elsewhere).
static func anim_path(st: String, ws: String, an: String, root := "res://") -> String:
	return root + "Animations/folk/%s_%s%s.tres" % [st, (ws + "_") if ws != "" else "", an]


static func write_animation(fig: Dictionary, an: String, path: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	ResourceSaver.save(FolkBody.to_animation(fig, an), path)


# The file actions a doc was told (BioDoc.outs: save anim, export anim, export sheet; save frame is the CLI's edits already), written as
# the buttons write them, under root (the CLI's --to when elsewhere: sheets too, else user://exports). The paths written.
static func write_outs(d: BioDoc, root := "res://", elsewhere := false) -> PackedStringArray:
	var out := PackedStringArray()
	for o: Array in d.outs:
		match "%s %s" % [o[0], o[1]]:
			"save anim":
				var path := root + OVERLAY.trim_prefix("res://")
				DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
				save_rig_edit(BioDoc.anim_save(d.style, d.anim, d.poses), path)
				out.append(path)
			"export anim":
				var an := String(o[2]) if String(o[2]) != "" else d.anim
				var path := anim_path(d.style, d.wset, an, root)
				write_animation(d.fig(), an, path)
				out.append(path)
			"export sheet":
				var f := d.fig()
				var path := sheet_path(f, root if elsewhere else "user://")
				DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
				FolkRuntime.write_sheet(FolkRuntime.sheet(f, SHEET_ANIMS, SHEET_FPS), path)
				out.append(path)
	d.outs.clear()
	return out


# Where a figure's sheet goes under root (user://exports in the game; the CLI's --to elsewhere).
static func sheet_path(fig: Dictionary, root := "user://") -> String:
	var name := String(fig.get("title", "figure")).trim_suffix(" ??").to_snake_case().replace(" ", "_")
	return root + "exports/%s_%s-sheet.png" % [name if name != "" else "figure", String(fig.get("style", ""))]


const SHEET_ANIMS := ["idle", "walk", "run", "attack", "cast"]
const SHEET_FPS := 16.0
var last_sheet: Image  # the last export_sheet()'s image


# The previewed figure exported as a PNG sheet (FolkRuntime.save_sheet: a row per animation, from the live tree's render(), in-betweens at
# SHEET_FPS) with its layout beside it (<name>.json). Runtime composition plays the unit; this keeps the sheet as an export.
func export_sheet(fig: Dictionary = {}) -> String:
	if fig.is_empty():
		fig = body._fig().duplicate()
		fig["style"] = style
		if wset != "":
			fig["weapon_set"] = wset
	var path := sheet_path(fig)
	last_sheet = FolkRuntime.sheet(fig, SHEET_ANIMS, SHEET_FPS)
	if travels:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
		FolkRuntime.write_sheet(last_sheet, path)
	status.text = "Exported %s (%d x %d)" % [ProjectSettings.globalize_path(path), last_sheet.get_width(), last_sheet.get_height()]
	return path


func copy_pose() -> void:
	DisplayServer.clipboard_set(JSON.stringify(body.pose()))
	status.text = "Pose copied as folk.json frame JSON"


# ---- paint: armour on the folk layout

func _build_paint(tabs: TabContainer) -> void:
	var tab := HBoxContainer.new()
	tab.name = "Paint"
	tabs.add_child(tab)
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(118, 0)
	tab.add_child(left)
	paint_first = _picker(left, "Slot", PackedStringArray((UvFolk.R()["slots"] as Dictionary).keys()), func(v: String) -> void:
		paint_slot = v
		canvas.queue_redraw())
	paint_first.select(PackedStringArray((UvFolk.R()["slots"] as Dictionary).keys()).find(paint_slot))
	paint_first.set_meta(Pad.FIRST, true)
	var mats := PackedStringArray()
	for c: Dictionary in UvFolk.R().get("colors", []):
		mats.append(String(c["material"]))
	_picker(left, "Material", mats, func(v: String) -> void: paint_mat = v).select(mats.find(paint_mat))
	_picker(left, "Tone", PackedStringArray(["deep", "shadow", "base", "light"]), func(v: String) -> void:
		paint_tone = ["deep", "shadow", "base", "light"].find(v)).select(2)
	var erase := CheckButton.new()
	erase.name = "Erase"
	erase.text = "Erase"
	erase.toggled.connect(func(on: bool) -> void: paint_erase = on)
	left.add_child(erase)
	var ur := HBoxContainer.new()  # one history with the Animate tab's (ForgeLog)
	left.add_child(ur)
	for pair: Array in [["Undo", undo], ["Redo", redo]]:
		var btn := Button.new()
		btn.name = pair[0]
		btn.text = pair[0]
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(pair[1])
		ur.add_child(btn)
	var save := Button.new()
	save.text = "Save piece"
	save.pressed.connect(func() -> void: save_piece("painted"))
	left.add_child(save)
	canvas = Control.new()
	canvas.name = "Canvas"
	var tw: int = UvFolk.R()["texture"][0]
	var th: int = UvFolk.R()["texture"][1]
	canvas.custom_minimum_size = Vector2(tw, th) * PAINT_ZOOM
	canvas.focus_mode = Control.FOCUS_ALL  # a pad or the keys paint with a cursor (_paint_input)
	canvas.gui_input.connect(_paint_input)
	canvas.draw.connect(_draw_canvas)
	canvas.focus_entered.connect(canvas.queue_redraw)
	canvas.focus_exited.connect(func() -> void:
		_end_live()
		canvas.queue_redraw())
	tab.add_child(canvas)
	paint_preview = TextureRect.new()
	paint_preview.name = "Preview"
	paint_preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	paint_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	paint_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	paint_preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab.add_child(paint_preview)
	tabs.tab_changed.connect(func(i: int) -> void:
		if tabs.get_tab_control(i) == tab:
			_preview_paint())  # the preview shows the body as soon as the tab opens


func tone_colour() -> Color:
	return BioOps.colour(paint_mat, paint_tone)


# Paint (left) or clear (right) texel uv, if the slot may paint it: the paint or erase verb. Within a stroke (begin_stroke) it changes the
# painting live and the stroke's texels are said as one line when it ends; alone it is a line of its own.
func paint(uv: Vector2i, erase := false) -> bool:
	var head := "erase %s" % paint_slot if erase else "paint %s %s %s" % [paint_slot, paint_mat, BioOps.TONES[clampi(paint_tone, 0, 3)]]
	var line := "%s %d,%d" % [head, uv.x, uv.y]
	if not ops.live():
		return say(line).ok
	if _stroke_head != head and not _stroke.is_empty():  # the brush changed mid-stroke: a stroke of its own
		_end_live()
		begin_stroke()
	_stroke_head = head
	var r := _live_say(line)
	if r.ok:
		_stroke.append("%d,%d" % [uv.x, uv.y])
	return r.ok


func _paint_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and not e.pressed:
		_end_live()  # the stroke said
	elif (e.is_action_released(&"ui_accept") or e.is_action_released(&"ui_select")) and ops.live():
		_end_live()
		canvas.accept_event()
		return
	if e is InputEventMouseButton and e.pressed:
		begin_stroke()
	if (e is InputEventMouseButton and e.pressed) or (e is InputEventMouseMotion and e.button_mask != 0):
		var right: bool = (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_RIGHT) or (e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_RIGHT)
		paint(Vector2i(e.position / PAINT_ZOOM), right != paint_erase)
		paint_at = Vector2i(e.position / PAINT_ZOOM)
		canvas.grab_focus()
	elif e.is_pressed():
		_paint_key(e)


# The keys and the pad: the arrows or d-pad move the cursor (at the canvas's edge they go on to the next control), Enter or A paints (Space
# the other way round from the Erase toggle); a held key keeps painting.
func _paint_key(e: InputEvent) -> void:
	var dir := Vector2i.ZERO
	for pair: Array in [[&"ui_up", Vector2i.UP], [&"ui_down", Vector2i.DOWN], [&"ui_left", Vector2i.LEFT], [&"ui_right", Vector2i.RIGHT]]:
		if e.is_action_pressed(pair[0], true):  # held: it repeats
			dir = pair[1]
	if dir != Vector2i.ZERO:
		var to := paint_at + dir
		var tw: int = UvFolk.R()["texture"][0]
		var th: int = UvFolk.R()["texture"][1]
		if to.x < 0 or to.y < 0 or to.x >= tw or to.y >= th:
			return  # off the canvas: the focus moves on
		paint_at = to
		canvas.queue_redraw()
		canvas.accept_event()
	elif e.is_action_pressed(&"ui_accept", true) or e.is_action_pressed(&"ui_select", true):
		if not e.is_echo():
			begin_stroke()
		paint(paint_at, paint_erase != e.is_action(&"ui_select"))
		canvas.accept_event()


# A stroke begins: the texels painted until it ends are one line, one event, one undo step.
func begin_stroke() -> void:
	_end_live()
	_stroke.clear()
	_stroke_head = ""
	ops.begin()


# Take back the last change (a stroke, or anything else: one history). Whether there was one.
func undo_paint() -> bool:
	return undo()


func _draw_canvas() -> void:
	var rest: Array = UvFolk.R()["rest"]
	var letters := String(UvFolk.R()["slots"][paint_slot]["letters"])
	for v in rest.size():
		for u in String(rest[v]).length():
			var ch := String(rest[v])[u]
			var r := Rect2(Vector2(u, v) * PAINT_ZOOM, Vector2.ONE * PAINT_ZOOM)
			if ch == ".":
				continue
			var mine := letters == "*" or letters.contains(ch)
			canvas.draw_rect(r, Color(0.2, 0.22, 0.27) if mine else Color(0.13, 0.13, 0.16))
			var c := paint_img.get_pixel(u, v)
			if c.a > 0:
				canvas.draw_rect(r, c)
				canvas.draw_rect(r.grow(-1), Color(1, 1, 1, 0.45), false)  # painted: framed
			elif mine:
				canvas.draw_rect(Rect2(r.get_center() - Vector2.ONE, Vector2(2, 2)), Color(1, 1, 1, 0.22))  # open to paint: dotted
			canvas.draw_rect(r, Color(0, 0, 0, 0.35), false)
	if canvas.has_focus():
		canvas.draw_rect(Rect2(Vector2(paint_at) * PAINT_ZOOM, Vector2.ONE * PAINT_ZOOM), Ui.GOLD, false, 2.0)


# The painted texture on the body, over what it wears, live.
func _preview_paint() -> void:
	if not body.doll:
		return
	var fig := body._fig()
	if not body._ctx.has("dressed"):
		body._ctx["dressed"] = UvFolk.prepare(fig)
	var texs: Array = body._ctx["dressed"]["texs"]
	if not body._ctx.has("painted"):
		texs.append(paint_img)
		body._ctx["painted"] = true
	(body._ctx["dressed"] as Dictionary).erase("_lut")  # painted in place: its texel lookup built anew (UvFolk._lut)
	(body._ctx["dressed"] as Dictionary).erase("_skins")  # and the live tree's dressed bones (FolkTreePose.cut)
	body._cache.clear()
	body._dirty()
	if paint_preview:
		paint_preview.texture = body.texture()


# A piece file from the painting: Assets/uv/pieces/folk/<id>-ai.png, its sidecar (the tones it used) and its SpritePart.
func save_piece(id: String) -> String:
	_end_live()
	var png := PIECES + id + "-ai.png"
	if travels:
		BioDoc.write_piece(paint_img, paint_slot, id, PIECES)
	status.text = "Saved %s (%s): reimport, then it shows in the Tavern's %s grid" % [png, paint_slot, paint_slot]
	return png
