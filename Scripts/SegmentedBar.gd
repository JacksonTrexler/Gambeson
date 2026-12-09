class_name SegmentedBar
extends Control

# One bar of several pools, each its own colour and length (the unit card's AP: base, dex, wis, Con). A segment's width is its `max`
# among the others'. Plain segments stand side by side from the left. Segments marked `layer` share the part to the right of them,
# layered over one another from the same start (the user, 2026-12-08: "dex ap and wis ap are layered over oneanother top to bottom ...
# splitting top and bottom of right of bar 50 50 ... bar max width is base ap + higher of wis or dex ap, the other doesn't reach as
# far and has a subtle border indicator showing that it goes no further ... when not covered wis/dex ap takes up full verticality"):
# where n layers reach, each takes 1/n of the height, in the order given; where one reaches alone it takes it all; a layer that falls
# short of the longest is outlined (`border`) at its end. One may stand `front`: it draws at full strength and full height over the
# rest (which draw soft), and its colour fades `overlap` of the way into the width of the plain segment beside it (so the pool a use
# draws on reads first, and the shared one it spills into shows it is shared). `drain` on a segment is what a plan would spend of it:
# a pulsing stretch at the end of its fill.
#   var b := SegmentedBar.new()
#   b.set_segments([{id = &"base", color = Color.YELLOW, value = 3.0, max = 5.0, drain = 1.0, tip = "Base AP"},
#           {id = &"dex", color = Color.ORANGE, value = 2.0, max = 3.0, layer = true}, {id = &"wis", color = Color.BLUE, value = 1.0, max = 4.0, layer = true}], &"dex")
# A segment: {id, color, value, max, drain (optional), tip (optional), layer (optional)}. The same bar serves any other split pool (a
# charge badge's strip, a shield over HP) - it knows nothing of AP.

const TRACK := Color(1, 1, 1, 0.1)
const GAP := 0.5

var overlap := 0.25  # of a neighbour's width the front segment's colour fades over (HudTuning.ap_overlap)
var soft := 0.5  # the opacity of what isn't at the front while something is
var shared := 0.8  # ...and of a plain neighbour the front spills into (it is shared with the front)
var border := 0.7  # the opacity of the outline marking where a shorter layer ends (HudTuning.ap_border)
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


func _shown() -> Array:
	return segments.filter(func(s: Dictionary): return s.get("max", 0.0) > 0.0)


# The rect of each shown segment (those with something to hold), in the order given: the plain ones left to right, the width shared by
# `max` (the layers' room is the longest of them); a layer's rect is its whole extent at full height (lanes() is where each part of
# it is drawn). At least a pixel each.
func rects() -> Array[Rect2]:
	var shown := _shown()
	var total := 0.0
	var plain := 0
	var longest := 0.0
	for s: Dictionary in shown:
		if s.get("layer", false):
			longest = maxf(longest, s.max)
		else:
			total += s.max
			plain += 1
	total += longest
	var room := size.x - GAP * maxi(plain + (1 if longest > 0.0 else 0) - 1, 0)
	var x := 0.0
	var starts := {}  # the plain ones' places, in the order given
	for i in shown.size():
		if not shown[i].get("layer", false):
			starts[i] = x
			x += maxf(room * shown[i].max / total, 1.0) + GAP if total > 0.0 else 0.0
	var out: Array[Rect2] = []
	for i in shown.size():
		var w := maxf(room * shown[i].max / total, 1.0) if total > 0.0 else 0.0
		out.append(Rect2(starts.get(i, x), 0.0, w, size.y))
	return out


# Where shown segment i is drawn, as the rects its extent splits into: a plain one its rect; a layer one per stretch of the bar where
# the same layers reach, each sharing the height equally in the order given (the front takes all of it).
func lanes(i: int, rs: Array[Rect2] = []) -> Array[Rect2]:
	if rs.is_empty():
		rs = rects()
	var shown := _shown()
	var s: Dictionary = shown[i]
	if not s.get("layer", false):
		return [rs[i]]
	var mine := rs[i]
	var cuts := [0.0]
	var mates := []  # indices of the layers
	for k in shown.size():
		if shown[k].get("layer", false):
			mates.append(k)
			if not is_equal_approx(rs[k].size.x, mine.size.x) and rs[k].size.x < mine.size.x:
				cuts.append(rs[k].size.x)
	cuts.append(mine.size.x)
	cuts.sort()
	var out: Array[Rect2] = []
	for c in cuts.size() - 1:
		var a: float = cuts[c]
		var b: float = cuts[c + 1]
		if b - a < 0.001:
			continue
		var cover := mates.filter(func(k: int): return rs[k].size.x > a + 0.001)  # who reaches this far
		var y0 := 0.0
		var y1 := size.y
		if shown[i].id != front and cover.size() > 1:
			var lane := cover.find(i)
			y0 = size.y * lane / cover.size()
			y1 = size.y * (lane + 1) / cover.size()
		out.append(Rect2(mine.position.x + a, y0, b - a, y1 - y0))
	return out


