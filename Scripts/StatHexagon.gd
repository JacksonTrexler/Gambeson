class_name StatHexagon
extends Control

# Six stats on a hexagon (STR DEX CON on top, the physical; INT WIS CHA below, the mental: StatScale.RING), a point on each spoke by its
# score; or, for a viewer who can't judge a stat at all, a triangle of three affinities (the triad). It knows nothing of Judgement:
#   var h := StatHexagon.new()
#   h.set_stats({&"strength": 12, ...})          # a stat missing from the dictionary reads "?" (not judged) and draws no point
#   h.set_triad({&"specialist": 0.5, &"caster": 0.25, &"martial": 0.25})
# No tooltip on the hexagon (the user, 2026-12-12: "these stats are visible anyways and 'high' isn't useful to players"); the triangle keeps one, its shares being
# drawn only as a shape. The unit card places it under the rows (Judgement replaced "ST 67 BST").
# Each spoke is named by its stat's 8 px icon (StatIcons, w66: less text on screen), not its three letters; one not made out is dimmed, with a "?".

const SCORE_MAX := 20.0  # the score at the hexagon's rim
const MID := 10.0  # an average adult's ring
const LINE := Color(1, 1, 1, 0.18)
const SPOKE := Color(1, 1, 1, 0.1)
const FILL := Color("#6fb0e8")
const DIM := Ui.MUTED
const ICON := 8  # the stat icons' size (StatIcons.icon())
const TRIAD_ORDER: Array[StringName] = [&"specialist", &"caster", &"martial"]  # top, lower left, lower right
const TRIAD_SHORT := {&"specialist": "SPEC", &"caster": "CAST", &"martial": "MART"}

var values := {}  # stat -> score, those made out
var triad := {}  # affinity -> share, when it is the triangle that shows
var font_size := Ui.SIZE_SMALL


func _init() -> void:
	custom_minimum_size = Vector2(0, 38)
	size_flags_horizontal = SIZE_EXPAND_FILL
	mouse_filter = MOUSE_FILTER_PASS


func set_stats(v: Dictionary) -> void:
	values = v
	triad = {}
	tooltip_text = ""
	queue_redraw()


# What the stat whose icon the mouse is over is for (StatScale.MEANING); nothing elsewhere on the hexagon (the user, 2026-12-12: no tooltip for "high").
func _get_tooltip(at_position: Vector2) -> String:
	if values.is_empty():
		return tooltip_text
	var f := _frame()
	var best := ICON * 2.5  # the nearest icon within this
	var out := ""
	for i in 6:
		var d: float = at_position.distance_to(f[0] + spoke(i) * (f[1] + 2.0) + Vector2(ICON if i in [1, 2, 3, 4] else -ICON, 0.0) * 0.5)
		if d < best:
			best = d
			out = StatScale.MEANING[StatScale.RING[i]]
	return out


func set_triad(w: Dictionary) -> void:
	triad = w
	values = {}
	tooltip_text = "\n".join(TRIAD_ORDER.map(func(a: StringName) -> String: return "%s %d%%" % [String(a).capitalize(), roundi(w.get(a, 0.0) * 100.0)]))
	queue_redraw()


# The unit direction of a hexagon spoke i: STR upper left, DEX the top, CON upper right, INT lower right, WIS the bottom, CHA lower left.
static func spoke(i: int) -> Vector2:
	return Vector2.from_angle(deg_to_rad(-150.0 + 60.0 * i))


