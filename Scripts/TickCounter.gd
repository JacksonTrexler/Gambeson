class_name TickCounter
extends Control

# A small circle holding a count that ticks smoothly when it changes (the user, F164: "small circle by forecast. counters should tick
# down smoothly with bottom number dropping and fading quickly, replaced by new number fading in, for each use in rapid sequence").
# The old number drops and fades out quickly while the new one fades in from just above; a change mid-tick leaves the number then
# showing to drop from where it had got, so a rapid run of changes stacks its ghosts. Shared by the skills' charge badge (SkillSlot)
# and the guesses left by a forecast (Overlay). The look's numbers are HudTuning's (Tuning/hud.tres).
#   var c := TickCounter.new(); c.value = 3; parent.add_child(c); c.position = at - c.size / 2.0; ...; c.value = 2  # ticks
# Nothing runs (no _process) while it rests.

const GOLD := Ui.GOLD
const GROUND := Ui.INK

var value := 0:
	get:
		return _value
	set(v):
		set_value(v)
var hide_zero := true  # no circle at 0 (a charge badge); off: 0 shows (the guesses left)
var ink := GOLD
var radius := 4.0:
	set(v):
		if v == radius and size != Vector2.ZERO:
			return
		radius = v
		custom_minimum_size = Vector2.ONE * radius * 2.0
		size = custom_minimum_size
		queue_redraw()
var font_size := Ui.SIZE_SMALL  # the scale's floor; the circle is sized to hold it
var font: Font  # null: the theme's, else the default

var _value := 0
var _ghosts: Array[Dictionary] = []  # numbers on their way out: {text, age, alpha (what it had when it began to drop)}
var _in := 1.0  # seconds since the current number began to fade in, as a share of tick_in (1: done)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	radius = radius
	set_process(false)


# The text a count is shown as: nothing for 0 when hide_zero, "9+" from 10.
func text_for(n: int) -> String:
	if n <= 0 and hide_zero:
		return ""
	return str(n) if n < 10 else "9+"


# Sets the count; a change ticks (set_value(n, false) just sets it: a count first shown, or a reset).
func set_value(n: int, tick := true) -> void:
	if not tick:
		_ghosts.clear()
		_in = 1.0
	if n == _value:
		set_process(ticking())
		queue_redraw()
		return
	var was := text_for(_value)
	var shown_alpha := _alpha_in()
	_value = n
	if tick and was != "" and was != text_for(n):
		_ghosts.append({text = was, age = 0.0, alpha = shown_alpha})
	_in = 0.0 if tick and text_for(n) != "" else 1.0
	set_process(not _ghosts.is_empty() or _in < 1.0)
	queue_redraw()


# How visible the current number is (its fade-in so far).
func _alpha_in() -> float:
	return clampf(_in, 0.0, 1.0)


# Moves the animation on by `delta` seconds (_process() does; a test does without a frame).
func advance(delta: float) -> void:
	var t := HudTuning.current()
	for g in _ghosts:
		g.age += delta / maxf(t.tick_out, 0.0001)
	_ghosts = _ghosts.filter(func(g: Dictionary) -> bool: return g.age < 1.0)
	_in = minf(_in + delta / maxf(t.tick_in, 0.0001), 1.0)
	set_process(not _ghosts.is_empty() or _in < 1.0)
	queue_redraw()


# Is a number still dropping or fading in?
func ticking() -> bool:
	return not _ghosts.is_empty() or _in < 1.0


func _process(delta: float) -> void:
	advance(delta)


func _draw() -> void:
	var t := HudTuning.current()
	var now := text_for(_value)
	var circle := 1.0
	if hide_zero and now == "":  # the circle goes with the last number out
		circle = 0.0
		for g in _ghosts:
			circle = maxf(circle, g.alpha * (1.0 - g.age))
	if circle <= 0.0:
		return
	var at := size / 2.0
	draw_circle(at, radius, Color(GROUND, circle))
	draw_arc(at, radius, 0.0, TAU, 14, Color(ink, circle), 0.8)
	var f := font if font else get_theme_font(&"font")
	if f == null:
		f = ThemeDB.fallback_font
	var base := Vector2(-5.0, f.get_ascent(font_size) - f.get_height(font_size) / 2.0)
	for g in _ghosts:  # drops and fades
		var k: float = g.age
		_text(f, at + base + Vector2(0.0, t.tick_drop * k), g.text, g.alpha * (1.0 - k))
	if now != "":  # fades in from just above
		var a := _alpha_in()
		_text(f, at + base + Vector2(0.0, -t.tick_drop * 0.5 * (1.0 - a)), now, a)


func _text(f: Font, p: Vector2, s: String, a: float) -> void:
	draw_string(f, p, s, HORIZONTAL_ALIGNMENT_CENTER, 10.0, font_size, Color(ink, a))
