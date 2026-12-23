class_name Tavern
extends Control

# The Tavern (the user, 2026-12-23: "from home new area 'tavern' for player / dev unit creation; may select hair, head, optional helmet,
# torso/armor etc; use menu / ux and ui best practice, each part selectable from grid, include color options / hex colorwheel colourize
# setting"). Reached from a door in Home; its Back comes home. It dresses a roster member's look (a UvDoll: Unit.to_dict keeps it as
# `figure`, Unit.from_dict puts it back on the unit in every battle): a slot list (the rig's piece slots, then head, hair, helmet,
# weapon), a grid of what fits the slot, each shown on the figure itself, and the colours the figure shows, each a row of ramps and a
# colour wheel with a hex field for any colour. The figure plays live beside them. What it equips in battle comes over this look.
# In the editor (dev) it also builds monsters on other rigs (a canine: head, tail, coat) and saves a doll file a unit scene can take.

const SCENE := "res://Scenes/tavern.tscn"
const BASES := {"humanoid": "res://Assets/uv/figures/t0-tavern-ai.json", "canine": "res://Assets/uv/figures/w1-wolf-ai.json"}
const ANIMS := [["idle", "Idle"], ["walk", "Walk"], ["attacking", "Attack"], ["cast", "Cast"], ["hurt", "Hurt"]]
const SCALE := 3  # the preview's magnification
const THUMB := 32  # a grid cell's picture: the figure's cell
const FPS := 6.0
const KEEP := ["head"]  # slots that always hold something (no None in their grid)

static var dev := OS.has_feature("editor")  # other rigs and doll files: a developer's tools
var travels := true  # off in a test: Back and Save stay here, nothing is written
var doll: UvDoll
var who := 0  # the roster entry being dressed; -1 a dev figure (no roster entry)
var rig := "humanoid"
var category := ""  # the slot whose grid shows
var anim := "idle"
var saved := {}  # the look as last saved (Reset goes back to it)
var _frames: Array[ImageTexture] = []
var _at := 0

var preview: TextureRect
var unit_pick: OptionButton
var body_pick: OptionButton
var cats: VBoxContainer
var grid: GridContainer
var colours: VBoxContainer
var heading: Label
var status: Label
var _tick: Timer
var _redraw: Timer  # a colour drag redraws once it rests, not at every step


func _ready() -> void:
	theme = Ui.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	_fill_units()
	choose_unit(0 if not Game.roster.is_empty() else -1)


# ---- the screen

