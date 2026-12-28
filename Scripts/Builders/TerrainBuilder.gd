class_name TerrainBuilder
extends Builder

# Worldforge's Tile tab (R5; docs/plans/w95-worldforge-tiles.md): a kind of ground, from blank or from any Terrain there is. The Terrain form is
# the game's own (every export of Terrain.gd in its groups: what it costs to enter, its tags, its effects, trap and layer), the Look card is a
# PixelCanvas on its 32x32 art, and the preview is the tile on a 3x3 swatch, among a neighbour and beside itself (an edge that doesn't join shows).
# The strokes and the form's edits are one history (a TileDraft takes `pixels` as a field). Save keeps a draft; Add to game writes Terrain/<id>.tres
# and Tiles/<id>.png in a run from the source, and publishes to user://content/terrain (the look drawn in the file) in a built game. Try it lays
# a patch of it in a small arena (SetPieces.trying) and plays there. How-to: docs/help/worldforge.md.
# Verbs (TileOps, docs/plans/tileparts.md 2.2): the Words box, the Parts card's chips and pickers, the name box and the Enter/Exit rows say
# TileOps' verbs, the same lines `god tile` says, so a tile made either way is the same tile with the same recipe. The canvas's strokes and
# the form's other rows (trap, layer, concealment, the lists) still write through the history as fields.

const TAB_NAME := "Tile"  # (ForgeShell.tab_name)
const NEIGHBOUR := "res://Terrain/grass.tres"  # what the swatch shows around the tile at first
const ID_SHAPE := "^[a-z][a-z0-9_]*$"  # tile.py: the id is a file name
const ZOOM := 4  # the canvas's zoom (a tile is 32 px: 128 on screen, leaving the preview room beside it)
const RECIPE := "recipe:"  # a Start from entry's path that is words to say (TileWords.recipes), not a file
const PATCH := 3  # tiles a side of the patch Try it lays

static var res_root := "res://"  # where "res://" paths are written (a test points it at a folder of its own: never a shipped tile)

var canvas: PixelCanvas
var neighbour: Terrain = load(NEIGHBOUR)
var _came_from := ""  # the id of the tile it was copied from: it may keep that id only if it is that tile
var _words_note := ""  # what the Words box last refused, with the nearest words
var _words_label: Label
var target := ""  # "": the canvas draws the tile's look; else the id of a drawn part in it, whose pixels its strokes write (`px`)
var _shown := ""  # what the canvas holds now (target's value when it was loaded)


func _init() -> void:
	canvas = PixelCanvas.new()
	canvas.history_keys = false  # the builder's history (Ctrl+Z) holds the strokes
	canvas.stroked.connect(_stroked)


func kind() -> String:
	return "terrain"


func title() -> String:
	return "Tile builder"


func starts() -> Array[Catalogue.Entry]:
	var out := Catalogue.of(&"Terrain")
	for path in Content.all(&"terrain"):
		if Content.is_player(path):
			out.append(Catalogue.Entry.new(path.get_file().get_basename().capitalize() + " (yours)", path, func() -> Resource: return Content.load_path(path)))
	for r: String in TileWords.recipes():  # (words to start from: said through the verbs, so the recipe is its history)
		out.append(Catalogue.Entry.new(r + " (recipe)", RECIPE + r, Callable()))
	for f in Catalogue.files(Drafts.drafts() + "/terrains", ".tres"):
		var p := Drafts.drafts() + "/terrains/" + f
		out.append(Catalogue.Entry.new(f.get_basename().capitalize() + " (draft)", p, func() -> Resource: return load(p)))
	return out


# Start from a tile whose recipe has words beside it (god tile's <id>.recipe.json) opens that recipe: its events are the history (the work
# before stays as the autosave's .prev, as New does), so undo walks its words back.
func _start_from(i: int) -> void:
	var path := str(entries[i - 1].path) if i > 0 else ""
	if path.begins_with(RECIPE):
		flush()
		Drafts.retire(kind())
		_start_at = i
		start.select(i)
		if open_recipe(JSON.stringify({kind = "terrain", say = TileWords.recipes()[path.trim_prefix(RECIPE)]})):
			_came_from = ""
			say("Opened a recipe")
		return
	var rp := path.get_basename() + ".recipe.json"
	var text := FileAccess.get_file_as_string(rp) if path != "" and FileAccess.file_exists(rp) else ""
	if text == "" or not ForgeLog.says(text):
		super(i)
		return
	flush()
	Drafts.retire(kind())
	_start_at = i
	start.select(i)
	if open_recipe(text):
		_came_from = path.get_file().get_basename()
		say("Opened its recipe")