# The centre and radius it draws at: the labels all stand beside a point (the top and bottom ones to its right), so the height is the hexagon's
# and a few pixels, and the width leaves a side label (three letters) room.
func _frame() -> Array:
	var wide := get_theme_default_font().get_string_size("WWW", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	return [Vector2(size.x / 2.0, size.y / 2.0), maxf(minf(size.y / 2.0 - 7.0, (size.x / 2.0 - wide - 3.0) / 0.866), 6.0)]


func _draw() -> void:
	var f := _frame()
	var c: Vector2 = f[0]
	var r: float = f[1]
	if not triad.is_empty():
		_draw_triad(c, r)
		return
	for ring in [1.0, MID / SCORE_MAX]:
		var pts := PackedVector2Array()
		for i in 6:
			pts.append(c + spoke(i) * r * ring)
		pts.append(pts[0])
		draw_polyline(pts, LINE if ring == 1.0 else SPOKE, 1.0)
	for i in 6:
		draw_line(c, c + spoke(i) * r, SPOKE, 1.0)
	var font := get_theme_default_font()
	var judged: Array[Vector2] = []
	for i in 6:
		var s: StringName = StatScale.RING[i]
		var shown := s in values
		var at := c + spoke(i) * r * clampf(values[s] / SCORE_MAX, 0.0, 1.0) if shown else c
		if shown:
			judged.append(at)
		_label(font, c + spoke(i) * (r + 2.0), i, s, shown)
	if judged.size() == 6:
		draw_colored_polygon(PackedVector2Array(judged), Color(FILL, 0.35))
		judged.append(judged[0])
		draw_polyline(PackedVector2Array(judged), FILL, 1.0)
	else:
		for p in judged:  # not all of it made out: a spoke to each point it can
			draw_line(c, p, Color(FILL, 0.8), 1.0)
	for p in judged:
		draw_circle(p, 1.5, FILL)


# A stat's icon just beyond a spoke's end: to the left of STR and CHA, the right of CON and INT; DEX and WIS (the apexes) to the right of theirs,
# raised or lowered a little off the side ones. Not made out: dimmed, a "?" after it. No icon (none drawn): its three letters.
func _label(font: Font, at: Vector2, i: int, stat: StringName, lit: bool) -> void:
	var tex := StatIcons.icon(stat, [], ICON)
	var q := "" if lit else "?"
	var text: String = q if tex else String(StatScale.SHORT[stat]) + q
	var tw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x if text else 0.0
	var w := (ICON + (1.0 if text else 0.0) if tex else 0.0) + tw
	var pos := at
	match i:
		0, 5:  # STR, CHA: the left
			pos.x -= w + 1.0
		_:
			pos.x += 1.0
	var mid := pos.y + font_size * (0.0 if i in [0, 2, 3, 5] else (-0.25 if i == 1 else 0.5))  # where the label's middle stands
	if tex:
		draw_texture(tex, Vector2(roundf(pos.x), roundf(mid - ICON / 2.0)), Color.WHITE if lit else Color(1, 1, 1, 0.45))
		pos.x += ICON + 1.0
	if text:
		draw_string(font, Vector2(pos.x, mid + font_size * 0.35), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color.WHITE if lit else DIM)


func _draw_triad(c: Vector2, r: float) -> void:
	var font := get_theme_default_font()
	var dirs := [Vector2(0, -1), Vector2(-0.866, 0.5), Vector2(0.866, 0.5)]
	var edge := PackedVector2Array()
	var pts := PackedVector2Array()
	var top := 0.0
	for a: StringName in TRIAD_ORDER:
		top = maxf(top, triad.get(a, 0.0))
	for i in 3:
		edge.append(c + dirs[i] * r)
		pts.append(c + dirs[i] * r * (0.2 + 0.8 * triad.get(TRIAD_ORDER[i], 0.0) / maxf(top, 0.001)))
	var line := edge.duplicate()
	line.append(edge[0])
	draw_polyline(line, LINE, 1.0)
	for i in 3:
		draw_line(c, edge[i], SPOKE, 1.0)
	draw_colored_polygon(pts, Color(FILL, 0.35))
	var out := pts.duplicate()
	out.append(pts[0])
	draw_polyline(out, FILL, 1.0)
	for i in 3:
		draw_circle(pts[i], 1.5, FILL)
		var text: String = TRIAD_SHORT[TRIAD_ORDER[i]]
		var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		var at: Vector2 = edge[i] + dirs[i] * 2.0
		at.x -= w / 2.0 if i == 0 else (w + 1.0 if i == 1 else -1.0)
		at.y += font_size * (0.0 if i == 0 else 0.95)
		draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color.WHITE)