# The part of shown segment i from fraction f0 to f1 of its length, as rects in its lanes.
func _part(i: int, f0: float, f1: float, rs: Array[Rect2]) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var r := rs[i]
	var clip := Rect2(r.position.x + r.size.x * f0, 0.0, r.size.x * (f1 - f0), size.y)
	for lane in lanes(i, rs):
		var c := lane.intersection(clip)
		if c.size.x > 0.0 and c.size.y > 0.0:
			out.append(c)
	return out


func _draw() -> void:
	var shown := _shown()
	var rs := rects()
	var lit := front != &"" and shown.any(func(s: Dictionary): return s.id == front)
	var at := -1
	for i in shown.size():
		if shown[i].id == front:
			at = i
	var pulse := 0.55 + 0.45 * sin(Time.get_ticks_msec() / 160.0)
	var longest := 0.0
	for i in shown.size():
		if shown[i].get("layer", false):
			longest = maxf(longest, rs[i].size.x)
	var order := range(shown.size())
	if at >= 0:  # the front is drawn over the rest
		order.erase(at)
		order.append(at)
	for i: int in order:
		var s: Dictionary = shown[i]
		var strength := 1.0
		if lit and i != at:
			var spill: bool = (i == _last_plain(shown)) if shown[at].get("layer", false) else (not s.get("layer", false) and abs(i - at) == 1)
			strength = shared if spill else soft
		for r in _part(i, 0.0, 1.0, rs):
			draw_rect(r, TRACK)
		var fill := clampf(s.value / s.max, 0.0, 1.0)
		for r in _part(i, 0.0, fill, rs):
			draw_rect(r, Color(s.color, strength))
		var drain: float = s.get("drain", 0.0)
		if drain > 0.0:  # the part about to go: the end of what is left
			for r in _part(i, clampf((s.value - drain) / s.max, 0.0, 1.0), fill, rs):
				draw_rect(r, Color(1, 1, 1, 0.9 * pulse))
		if s.get("layer", false) and rs[i].size.x < longest - 0.5:  # a layer that goes no further than the longest: outlined where it ends
			var end := lanes(i, rs).back() as Rect2
			draw_rect(end.grow(-0.5), Color(s.color, border), false, 1.0)
	if lit and at >= 0 and shown[at].get("layer", false):  # the front's colour fades into the plain segment beside it, over OVERLAP of its width
		var f: Dictionary = shown[at]
		var n := _last_plain(shown)
		if n >= 0:
			var span: float = rs[n].size.x * overlap
			var edge: float = rs[at].position.x
			var far: float = edge - span
			var col := Color(f.color, 0.75)
			var clear := Color(f.color, 0.0)
			draw_polygon(PackedVector2Array([Vector2(edge, 0), Vector2(far, 0), Vector2(far, size.y), Vector2(edge, size.y)]),
					PackedColorArray([col, clear, clear, col]))
	elif lit and at >= 0:  # a plain front: as it was, into its plain neighbours
		var f: Dictionary = shown[at]
		for d: int in [-1, 1]:
			var n: int = at + d
			if n < 0 or n >= shown.size() or shown[n].get("layer", false):
				continue
			var span: float = rs[n].size.x * overlap
			var edge: float = rs[at].end.x if d > 0 else rs[at].position.x
			var far: float = edge + span * d
			var col := Color(f.color, 0.75)
			var clear := Color(f.color, 0.0)
			draw_polygon(PackedVector2Array([Vector2(edge, 0), Vector2(far, 0), Vector2(far, size.y), Vector2(edge, size.y)]),
					PackedColorArray([col, clear, clear, col]))


# The last plain segment before the layers (the one a layered front spills into): -1 with none.
func _last_plain(shown: Array) -> int:
	var n := -1
	for k in shown.size():
		if not shown[k].get("layer", false):
			n = k
	return n
