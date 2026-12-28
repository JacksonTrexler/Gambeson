class_name ScenarioBuilder
extends Builder

# Worldforge's Map tab (R5; docs/plans/w96-worldforge-maps.md; ./gscenario): an arena (ArenaSetup, the data Arena.generate() reads) from blank or from a
# preset - its size, seed and flood, the set pieces its ground calls for (a toggle per tag a set piece answers to: SetPieces.known_tags()), and its sides,
# each a faction and who it fields: a count drawn from the unit pool by tags, class units at a level, and units named outright (any unit scene, the
# unit builder's drafts too). Paint lays hand-made ground over what the seed generates (L11, ArenaSetup.ground): a ground from the terrain palette, a
# height a tile (the noise's own where none is painted), and where each side stands (ArenaSide.anchor); the flood is the form's level, shown on the
# painter as water. Every paint control says a WorldOps verb (docs/plans/tileparts.md 2.2: the tab is a skin; `god map` says the same lines): a stroke
# (brush, line, rect, outline, fill; brush sizes 1-5; a ghost over the ground until it is released), a set piece stamped, a side's anchor (dragged to where it stands), the size (crops the ground) is one event, a stroke titled by the
# map, the brush its value ("Duel": "Stone"). The preview is the whole map, from Arena.plan()
# (the heights, water and each side's anchor a battle of that seed gets, the painted ground tinted in). Save keeps it as the player's own preset
# (user://content/arenas), Add to game writes Arenas/<id>.tres; both show on the Arena screen. Try it plays it. How-to: docs/help/worldforge.md.

const TAB_NAME := "Map"  # (ForgeShell.tab_name)
const TOOLS: Array[Array] = [[&"ground", "Ground"], [&"height", "Height"], [&"anchor", "Anchor"], [&"stamp", "Stamp"]]
const CELL_MIN := 4.0  # px a tile, least and most: a map is many tiles across
const CELL_MAX := 14.0
const WATER := Color(0.22, 0.42, 0.66)
const PREVIEW_SEED := 1  # the map shown for an arena whose seed is 0 (a fresh one each battle): one of them
const HEIGHT_KEY := "x"  # the height button that gives a tile back to the generator

var tool := &"ground"
var brush: Terrain  # the ground the ground tool lays (none: it clears)
var level := 3  # the height the height tool lays (-1: it clears)
var side := 0  # whose anchor the anchor tool places
var stamp: SetPiece  # what the stamp tool lays
var stroke := WorldStroke.new()  # the gesture under way, its shape and brush size
var painter: RowsView
var _words_note := ""  # what the Words box last refused, with the nearest words
var _words_label: Label
static var res_root := "res://"  # where Add to game writes Arenas/ (god map --to points it at a folder of its own)
const PREVIEW_CELL := Vector2(2.0, 8.0)  # px a tile in the preview, least and most
var _plan := {}  # Arena.plan() of the map as it is, for the painter's wash and marks
var _bare := Locale.new()  # what the painter holds while the map has no ground of its own
var _palettes := {}  # tool -> the palette shown for it
var _shapes: HFlowContainer  # the brush's shape and size chips
var _sides_box: HFlowContainer
static var _tones := {}  # terrain name -> its average colour (the preview's tint)

var _rng := RandomNumberGenerator.new()


func kind() -> String:
	return "scenario"


func title() -> String:
	return "Map builder"


func starts() -> Array[Catalogue.Entry]:
	return Catalogue.of(&"ArenaSetup")


func blank() -> Object:
	var s := ArenaSetup.new()
	s.name = ""
	s.size = Vector2i(32, 24)
	var me := ArenaSide.new()
	me.faction = load("res://Factions/lancin.tres")
	me.count = 4
	me.player = true
	var them := ArenaSide.new()
	them.faction = load("res://Factions/nemes.tres")
	them.count = 4
	s.sides.assign([me, them])
	return s


func adopt(o: Object) -> Object:
	return (o as ArenaSetup).copy()


func form_options() -> Dictionary:
	return {only = ["# Map", &"size", &"seed", &"flood_level", "# Sides", &"sides"], open = ["Map", "Sides"], ops = {size = &"size"}, via = _via}


