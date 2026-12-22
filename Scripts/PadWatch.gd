class_name PadWatch
extends Node

# A screen's ear for the pad (a child of the screen, Pad.watch()): it notes each input for the glyphs (Pad.note()), and
# keeps focus where a pad can reach it - a pad has no pointer, so when one (or the arrow keys) moves in a screen that has
# no focus yet it gives the screen's first control the focus (Pad.first_focus()), and while the last input is a pad's it
# does so as the screen opens. `target` says which part of the screen is up now (a Callable returning a Control, or null).

signal changed(on: bool)  # the last input just became a pad's (true), or a key's or the mouse's

var target := Callable()


func _input(e: InputEvent) -> void:
	if Pad.note(e):
		changed.emit(Pad.active)
	if Pad.nav(e) and _lacks():
		if Pad.focus_into(_up()):
			get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if Pad.active and _lacks():
		Pad.focus_into(_up())


func _up() -> Control:
	return target.call() as Control if target.is_valid() else null


# Is a screen up and none of it holding the focus?
func _lacks() -> bool:
	var root := _up()
	if root == null or not root.is_visible_in_tree():
		return false
	var owner := get_viewport().gui_get_focus_owner()
	return owner == null or not root.is_ancestor_of(owner)