func blank() -> Object:
	_came_from = ""
	var t := TileDraft.new()
	t.look = TileDraft.flat(Color("#8a8f7a"))
	return t


func adopt(o: Object) -> Object:
	var t := TileDraft.of(o)
	_came_from = Catalogue.id_of(t.name)
	return t


func defaults() -> Object:
	var came := _came_from
	var t := blank()
	_came_from = came
	return t


func resume_item(o: Resource) -> Object:
	return o if o is TileDraft else adopt(o)


func forge_id() -> StringName:
	return super() if shell and shell.forge != &"" else &"worldforge"


const OPS := {&"enter": &"cost", &"exit": &"exit"}  # rows a verb owns (TileOps): their edits are the verb's


func form_options() -> Dictionary:
	return {skip = [&"look", &"name", &"art"], open = [""], ops = OPS, via = _via}  # its look is the Look card, its art the Parts card, its name the top bar's


# --- Verbs

func ops_for(o: Object, h: ForgeLog) -> Ops:
	return TileOps.new(o, h)


func ops() -> TileOps:
	return ops_for(item, history)


# The name box says the name verb; typing a key at a time folds into one event (ForgeLog.fold_last).
func set_item_name(t: String) -> void:
	if item == null or t == item_name():
		return
	if history == null:
		item.name = t
		return
	if ops().run(&"name", Array(t.split(" ", false))).ok and not history.events.is_empty():
		history.fold_last()
	if form:
		form.snapshot()


# Says a verb from a control (a chip, a picker, a row a verb owns): its one event, then the forms, canvas and preview as the tile is now.
func say_verb(verb: StringName, words: Array) -> Dictionary:
	return verb_done(ops().run(verb, words))


func _via(verb: StringName, value: Variant) -> Dictionary:
	return verb_done(ops().run_value(verb, value))


func verb_done(r: Dictionary) -> Dictionary:
	if r.ok and not r.events.is_empty():
		if form:
			form.snapshot()
		_load_canvas()
		_changed(StringName(r.events[0].p.get_slice("/", 0)))
		_make_form.call_deferred()
	return r


# The Words box: a line said (words or verbs, as god tile takes them); what it refused stays in the box's note with the nearest words.
func say_words(text: String) -> Dictionary:
	var o := ops()
	var r := o.say(text)
	if not r.events.is_empty():
		verb_done({ok = true, events = r.events})
	_words_note = "  ".join(PackedStringArray(o.refused.map(func(x: Dictionary) -> String:
		return "%s? %s" % [x.line, " ".join(x.near)])))
	if _words_label:
		_words_label.text = _words_note
		_words_label.visible = _words_note != ""
	return r


func present() -> void:
	super()
	project_button.visible = true  # a source run writes the game's folders, a built game publishes to the player's


func _use(h: ForgeLog) -> void:
	super(h)
	if canvas:
		canvas.history = history


func show_item(o: Object) -> void:
	super(o)
	_load_canvas()


# The canvas on the tile's art as it is now (a new one when the size changed), its strokes into the builder's history.
func _load_canvas() -> void:
	var t: TileDraft = item
	var part := target_part()
	if part:
		_load_part(part)
		return
	target = ""
	var img := t.image()
	if canvas.image == null or canvas.image.get_size() != img.get_size() or _shown != "":
		canvas.setup(img, t.tags)
	else:
		canvas.pixels = t.pixels
	_shown = ""
	canvas.set_zoom(ZOOM)
	canvas.history = history


# The drawn part of the look the canvas is aimed at, or null (the look).
func target_part() -> TilePart:
	var t: Terrain = item
	for p in (t.art.parts if t and t.art else []):
		if p and p.kind == &"drawn" and String(p.id) == target and not p.slots.is_empty():
			return p
	return null


