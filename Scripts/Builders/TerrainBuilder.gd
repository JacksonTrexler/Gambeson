class_name TerrainBuilder
extends Builder

# Worldforge's Tile tab (R5; docs/plans/w95-worldforge-tiles.md): a kind of ground, from blank or from any Terrain there is. The Terrain form is
# the game's own (every export of Terrain.gd in its groups: what it costs to enter, its tags, its effects, trap and layer), the Look card is a
# PixelCanvas on its 32x32 art, and the preview is the tile on a 3x3 swatch, among a neighbour and beside itself (an edge that doesn't join shows).
# The strokes and the form's edits are one history (a TileDraft takes `pixels` as a field). Save keeps a draft; Add to game writes Terrain/<id>.tres
# and Tiles/<id>.png in a run from the source, and publishes to user://content/terrain (the look drawn in the file) in a built game. Try it lays
# a patch of it in a small arena (SetPieces.trying) and plays there. How-to: docs/help/worldforge.md.

const TAB_NAME := "Tile"  # (ForgeShell.tab_name)
const NEIGHBOUR := "res://Terrain/grass.tres"  # what the swatch shows around the tile at first
const ID_SHAPE := "^[a-z][a-z0-9_]*$"  # tile.py: the id is a file name
const ZOOM := 4  # the canvas's zoom (a tile is 32 px: 128 on screen, leaving the preview room beside it)
const PATCH := 3  # tiles a side of the patch Try it lays

static var res_root := "res://"  # where "res://" paths are written (a test points it at a folder of its own: never a shipped tile)

var canvas: PixelCanvas
var neighbour: Terrain = load(NEIGHBOUR)
var _came_from := ""  # the id of the tile it was copied from: it may keep that id only if it is that tile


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
	for f in Catalogue.files(DRAFTS + "/terrains", ".tres"):
		var p := DRAFTS + "/terrains/" + f
		out.append(Catalogue.Entry.new(f.get_basename().capitalize() + " (draft)", p, func() -> Resource: return load(p)))
	return out


func blank() -> Object:
	_came_from = ""
	var t := TileDraft.new()
	t.look = TileDraft.flat(Color("#8a8f7a"))
	return t


func adopt(o: Object) -> Object:
	var t := TileDraft.of(o)
	t.name = t.name.trim_suffix(" ??")  # a person is making it now (CLAUDE.md: ?? marks only an AI's names)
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


func form_options() -> Dictionary:
	return {skip = [&"look", &"name"], open = [""]}  # its look is the Look card, its name the top bar's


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
	var img := t.image()
	if canvas.image == null or canvas.image.get_size() != img.get_size():
		canvas.setup(img, t.tags)
	else:
		canvas.pixels = t.pixels
	canvas.set_zoom(ZOOM)
	canvas.history = history


func extend_form(f: Form) -> void:
	var card := Form.section(f, "Look")
	f.move_child(card.get_parent().get_parent(), 0)
	if canvas.get_parent():
		canvas.get_parent().remove_child(canvas)
	card.add_child(canvas)


func _after_history() -> void:
	_load_canvas()
	super()


# A stroke was recorded (by the canvas, into the history): the tile's art follows it.
func _stroked() -> void:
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


func _neighbour_field() -> Fields.Field:
	var held := [neighbour]
	return Fields.make(func() -> Variant: return held[0], func(v: Variant) -> void:
		if v != null:
			held[0] = v
			neighbour = v
			_changed(&"neighbour"), {type = TYPE_OBJECT, hint = PROPERTY_HINT_RESOURCE_TYPE, hint_string = "Terrain"})


# --- Saving

func save_draft() -> String:
	return Builder.write((item as TileDraft).made(), DRAFTS + "/terrains", Catalogue.id_of(item_name()))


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
