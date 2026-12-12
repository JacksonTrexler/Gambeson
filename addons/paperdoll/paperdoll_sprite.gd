class_name PaperdollSprite
extends AnimatedSprite2D

# An AnimatedSprite2D that wears a Paperdoll: set `doll` (in the Inspector or in code) and it composes the frames and plays `waiting`.

@export var doll: Paperdoll:
	set(v):
		doll = v
		if is_inside_tree():
			_wear()


func _ready() -> void:
	_wear()


func _wear() -> void:
	if not doll:
		return
	sprite_frames = doll.frames()
	play(&"waiting")