func extend_form(f: Form) -> void:
	var s: ArenaSetup = item
	var paint := Form.section(f, "Paint")
	f.move_child(paint.get_parent().get_parent(), 1)  # under the map
	var group := ButtonGroup.new()
	var row := HFlowContainer.new()
	row.add_theme_constant_override(&"h_separation", 2)
	for t in TOOLS:
		var b := _chip(t[1], "", group, t[0] == tool, func() -> void: _use_tool(t[0]))
		b.custom_minimum_size.x = 0.0
		row.add_child(b)
	var fill := Button.new()
	fill.text = "Fill"
	fill.pressed.connect(_fill)
	row.add_child(fill)
	paint.add_child(row)
	_palettes.clear()
	var pals := {ground = _flow(), height = _flow(), anchor = _flow(), stamp = _flow()}
	var swatches := ButtonGroup.new()
	for t in [null] + SetPieceBuilder.grounds():
		pals.ground.add_child(SetPieceBuilder.swatch(t, swatches, func() -> void: brush = t, t == brush))
	var levels := ButtonGroup.new()
	for h in range(-1, ArenaTuning.current().max_height + 1):
		pals.height.add_child(_chip(HEIGHT_KEY if h < 0 else str(h), "Noise" if h < 0 else "Height %d" % h, levels, h == level, func() -> void: level = h))
	var stamps := ButtonGroup.new()
	for p in SetPieces.current().all():
		if p.locale and p.locale.name != "":
			var b := _chip(p.locale.name, "", stamps, p == stamp, func() -> void: stamp = p)
			b.custom_minimum_size.x = 0.0
			pals.stamp.add_child(b)
	_sides_box = pals.anchor
	_fill_sides()
	for t in pals:
		_palettes[StringName(t)] = pals[t]
		paint.add_child(pals[t])
	_shapes = stroke.controls(_chip)
	paint.add_child(_shapes)
	_show_palette()
	painter = RowsView.new(s.ground if s.ground else _bare)
	painter.cell_min = CELL_MIN
	painter.cell_max = CELL_MAX
	painter.under = Arena.GRASS
	painter.shade = _shade
	painter.pressed.connect(_press)
	painter.dragged.connect(_put)
	painter.released.connect(_release)
	painter.hovered.connect(_hover)
	paint.add_child(painter)
	_paint_view()
	var pieces := Form.section(f, "Pieces")
	f.move_child(pieces.get_parent().get_parent(), 2)
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override(&"h_separation", 3)
	pieces.add_child(flow)
	for t: StringName in SetPieces.current().known_tags():
		var cb := CheckBox.new()
		cb.text = String(t)
		cb.button_pressed = t in s.modifiers
		cb.toggled.connect(func(on: bool) -> void:
			if on and t not in s.modifiers:
				s.modifiers.append(t)
			elif not on:
				s.modifiers.erase(t)
			_changed(&"modifiers"))
		flow.add_child(cb)
	_words_label = WordsBox.card(f, 2, "paint stone 3,4-8,4", say_words, _words_note)


func _flow() -> HFlowContainer:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override(&"h_separation", 2)
	flow.add_theme_constant_override(&"v_separation", 2)
	return flow


# A toggle in a palette row.
func _chip(text: String, tip: String, group: ButtonGroup, on: bool, pick: Callable) -> Button:
	return SetPieceBuilder.chip(text, tip, group, on, pick)


func _use_tool(t: StringName) -> void:
	tool = t
	stroke.hover(item, "", Vector2i(-1, -1), painter)  # (a stamp's ghost goes)
	_show_palette()
	_paint_view()


func _show_palette() -> void:
	for t in _palettes:
		_palettes[t].visible = t == tool
	if _shapes:
		_shapes.visible = tool in [&"ground", &"height"]


# One button a side, in its faction's colour, and the one that sends every side back to the ring.
func _fill_sides() -> void:
	for c in _sides_box.get_children():
		c.free()
	var s: ArenaSetup = item
	side = clampi(side, 0, maxi(s.sides.size() - 1, 0))
	var group := ButtonGroup.new()
	for i in s.sides.size():
		var b := _chip(str(i + 1), s.sides[i].faction.name if s.sides[i].faction else "No side", group, i == side, func() -> void: side = i)
		b.add_theme_color_override(&"font_color", s.sides[i].faction.primary if s.sides[i].faction else Ui.MUTED)
		_sides_box.add_child(b)
	var ring := Button.new()
	ring.text = "Ring"
	ring.tooltip_text = "Every side back on the ring"
	ring.pressed.connect(_ring)
	_sides_box.add_child(ring)


func _changed(prop: StringName) -> void:
	super(prop)
	if prop in [&"size", &"seed", &"flood_level", &"sides"] and painter:
		if prop == &"sides":
			_fill_sides()
		_paint_view()


# --- Painting

# The painter as the map is: its size, the plan's wash (height, water), each side's anchor, the heights painted (as digits, on the height tool).
func _paint_view() -> void:
	var s: ArenaSetup = item
	if painter == null or s == null:
		return
	painter.locale = s.ground if s.ground else _bare
	painter.span = s.size
	_plan = plan_of(s)
	painter.marks.clear()
	for i in _plan.anchors.size():
		var col: Color = s.sides[i].faction.primary if s.sides[i].faction else Ui.MUTED
		for d in 9:
			painter.marks[_plan.anchors[i] + Vector2i(d % 3 - 1, d / 3 - 1)] = Color(col, 0.35 if d != 4 else 0.9)
	painter.labels.clear()
	if tool == &"height" and s.ground:
		for y in s.ground.heights.size():
			for x in s.ground.heights[y].length():
				var h := s.ground.height_at(Vector2i(x, y) + s.ground.area.position)
				if h >= 0:
					painter.labels[Vector2i(x, y)] = Locale.DIGITS[h]
	painter.refit()
	painter.queue_redraw()


