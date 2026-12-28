class_name SetPieceBuilder
extends Builder

# Worldforge's Set piece tab (R5; docs/plans/w95-worldforge-tiles.md): a SetPiece from blank or from any there is: the tags that call for it, how many (count), a
# Locale painted from a palette of the game's ground (and the player's own tiles), and ground scattered over `share` of its tiles. Every control says a
# WorldOps verb (docs/plans/tileparts.md 2.2: the tab is a skin; `god piece` says the same lines): a stroke of the brush (or a line, a box, a fill, a
# stamp of another piece) is one event titled by the piece, the ground and the size: "Temple": "Stone", "Large". The preview is the piece as it lays, over grass,
# its scatter sown. Save keeps a draft; Add to game writes SetPieces/<id>.tres in a run from the source and publishes to user://content/setpieces in a
# built game, where SetPieces.all() finds it. Try it lays it in a small arena. How-to: docs/help/worldforge.md.

const TAB_NAME := "Set piece"  # (ForgeShell.tab_name)
const CHARS := WorldOps.CHARS  # the key characters a ground takes, in order (a space leaves the tile as it is)
const START := Vector2i(7, 7)  # a blank piece's tiles across and down
const MIN := WorldOps.PIECE_MIN
const MAX := WorldOps.PIECE_MAX
const TOOLS: Array[Array] = [[&"ground", "Ground"], [&"stamp", "Stamp"]]
const TRIAL_MIN := Vector2i(32, 24)  # the arena Try it plays in, at least
const TRIAL_MAX := Vector2i(48, 36)
const SWATCH := 22.0  # px a ground's button
const LAID_SEED := 3  # the seed the preview sows its scatter with

static var res_root := "res://"  # where "res://" paths are written (a test points it at a folder of its own: never a shipped piece)

var brush: Terrain  # what the brush lays (none: it clears)
var tool := &"ground"  # ground (the brush, by its shape) or stamp
var stamp: SetPiece  # what the stamp lays
var stroke := WorldStroke.new()  # the gesture under way, its shape and brush size
var painter: RowsView
var _words_note := ""  # what the Words box last refused, with the nearest words
var _words_label: Label
var _palettes := {}  # tool -> its palette
var _spins: Array = []  # the size row's across and down
var _came_from := ""  # the id of the piece it was copied from


func kind() -> String:
	return "setpiece"


func title() -> String:
	return "Set piece builder"


func starts() -> Array[Catalogue.Entry]:
	var out: Array[Catalogue.Entry] = []
	for p in SetPieces.current().all():
		if p.locale:
			var e := Catalogue.Entry.new(p.locale.name, p.resource_path if not p.resource_path.contains("::") else "", func() -> Resource: return p)
			e.id = Catalogue.id_of(p.locale.name)
			out.append(e)
	for f in Catalogue.files(Drafts.drafts() + "/setpieces", ".tres"):
		var path := Drafts.drafts() + "/setpieces/" + f
		out.append(Catalogue.Entry.new(f.get_basename().capitalize() + " (draft)", path, func() -> Resource: return load(path)))
	return out


func blank() -> Object:
	_came_from = ""
	var p := SetPiece.new()
	p.locale = _empty(START)
	return p


func _empty(size: Vector2i) -> Locale:
	var l := Locale.new()
	l.rows = PackedStringArray()
	for y in size.y:
		l.rows.append(" ".repeat(size.x))
	return l


func adopt(o: Object) -> Object:
	var p: SetPiece = ForgeLog.deep(o)
	if p.locale == null:
		p.locale = _empty(START)
	var l := p.locale
	if l.rows.is_empty():  # (a bare place is rows that leave the ground as it is)
		l.rows = _empty(Vector2i(maxi(l.area.size.x, MIN.x), maxi(l.area.size.y, MIN.y))).rows
	_came_from = Catalogue.id_of(l.name)
	return p


func defaults() -> Object:
	var came := _came_from
	var p := blank()
	_came_from = came
	return p


func item_name() -> String:
	var p: SetPiece = item
	return p.locale.name if p and p.locale else ""


func forge_id() -> StringName:
	return super() if shell and shell.forge != &"" else &"worldforge"


