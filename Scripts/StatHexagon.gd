class_name StatHexagon
extends Control

# Six stats on a hexagon (STR DEX CON along the top, the physical; INT WIS CHA below, the mental: StatScale.RING), a point on each spoke by its
# score; or, for a viewer who can't judge a stat at all, a triangle of three affinities (the triad). It knows nothing of Judgement:
#   var h := StatHexagon.new()
#   h.set_stats({&"strength": 12, ...}, {&"strength": 2})  # a stat missing reads "?" (not judged) and draws no point; the second: what's on it (Judgement.shifts)
#   h.set_triad({&"specialist": 0.5, &"caster": 0.25, &"martial": 0.25})
# No tooltip on the hexagon (the user, 2026-12-12: "these stats are visible anyways and 'high' isn't useful to players"); the triangle keeps one, its shares being
# drawn only as a shape. The unit card places it under the rows (Judgement replaced "ST 67 BST").
# Each spoke is named by its stat's 8 px icon (StatIcons, w66: less text on screen), not its three letters; one not made out is dimmed, with a "?".
# The user, 2026-12-23: "stat icons should be in straight line for perfect star on chart. tilt chart to hexagon to save vertical space", "recolor hexagon for
# each stat so its a rainbow. the points / spikes for higher stats should have a more saturated coloring. (more neutral towards center)", "boosted stats
# pulsate / boost portion of graph should be unique". So: flat on top and bottom (a point at each side, *rotated 30 degrees from the old point-up one*), each
# icon centred on its spoke's line past the rim; the fill shades from neutral at the centre to each stat's hue (Hue.stat_color()) at its point, as strong as
# its score (Hue.level()); a boosted stat's gain is a bright pulsing band along its spoke from its base score out, its part of the shape (from where its point would stand to where it stands) filled bright and pulsing, its icon glowing in time; a lowered
# one's loss a faint dashed ghost back to its base (*the cursed look is the reading of "boosted ... etc"*). Colours: Hue, Settings > Visual.

const SCORE_MAX := 20.0  # the score at the hexagon's rim
const MID := 10.0  # an average adult's ring
const LINE := Color(1, 1, 1, 0.18)
const SPOKE := Color(1, 1, 1, 0.1)
const FILL := Color("#6fb0e8")  # the triad's triangle
const DIM := Ui.MUTED
const ICON := 8  # the stat icons' size (StatIcons.icon())
const GAP := 0.5  # between the rim and the near edge of a side icon (a slanted one's corner reaches a little nearer, past its point, where nothing is drawn)
const FILL_ALPHA := 0.5  # the hexagon's fill under its outline
const TRIAD_ORDER: Array[StringName] = [&"specialist", &"caster", &"martial"]  # top, lower left, lower right
const TRIAD_SHORT := {&"specialist": "SPEC", &"caster": "CAST", &"martial": "MART"}

var values := {}  # stat -> score, those made out
var shifts := {}  # stat -> how far what is on it moves it from its base (Judgement.shifts): + boosted, - lowered
var triad := {}  # affinity -> share, when it is the triangle that shows
var font_size := Ui.SIZE_SMALL


func _init() -> void:
	custom_minimum_size = Vector2(0, 36)  # (38 before: the points at top and bottom are gone, the icons' row above and below takes the room)
	size_flags_horizontal = SIZE_EXPAND_FILL
	mouse_filter = MOUSE_FILTER_PASS
	add_to_group(Hue.GROUP)
	set_process(false)


func set_stats(v: Dictionary, moved := {}) -> void:
	values = v
	shifts = moved
	triad = {}
	tooltip_text = ""
	set_process(not shifts.is_empty() and Hue.pulses([Hue.BOOSTED, Hue.CURSED]))
	queue_redraw()


func _process(_delta: float) -> void:
	queue_redraw()  # a boost pulsing


