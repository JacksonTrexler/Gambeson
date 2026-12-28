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
const ZOOM := 5  # the game draws at 480 x 270
const PAINT_ZOOM := 9
const UNDO_DEPTH := 40  # strokes Undo can take back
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
var style := "steady"
var wset := ""
var anim := "walk"
var frame_k := 0
var poses: Array = []  # the animation's frames being edited (full poses)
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
var hair_pick: OptionButton
var wind_pick: OptionButton
var stage_label: Label
var body_ui: BioforgeBody  # species, build, frame tags and motion, build from idioms (Scripts/BioforgeBody.gd)
var mat_pick: OptionButton
var mat_row: HFlowContainer
var mat_key := "boots"
# paint
var paint_img: Image
var paint_slot := "torso"
var paint_mat := "armor"
var paint_tone := 2
var canvas: Control
var paint_preview: TextureRect
var paint_erase := false  # the Erase toggle: a stroke clears texels instead
var paint_at := Vector2i.ZERO  # the keyboard and pad's cursor on the canvas
var _undo: Array[Image] = []  # the painting before each stroke, newest last (UNDO_DEPTH)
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
	style_pick = _picker(left, "Style", UvFolk.styles(), func(v: String) -> void:
		style = v
		load_anim())
	var figs := Tavern.presets()  # the look it poses: any preset (the runtime looks too: the orc with a sword and an orb)
	var fig_names := PackedStringArray(["wanderer"])
	for f: String in figs:
		fig_names.append(f.get_file().get_basename().trim_suffix("-ai"))
	_picker(left, "Figure", fig_names, func(v: String) -> void:
		var i := fig_names.find(v)
		use_figure("" if i <= 0 else figs[i - 1]))
	var sets := PackedStringArray([""] + (UvFolk.R().get("weapons", {}) as Dictionary).keys())
	set_pick = _picker(left, "Weapon", sets, func(v: String) -> void:
		wset = v
		load_anim())
	anim_pick = _picker(left, "Animation", PackedStringArray(UvFolk.anims(style).keys()), func(v: String) -> void:
		anim = v
		load_anim())
	anim_pick.select(maxi(0, PackedStringArray(UvFolk.anims(style).keys()).find(anim)))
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
		cb.toggled.connect(func(on: bool) -> void:
			if on:
				body.modifiers.append(m)
			else:
				body.modifiers.erase(m)
			body._dirty())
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
		b.pressed.connect(func() -> void:
			body.fx = UvFolk.effect(e).get("steps", [{}])[0]
			body._dirty()
			get_tree().create_timer(0.4).timeout.connect(func() -> void:
				body.fx = {}
				body._dirty()))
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
		sb.value_changed.connect(func(x: float) -> void:
			if body.get(j) != x:
				body.set(j, x)
				_keep())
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
	hair_pick.item_selected.connect(func(i: int) -> void:
		body.hair_dir = hair_pick.get_item_text(i)
		if body.hair_dir != "none" and body.hair_degree == 0:
			body.hair_degree = 1
		_keep())
	right.add_child(hair_pick)
	wind_pick = OptionButton.new()
	wind_pick.name = "Wind"
	for d: String in ["none", "up", "down", "left", "right"]:
		wind_pick.add_item("wind " + d if d != "none" else "no wind")
	wind_pick.item_selected.connect(func(i: int) -> void: body.wind = ["none", "up", "down", "left", "right"][i])
	right.add_child(wind_pick)
	BioforgeFace.build(self, left, right)  # eyes, mouth and nose pickers, emotes to play (Scripts/BioforgeFace.gd)
	stage_label = Label.new()
	stage_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right.add_child(stage_label)
	for b: Array in [["Save frame", save_frame], ["Export animation", export_animation], ["Export sheet", export_sheet], ["Copy pose", copy_pose]]:
		var btn := Button.new()
		btn.text = b[0]
		btn.pressed.connect(b[1])
		right.add_child(btn)
	status = Label.new()
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.theme_type_variation = &"Muted"
	right.add_child(status)
	body_ui = BioforgeBody.new(self, left, right)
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
	if e.is_action_pressed(&"ui_undo") and canvas and canvas.is_visible_in_tree():
		get_viewport().set_input_as_handled()
		undo_paint()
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
	var keys := PackedStringArray(["*"] + (UvFolk.R().get("slots", {}) as Dictionary).keys() + ["head", "hair", "helmet", "weapon"])
	for c: Dictionary in UvFolk.R().get("colors", []):
		if not String(c["material"]) in keys:
			keys.append(String(c["material"]))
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
	if not body or not body.doll:
		return
	var mt := body.doll.material_tags.duplicate(true)
	var ts: Array = (mt.get(key, []) as Array).duplicate()
	if on and not tag in ts:
		ts.append(tag)
	elif not on:
		ts.erase(tag)
	if ts.is_empty():
		mt.erase(key)
	else:
		mt[key] = ts
	body.doll.material_tags = mt
	body.doll = body.doll  # drawn anew


