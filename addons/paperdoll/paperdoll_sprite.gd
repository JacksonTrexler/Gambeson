@tool
class_name PaperdollSprite
extends AnimatedSprite2D

# An AnimatedSprite2D that wears a Paperdoll: set `doll` (in the Inspector or in code) and it composes the frames and plays `waiting`. It runs
# in the editor too, so a PrefabDoll dresses it live as its fields change.

@export var doll: Paperdoll:
	set(v):
		if doll and doll.changed.is_connected(_wear):
			doll.changed.disconnect(_wear)
		doll = v
		if doll:
			doll.changed.connect(_wear)
		if is_inside_tree():
			_wear()


func _ready() -> void:
	_wear()


func _wear() -> void:
	if not doll:
		return
	sprite_frames = doll.frames()
	play(&"waiting")