# Aims the canvas at a drawn part ("" the look): what its strokes write.
func set_target(id: String) -> void:
	target = id
	_load_canvas()
	form.snapshot()
	_make_form.call_deferred()


# The part's pixels as the canvas shows them: each px of alpha 128 or more in its tone of the first slot's ramp (as TileCompose.canvas reads it), the palette those tones.
func _load_part(p: TilePart) -> void:
	var ramp := TileCompose.ramp(p, p.slots.keys()[0], (item as Terrain).art)
	var tones: Array[Color] = []
	for c: Array in ramp:
		tones.append(Color8(c[0], c[1], c[2]))
	var T := TileCompose.TILE
	var img := Image.create_empty(T, T, false, Image.FORMAT_RGBA8)
	var d := p.canvas_bytes()
	for i in d.size() / 4:
		if d[i * 4 + 3] >= 128:
			var tone: int = (d[i * 4] * 299 + d[i * 4 + 1] * 587 + d[i * 4 + 2] * 114) * ramp.size() / 256000
			img.set_pixel(i % T, i / T, tones[clampi(tone, 0, tones.size() - 1)])
	if _shown != String(p.id):
		canvas.setup(img, [])
		canvas.palette = [PixelCanvas.CLEAR] as Array[Color]
		canvas.palette.append_array(tones)
		canvas.color = tones[tones.size() - 1]
		canvas.swatches.refresh()
	else:
		canvas.pixels = Marshalls.raw_to_base64(img.get_data())
	_shown = String(p.id)
	canvas.set_zoom(ZOOM)
	canvas.history = ForgeLog.new()  # (the stroke is read off it, then said as a line: the builder's history holds the line)


# A stroke on a part's canvas, said as the line an agent would say: `px <part> <tone|clear> x,y ...` for the cells it changed.
func _part_stroke() -> void:
	var e: Dictionary = canvas.history.events.back()
	var b := Marshalls.base64_to_raw(e.b)
	var a := Marshalls.base64_to_raw(e.a)
	var p := target_part()
	var T := TileCompose.TILE
	var cells: Array = []
	var tone := "clear"
	for i in a.size() / 4:
		if a.slice(i * 4, i * 4 + 4) != b.slice(i * 4, i * 4 + 4):
			cells.append("%d,%d" % [i % T, i / T])
			if a[i * 4 + 3] >= 128:
				tone = str(canvas.palette.find(Color8(a[i * 4], a[i * 4 + 1], a[i * 4 + 2])) - 1)
	if p == null or cells.is_empty():
		_load_canvas()
		return
	if tone == "clear" and cells.size() == T * T:  # (nothing is left: the wipe)
		cells = []
	say_verb(&"px", [String(p.id), tone] + cells)
	_load_canvas()


func extend_form(f: Form) -> void:
	_parts_card(f)
	var card := Form.section(f, "Look")
	f.move_child(card.get_parent().get_parent(), 2)
	if canvas.get_parent():
		canvas.get_parent().remove_child(canvas)
	var t: Terrain = item
	var drawn := (t.art.parts if t.art else []).filter(func(p: TilePart) -> bool: return p and p.kind == &"drawn" and not p.slots.is_empty())
	if not drawn.is_empty():  # (a drawn part to write on: the canvas draws it, or the look)
		var entries: Array[Dictionary] = [{label = "Look", on = target_part() == null, pick = set_target.bind("")}]
		for p: TilePart in drawn:
			entries.append({label = p.name, on = String(p.id) == target, pick = set_target.bind(String(p.id))})
		Form.chips(card, "Draws", entries)
	card.add_child(canvas)


