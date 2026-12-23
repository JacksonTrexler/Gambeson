class_name Library
extends WalkHall

# The Library (the user, 2026-12-22: "2 to unlock library in home area ... its new kind of like gamut's tower"): a hall you walk, as Gamut's
# Tower is, through the door in Home (Home.gd), which its way out comes back to. Open for now (LibraryTuning.locked off: "library will be locked
# later but leave it open for now"); locked, it is sealed until LibraryTuning.cost
# Libranium - a rare drop for winning the Librarium - are spent on its gate (Builds.unlock(), kept in the save). Open, its lectern
# opens the build desk (LibraryDesk): plan a build on the skills screen, save it, load it onto a party member. All of it is
# seen through the dust (Scenes/UI/dust.gdshader: the standard skill UI, colour-shifted and dimmed to look older).
# Arrow keys or WASD walk a tile at a time, a click walks to a tile, a pad's d-pad or stick steps (move()).

const SCENE := "res://Scenes/library.tscn"
const HALF := Vector2i(6, 4)  # the hall: floor within this many tiles of the centre across and down, a wall round it
const LECTERN := Vector2i(0, -3)  # the build desk, behind the gate while the Library is sealed
const OUT := Vector2i(0, 4)  # the way back, to Home
const FLOOR := Color(0.78, 0.66, 0.5)  # the hall's stone, a warm brown
const SHUT := Color(0.55, 0.5, 0.45)


var dust: ColorRect  # over everything


# --- The hall

func reach() -> Vector2i:
	return HALF


func _start() -> void:
	map.modulate = FLOOR
	place(Vector2i(0, HALF.y - 1))


func _closed() -> void:
	Save.save()


# Whether c holds the lectern or the way out (stepping onto it does something).
func feature(c: Vector2i) -> bool:
	return c == LECTERN or c == OUT


# --- Walking

# What stepping onto the walker's tile does: the lectern opens the gate (sealed) or the desk, the way out leaves.
func _arrive() -> void:
	if cell == LECTERN:
		_path.clear()
		open_desk() if Builds.unlocked() else open_gate()
	elif cell == OUT:
		_path.clear()
		leave()


func leave() -> void:
	if travels:
		Save.save()
		Home.come_back_from(Home.DOOR)
		get_tree().change_scene_to_file(Home.SCENE)
	else:
		place(OUT + Vector2i(0, -1))


# --- Input

# --- The gate and the desk

# The sealed gate: the Libranium held against what it costs, and the one button that spends it.
func open_gate() -> void:
	close_menu()
	var cost := LibraryTuning.current().cost
	var have := Builds.libranium()
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	centre.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override(&"separation", 4)
	panel.add_child(col)
	var head := Label.new()
	head.text = "Library"
	head.theme_type_variation = &"Title"
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(head)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var pic := TextureRect.new()
	pic.texture = (load(Builds.LIBRANIUM) as Item).icon()
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.custom_minimum_size = Vector2(24, 24)
	pic.tooltip_text = "Libranium"
	row.add_child(pic)
	var count := Label.new()
	count.name = "Count"
	count.text = "%d / %d" % [have, cost]
	count.add_theme_color_override(&"font_color", Ui.GOLD if have >= cost else Color(1, 1, 1, 0.55))
	row.add_child(count)
	col.add_child(row)
	var btns := HBoxContainer.new()
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	var go := Button.new()
	go.name = "Unlock"
	go.text = "Unlock"
	go.theme_type_variation = &"Primary"
	go.disabled = have < cost
	go.pressed.connect(unlock)
	btns.add_child(go)
	var no := Button.new()
	no.name = "Back"
	no.text = "Back"
	no.pressed.connect(close_menu)
	btns.add_child(no)
	col.add_child(btns)
	menu = centre
	_root.add_child(centre)
	(no if go.disabled else go).grab_focus.call_deferred()


# Spends the Libranium (Builds.unlock()), saves, and opens the desk. False if it falls short.
func unlock() -> bool:
	if not Builds.unlock():
		return false
	Save.save()
	_marks.queue_redraw()
	open_desk()
	return true


func open_desk() -> LibraryDesk:
	close_menu()
	var d := LibraryDesk.new()
	d.closed.connect(close_menu)
	menu = d
	_root.add_child(d)
	return d


# --- Drawing

func _build_ui() -> void:
	super()
	var over := CanvasLayer.new()  # the dust, over the hall and everything on it
	over.layer = 10
	add_child(over)
	dust = ColorRect.new()
	dust.name = "Dust"
	dust.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dust.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = load("res://Scenes/UI/dust.gdshader")
	var t := LibraryTuning.current()
	mat.set_shader_parameter(&"tint", Vector3(t.tint.r, t.tint.g, t.tint.b))
	mat.set_shader_parameter(&"fade", t.fade)
	mat.set_shader_parameter(&"dim", t.dim)
	mat.set_shader_parameter(&"grain", t.grain)
	dust.material = mat
	over.add_child(dust)


func _draw_marks() -> void:
	var font := ThemeDB.fallback_font
	for x in range(-HALF.x, HALF.x + 1):  # shelves along the far wall
		if absi(x) > 1:
			var at := map.map_to_local(Vector2i(x, -HALF.y))
			_marks.draw_rect(Rect2(at - Vector2(13, 14), Vector2(26, 28)), Color(0.28, 0.17, 0.1))
			for k in 3:
				_marks.draw_line(at + Vector2(-12, -8 + k * 9), at + Vector2(12, -8 + k * 9), Color(0.55, 0.38, 0.22), 1.0)
				for j in 4:
					_marks.draw_rect(Rect2(at + Vector2(-11 + j * 6, -13 + k * 9), Vector2(4, 5)), Color.from_hsv(0.02 + 0.07 * ((x * 3 + j + k) % 5), 0.5, 0.55))
	var open := Builds.unlocked()
	var desk := map.map_to_local(LECTERN)
	var col := Ui.GOLD if open else SHUT
	_marks.draw_rect(Rect2(desk - Vector2(11, 9), Vector2(22, 18)), Color(0.3, 0.19, 0.11))
	_marks.draw_rect(Rect2(desk - Vector2(11, 9), Vector2(22, 18)), col, false, 1.0)
	if open:
		_marks.draw_rect(Rect2(desk - Vector2(7, 6), Vector2(14, 8)), Color(0.9, 0.85, 0.7))  # a book open on it
		_marks.draw_line(desk + Vector2(0, -6), desk + Vector2(0, 2), Color(0.4, 0.3, 0.2), 1.0)
	else:  # a padlock
		_marks.draw_rect(Rect2(desk - Vector2(5, 3), Vector2(10, 8)), SHUT)
		_marks.draw_arc(desk + Vector2(0, -3), 4.0, PI, TAU, 12, SHUT, 1.5)
	_label(font, desk + Vector2(0, -13), "Library" if open else "Sealed", col)
	var out := map.map_to_local(OUT)
	_marks.draw_rect(Rect2(out - Vector2(11, 11), Vector2(22, 22)), Color(0.12, 0.11, 0.1, 0.85))
	_label(font, out + Vector2(0, 24), "Out", Ui.GOLD)