func form_options() -> Dictionary:
	return {only = ["# Called by", &"tags", &"count", "# Scatter", &"terrain", &"share"], open = ["Called by", "Scatter"],
			labels = {terrain = "Ground"}, ops = {tags = &"tags"}, via = _via,
			title = func(prop: StringName, value: Variant) -> String: return item_name() if prop == &"locale" and item_name() != "" else ""}


func present() -> void:
	super()
	project_button.visible = true  # a source run writes the game's folders, a built game publishes to the player's


func extend_form(f: Form) -> void:
	var box := Form.section(f, "Ground")
	f.move_child(box.get_parent().get_parent(), 0)
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override(&"h_separation", 2)
	flow.add_theme_constant_override(&"v_separation", 2)
	box.add_child(flow)
	var tools := ButtonGroup.new()
	var tool_row := HFlowContainer.new()
	tool_row.add_theme_constant_override(&"h_separation", 2)
	for t in TOOLS:
		var b := chip(t[1], "", tools, t[0] == tool, func() -> void: _use_tool(t[0]))
		b.custom_minimum_size.x = 0.0
		tool_row.add_child(b)
	box.add_child(tool_row)
	box.move_child(tool_row, 0)
	var group := ButtonGroup.new()
	for t in [null] + grounds():
		flow.add_child(swatch(t, group, func() -> void: brush = t, t == brush))
	var shapes := stroke.controls(chip)
	box.add_child(shapes)
	var pieces := ButtonGroup.new()
	var stamps := HFlowContainer.new()
	stamps.add_theme_constant_override(&"h_separation", 2)
	for p in SetPieces.current().all():
		if p.locale and p.locale.name != "":
			var b := chip(p.locale.name, "", pieces, p == stamp, func() -> void: stamp = p)
			b.custom_minimum_size.x = 0.0
			stamps.add_child(b)
	box.add_child(stamps)
	_palettes = {ground = [flow, shapes], stamp = [stamps]}
	_show_palette()
	var size_row := HBoxContainer.new()
	size_row.add_theme_constant_override(&"separation", 3)
	var l: Locale = (item as SetPiece).locale
	var now := l.footprint()
	size_row.add_child(Form.label("Size", &"Muted"))
	var across := Form.spin(size_row, MIN.x, MAX.x, func(v: float) -> void: _resize(Vector2i(int(v), (item as SetPiece).locale.footprint().y)))
	across.set_value_no_signal(now.x)
	_spins = [across]
	size_row.add_child(Form.label("by", &"Muted"))
	var down := Form.spin(size_row, MIN.y, MAX.y, func(v: float) -> void: _resize(Vector2i((item as SetPiece).locale.footprint().x, int(v))))
	down.set_value_no_signal(now.y)
	_spins.append(down)
	box.add_child(size_row)
	painter = RowsView.new(l)
	painter.pressed.connect(_press)
	painter.dragged.connect(_put)
	painter.released.connect(_release)
	painter.hovered.connect(_hover)
	box.add_child(painter)
	_words_label = WordsBox.card(f, 1, "paint stone 0,0-4,0", say_words, _words_note)


# Every ground a brush can lay: the game's, then the player's own.
static func grounds() -> Array[Terrain]:
	var out: Array[Terrain] = []
	for path in Content.all(&"terrain"):
		var t := Content.load_path(path) as Terrain
		if t:
			out.append(t)
	return out


# A ground's button in a palette (null: the one that clears), `pick` called when it is chosen. Shared with the Map tab's palette.
static func swatch(t: Terrain, group: ButtonGroup, pick: Callable, on := false) -> Button:
	var b := Button.new()
	b.toggle_mode = true
	b.button_group = group
	b.custom_minimum_size = Vector2(SWATCH, SWATCH)
	b.tooltip_text = t.name if t else "Clear"
	b.icon = RowsView.look_of(t) if t else null
	b.expand_icon = true
	b.text = "" if t else "x"
	b.set_pressed_no_signal(on)
	b.pressed.connect(pick)
	return b


# A toggle in a palette row (shared with the Map tab).
static func chip(text: String, tip: String, group: ButtonGroup, on: bool, pick: Callable) -> Button:
	var b := Button.new()
	b.toggle_mode = true
	b.button_group = group
	b.text = text
	b.tooltip_text = tip
	b.custom_minimum_size = Vector2(SWATCH, SWATCH)
	b.set_pressed_no_signal(on)
	b.pressed.connect(pick)
	return b


