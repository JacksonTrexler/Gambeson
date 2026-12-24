class_name StartButton
extends Button

# Start from: a button that holds what a builder started from and opens the kit's Picker over the choices (Builder.open_starts()). It answers the
# OptionButton calls the builders and tests make (item_count, get_item_text, select, item_selected).

signal item_selected(index: int)
var items := PackedStringArray()
var selected := -1
var item_count: int:
	get:
		return items.size()



func _init() -> void:
	clip_text = true
	alignment = HORIZONTAL_ALIGNMENT_LEFT



func clear() -> void:
	items.clear()
	selected = -1
	text = ""



func add_item(t: String) -> void:
	items.append(t)
	if selected < 0:
		select(0)



func get_item_text(i: int) -> String:
	return items[i]



func select(i: int) -> void:
	selected = i
	text = items[i] if i >= 0 and i < items.size() else ""



func show_popup() -> void:
	pressed.emit()