func _build() -> void:
	var bg := ColorRect.new()
	bg.color = Ui.BACKDROP
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 6)
	add_child(margin)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 4)
	margin.add_child(rows)
	# the top bar: where we are, who is being dressed, the way out
	var top := HBoxContainer.new()
	rows.add_child(top)
	var title := Label.new()
	title.text = "Tavern"
	title.theme_type_variation = &"Title"
	top.add_child(title)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(gap)
	var dressing := Label.new()
	dressing.text = "Dressing"
	dressing.theme_type_variation = &"Muted"
	top.add_child(dressing)
	unit_pick = OptionButton.new()
	unit_pick.name = "Unit"
	unit_pick.item_selected.connect(func(i: int) -> void: choose_unit(unit_pick.get_item_id(i)))
	top.add_child(unit_pick)
	var back := Button.new()
	back.name = "Back"
	back.text = "Back"
	back.pressed.connect(leave)
	top.add_child(back)
	# the middle: the figure, the slots, the grid and colours
	var main := HBoxContainer.new()
	main.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main.add_theme_constant_override("separation", 6)
	rows.add_child(main)
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2((THUMB + 2 * UvDoll.PAD) * SCALE, 0)
	main.add_child(left)
	var stage := PanelContainer.new()
	left.add_child(stage)
	preview = TextureRect.new()
	preview.name = "Preview"
	preview.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	preview.custom_minimum_size = Vector2((THUMB + 2 * UvDoll.PAD) * SCALE, THUMB * SCALE)
	stage.add_child(preview)
	var plays := HFlowContainer.new()
	left.add_child(plays)
	var group := ButtonGroup.new()
	for a: Array in ANIMS:
		var b := Button.new()
		b.text = a[1]
		b.toggle_mode = true
		b.button_group = group
		b.theme_type_variation = &"SmallButton"
		b.button_pressed = a[0] == anim
		b.pressed.connect(func() -> void:
			anim = a[0]
			_show())
		plays.add_child(b)
	var bodies := HBoxContainer.new()
	left.add_child(bodies)
	var bl := Label.new()
	bl.text = "Build"
	bl.theme_type_variation = &"Muted"
	bodies.add_child(bl)
	body_pick = OptionButton.new()
	body_pick.name = "Body"
	body_pick.item_selected.connect(func(i: int) -> void:
		doll.body = StringName(body_pick.get_item_text(i))
		_changed())
	bodies.add_child(body_pick)
	var flip := CheckButton.new()
	flip.text = "Face left"
	flip.toggled.connect(func(on: bool) -> void: preview.flip_h = on)
	left.add_child(flip)
	var cat_scroll := ScrollContainer.new()
	cat_scroll.custom_minimum_size = Vector2(64, 0)
	cat_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	main.add_child(cat_scroll)
	cats = VBoxContainer.new()
	cats.name = "Slots"
	cats.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cat_scroll.add_child(cats)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main.add_child(right)
	heading = Label.new()
	heading.theme_type_variation = &"Muted"
	right.add_child(heading)
	var grid_scroll := ScrollContainer.new()
	grid_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(grid_scroll)
	grid = GridContainer.new()
	grid.name = "Grid"
	grid.columns = 6
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid_scroll.add_child(grid)
	right.add_child(HSeparator.new())
	var cl := Label.new()
	cl.text = "Colours"
	cl.theme_type_variation = &"Muted"
	right.add_child(cl)
	var col_scroll := ScrollContainer.new()
	col_scroll.custom_minimum_size = Vector2(0, 52)
	col_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL  # the grid and the colours share the height
	col_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(col_scroll)
	colours = VBoxContainer.new()
	colours.name = "Colours"
	colours.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col_scroll.add_child(colours)
	# the bottom bar: what happened, and what to do with the look
	var bottom := HBoxContainer.new()
	rows.add_child(bottom)
	status = Label.new()
	status.theme_type_variation = &"Muted"
	status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status.clip_text = true
	bottom.add_child(status)
	for b: Array in [["Randomize", "Random", randomize_look], ["Reset", "Reset", reset_look]]:
		var btn := Button.new()
		btn.name = b[0]
		btn.text = b[1]
		btn.pressed.connect(b[2])
		bottom.add_child(btn)
	if dev:
		var doll_btn := Button.new()
		doll_btn.name = "SaveDoll"
		doll_btn.text = "Save doll file"
		doll_btn.tooltip_text = "Writes res://Dolls/tavern_*.tres: a unit scene takes it as its doll (Util/unit.py new --doll)"
		doll_btn.pressed.connect(save_doll)
		bottom.add_child(doll_btn)
	var save_btn := Button.new()
	save_btn.name = "Save"
	save_btn.text = "Save look"
	save_btn.theme_type_variation = &"Primary"
	save_btn.pressed.connect(save_look)
	bottom.add_child(save_btn)
	_tick = Timer.new()
	_tick.wait_time = 1.0 / FPS
	_tick.timeout.connect(_step)
	add_child(_tick)
	_redraw = Timer.new()
	_redraw.one_shot = true
	_redraw.wait_time = 0.12
	_redraw.timeout.connect(_show)
	add_child(_redraw)


# Who can be dressed: the roster, leader first; in the editor, new figures on each rig too.
func _fill_units() -> void:
	unit_pick.clear()
	for i in Game.roster.size():
		var d: Dictionary = Game.roster[i]
		var role: Variant = load(d.get("role", "")) if ResourceLoader.exists(String(d.get("role", ""))) else null
		unit_pick.add_item("%s%s" % [d.get("name", "?"), " (%s)" % role.name if role and "name" in role else ""], i)
	if dev:
		var k := 0
		for r: String in BASES:
			unit_pick.add_item("New %s figure" % r, -1 - k)
			k += 1


# ---- what is dressed