func _use_tool(t: StringName) -> void:
	tool = t
	stroke.hover(item, "", Vector2i(-1, -1), painter)  # (a stamp's ghost goes)
	_show_palette()


func _show_palette() -> void:
	for t in _palettes:
		for c: Control in _palettes[t]:
			c.visible = t == tool


# --- Verbs (WorldOps): every control says one

func ops_for(o: Object, h: ForgeLog) -> Ops:
	return WorldOps.new(o, h)


func ops() -> WorldOps:
	return ops_for(item, history)


# The name box says the name verb; typing a key at a time folds into one event (ForgeLog.fold_last).
func set_item_name(t: String) -> void:
	if item == null or (item as SetPiece).locale == null or t == item_name():
		return
	if history == null:
		(item as SetPiece).locale.name = t
		return
	if ops().run(&"name", Array(t.split(" ", false))).ok and not history.events.is_empty():
		history.fold_last()
	if form:
		form.snapshot()


func say_verb(verb: StringName, words: Array) -> Dictionary:
	return verb_done(ops().run(verb, words))


# The Words box: a line said (verbs, as god piece takes them); what it refused stays in the box's note with the nearest words.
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


# A verb's event made: the forms, the painter and the preview as the piece is now.
func verb_done(r: Dictionary) -> Dictionary:
	if r.get("ok", false) and not r.events.is_empty():
		if form:
			form.snapshot()  # (the form's copy of the piece is the verb's now)
		placed()
		_autosave_soon()
		_redraw()
	if painter:
		painter.locale = (item as SetPiece).locale
		painter.refit()
	if _spins.size() == 2 and is_instance_valid(_spins[0]):  # (a size said elsewhere: a recipe, the words, an undo of the verb)
		var fp := (item as SetPiece).locale.footprint()
		_spins[0].set_value_no_signal(fp.x)
		_spins[1].set_value_no_signal(fp.y)
	return r


# --- Painting: the painter's gestures, each said as a verb

func _press(cell: Vector2i) -> void:
	if tool == &"stamp":
		if stamp:
			say_verb(&"stamp", [WorldOps.piece_id(stamp), "%d,%d" % [cell.x, cell.y]])
		return
	stroke.begin(item, &"ground", WorldOps.word_of(brush), cell, painter, brush)


# The stamp's ghost under the pointer (no button down); gone with the ground tool or when the pointer leaves.
func _hover(cell: Vector2i) -> void:
	stroke.hover(item, WorldOps.piece_id(stamp) if stamp and tool == &"stamp" else "", cell, painter)


func _put(cell: Vector2i) -> void:
	if stroke.active:
		stroke.reach(item, cell, painter, brush)


func _release() -> void:
	if stroke.active:
		verb_done(stroke.finish(item, history, painter))


func _resize(to: Vector2i) -> void:
	to = to.clamp(MIN, MAX)
	if to != (item as SetPiece).locale.footprint():
		say_verb(&"size", [str(to.x), str(to.y)])


# The key character of `t` in `l` (WorldOps.key_for).
static func key_for(l: Locale, t: Terrain) -> String:
	return WorldOps.key_for(l, t)


static func tidy(l: Locale) -> void:
	WorldOps.tidy(l)


static func size_word(size: Vector2i) -> String:
	return WorldOps.size_word(size)


# --- The preview: the piece as it lays

func draw_preview(box: VBoxContainer) -> void:
	var p: SetPiece = item
	var laid := RowsView.new(p.locale, true)
	laid.under = load("res://Terrain/grass.tres")
	laid.scatter = sown(p)
	laid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(laid)
	var tags := HFlowContainer.new()
	for t in p.tags:
		var chip := Form.label(String(t), &"")
		chip.add_theme_color_override(&"font_color", Tags.color(t))
		tags.add_child(chip)
	box.add_child(tags)
	box.add_child(Form.label("%d to %d" % [p.count.x, p.count.y], &"Muted"))


