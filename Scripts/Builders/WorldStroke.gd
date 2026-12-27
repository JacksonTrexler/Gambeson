class_name WorldStroke
extends RefCounted

# A painter gesture on the Set piece and Map tabs (RowsView's pressed, dragged, released) as the WorldOps line it says, so a click is a verb like any
# other (docs/plans/tileparts.md 2.2: the UI is a skin). While the gesture runs it is shown through the same verb with no history (WorldOps on no
# log); released, the ground goes back to how it began and the verb is said once into the history: one event, one undo step, one recipe line.
# `shape`: brush (every tile dragged over), line, rect (the press and the last tile are its ends) or fill (the patch round the press); `size` the brush.

const SHAPES: Array[Array] = [[&"brush", "Brush"], [&"line", "Line"], [&"rect", "Rect"], [&"fill", "Fill"]]

var shape := &"brush"
var size := 1
var cells: Array[Vector2i] = []
var active := false
var _before: Variant  # the ground as the gesture began
var _tool := &"ground"
var _value := ""


# A gesture from `at`: `tool` ground or height, `value` the word it lays (a ground's id, clear, a height, noise).
func begin(item: Object, tool: StringName, value: String, at: Vector2i) -> void:
	var o := WorldOps.new(item)
	_before = ForgeLog.copy(o.ground())
	_tool = tool
	_value = value
	cells.assign([at])
	active = true
	show_on(item)


# The gesture reaches `at` (a brush adds it; a line or a box moves its far end there).
func reach(item: Object, at: Vector2i) -> void:
	if not active:
		return
	if shape == &"brush" or _tool == &"height" and shape == &"fill":
		if at not in cells:
			cells.append(at)
	else:
		cells.assign([cells[0], at])
	show_on(item)


# The line it says now: [verb, words], or [] when it has no tiles.
func said() -> Array:
	return WorldOps.stroke(_tool, _value, shape, cells, size)


# The gesture shown on the thing: the ground as it began, then the verb with no history.
func show_on(item: Object) -> void:
	var s := said()
	var o := WorldOps.new(item)
	ForgeLog.write(item, o.ground_path(), _before)
	if not s.is_empty():
		o.run(s[0], s[1])


# Done: the ground as it began, then the verb said once into `log` (Ops.run's result; {} when there was no gesture).
func finish(item: Object, log: ForgeLog) -> Dictionary:
	if not active:
		return {}
	active = false
	var s := said()
	var o := WorldOps.new(item, log)
	ForgeLog.write(item, o.ground_path(), _before)
	return o.run(s[0], s[1]) if not s.is_empty() else {}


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
