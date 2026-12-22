class_name LibraryBestiary
extends Control

# The Library's bestiary page (Bestiary): a row a foe the player has met, its picture and name and how many it has made out and beaten.
# Opened from the desk (LibraryDesk.show_bestiary()); Back is `closed`.

signal closed


func _ready() -> void:
	name = &"LibraryBestiary"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var col := LibraryDesk.frame(self, "Bestiary")
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 190)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var grid := GridContainer.new()
	grid.name = "Entries"
	grid.columns = 4
	grid.add_theme_constant_override(&"h_separation", 14)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(grid)
	col.add_child(scroll)
	var all := Bestiary.entries()
	if all.is_empty():
		var none := Label.new()
		none.theme_type_variation = &"Muted"
		none.text = "None"
		grid.add_child(none)
	else:
		for h in ["", "", "Seen", "Beaten"]:
			var l := Label.new()
			l.text = h
			l.theme_type_variation = &"Muted"
			grid.add_child(l)
	for i in all.size():
		var e: Dictionary = all[i]
		var look := Bestiary.look(e)
		var pic := LibraryDesk.icon_rect(look.icon, 28.0)
		pic.name = "Pic%d" % i
		grid.add_child(pic)
		var nm := Label.new()
		nm.name = "Name%d" % i
		nm.text = look.name
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(nm)
		for k in [&"seen", &"beaten"]:
			var n := Label.new()
			n.name = "%s%d" % [String(k).capitalize(), i]
			n.text = str(e[k])
			n.custom_minimum_size.x = 48
			if e[k] == 0:
				n.theme_type_variation = &"Muted"
			grid.add_child(n)
	var back := Button.new()
	back.name = "Back"
	back.text = "Back"
	back.pressed.connect(closed.emit)
	col.add_child(back)
	back.grab_focus.call_deferred()


func _unhandled_input(e: InputEvent) -> void:
	if Pad.back(e):
		get_viewport().set_input_as_handled()
		closed.emit()