# The Words box and the Parts card (first in the form): each control says a verb.
func _parts_card(f: Form) -> void:
	var o := ops()
	var t: Terrain = item
	var words := Form.section(f, "Words")
	f.move_child(words.get_parent().get_parent(), 0)
	var row := HBoxContainer.new()
	row.name = "Words"
	var box := LineEdit.new()
	box.name = "Say"
	box.placeholder_text = "green wet glowy"
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.text_submitted.connect(func(text: String) -> void:
		if say_words(text).ok:
			box.text = "")
	row.add_child(box)
	var go := Button.new()
	go.name = "Go"
	go.text = "Say"
	go.pressed.connect(func() -> void: box.text_submitted.emit(box.text))
	row.add_child(go)
	words.add_child(row)
	_words_label = Form.label(_words_note, &"Muted")
	_words_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_words_label.visible = _words_note != ""
	words.add_child(_words_label)
	var parts := Form.section(f, "Parts")
	f.move_child(parts.get_parent().get_parent(), 1)
	var lk := t.art
	var ground := lk.ground() if lk else null
	var on_parts := (lk.parts if lk else []).map(func(p: TilePart) -> String: return String(p.id) if p else "")
	var glow := 0
	for p in (lk.parts if lk else []):
		if p and p.kind == &"glow":
			glow = p.glow_level
			on_parts.append("glow")  # (any level: the chip says glow 1)
	_cards(parts, lk)
	_verb_chips(parts, "Ground", o, &"ground", func(w: String) -> bool: return ground != null and String(ground.id) == w)
	_verb_chips(parts, "Colour", o, &"tint", func(w: String) -> bool: return lk != null and lk.ramps.get(&"ground", &"") == TileWords.ramp(w))
	_toggle_chips(parts, "Parts", o, &"part", &"unpart", func(w: String) -> bool: return w in on_parts)
	_verb_chips(parts, "Glow", o, &"glow", func(w: String) -> bool: return int(w) == glow)
	_verb_chips(parts, "Edge", o, &"edge", func(w: String) -> bool: return lk != null and lk.edge != null and String(lk.edge.id) == "edge_" + w)
	_toggle_chips(parts, "Tags", o, &"tag", &"untag", func(w: String) -> bool: return StringName(w) in t.tags)
	_picker(parts, "On step", o, &"on_step")
	_picker(parts, "On turn end", o, &"on_turn_end")


# The look's parts as cards: a thumbnail (the ground with just that part on it), its name and, but for the ground (swapped by the Ground chips), a
# remove button that says `unpart`. A card is a view of the look; every change is a verb, so a card press is the line `god tile` says.
func _cards(into: Control, lk: TileLook) -> void:
	if lk == null or lk.ground() == null:
		return
	var flow := HFlowContainer.new()
	flow.name = "Cards"
	flow.add_theme_constant_override(&"h_separation", 4)
	flow.add_theme_constant_override(&"v_separation", 4)
	for p in lk.parts:
		if p == null:
			continue
		var card := PanelContainer.new()
		card.name = "Card " + String(p.id).validate_node_name()
		var col := VBoxContainer.new()
		col.add_theme_constant_override(&"separation", 2)
		card.add_child(col)
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 3)
		col.add_child(row)
		var pic := TextureRect.new()
		pic.name = "Thumb"
		pic.texture = TileField.thumb(lk, p)
		pic.custom_minimum_size = Vector2(36, 36)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_SCALE
		pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		row.add_child(pic)
		row.add_child(Form.label(p.name, &"Muted"))
		if p.kind != &"ground":
			var x := Button.new()
			x.name = "Remove"
			x.text = "x"
			x.pressed.connect(say_verb.bind(&"unpart", [String(p.id)]))
			row.add_child(x)
		_tune_rows(col, p)
		flow.add_child(card)
	into.add_child(flow)


# A part's sliders (TileOps.TUNE: those its kind takes) as pad-steppable SpinBoxes; a change says `part <id> <setting> <value>`, the line an
# agent says. Offset is two (x, y), said together.
func _tune_rows(into: Control, p: TilePart) -> void:
	var id := String(p.id)
	var grid := GridContainer.new()
	grid.name = "Tune"
	grid.columns = 2
	grid.add_theme_constant_override(&"h_separation", 3)
	grid.add_theme_constant_override(&"v_separation", 1)
	for setting: String in TileOps.TUNE:
		var tn: Array = TileOps.TUNE[setting]
		if p.kind not in tn[1]:
			continue
		grid.add_child(Form.label(setting.capitalize(), &"Muted"))
		if setting == "offset":
			var xy := HBoxContainer.new()
			xy.name = "Offset"
			var sx := SpinBox.new()
			var sy := SpinBox.new()
			for sb: SpinBox in [sx, sy]:
				sb.min_value = tn[2]
				sb.max_value = tn[3]
				xy.add_child(sb)
			sx.name = "X"
			sy.name = "Y"
			sx.set_value_no_signal(p.offset.x)
			sy.set_value_no_signal(p.offset.y)
			var say := func(_v: float) -> void: say_verb(&"part", [id, "offset", "%d,%d" % [int(sx.value), int(sy.value)]])
			sx.value_changed.connect(say)
			sy.value_changed.connect(say)
			grid.add_child(xy)
			continue
		var sb := SpinBox.new()
		sb.name = setting.capitalize()
		sb.min_value = tn[2]
		sb.max_value = tn[3]
		sb.set_value_no_signal(roundi(p.alpha * 100.0) if setting == "alpha" else p.get(tn[0]))
		sb.value_changed.connect(func(v: float) -> void: say_verb(&"part", [id, setting, str(int(v))]))
		grid.add_child(sb)
	if grid.get_child_count() > 0:
		into.add_child(grid)
	else:
		grid.free()