# Dress roster entry i (its kept look, else a fresh one), or with i < 0 a new dev figure on the i-th rig of BASES.
func choose_unit(i: int) -> void:
	who = maxi(i, -1)
	var entry: Dictionary = Game.roster[i] if i >= 0 and i < Game.roster.size() else {}
	rig = "humanoid" if i >= -1 else String(BASES.keys()[mini(-1 - i, BASES.size() - 1)])
	var d: Variant = entry.get("figure")
	doll = UvDoll.from_dict(d) if d is Dictionary else null
	if not doll:
		doll = UvDoll.new()
		doll.figure = BASES[rig]
	rig = doll.rig_name()
	saved = doll.to_dict()
	if status:
		status.text = ""
	var at := unit_pick.get_item_index(i)
	if at >= 0 and unit_pick.selected != at:
		unit_pick.select(at)
	body_pick.clear()
	for b in doll.bodies():
		body_pick.add_item(b)
		if StringName(b) == doll.body:
			body_pick.select(body_pick.item_count - 1)
	_fill_slots()
	_changed()


# A container emptied now (its old children gone at once, so new ones keep their names).
static func _clear(n: Node) -> void:
	for c in n.get_children():
		n.remove_child(c)
		c.queue_free()


func _fill_slots() -> void:
	_clear(cats)
	var group := ButtonGroup.new()
	var first := ""
	for s: Dictionary in UvCatalog.slots(rig):
		if UvCatalog.options(rig, s["slot"]).is_empty():
			continue  # nothing to pick there yet
		var b := Button.new()
		b.name = s["slot"]
		b.text = String(s["slot"]).capitalize()
		b.tooltip_text = s["title"]
		b.toggle_mode = true
		b.button_group = group
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(show_slot.bind(s["slot"]))
		cats.add_child(b)
		if first == "":
			first = s["slot"]
	var want := category if category != "" and cats.has_node(category) else first
	if want != "":
		(cats.get_node(want) as Button).button_pressed = true
		show_slot(want)
		(cats.get_node(want) as Button).grab_focus.call_deferred()


# The part the look holds in a slot now: the piece in it, its anchored part, or null (bare, or the spec's own).
func holding(slot: String) -> SpritePart:
	for p: SpritePart in doll.pieces:
		if p and String(p.info().get("slot", p.slot)) == slot:
			return p
	return null


# Its grid: None (where a slot may be empty), then each part that fits, shown on the figure as it is now.
func show_slot(slot: String) -> void:
	category = slot
	var info: Dictionary = {}
	for s: Dictionary in UvCatalog.slots(rig):
		if s["slot"] == slot:
			info = s
	heading.text = "%s: %s" % [slot.capitalize(), info.get("title", "")]
	_clear(grid)
	var group := ButtonGroup.new()
	var is_piece: bool = info.get("piece", true)
	var now := holding(slot)
	var cur := String(doll.spec().get(slot, ""))  # an anchored slot's part as the figure shows it (its spec's own, or one picked)
	if slot not in KEEP:  # a piece slot left empty shows what the figure wears under it; an anchored one shows nothing there
		var none := _cell("None" if not is_piece else "Own", null, group)
		if is_piece:
			none.tooltip_text = "No piece here: what it wears underneath shows"
		none.button_pressed = now == null if is_piece else cur == ""
		none.pressed.connect(pick.bind(slot, null))
	for p: SpritePart in UvCatalog.options(rig, slot):
		var b := _cell(p.shown() if p.title != "" else p.texture.resource_path.get_file().get_basename(), _thumb(slot, p), group)
		b.button_pressed = now == p if is_piece else p.texture.resource_path.trim_prefix("res://") == cur
		b.pressed.connect(pick.bind(slot, p))


func _cell(label: String, icon: Texture2D, group: ButtonGroup) -> Button:
	var b := Button.new()
	b.toggle_mode = true
	b.button_group = group
	b.tooltip_text = label
	b.custom_minimum_size = Vector2(THUMB + 4, THUMB + 4)
	if icon:
		b.icon = icon
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.expand_icon = false
	else:
		b.text = label
		b.theme_type_variation = &"SmallButton"
	b.focus_entered.connect(func() -> void: status.text = label)
	b.mouse_entered.connect(func() -> void: status.text = label)
	grid.add_child(b)
	return b


# The figure as it stands, wearing p in slot: one still frame, its cell.
func _thumb(slot: String, p: SpritePart) -> Texture2D:
	var t := UvDoll.from_dict(doll.to_dict())
	_put(t, slot, p)
	var img := t.still()
	var cell := img.get_region(Rect2i(UvDoll.PAD, 0, THUMB, THUMB))
	return ImageTexture.create_from_image(cell)


