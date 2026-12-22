class_name PadControls
extends Node

# The board played from a pad or the keys (the HUD's child): a tile cursor the d-pad, the left stick or the numpad
# move, that drives the very code the mouse does - hover_cell() as it moves, click() as the confirm button lands -
# so the same order follows from either. Skill slots, units and windows are the HUD's own functions (step_slot(),
# next_unit(), toggle_help()...) behind actions in the input map (project.godot); the mouse taking the view back,
# or the pointer moving, puts the cursor away (cell is NOWHERE) and hover goes to the pointer again.

signal moved(cell: Vector2i)  # the cursor went to a tile: the camera keeps it in view (BattleCamera)

const REACH := 6  # how many tiles a step looks across a gap in the map for the next tile

var hud: HUD
var cell := HUD.NOWHERE  # the cursor's tile; NOWHERE while there is none
var _repeat := Pad.Repeat.new()


func _process(delta: float) -> void:
	if hud and not _held_up():  # a window takes the stick for its own focus
		move(Input.get_vector(&"cursor_left", &"cursor_right", &"cursor_up", &"cursor_down"), delta)


# A window (or a choice panel) is up: the pad's buttons are its own.
func _held_up() -> bool:
	return hud._panel_open() or hud._window() != null


# A pad button or the pointer went by: the first press of a pad shows the cursor (on the selected unit, where it was), the pointer puts it away.
func note(e: InputEvent) -> void:
	if e is InputEventMouseMotion and e.device != InputEvent.DEVICE_ID_EMULATION and e.relative != Vector2.ZERO:
		cell = HUD.NOWHERE
	elif e is InputEventJoypadButton and e.pressed and cell == HUD.NOWHERE:
		show_cursor()


# The cursor, up on the selected unit (the leader, else).
func show_cursor() -> void:
	var u := hud.selected if hud.selected else hud.command.leader
	if u and cell == HUD.NOWHERE:
		point(u.cell)


# A held direction (the stick's vector, as Input.get_vector() gives it) for `delta` seconds: it steps the cursor, and repeats while held.
func move(dir: Vector2, delta: float) -> void:
	var step := _repeat.tick(Pad.step_of(dir), delta)
	if step != Vector2i.ZERO:
		go(step)


# One step: the first one only shows the cursor. A step across a gap lands on the next tile of the map in that direction.
func go(step: Vector2i) -> void:
	if cell == HUD.NOWHERE:
		show_cursor()
		return
	for k in range(1, REACH + 1):
		var c := cell + step * k
		if hud.battle.on_map(c):
			point(c)
			return


# The cursor at c: the hover goes there, as the mouse's does, and the tip follows.
func point(c: Vector2i) -> void:
	cell = c
	hud._mouse = screen_of(c)
	hud.hover_cell(c)
	moved.emit(c)


# The confirm button: what a click on the cursor's tile means (with the cursor out of sight, it just shows it).
func confirm() -> void:
	if _held_up():
		return
	if cell == HUD.NOWHERE:
		show_cursor()
	elif hud.quick_here(cell):
		hud.quick_cast()  # confirm on your own unit with a skill selected: used at the unit's own guess
	else:
		hud.click(cell)


# Back to the selected unit (a new one picked): the cursor goes with it.
func follow_selection() -> void:
	if cell != HUD.NOWHERE and hud.selected:
		point(hud.selected.cell)


# Where tile c is on the screen (the HUD's space), the inverse of HUD._cell_at().
func screen_of(c: Vector2i) -> Vector2:
	var b := hud.battle
	return b.get_viewport().get_canvas_transform() * b.map.to_global(b.map.map_to_local(c))
