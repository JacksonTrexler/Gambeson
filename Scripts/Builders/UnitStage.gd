class_name UnitStage
extends VBoxContainer

# `UnitStage ??`: Soulforge's live preview (docs/plans/ws1-stage.md). A copy of the edited unit (packed and instanced as Try it does; never the edited unit,
# which is never in the tree) stands in a SubViewport and plays its own battle animations through Unit.animate / Unit.wince, so it works the same on a
# baked folk figure and on the live part tree. Rebuilt, debounced (ForgeTuning.stage_debounce_ms), as the unit changes: a redraw makes a new stage and
# it builds once the debounce since the last build has passed. The animations cycle until one is picked.

const SHOWN := [[&"waiting", "Idle"], [&"walk", "Walk"], [&"attacking", "Attack"], [&"cast", "Cast"], [&"hit", "Hurt"]]
const CYCLE_S := 1.6  # s each animation plays while cycling
const VIEW := 64  # px, the viewport (shown at 2x)

static var _built_ms := -100000  # when a stage last built

var source: Unit  # the unit being edited: read, never added to a tree
var unit: Unit  # the copy that plays
var builds := 0
var anim: StringName = &"waiting"
var cycling := true
var build_ms := 0.0  # how long the last build took
var _view: SubViewport
var _wait := Timer.new()
var _cycle := Timer.new()
var _i := 0


# A stage for `u` in `box`.
static func mount(box: Control, u: Unit) -> UnitStage:
	var s := UnitStage.new()
	s.source = u
	box.add_child(s)
	return s


func _ready() -> void:
	var holder := SubViewportContainer.new()
	holder.stretch = true
	holder.custom_minimum_size = Vector2(VIEW, VIEW) * 2
	holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	holder.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view = SubViewport.new()
	_view.size = Vector2i(VIEW, VIEW) * 2
	_view.transparent_bg = true
	_view.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	_view.canvas_transform = Transform2D(0.0, Vector2(2, 2), 0.0, Vector2(VIEW, VIEW))  # 2x, the origin at the middle
	holder.add_child(_view)
	add_child(holder)
	var row := HFlowContainer.new()
	row.name = &"Anims"
	row.alignment = FlowContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"h_separation", 2)
	add_child(row)
	for a in SHOWN:
		var b := Button.new()
		b.name = String(a[0])
		b.text = a[1]
		b.toggle_mode = true
		b.pressed.connect(pick.bind(a[0]))
		row.add_child(b)
	for t: Timer in [_wait, _cycle]:
		t.one_shot = t == _wait
		add_child(t)
	_wait.timeout.connect(build)
	_cycle.wait_time = CYCLE_S
	_cycle.timeout.connect(_next)
	var left := ForgeTuning.current().stage_debounce_ms - (Time.get_ticks_msec() - _built_ms)
	if left <= 0:
		build()
	else:
		_wait.start(left / 1000.0)


# The copy made afresh from the source as it is now.
func build() -> void:
	var t0 := Time.get_ticks_usec()
	if unit:
		unit.queue_free()
		unit = null
	var p := PackedScene.new()
	if not source or p.pack(source) != OK:
		return
	unit = p.instantiate()
	_view.add_child(unit)
	for c in unit.get_children():
		if c is Control:
			c.visible = false  # (its bars: the card says as much)
	unit.position = Vector2.ZERO
	builds += 1
	_built_ms = Time.get_ticks_msec()
	if cycling:
		_cycle.start()
	play(anim)
	build_ms = (Time.get_ticks_usec() - t0) / 1000.0


# Plays `a` on the copy: Unit.animate (and a wince for a hurt), nothing of folk's inside.
func play(a: StringName) -> void:
	anim = a
	for b: Button in $Anims.get_children():
		b.set_pressed_no_signal(b.name == a)
	if not unit:
		return
	unit.animate(a)
	if a == &"hit":
		unit.wince(&"hit_left")


func pick(a: StringName) -> void:
	cycling = false
	_cycle.stop()
	play(a)


func _next() -> void:
	_i = (_i + 1) % SHOWN.size()
	play(SHOWN[_i][0])
