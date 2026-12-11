class_name StackEcho
extends Node2D

# The sprite of a stack's top unit drawn behind itself, once for each rider (up to `max_copies`), each following the real sprite a little late so the
# stack looks to jiggle (F243: "stack unit sprite behind itself with very slight animation delay to give illusion of jiggling"). Each copy is a Sprite2D
# showing the frame the sprite showed `delay` x its number seconds ago, nudged up and aside by a small wobble. Made by Overlay._lives(); `riders` is
# how many copies. Own small tween-free code: the sprite_fx addon plays one-shot effects, not a lasting wobble.

@export var delay := 0.07  # seconds each copy lags the one before
@export var lift := 2.5  # pixels each copy sits higher than the one before
@export var wobble := 1.2  # pixels of sideways jiggle
@export var max_copies := 3

var riders := 0
var source: AnimatedSprite2D
var _past: Array = []  # [time, texture] newest last
var _copies: Array[Sprite2D] = []
var _t := 0.0


func _ready() -> void:
	show_behind_parent = true


func _process(dt: float) -> void:
	if source == null or source.sprite_frames == null:
		return
	_t += dt
	var tex := source.sprite_frames.get_frame_texture(source.animation, source.frame)
	_past.append([_t, tex])
	while _past.size() > 2 and _past[1][0] < _t - delay * (max_copies + 1):
		_past.pop_front()
	var n := mini(riders, max_copies)
	while _copies.size() < n:
		var s := Sprite2D.new()
		s.modulate = Color(0.8, 0.8, 0.9, 0.85)
		add_child(s)
		_copies.append(s)
	for i in _copies.size():
		var s := _copies[i]
		s.visible = i < n
		if not s.visible:
			continue
		var at := _t - delay * (i + 1)
		var pick = _past[0][1]
		for p in _past:
			if p[0] <= at:
				pick = p[1]
		s.texture = pick
		s.flip_h = source.flip_h
		s.position = source.position + Vector2(sin(_t * 9.0 + i * 1.7) * wobble, -lift * (i + 1))
