class_name WorldStroke
extends RefCounted

# A painter gesture on the Set piece and Map tabs (RowsView's pressed, dragged, released) as the WorldOps line it says, so a click is a verb like any
# other (docs/plans/tileparts.md 2.2: the UI is a skin). While the gesture runs the thing is untouched: the tiles the verb would lay are a ghost on the
# painter (WorldOps.ghost); released, the verb is said once into the history: one event, one undo step, one recipe line.
# `shape`: brush (every tile dragged over), line, rect or outline (the press and the last tile are its ends) or fill (the patch round the press); `size`
# the brush, 1 to WorldOps.BRUSH_MAX. The anchor tool drags a side's start (press, drag, release) the same way; a stamp is one cell (its gesture is the click,
# its ghost `hover`, under the pointer before it).

const SHAPES: Array[Array] = [[&"brush", "Brush"], [&"line", "Line"], [&"rect", "Rect"], [&"outline", "Outline"], [&"fill", "Fill"]]

var shape := &"brush"
var size := 1
var cells: Array[Vector2i] = []
var active := false
var _tool := &"ground"
var _value := ""


# A gesture from `at`: `tool` ground, height, anchor or stamp, `value` the word it lays (a ground's id, clear, a height, noise; an anchor's side number).
func begin(item: Object, tool: StringName, value: String, at: Vector2i, painter: RowsView = null, look: Terrain = null) -> void:
	_tool = tool
	_value = value
	cells.assign([at])
	active = true
	show_on(item, painter, look)


# The gesture reaches `at` (a brush adds it; a line, a box or an anchor moves its far end there).
func reach(item: Object, at: Vector2i, painter: RowsView = null, look: Terrain = null) -> void:
	if not active:
		return
	if _tool != &"anchor" and (shape == &"brush" or _tool == &"height" and shape == &"fill"):
		if at not in cells:
			cells.append(at)
	else:
		cells.assign([cells[0], at])
	show_on(item, painter, look)


# The line it says now: [verb, words], or [] when it has no tiles.
func said() -> Array:
	return WorldOps.stroke(_tool, _value, &"brush" if _tool == &"anchor" else shape, cells, size)


# The tiles the gesture would lay now (nothing on the thing changes until it is released).
func ghost(item: Object) -> Array[Vector2i]:
	var s := said()
	if not active or s.is_empty():
		return []
	return WorldOps.new(item).ghost(s[0], s[1])


# A stamp before its click: the piece `value` laid from `at` shown as a ghost under the pointer (`at` off the ground, or no value: it goes).
func hover(item: Object, value: String, at: Vector2i, painter: RowsView) -> void:
	if painter == null:
		return
	painter.ghost.clear()
	if value != "" and at.x >= 0:
		painter.ghost.assign(WorldOps.new(item).ghost(&"stamp", [value, WorldOps._cw(at)]))
	painter.ghost_look = null
	painter.ghost_text = ""
	painter.queue_redraw()


# The gesture shown on the painter as a ghost over the ground (`look` the ground it lays, none: a wash); cleared when there is none under way.
func show_on(item: Object, painter: RowsView, look: Terrain = null) -> void:
	if painter == null:
		return
	painter.ghost = ghost(item)
	painter.ghost_look = look if _tool == &"ground" else null
	painter.ghost_text = ("x" if _value == WorldOps.NOISE else _value) if _tool == &"height" else ""
	painter.queue_redraw()


# Done: the verb said once into `log` (Ops.run's result; {} when there was no gesture).
func finish(item: Object, log: ForgeLog, painter: RowsView = null) -> Dictionary:
	if not active:
		return {}
	var s := said()
	active = false
	show_on(item, painter)  # (the ghost goes)
	return WorldOps.new(item, log).run(s[0], s[1]) if not s.is_empty() else {}


# The painter's shape and brush chips (shared by the two tabs): a row under the palette.
func controls(chip: Callable) -> HFlowContainer:
	var row := HFlowContainer.new()
	row.add_theme_constant_override(&"h_separation", 2)
	var shapes := ButtonGroup.new()
	for s in SHAPES:
		var b: Button = chip.call(s[1], "", shapes, s[0] == shape, func() -> void: shape = s[0])
		b.custom_minimum_size.x = 0.0
		row.add_child(b)
	var sizes := ButtonGroup.new()
	for n in range(1, WorldOps.BRUSH_MAX + 1):
		row.add_child(chip.call(str(n), "Brush %d" % n, sizes, n == size, func() -> void: size = n))
	return row
