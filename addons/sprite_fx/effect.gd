class_name SpriteFXEffect
extends Resource

# A visual effect on a sprite, as a Resource: tune it in the Inspector, save it as a .tres, play it on any CanvasItem.
# `play(target)` runs it through a Tween and returns that Tween (await its `finished`). Subclasses override _run().
# Kinds: SpriteFXTween (one property), SpriteFXShader (a shader's progress), SpriteFXGroup (others, in order or at once).

@export var duration := 0.5  # seconds
@export var delay := 0.0  # seconds before it starts

# How long it takes, delay included (a Group's is its members').
func total() -> float:
	return delay + duration


# Plays it on target. `revert`: put the target back as it was (look, transform, material) when it ends - for a flash;
# leave it off for a death, where the effect is the end of the sprite.
func play(target: CanvasItem, revert := false) -> Tween:
	var was := _snapshot(target)
	var tw := _run(target)
	if revert:
		tw.finished.connect(_restore.bind(target, was))
	return tw


# Override: start the effect on target and return the Tween that runs it.
func _run(target: CanvasItem) -> Tween:
	return target.create_tween()


const LOOK := [&"modulate", &"self_modulate", &"visible", &"material", &"position", &"scale", &"rotation", &"skew"]

static func _snapshot(t: CanvasItem) -> Dictionary:
	var out := {}
	for p in LOOK:
		if p in t:
			out[p] = t.get(p)
	return out


static func _restore(t: CanvasItem, was: Dictionary) -> void:
	if not is_instance_valid(t):
		return
	for p in was:
		t.set(p, was[p])


# The local rect the target draws in, for shaders that work in the sprite's own proportions.
static func extent(t: CanvasItem) -> Rect2:
	if t is AnimatedSprite2D:
		var s := t as AnimatedSprite2D
		var tex := s.sprite_frames.get_frame_texture(s.animation, s.frame) if s.sprite_frames else null
		if tex:
			var size := tex.get_size()
			return Rect2(-size / 2.0 if s.centered else Vector2.ZERO, size)
	elif t is Sprite2D:
		return (t as Sprite2D).get_rect()
	elif t is Control:
		return Rect2(Vector2.ZERO, (t as Control).size)
	return Rect2(-Vector2(16, 16), Vector2(32, 32))