func _verb_chips(into: Control, title: String, o: TileOps, verb: StringName, on: Callable) -> void:
	var entries: Array[Dictionary] = []
	for w in o.words_for(verb, 0):
		var e := {label = o.shown(verb, w), on = on.call(w), pick = say_verb.bind(verb, [w])}
		if verb == &"tint":  # (a ramp chip: its tones beside the word)
			e.icon = TileField.swatch(TileWords.ramp(w))
		entries.append(e)
	Form.chips(into, title, entries)


# Chips that say `verb` when off and `undo` when on (a part, a tag).
func _toggle_chips(into: Control, title: String, o: TileOps, verb: StringName, undo: StringName, on: Callable) -> void:
	var entries: Array[Dictionary] = []
	for w in o.words_for(verb, 0):
		var is_on: bool = on.call(w)
		entries.append({label = o.shown(verb, w), on = is_on, pick = say_verb.bind(undo if is_on else verb, [w])})
	Form.chips(into, title, entries)


# An effect picker: the effects there are by name; picking one says verb with its id (the Effects list rows still take one away).
func _picker(into: Control, title: String, o: TileOps, verb: StringName) -> void:
	var row := HBoxContainer.new()
	row.name = title
	row.add_theme_constant_override(&"separation", 3)
	var l := Form.label(title, &"Muted")
	l.custom_minimum_size.x = 58
	l.clip_text = true
	row.add_child(l)
	var pick := OptionButton.new()
	pick.name = "Pick"
	pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pick.add_item("Add", 0)
	var ids := o.words_for(verb, 0)
	for i in ids.size():
		pick.add_item(o.shown(verb, ids[i]), i + 1)
		pick.set_item_metadata(i + 1, ids[i])
	pick.item_selected.connect(func(i: int) -> void:
		if i > 0:
			say_verb(verb, [pick.get_item_metadata(i)]))
	row.add_child(pick)
	into.add_child(row)


func _after_history() -> void:
	_load_canvas()
	super()


# A stroke was recorded (by the canvas, into the history): the tile's art follows it.
func _stroked() -> void:
	if _shown != "":
		_part_stroke()
		return
	(item as TileDraft).pixels = canvas.pixels
	form.snapshot()  # (the form's copy of the look is the stroke's now: a later name edit must not note it again)
	_changed(&"pixels")


func check_kind() -> String:
	return "terrain"


func check() -> Array:
	var out := super()
	var id := Catalogue.id_of(item_name())
	if item_name().strip_edges() == "":
		out.append(ContentCheck.Problem.new("name", "no name"))
	elif not RegEx.create_from_string(ID_SHAPE).search(id):
		out.append(ContentCheck.Problem.new("name", "bad id"))
	elif id != _came_from and (ResourceLoader.exists("res://Terrain/%s.tres" % id) or FileAccess.file_exists("%s/%s.tres" % [Content.user_dir(&"terrain"), id])):
		out.append(ContentCheck.Problem.new("name", "name taken"))
	var img := (item as TileDraft).image()
	if img == null or img.is_invisible():
		out.append(ContentCheck.Problem.new("look", "no look"))
	return out