# A tile's wash over its ground: darker the lower it is, bluer the deeper the water on it.
func _shade(c: Vector2i) -> Color:
	var t := ArenaTuning.current()
	var h: int = _plan.heights.get(c, 0)
	var col := Color(0, 0, 0, 0.5 * (1.0 - float(h) / maxf(t.max_height, 1.0)))
	var depth: int = _plan.depths.get(c, 0)
	if depth > 0:
		col = col.blend(Color(WATER, 0.3 + 0.4 * float(depth) / maxf(t.max_depth, 1.0)))
	return col


func _press(cell: Vector2i) -> void:
	match tool:
		&"stamp":
			if stamp:
				say_verb(&"stamp", [WorldOps.piece_id(stamp), _cw(cell)])
		&"anchor":  # (press, drag, release: the side stands where it is let go)
			stroke.begin(item, tool, str(side + 1), cell, painter)
		_:
			stroke.begin(item, tool, _value(), cell, painter, brush)


# The stamp's ghost under the pointer (no button down); gone with another tool or when the pointer leaves.
func _hover(cell: Vector2i) -> void:
	stroke.hover(item, WorldOps.piece_id(stamp) if stamp and tool == &"stamp" else "", cell, painter)


func _put(cell: Vector2i) -> void:
	if stroke.active:
		stroke.reach(item, cell, painter, brush)


func _release() -> void:
	if stroke.active:
		verb_done(stroke.finish(item, history, painter))


# The word the brush lays: a ground's (clear) or a height (noise).
func _value() -> String:
	if tool == &"height":
		return WorldOps.NOISE if level < 0 else str(level)
	return WorldOps.word_of(brush)


static func _cw(c: Vector2i) -> String:
	return "%d,%d" % [c.x, c.y]


# Every tile as the brush has it (`paint <ground> all`, `height <h> all`).
func _fill() -> void:
	if tool in [&"ground", &"height"]:
		say_verb(&"height" if tool == &"height" else &"paint", [_value(), "all"])


# Side `side` stands round `cell`: one event on the sides, titled Anchor, valued by the faction.
func _anchor(cell: Vector2i) -> void:
	say_verb(&"anchor", [str(side + 1), _cw(cell)])


func _ring() -> void:
	say_verb(&"anchor", [WorldOps.RING])


# --- Verbs (WorldOps): every paint control says one

func ops_for(o: Object, h: ForgeLog) -> Ops:
	return WorldOps.new(o, h)


func ops() -> WorldOps:
	return ops_for(item, history)


# The name box says the name verb; typing a key at a time folds into one event (ForgeLog.fold_last).
func set_item_name(t: String) -> void:
	if item == null or t == item_name():
		return
	if history == null:
		(item as ArenaSetup).name = t
		return
	if ops().run(&"name", Array(t.split(" ", false))).ok and not history.events.is_empty():
		history.fold_last()
	if form:
		form.snapshot()


func say_verb(verb: StringName, words: Array) -> Dictionary:
	return verb_done(ops().run(verb, words))


# The Words box: a line said (verbs, as god map takes them); what it refused stays in the box's note with the nearest words.
func say_words(text: String) -> Dictionary:
	var o := ops()
	var r := o.say(text)
	if not r.events.is_empty():
		verb_done({ok = true, events = r.events})
	_words_note = WordsBox.note_of(o)
	if _words_label:
		_words_label.text = _words_note
		_words_label.visible = _words_note != ""
	return r


func _via(verb: StringName, value: Variant) -> Dictionary:
	return verb_done(ops().run_value(verb, value))


# A verb's event made: the painter, the forms and the preview as the map is now.
func verb_done(r: Dictionary) -> Dictionary:
	_paint_view()
	if r.get("ok", false) and not r.events.is_empty():
		_recorded()
	return r


func _recorded() -> void:
	if form:
		form.snapshot()  # (the form's copy of the map is the verb's now)
	placed()
	_autosave_soon()
	_redraw()


func _event_title() -> String:
	return item_name() if item_name() != "" else "Map"


# What the brush lays, in a word: the ground's name, "Clear", "Height 3" or "Noise".
func _brush_word() -> String:
	if tool == &"height":
		return "Noise" if level < 0 else "Height %d" % level
	return brush.name if brush else "Clear"


# --- The map