# Where `p`'s scatter would fall over its own tiles (the preview's; the same share a battle sows).
static func sown(p: SetPiece) -> Dictionary:
	var out := {}
	if p.terrain == null or p.share <= 0.0 or p.locale == null:
		return out
	var rng := RandomNumberGenerator.new()
	rng.seed = LAID_SEED
	var g := p.locale.footprint()
	for y in g.y:
		for x in g.x:
			if rng.randf() < p.share:
				out[Vector2i(x, y)] = p.terrain
	return out


# --- Checks

func check() -> Array:
	var out: Array = []
	var p: SetPiece = item
	var id := Catalogue.id_of(item_name())
	if item_name().strip_edges() == "":
		out.append(ContentCheck.Problem.new("name", "no name"))
	elif id != _came_from and (ResourceLoader.exists("res://SetPieces/%s.tres" % id) or FileAccess.file_exists("%s/%s.tres" % [Content.user_dir(&"setpiece"), id])):
		out.append(ContentCheck.Problem.new("name", "name taken"))
	if p.tags.is_empty():
		out.append(ContentCheck.Problem.new("tags", "no tags"))
	else:
		ContentCheck.check_tag_ids(out, p.tags)
	if p.count.x < 0 or p.count.x > p.count.y:
		out.append(ContentCheck.Problem.new("count", "bad count"))
	var laid := p.locale.key.size() > 0
	if p.terrain == null and p.share > 0.0:
		out.append(ContentCheck.Problem.new("terrain", "no ground"))
	elif p.terrain != null and p.share <= 0.0:
		out.append(ContentCheck.Problem.new("share", "never sown", "warn"))
	if not laid and (p.terrain == null or p.share <= 0.0):
		out.append(ContentCheck.Problem.new("tags", "lays nothing"))
	for row in p.locale.rows:
		for ch in row:
			if ch != " " and not p.locale.key.has(ch):
				out.append(ContentCheck.Problem.new("", "unkeyed tile"))
				return out
	return out


# --- Saving

func save_draft() -> String:
	return Builder.write(_made(), Drafts.drafts() + "/setpieces", Catalogue.id_of(item_name()))


# The piece as a file holds it: its place called what the piece is, by the piece's tags when it has none of its own.
func _made() -> SetPiece:
	var p: SetPiece = ForgeLog.deep(item)
	if p.locale.tags.is_empty():
		p.locale.tags = p.tags.duplicate()
	return p


# The piece for the file `id`: the thing itself when it is the one it came from or published (its hidden id kept), a new thing (a new id) when renamed.
func _identified(id: String) -> SetPiece:
	if id != _came_from:
		item.remove_meta(&"gid")
	Content.gid(item)
	_came_from = id  # (published, it is that piece now: publishing again is an edit of it, not a name taken)
	return _made()


func publish() -> String:
	if not problems().is_empty():
		return ""
	var id := Catalogue.id_of(item_name())
	var p := _identified(id)
	var path := Builder.write(p, Content.user_dir(&"setpiece"), id)
	if path != "":
		Content.refresh()
		Catalogue.refresh()
	return path


func add_to_project() -> String:
	if not Catalogue.source_run() and res_root == "res://":
		return publish()
	if not problems().is_empty():
		return ""
	var id := Catalogue.id_of(item_name())
	var path := Builder.write(_identified(id), res_root + "SetPieces", id)
	if path != "":
		Content.refresh()
	return path


# --- Try it

func try_it() -> void:
	try_piece(self, _made())


# Plays a small arena with `piece` laid in it (and no other piece asked for), coming back to `from`'s forge from the battle's menu.
static func try_piece(from: Builder, piece: SetPiece) -> void:
	SetPieces.trying = piece
	var fp := piece.locale.footprint() if piece.locale else Vector2i(3, 3)
	var s := ArenaSetup.new()
	s.name = "Trial"
	s.seed = 7
	s.size = (fp * 3 + Vector2i(8, 8)).clamp(TRIAL_MIN, TRIAL_MAX)
	for i in 2:
		var side := ArenaSide.new()
		side.faction = load("res://Factions/lancin.tres" if i == 0 else "res://Factions/nemes.tres")
		side.count = 2
		side.level = 5
		side.player = i == 0
		s.sides.append(side)
	from.play(s)