# Put part p in a doll's slot (null: empty it): a piece replaces the one in its slot; an anchored part replaces its slot's and unbares it.
static func _put(d: UvDoll, slot: String, p: SpritePart) -> void:
	var keep: Array[SpritePart] = []
	for q: SpritePart in d.pieces:
		if q and String(q.info().get("slot", q.slot)) != slot:
			keep.append(q)
	if p:
		keep.append(p)
	d.pieces = keep
	var b: Array[StringName] = []
	for x: StringName in d.bare:
		if x != StringName(slot):
			b.append(x)
	var piece_slot := (UvRig.rig(d.rig_name()).get("slots", {}) as Dictionary).has(slot)
	if not p and not piece_slot:
		b.append(StringName(slot))  # an anchored slot emptied: the spec's own part goes too
	d.bare = b


func pick(slot: String, p: SpritePart) -> void:
	_put(doll, slot, p)
	status.text = "%s: %s" % [slot.capitalize(), p.shown() if p else "none"]
	_changed()


# ---- colours

# A row per material the figure shows: its ramps as swatches, the colour wheel (any colour, hex) and a way back to the figure's own.
func _fill_colours() -> void:
	_clear(colours)
	for m in UvCatalog.materials(doll.spec()):
		var line := HBoxContainer.new()
		line.name = m
		colours.add_child(line)
		var l := Label.new()
		l.text = m.capitalize()
		l.custom_minimum_size = Vector2(40, 0)
		l.theme_type_variation = &"Small"
		line.add_child(l)
		var row := HFlowContainer.new()  # swatches, the wheel and the hex field wrap rather than widen the screen
		row.name = "Picks"
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(row)
		for rn in PartData.ramp_names(m):
			var tones := PartData.ramp(m, rn)
			var sw := Button.new()
			sw.name = rn
			sw.tooltip_text = rn.capitalize()
			sw.custom_minimum_size = Vector2(10, 10)
			var st := StyleBoxFlat.new()
			st.bg_color = tones[tones.size() >> 1] if not tones.is_empty() else Color.GRAY
			st.border_color = Ui.GOLD if String(doll.dye.get(m, "")) == rn else Color(0, 0, 0, 0.6)
			st.set_border_width_all(1)
			for k in ["normal", "hover", "pressed", "focus"]:
				sw.add_theme_stylebox_override(k, st)
			sw.pressed.connect(func() -> void: set_ramp(m, rn))
			row.add_child(sw)
		var wheel := ColorPickerButton.new()
		wheel.name = "Custom"
		wheel.tooltip_text = "Any colour: the wheel, or type a hex code"
		wheel.custom_minimum_size = Vector2(18, 10)
		wheel.edit_alpha = false
		wheel.color = doll.colors.get(m, _shown(m))
		var picker := wheel.get_picker()
		for kv: Array in [["picker_shape", ColorPicker.SHAPE_HSV_WHEEL], ["presets_visible", false], ["can_add_swatches", false],
				["sampler_visible", false], ["color_modes_visible", false], ["sliders_visible", false], ["hex_visible", true], ["edit_alpha", false]]:
			picker.set(kv[0], kv[1])
		row.add_child(wheel)
		var hex := LineEdit.new()  # the colour as #rrggbb, typed or pasted (Enter); the wheel and the field follow each other
		hex.name = "Hex"
		hex.max_length = 7
		hex.placeholder_text = "#rrggbb"
		hex.custom_minimum_size = Vector2(46, 0)
		hex.theme_type_variation = &"Small"
		hex.text = "#" + (doll.colors[m] as Color).to_html(false) if doll.colors.has(m) else ""
		hex.tooltip_text = "Any colour as a hex code: Enter to use it"
		hex.text_submitted.connect(func(t: String) -> void:
			var code := t.strip_edges().trim_prefix("#")
			if Color.html_is_valid(code) and code.length() == 6:
				wheel.color = Color.html(code)
				set_colour(m, wheel.color)
			else:
				status.text = "%s: a hex code is six digits 0-9 and a-f, like #3a7bd5" % m.capitalize())
		wheel.color_changed.connect(func(c: Color) -> void:
			hex.text = "#" + c.to_html(false)
			set_colour(m, c))
		row.add_child(hex)
		var own := Button.new()
		own.name = "Own"
		own.text = "x"
		own.tooltip_text = "Its own colours"
		own.theme_type_variation = &"SmallButton"
		own.pressed.connect(func() -> void: set_ramp(m, ""))
		row.add_child(own)