func _sync_materials() -> void:
	var ts: Array = body.doll.material_tags.get(mat_key, []) if body and body.doll else []
	for cb: Node in mat_row.get_children():
		(cb as CheckBox).set_pressed_no_signal(String(cb.name) in ts)


# Pose and export another look (a preset's figure; "" the wanderer): its style is taken up too.
func use_figure(path: String) -> void:
	var d := _doll()
	if path != "":
		d.figure = path
		var st := String(UvFigure.json(path).get("style", ""))
		if st != "" and UvFolk.styles().has(st):
			style = st
	body.doll = d
	load_anim()


func _doll() -> UvDoll:
	var d := UvDoll.new()
	d.figure = "res://Assets/uv/folk/figures/a-wanderer-ai.json"
	return d


# ---- the animation being edited

func load_anim() -> void:
	var A := UvFolk.armed(UvFolk.anims(style), wset)
	if not A.has(anim):
		anim = "idle"
	poses = (A[anim]["frames"] as Array).map(func(p: Dictionary) -> Dictionary: return UvFolk.full(style, p))
	if body:
		body.anim = anim
	_clear(frame_row)
	for i in poses.size():
		var b := Button.new()
		b.text = str(i + 1)
		b.toggle_mode = true
		b.theme_type_variation = &"SmallButton"
		b.pressed.connect(show_frame.bind(i))
		frame_row.add_child(b)
	show_frame(0)
	if has_meta(&"rate_ui"):
		BioforgeRate.load_saved(self)


static func _clear(n: Node) -> void:
	for c in n.get_children():
		n.remove_child(c)
		c.queue_free()


func show_frame(i: int) -> void:
	frame_k = clampi(i, 0, maxi(0, poses.size() - 1))
	if poses.is_empty():
		return
	body.frame_k = frame_k
	body.set_pose(poses[frame_k])
	for k in frame_row.get_child_count():
		(frame_row.get_child(k) as Button).button_pressed = k == frame_k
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


# The body's joints back into the frame being edited (what Save writes).
func _keep() -> void:
	if frame_k < poses.size():
		var p: Dictionary = poses[frame_k]
		var bp := body.pose()
		p.merge(bp, true)
		if not bp.has("hair"):
			p.erase("hair")
		for k: String in ["mouth", "nose"]:  # the head's own face: no key
			if not bp.has(k):
				p.erase(k)
	_sync_fields()


# ---- dragging joints: a handle turns the bone that ends at it, toward the pointer

func _stage_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		dragging = handle_at(e.position) if e.pressed else ""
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
	body.set(HANDLES[h][1], snappedf(rad_to_deg(atan2(d.x, d.y)), 0.5))
	_keep()
	status.text = "%s: %.1f" % [HANDLES[h][1].replace("_", " "), body.get(HANDLES[h][1])]


func _draw_stage() -> void:
	var J := body.joints()
	for h: String in HANDLES:
		if J.has(h):
			overlay.draw_circle(J[h] + body.position, 2.0, Ui.GOLD if h == dragging else Color(1, 1, 1, 0.7))
	if J.has("neck"):
		overlay.draw_circle(J["neck"] + body.position, 1.5, Color(0.6, 0.8, 1, 0.7))


# ---- saving

func save_frame() -> void:
	var p: Dictionary = poses[frame_k].duplicate(true)
	var R := UvFolk.R()
	var edit: Dictionary
	if wset != "" and (R["weapons"][wset]["anims"] as Dictionary).has(anim) and (R["weapons"][wset]["anims"][anim] as Dictionary).has("frames"):
		var frs: Array = (R["weapons"][wset]["anims"][anim]["frames"] as Array).duplicate(true)
		if frame_k < frs.size():
			frs[frame_k] = p
		edit = {"weapons": {wset: {"anims": {anim: {"frames": frs}}}}}
	else:
		var a: Dictionary = (R["styles"][style].get("anims", {}) as Dictionary).get(anim, UvFolk.anims(style)[anim]).duplicate(true)
		if frame_k < (a["frames"] as Array).size():
			a["frames"][frame_k] = p
		edit = {"styles": {style: {"anims": {anim: a}}}}
	if travels:
		save_rig_edit(edit, overlay_path)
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