# Arena.plan() of `s` as a battle of its seed gets it (the preview's seed when it has none).
func plan_of(s: ArenaSetup) -> Dictionary:
	_rng.seed = s.seed if s.seed else PREVIEW_SEED
	return Arena.plan(s, _rng)


func forge_id() -> StringName:
	return super() if shell and shell.forge != &"" else &"worldforge"


func check() -> Array:
	var out := super()
	var s: ArenaSetup = item
	if s.sides.size() < 2:
		out.append(ContentCheck.Problem.new("sides", "two sides"))
	elif s.sides.any(func(x: ArenaSide) -> bool: return x.faction == null):
		out.append(ContentCheck.Problem.new("sides", "no faction"))
	if side_in_water(s):
		out.append(ContentCheck.Problem.new("sides", "side in water", "warn"))  # (a painted height may put one there: a warning, the battle still plays)
	return out


# Whether a side starts on a tile the flood covers (Arena.plan(): a side stands on dry ground unless a painted height says otherwise).
func side_in_water(s: ArenaSetup) -> bool:
	var p := plan_of(s)
	return p.anchors.any(func(a: Vector2i) -> bool: return p.depths.get(a, 0) > 0)


# The whole map as a battle draws its ground (a view-only RowsView: the composer, the plan's wash, each side's anchor; wt5-powerlook,
# was a pixel a tile). Made again each redraw (the preview box is emptied): its tiles come from the shared atlas, composed once.
func draw_preview(box: VBoxContainer) -> void:
	var s: ArenaSetup = item
	var mini := RowsView.new(s.ground if s.ground else _bare, true)
	mini.name = &"Map"
	mini.cell_min = PREVIEW_CELL.x
	mini.cell_max = PREVIEW_CELL.y
	mini.under = Arena.GRASS
	_plan = plan_of(s)
	mini.shade = _shade
	mini.span = s.size
	mini.marks = painter.marks if painter else {}
	mini.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(mini)
	mini.refit()
	for side: ArenaSide in s.sides:
		var l := Form.label(side.label(), &"")
		l.add_theme_color_override(&"font_color", side.faction.primary if side.faction else Ui.MUTED)
		box.add_child(l)


# The ground as a picture, a pixel a tile: grass shaded by height, water by depth, each side's anchor a square in its colour.
func map_image(s: ArenaSetup) -> Image:
	var p := plan_of(s)
	var t := ArenaTuning.current()
	var img := Image.create(maxi(s.size.x, 1), maxi(s.size.y, 1), false, Image.FORMAT_RGB8)
	var low := Color("#2f4a2c")
	var high := Color("#8fae6a")
	var water := Color("#3a6ea8")
	for c: Vector2i in p.heights:
		var col := low.lerp(high, float(p.heights[c]) / maxf(t.max_height, 1.0))
		if s.ground and s.ground.key.has(_ground_char(s.ground, c)):
			col = col.lerp(tone(s.ground.key[_ground_char(s.ground, c)]), 0.7)
		if c in p.depths:
			col = col.lerp(water, 0.55 + 0.45 * float(p.depths[c]) / maxf(t.max_depth, 1.0))
		img.set_pixelv(c, col)
	for i in p.anchors.size():
		var side: ArenaSide = s.sides[i]
		var col: Color = side.faction.primary if side.faction else Ui.MUTED
		for dx in range(-1, 2):
			for dy in range(-1, 2):
				var c: Vector2i = p.anchors[i] + Vector2i(dx, dy)
				if Rect2i(Vector2i.ZERO, s.size).has_point(c):
					img.set_pixelv(c, col)
	return img


# The character of ground `l` has at map cell `c` (a space where none).
static func _ground_char(l: Locale, c: Vector2i) -> String:
	var at := c - l.area.position
	if at.x < 0 or at.y < 0 or at.y >= l.rows.size() or at.x >= l.rows[at.y].length():
		return " "
	return l.rows[at.y][at.x]


# A ground's average colour (the preview's tint of it).
static func tone(t: Terrain) -> Color:
	if not _tones.has(t.name):
		var img: Image = RowsView.look_of(t).get_image().duplicate()
		if img.is_compressed():
			img.decompress()
		img.resize(1, 1, Image.INTERPOLATE_LANCZOS)
		_tones[t.name] = img.get_pixel(0, 0)
	return _tones[t.name]


# Save: the player's own arena, in the Content store (user://content/arenas) like every other kind. An older copy of the same id in user://arenas
# (where this tab wrote before) is removed once the new one is written, so a map is listed once.
func save_draft() -> String:
	var id := (item as ArenaSetup).id()
	var p := Builder.write(item, Content.user_dir(&"arena"), id)
	if p != "":
		Content.drop_legacy(&"arena", id)
		Content.refresh()
	return p


func add_to_project() -> String:
	return Builder.write(item, res_root + "Arenas", (item as ArenaSetup).id())


func try_it() -> void:
	play((item as ArenaSetup).copy())
