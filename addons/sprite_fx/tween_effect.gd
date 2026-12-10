class_name SpriteFXTween
extends SpriteFXEffect

# Tweens one property of the target (a property path works: "modulate:a", "scale:x").
# `value` is what it goes to, read by `how`: as it is, added to what the property is when the effect starts, or multiplied by it
# (a Vector2 scale times 2.0 or a Vector2; a Color modulate times a Color; a float times a float).

enum How { ABSOLUTE, ADD, MULTIPLY }

@export var property := "modulate:a"
@export var value: Variant = 0.0
@export var how := How.ABSOLUTE
@export var trans := Tween.TRANS_SINE
@export var easing := Tween.EASE_OUT


func _run(target: CanvasItem) -> Tween:
	var tw := target.create_tween()
	if delay > 0.0:
		tw.tween_interval(delay)
	tw.tween_callback(func() -> void:
		if not is_instance_valid(target):
			return
		var now: Variant = target.get_indexed(property)
		var to: Variant = value
		match how:
			How.ADD:
				to = now + value
			How.MULTIPLY:
				to = now * value
		var step := target.create_tween().set_trans(trans).set_ease(easing)
		step.tween_property(target, property, to, duration))
	tw.tween_interval(duration)
	return tw