func export_animation() -> String:
	var fig := body._fig().duplicate()
	fig["style"] = style
	if wset != "":
		fig["weapon_set"] = wset
	var res := FolkBody.to_animation(fig, anim)
	var path := "res://Animations/folk/%s_%s%s.tres" % [style, (wset + "_") if wset != "" else "", anim]
	if travels:
		DirAccess.make_dir_recursive_absolute(path.get_base_dir())
		ResourceSaver.save(res, path)
	status.text = "Exported %s (an AnimationPlayer keys a FolkBody's joints with it)" % path
	return path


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
	var name := String(fig.get("title", "figure")).trim_suffix(" ??").to_snake_case().replace(" ", "_")
	var path := "user://exports/%s_%s-sheet.png" % [name if name != "" else "figure", style]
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
	var undo := Button.new()
	undo.name = "Undo"
	undo.text = "Undo"
	undo.pressed.connect(undo_paint)
	left.add_child(undo)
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
	canvas.focus_exited.connect(canvas.queue_redraw)
	tab.add_child(canvas)
	paint_preview = TextureRect.new()
	paint_preview.name = "Preview"
	paint_preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	paint_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	paint_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	paint_preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab.add_child(paint_preview)
	paint_img = Image.create_empty(tw, th, false, Image.FORMAT_RGBA8)
	tabs.tab_changed.connect(func(i: int) -> void:
		if tabs.get_tab_control(i) == tab:
			_preview_paint())  # the preview shows the body as soon as the tab opens


func tone_colour() -> Color:
	var names := PartData.ramp_names(paint_mat)
	var t := PartData.ramp(paint_mat, names[0]) if not names.is_empty() else []
	return t[clampi(paint_tone, 0, t.size() - 1)] if not t.is_empty() else Color.MAGENTA


# Paint (left) or clear (right) texel uv, if the slot may paint it.
func paint(uv: Vector2i, erase := false) -> bool:
	var rest: Array = UvFolk.R()["rest"]
	if uv.y < 0 or uv.y >= rest.size() or uv.x < 0 or uv.x >= String(rest[uv.y]).length():
		return false
	var ch := String(rest[uv.y])[uv.x]
	var letters := String(UvFolk.R()["slots"][paint_slot]["letters"])
	if ch == "." or (letters != "*" and not letters.contains(ch)):
		return false
	paint_img.set_pixelv(uv, Color(0, 0, 0, 0) if erase else tone_colour())
	canvas.queue_redraw()
	_preview_paint()
	return true


func _paint_input(e: InputEvent) -> void:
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


# Remember the painting before a stroke (Undo puts it back).
func begin_stroke() -> void:
	_undo.append(paint_img.duplicate() as Image)
	if _undo.size() > UNDO_DEPTH:
		_undo.pop_front()


# Take back the last stroke. Whether there was one.
func undo_paint() -> bool:
	if _undo.is_empty():
		return false
	paint_img.copy_from(_undo.pop_back())  # the same image: the body's drawing holds it
	canvas.queue_redraw()
	_preview_paint()
	return true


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
	body._cache.clear()
	body._dirty()
	if paint_preview:
		paint_preview.texture = body.texture()


# A piece file from the painting: Assets/uv/pieces/folk/<id>-ai.png, its sidecar (the tones it used) and its SpritePart.
func save_piece(id: String) -> String:
	var used := {}
	for y in paint_img.get_height():
		for x in paint_img.get_width():
			var c := paint_img.get_pixel(x, y)
			if c.a > 0:
				for c2: Dictionary in UvFolk.R().get("colors", []):
					var m := String(c2["material"])
					var names := PartData.ramp_names(m)
					if not names.is_empty() and c in PartData.ramp(m, names[0]):
						used[m] = PartData.ramp(m, names[0]).map(func(t: Color) -> String: return "#" + t.to_html(false))
	var png := PIECES + id + "-ai.png"
	var side := {"title": id.replace("-", " ") + " ??", "ai": true, "kind": "piece", "rig": UvFolk.RIG, "slot": paint_slot, "materials": used}
	if travels:
		paint_img.save_png(png)
		var f := FileAccess.open(png.get_basename() + ".json", FileAccess.WRITE)
		f.store_string(JSON.stringify(side, " ") + "\n")
		f.close()
		# The piece links the PNG just written (as every hand-made piece's .tres does), not a copy of its pixels: ResourceSaver would embed an
		# image for a PNG not imported yet, and the copy would stop following the file. It loads once the editor reimports (the status says so).
		var tres := FileAccess.open(png.get_basename() + ".tres", FileAccess.WRITE)
		tres.store_string('[gd_resource type="Resource" script_class="SpritePart" format=3]\n\n[ext_resource type="Script" path="%s" id="1_part"]\n[ext_resource type="Texture2D" path="%s" id="2_tex"]\n\n[resource]\nscript = ExtResource("1_part")\nslot = &"%s"\ntexture = ExtResource("2_tex")\ntitle = "%s"\nai = true\n' % [(SpritePart as Script).resource_path, png, paint_slot, side["title"]])
		tres.close()
	status.text = "Saved %s (%s): reimport, then it shows in the Tavern's %s grid" % [png, paint_slot, paint_slot]
	return png
