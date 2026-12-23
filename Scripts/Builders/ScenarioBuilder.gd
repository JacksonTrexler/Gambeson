class_name ScenarioBuilder
extends Builder

# The scenario builder (./gscenario): an arena (ArenaSetup, the data Arena.generate() reads) from blank or from a preset - its size,
# seed and flood, the set pieces its ground calls for (a toggle per tag a set piece answers to: SetPieces.known_tags()), and its
# sides, each a faction and who it fields: a count drawn from the unit pool by tags, class units at a level, and units named
# outright (any unit scene, the unit builder's drafts too). The preview is the ground itself, from Arena.plan() (the heights,
# water and each side's anchor a battle of that seed gets), with each side in a line. Save keeps it as the player's own preset
# (user://arenas), Add to game writes Arenas/<id>.tres; both show on the Arena screen. Try it plays it.

const PREVIEW_SEED := 1  # the map shown for an arena whose seed is 0 (a fresh one each battle): one of them

var _rng := RandomNumberGenerator.new()


func kind() -> String:
	return "scenario"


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
	return {only = ["# Map", &"size", &"seed", &"flood_level", "# Sides", &"sides"], open = ["Map", "Sides"]}


func extend_form(f: Form) -> void:
	var ground := Form.section(f, "Ground")
	f.move_child(ground.get_parent().get_parent(), 1)  # under the map
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override(&"h_separation", 3)
	ground.add_child(flow)
	var s: ArenaSetup = item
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


func forge_id() -> StringName:
	return super() if shell and shell.forge != &"" else &"worldforge"


func check() -> Array:
	var out := super()
	var s: ArenaSetup = item
	if s.sides.size() < 2:
		out.append(ContentCheck.Problem.new("sides", "two sides"))
	elif s.sides.any(func(x: ArenaSide) -> bool: return x.faction == null):
		out.append(ContentCheck.Problem.new("sides", "no faction"))
	return out


func draw_preview(box: VBoxContainer) -> void:
	var s: ArenaSetup = item
	var pic := TextureRect.new()
	pic.texture = ImageTexture.create_from_image(map_image(s))
	pic.custom_minimum_size = Vector2(120, 90)
	pic.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	box.add_child(pic)
	for side: ArenaSide in s.sides:
		var l := Form.label(side.label(), &"")
		l.add_theme_color_override(&"font_color", side.faction.primary if side.faction else Ui.MUTED)
		box.add_child(l)


# The ground as a picture, a pixel a tile: grass shaded by height, water by depth, each side's anchor a square in its colour.
func map_image(s: ArenaSetup) -> Image:
	_rng.seed = s.seed if s.seed else PREVIEW_SEED
	var p := Arena.plan(s, _rng)
	var t := ArenaTuning.current()
	var img := Image.create(maxi(s.size.x, 1), maxi(s.size.y, 1), false, Image.FORMAT_RGB8)
	var low := Color("#2f4a2c")
	var high := Color("#8fae6a")
	var water := Color("#3a6ea8")
	for c: Vector2i in p.heights:
		var col := low.lerp(high, float(p.heights[c]) / maxf(t.max_height, 1.0))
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


func save_draft() -> String:
	return Builder.write(item, "user://arenas", (item as ArenaSetup).id())


func add_to_project() -> String:
	return Builder.write(item, "res://Arenas", (item as ArenaSetup).id())


func try_it() -> void:
	play((item as ArenaSetup).copy())