# What the stat whose icon the mouse is over is for (StatScale.MEANING); nothing elsewhere on the hexagon (the user, 2026-12-12: no tooltip for "high").
func _get_tooltip(at_position: Vector2) -> String:
	if values.is_empty():
		return tooltip_text
	var f := _frame()
	var best := ICON * 1.25  # the nearest icon within this
	var out := ""
	for i in 6:
		var d: float = at_position.distance_to(icon_at(f[0], f[1], i))
		if d < best:
			best = d
			out = StatScale.MEANING[StatScale.RING[i]]
	return out


func set_triad(w: Dictionary) -> void:
	triad = w
	values = {}
	shifts = {}
	set_process(false)
	tooltip_text = "\n".join(TRIAD_ORDER.map(func(a: StringName) -> String: return "%s %d%%" % [String(a).capitalize(), roundi(w.get(a, 0.0) * 100.0)]))
	queue_redraw()


# The unit direction of a hexagon spoke i, flat side up: STR upper left, DEX upper right, CON the right point, INT lower right, WIS lower left, CHA the left point.
static func spoke(i: int) -> Vector2:
	return Vector2.from_angle(deg_to_rad(-120.0 + 60.0 * i))


# Where spoke i's icon is centred: on the spoke's own line, just past the rim (so the six make one even star).
static func icon_at(c: Vector2, r: float, i: int) -> Vector2:
	return c + spoke(i) * (r + GAP + ICON / 2.0)


# The centre and radius it draws at: the largest hexagon whose icons (centred on its spokes, icon_at()) all fit, the top and bottom pairs
# setting the height (sin 60 of their reach, and half an icon), the side points the width.
func _frame() -> Array:
	var reach := GAP + ICON / 2.0
	var by_h := (size.y / 2.0 - ICON / 2.0) / 0.866 - reach
	var by_w := size.x / 2.0 - ICON / 2.0 - reach - 1.0
	return [Vector2(size.x / 2.0, size.y / 2.0).round(), maxf(minf(by_h, by_w), 6.0)]


# Stat i's colour at score `score`, under the states its shift puts on it, at time `at` (Hue.paint(); negative: steady).
func tone(i: int, score: float, at := -1.0) -> Color:
	var s: StringName = StatScale.RING[i]
	return Hue.paint(Hue.level(Hue.stat_color(s), score / SCORE_MAX), Hue.states_by(shifts.get(s, 0.0)), at)


func _draw() -> void:
	var f := _frame()
	var c: Vector2 = f[0]
	var r: float = f[1]
	if not triad.is_empty():
		_draw_triad(c, r)
		return
	var t := Hue.now()
	for ring in [1.0, MID / SCORE_MAX]:
		var pts := PackedVector2Array()
		for i in 6:
			pts.append(c + spoke(i) * r * ring)
		pts.append(pts[0])
		draw_polyline(pts, LINE if ring == 1.0 else SPOKE, 1.0)
	for i in 6:
		draw_line(c, c + spoke(i) * r, Color(Hue.stat_color(StatScale.RING[i]), 0.16), 1.0)
	var font := get_theme_default_font()
	var at: Array[Vector2] = []  # each spoke's point (the centre for one not made out)
	var cols: Array[Color] = []
	for i in 6:
		var s: StringName = StatScale.RING[i]
		var score: float = clampf(float(values.get(s, 0.0)), 0.0, SCORE_MAX)
		at.append(c + spoke(i) * r * score / SCORE_MAX if s in values else c)
		cols.append(tone(i, score, t))
	var whole := StatScale.RING.all(func(s: StringName) -> bool: return s in values)
	if whole:
		var mid := Color(HueTuning.current().neutral, FILL_ALPHA)
		for i in 6:  # a fan of triangles, neutral at the centre to each point's hue
			var j := (i + 1) % 6
			draw_polygon(PackedVector2Array([c, at[i], at[j]]), PackedColorArray([mid, Color(cols[i], FILL_ALPHA), Color(cols[j], FILL_ALPHA)]))
		var line := PackedVector2Array(at)
		line.append(at[0])
		var line_cols := PackedColorArray(cols)
		line_cols.append(cols[0])
		draw_polyline_colors(line, line_cols, 1.0)
	else:
		for i in 6:  # not all of it made out: a spoke to each point it can
			if StatScale.RING[i] in values:
				draw_line(c, at[i], Color(cols[i], 0.85), 1.0)
	for i in 6:
		var s: StringName = StatScale.RING[i]
		if s in values:
			if whole and shifts.get(s, 0.0) > 0.0:  # the boost's own part of the shape: between where its point would be and where it is
				var base := c + spoke(i) * r * clampf(float(values[s]) - float(shifts[s]), 0.0, SCORE_MAX) / SCORE_MAX
				var glow := Hue.paint(Hue.stat_color(s), [Hue.BOOSTED], t)
				var dart := PackedVector2Array([at[(i + 5) % 6], at[i], at[(i + 1) % 6], base])
				if Geometry2D.triangulate_polygon(dart).size() > 0:
					draw_colored_polygon(dart, Color(glow, 0.3 + 0.25 * (0.5 + 0.5 * sin(t * TAU * _hz()))))
			_draw_shift(c, r, i, float(values[s]), float(shifts.get(s, 0.0)), t)
			draw_circle(at[i], 1.5, cols[i])
		_label(font, icon_at(c, r, i), i, s, s in values, t)