# A material's middle tone as the figure shows it now (the wheel opens on it).
func _shown(m: String) -> Color:
	var r: Variant = doll.spec().get("ramps", {}).get(m)
	if r is String and r != "":
		var t := PartData.ramp(m, r)
		if not t.is_empty():
			return t[t.size() >> 1]
	return Color.GRAY


# A named ramp for a material ("" back to its own colours).
func set_ramp(m: String, ramp: String) -> void:
	doll.colors.erase(m)
	if ramp == "":
		doll.dye.erase(m)
	else:
		doll.dye[m] = ramp
	status.text = "%s: %s" % [m.capitalize(), ramp if ramp else "its own"]
	_changed()


# Any colour for a material: a dye (PartOps.dye_ramp), redrawn once the wheel rests.
func set_colour(m: String, c: Color) -> void:
	doll.dye.erase(m)
	doll.colors[m] = c
	status.text = "%s: #%s" % [m.capitalize(), c.to_html(false)]
	_redraw.start()


# ---- drawing

func _changed() -> void:
	_show()
	if grid and category != "":
		show_slot(category)
	_fill_colours()


# The chosen animation, playing.
func _show() -> void:
	_frames.clear()
	for img in doll.images_of(anim):
		var big := img.duplicate() as Image
		big.resize(img.get_width() * SCALE, img.get_height() * SCALE, Image.INTERPOLATE_NEAREST)
		_frames.append(ImageTexture.create_from_image(big))
	_at = 0
	preview.texture = _frames[0] if not _frames.is_empty() else null
	if is_inside_tree() and _frames.size() > 1:
		_tick.start()
	else:
		_tick.stop()


func _step() -> void:
	if _frames.is_empty():
		return
	_at = (_at + 1) % _frames.size()
	preview.texture = _frames[_at]


# ---- the look's fate

func randomize_look() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for s: Dictionary in UvCatalog.slots(rig):
		var opts := UvCatalog.options(rig, s["slot"])
		if opts.is_empty():
			continue
		var none := 0 if String(s["slot"]) in KEEP else 1
		var k := rng.randi_range(0, opts.size() - 1 + none)
		_put(doll, s["slot"], opts[k] if k < opts.size() else null)
	doll.colors.clear()
	for m in UvCatalog.materials(doll.spec()):
		var names := PartData.ramp_names(m)
		if not names.is_empty() and rng.randf() < 0.7:
			doll.dye[m] = names[rng.randi_range(0, names.size() - 1)]
	status.text = "A new look"
	_changed()


func reset_look() -> void:
	var d := UvDoll.from_dict(saved)
	if d:
		doll = d
	status.text = "Back to the saved look"
	_changed()


# Into its roster entry (Unit.from_dict dresses it so in every battle), and the save.
func save_look() -> void:
	saved = doll.to_dict()
	if who >= 0 and who < Game.roster.size():
		Game.roster[who]["figure"] = saved
		if travels:
			Save.save()
		status.text = "Saved: %s wears it from the next battle" % Game.roster[who].get("name", "")
	else:
		status.text = "A dev figure has no roster entry: Save doll file keeps it"


# A doll file (res://Dolls/tavern_<n>.tres), only in the editor: a unit scene takes it (python3 Util/unit.py new <id> --doll ...).
func save_doll() -> String:
	var n := 1
	while ResourceLoader.exists("res://Dolls/tavern_%d.tres" % n):
		n += 1
	var path := "res://Dolls/tavern_%d.tres" % n
	var d := UvDoll.from_dict(doll.to_dict())
	var err := ResourceSaver.save(d, path) if travels else OK
	status.text = "Wrote %s" % path if err == OK else "Couldn't write %s (%s)" % [path, error_string(err)]
	return path


func leave() -> void:
	if travels:
		Home.back_from_tavern = true
		get_tree().change_scene_to_file(Home.SCENE)


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed(&"cancel") or e.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		leave()
