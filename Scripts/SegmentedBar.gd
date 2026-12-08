class_name SegmentedBar
extends Control

# One bar of several pools side by side, each its own colour and length (the unit card's AP: skill, base, dex). A segment's width
# is its `max` among the others'; its fill is value/max. One may stand `front`: it draws at full strength, the rest soft, and
# its colour fades `overlap` of the way into each neighbour's width (so the pool a use draws on reads first, and the shared one
# between shows it is shared). `drain` on a segment is what a plan would spend of it: a pulsing stretch at the end of its fill.
#   var b := SegmentedBar.new()
#   b.set_segments([{id = &"skill", color = Color.BLUE, value = 3.0, max = 5.0, drain = 1.0, tip = "Skill AP"}, ...], &"skill")
# A segment: {id, color, value, max, drain (optional), tip (optional)}. The same bar serves any other split pool (a charge badge's
# strip, a shield over HP) - it knows nothing of AP.

const TRACK := Color(1, 1, 1, 0.1)
const GAP := 0.5

var overlap := 0.25  # of a neighbour's width the front segment's colour fades over (HudTuning.ap_overlap)
var soft := 0.5  # the opacity of what isn't at the front while something is
var shared := 0.8  # ...and of a neighbour the front fades into (it is shared with the front)
var segments: Array = []
var front: StringName = &""


func _init() -> void:
	custom_minimum_size = Vector2(0, 4)
	size_flags_horizontal = SIZE_EXPAND_FILL
	size_flags_vertical = SIZE_SHRINK_CENTER
	mouse_filter = MOUSE_FILTER_PASS
	set_process(false)


func set_segments(segs: Array, to_front: StringName = &"") -> void:
	segments = segs
	front = to_front
	tooltip_text = "\n".join(segs.filter(func(s: Dictionary): return s.get("max", 0.0) > 0.0).map(func(s: Dictionary) -> String:
		return "%s %s/%s" % [s.get("tip", ""), Skill.num(s.value), Skill.num(s.max)]))
	set_process(segs.any(func(s: Dictionary): return s.get("drain", 0.0) > 0.0))
	queue_redraw()


func _process(_delta: float) -> void:
	queue_redraw()


# The rect of each shown segment (those with something to hold), left to right, the width shared by `max`; at least a pixel each.
func rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	var total := 0.0
	var shown := segments.filter(func(s: Dictionary): return s.get("max", 0.0) > 0.0)
	for s: Dictionary in shown:
		total += s.max
	var x := 0.0
	var room := size.x - GAP * maxi(shown.size() - 1, 0)
	for s: Dictionary in shown:
		var w := maxf(room * s.max / total, 1.0) if total > 0.0 else 0.0
		out.append(Rect2(x, 0.0, w, size.y))
		x += w + GAP
	return out


func _draw() -> void:
	var shown := segments.filter(func(s: Dictionary): return s.get("max", 0.0) > 0.0)
	var rs := rects()
	var lit := front != &"" and shown.any(func(s: Dictionary): return s.id == front)
	var at := -1
	for i in shown.size():
		if shown[i].id == front:
			at = i
	var pulse := 0.55 + 0.45 * sin(Time.get_ticks_msec() / 160.0)
	for i in shown.size():
		var s: Dictionary = shown[i]
		var r := rs[i]
		var strength := 1.0
		if lit and i != at:
			strength = shared if abs(i - at) == 1 else soft
		draw_rect(r, TRACK)
		var fill := clampf(s.value / s.max, 0.0, 1.0)
		draw_rect(Rect2(r.position, Vector2(r.size.x * fill, r.size.y)), Color(s.color, strength))
		var drain: float = s.get("drain", 0.0)
		if drain > 0.0:  # the part about to go: the end of what is left
			var from := clampf((s.value - drain) / s.max, 0.0, 1.0)
			draw_rect(Rect2(r.position + Vector2(r.size.x * from, 0.0), Vector2(r.size.x * (fill - from), r.size.y)), Color(1, 1, 1, 0.9 * pulse))
	if lit:  # the front's colour fades into its neighbours, over OVERLAP of their width
		var f: Dictionary = shown[at]
		for d: int in [-1, 1]:
			var n: int = at + d
			if n < 0 or n >= shown.size():
				continue
			var span: float = rs[n].size.x * overlap
			var edge: float = rs[at].end.x if d > 0 else rs[at].position.x
			var far: float = edge + span * d
			var col := Color(f.color, 0.75)
			var clear := Color(f.color, 0.0)
			var y := size.y
			draw_polygon(PackedVector2Array([Vector2(edge, 0), Vector2(far, 0), Vector2(far, y), Vector2(edge, y)]),
					PackedColorArray([col, clear, clear, col]))
