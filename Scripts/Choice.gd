class_name Choice
extends VBoxContainer

# A prompt with one-of-many options (icon + text) in a row that scrolls rather than wraps (HScroll). `value` holds the pick; changed() announces it.
signal changed(was: Variant, now: Variant)

@export var prompt := "":
	set(v):
		prompt = v
		if is_node_ready():
			_show_prompt()

@export var button_height := 34.0  # an option's height: an icon row is tall, a text-only one can be short

var value: Variant = null
var _group := ButtonGroup.new()


func _ready() -> void:
	_show_prompt()


func _show_prompt() -> void:  # a heading only when one is given: the options speak for themselves
	$Prompt.text = prompt
	$Prompt.visible = prompt != ""


func add(text: String, icon: Texture2D = null, v: Variant = text) -> Button:
	var b := Button.new()
	b.text = text
	b.icon = icon
	b.toggle_mode = true
	b.button_group = _group
	b.custom_minimum_size = Vector2(0, button_height)
	b.set_meta(&"value", v)
	b.toggled.connect(func(on: bool) -> void:  # toggled: clicks, keys and code all count
		if on and v != value:
			var was: Variant = value
			value = v
			changed.emit(was, v))
	%Options.add_child(b)
	return b


# Picks the option holding v, as if it were clicked. False if there's none.
func pick(v: Variant) -> bool:
	for b: Button in %Options.get_children():
		if b.has_meta(&"value") and b.get_meta(&"value") == v:
			b.button_pressed = true
			ensure_visible.call_deferred(b)  # after the row has laid out
			return true
	return false


# Rings the option holding v (a hunch, MetaAdvice.hunch_build()): a coloured edge on each state of its button, tip as its hint. Off: false.
func ring(v: Variant, on: bool, color := Color.WHITE, tip := "") -> void:
	for b: Button in %Options.get_children():
		if not b.has_meta(&"value") or b.get_meta(&"value") != v:
			continue
		b.tooltip_text = tip if on else ""
		for st in [&"normal", &"hover", &"pressed", &"hover_pressed"]:
			if not on:
				b.remove_theme_stylebox_override(st)
				continue
			var base := b.get_theme_stylebox(st)
			var box: StyleBoxFlat = base.duplicate() if base is StyleBoxFlat else StyleBoxFlat.new()
			box.set_border_width_all(2)
			box.border_color = color
			b.add_theme_stylebox_override(st, box)


func ensure_visible(b: Button) -> void:
	if is_instance_valid(b):
		$Scroll.ensure_visible(b)