# Stat i's boost or loss on its spoke: from the base score (its score less the shift) to the score. A boost is a bright band that pulses, a
# hollow tick at the base; a loss a dashed ghost out to where the base would be.
func _draw_shift(c: Vector2, r: float, i: int, score: float, d: float, t: float) -> void:
	if d == 0.0:
		return
	var tip := c + spoke(i) * r * clampf(score, 0.0, SCORE_MAX) / SCORE_MAX
	var base := c + spoke(i) * r * clampf(score - d, 0.0, SCORE_MAX) / SCORE_MAX
	if d > 0.0:
		var glow := Hue.paint(Hue.stat_color(StatScale.RING[i]), [Hue.BOOSTED], t)
		draw_line(base, tip, glow, 2.0)
		draw_arc(base, 1.5, 0.0, TAU, 8, Color(glow, 0.9), 1.0)
	else:
		var ghost := Color(Hue.paint(Hue.stat_color(StatScale.RING[i]), [Hue.CURSED]), 0.7)
		draw_dashed_line(tip, base, ghost, 1.0, 1.5)
		draw_arc(base, 1.5, 0.0, TAU, 8, ghost, 1.0)


# A stat's icon centred at `at` (icon_at(): on its spoke's line past the rim). A boosted one has a soft glow of its hue behind it, pulsing.
# Not made out: dimmed, a small "?" over its lower outside corner. No icon (none drawn): its three letters, centred there.
func _label(font: Font, at: Vector2, i: int, stat: StringName, lit: bool, t: float) -> void:
	var tex := StatIcons.icon(stat, [], ICON)
	if lit and shifts.get(stat, 0.0) > 0.0:
		var glow := Hue.paint(Hue.stat_color(stat), [Hue.BOOSTED], t)
		var wave := 0.5 + 0.5 * sin(t * TAU * _hz())
		draw_circle(at, ICON * 0.65, Color(glow, 0.25 + 0.35 * wave))
	if tex:
		draw_texture(tex, (at - Vector2.ONE * ICON / 2.0).round(), Color.WHITE if lit else Color(1, 1, 1, 0.45))
	else:
		var text := String(StatScale.SHORT[stat])
		var tw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		draw_string(font, Vector2(at.x - tw / 2.0, at.y + font_size * 0.35), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color.WHITE if lit else DIM)
	if not lit:
		var side := 1.0 if spoke(i).x >= 0.0 else -1.0
		draw_string(font, Vector2(at.x + side * (ICON / 2.0 - 1.0) - (3.0 if side < 0.0 else 0.0), at.y + ICON / 2.0 + 1.0), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, DIM)


# The boosted layer's pulse rate (its icon glow keeps time with the band).
func _hz() -> float:
	for l: HueLayer in HueTuning.current().layers:
		if l.state == Hue.BOOSTED:
			return l.pulse_hz
	return 1.0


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