func draw_preview(box: VBoxContainer) -> void:
	var t: TileDraft = item
	var row := HFlowContainer.new()
	row.add_theme_constant_override(&"h_separation", 6)
	row.add_child(TileSwatch.new(t.look, RowsView.look_of(neighbour) if neighbour else null, false))
	row.add_child(TileSwatch.new(t.look, null, true))
	box.add_child(row)
	var pick := HFlowContainer.new()
	pick.add_theme_constant_override(&"h_separation", 3)
	pick.add_child(Form.label("Beside", &"Muted"))
	pick.add_child(_neighbour_field())
	box.add_child(pick)
	var views := HFlowContainer.new()
	views.name = "Views"
	views.add_theme_constant_override(&"h_separation", 6)
	views.add_theme_constant_override(&"v_separation", 4)
	for v: StringName in [TileField.FIELD, TileField.ISLAND, TileField.INLET, TileField.ONE]:
		views.add_child(TileField.new(v, t, neighbour))
	box.add_child(views)


func _neighbour_field() -> Fields.Field:
	var held := [neighbour]
	return Fields.make(func() -> Variant: return held[0], func(v: Variant) -> void:
		if v != null:
			held[0] = v
			neighbour = v
			_changed(&"neighbour"), {type = TYPE_OBJECT, hint = PROPERTY_HINT_RESOURCE_TYPE, hint_string = "Terrain"})


# --- Saving

func save_draft() -> String:
	return Builder.write((item as TileDraft).made(), Drafts.drafts() + "/terrains", Catalogue.id_of(item_name()))


# The tile published as the player's own: its look drawn into the file (a player's file can't name art beside it), its art also at the player's icon path.
func publish() -> String:
	if not problems().is_empty():
		return ""
	var id := Catalogue.id_of(item_name())
	var t := _identified(id)
	var path := Builder.write(t, Content.user_dir(&"terrain"), id)
	if path != "":
		var icon := Content.icon_path(&"terrain", id, true)
		DirAccess.make_dir_recursive_absolute(icon.get_base_dir())
		(item as TileDraft).image().save_png(icon)
		Content.refresh()
		Catalogue.refresh()
	return path


# The plain Terrain for the file `id`: the thing itself when it is the one it came from or published (its hidden id kept), a new thing (a new id) when renamed.
func _identified(id: String) -> Terrain:
	if id != _came_from:
		item.remove_meta(&"gid")
	Content.gid(item)
	_came_from = id  # (published, it is that tile now: publishing again is an edit of it, not a name taken)
	return (item as TileDraft).made()


# In a source run the game's own: Tiles/<id>.png, and Terrain/<id>.tres naming it (as tile.py writes it); else the player's (publish()).
func add_to_project() -> String:
	if not Catalogue.source_run() and res_root == "res://":
		return publish()
	if not problems().is_empty():
		return ""
	var id := Catalogue.id_of(item_name())
	var art := "%sTiles/%s.png" % [res_root, id]
	DirAccess.make_dir_recursive_absolute(art.get_base_dir())
	if (item as TileDraft).image().save_png(art) != OK:
		return ""
	var t := _identified(id)
	t.look = null
	var path := Builder.write(t, res_root + "Terrain", id)
	if path == "":
		return ""
	var text := FileAccess.get_file_as_string(path)
	var head := text.find("\n")
	text = text.insert(head, "\n[ext_resource type=\"Texture2D\" path=\"res://Tiles/%s.png\" id=\"look_1\"]" % id)
	text = text.replace("[resource]\n", "[resource]\nlook = ExtResource(\"look_1\")\n")
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()
	if history:
		Drafts.write_sidecars(path, kind(), item, history)  # (its recipe beside it: add_now skips a path that names two files)
	return path + " and " + art


# A patch of it (PATCH by PATCH) laid in a small arena, the two sides in it.
func try_it() -> void:
	var l := Locale.new()
	l.name = item_name()
	l.rows = _patch_rows()
	l.key = {"#": (item as TileDraft).made()} as Dictionary[String, Terrain]
	var piece := SetPiece.new()
	piece.locale = l
	SetPieceBuilder.try_piece(self, piece)


func _patch_rows() -> PackedStringArray:
	var rows := PackedStringArray()
	for i in PATCH:
		rows.append("#".repeat(PATCH))
	return rows
