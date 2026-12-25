class_name PatternView
extends VBoxContainer

# A targeting pattern's live preview (Scripts/Pattern.gd; docs/plans/w93-pattern.md): a small grid with the caster, the aim cell and
# the cells it covers shaded by level, and a rank I-V picker. Pure: it calls Pattern.levels() with no Battle, so the Skillforge card
# mounts it as is. Click a cell to aim there. reach(rank) -> float says what size -1 reaches at a rank (default: the rank).

signal changed

const CELL := 12  # px a cell
const CASTER := Ui.MOVE
const AIM := Ui.GOLD
const HIT := Ui.FOE
const GRID := Color(0.2, 0.22, 0.27)

var pattern: Pattern:
	set(p):
		pattern = p
		_refresh()
var rank := 1:
	set(r):
		rank = clampi(r, 1, 5)
		_refresh()
var cols := 11
var rows := 11
var caster := Vector2i(2, 5)
var aim := Vector2i(6, 5)
var units: Array[Vector2i] = []  # occupied cells (a chain's hops)
var reach := func(r: int) -> float: return float(r)
var shown: Dictionary[Vector2i, int] = {}  # the last levels drawn

var _grid := Control.new()
var _ranks: Array[Button] = []


func _init() -> void:
	_grid.custom_minimum_size = Vector2(cols * CELL, rows * CELL)
	_grid.draw.connect(_draw_grid)
	_grid.gui_input.connect(_input)
	add_child(_grid)
	var bar := HBoxContainer.new()
	add_child(bar)
	for r in range(1, 6):
		var b := Button.new()
		b.text = Skill.roman(r)
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_ALL
		b.pressed.connect(func() -> void: rank = r)
		bar.add_child(b)
		_ranks.append(b)
	_refresh()


# The levels at this rank on the grid (what is drawn).
func preview() -> Dictionary[Vector2i, int]:
	if pattern == null:
		return {}
	var on := func(t: Vector2i) -> bool: return t.x >= 0 and t.y >= 0 and t.x < cols and t.y < rows
	return pattern.levels(caster, aim, rank, reach.call(rank), on, -1.0, func(t: Vector2i) -> bool: return t in units)


func _refresh() -> void:
	shown = preview()
	for i in _ranks.size():
		_ranks[i].set_pressed_no_signal(i + 1 == rank)
	_grid.queue_redraw()
	changed.emit()


func _input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var t := Vector2i(e.position / CELL)
		if t != caster:
			aim = t
			_refresh()


func _draw_grid() -> void:
	var top := maxf(float(rank), 1.0)
	for x in cols:
		for y in rows:
			var t := Vector2i(x, y)
			var r := Rect2(Vector2(t * CELL), Vector2(CELL - 1, CELL - 1))
			_grid.draw_rect(r, GRID)
			if shown.has(t):
				_grid.draw_rect(r, Color(HIT, clampf(0.25 + 0.75 * shown[t] / top, 0.15, 1.0)))
			if t in units:
				_grid.draw_circle(r.get_center(), CELL * 0.25, Color.WHITE)
	_grid.draw_rect(Rect2(Vector2(caster * CELL), Vector2(CELL - 1, CELL - 1)), CASTER, false, 2.0)
	_grid.draw_rect(Rect2(Vector2(aim * CELL), Vector2(CELL - 1, CELL - 1)), AIM, false, 2.0)
