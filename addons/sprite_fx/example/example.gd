extends Node2D

# Every preset in effects/ on a sprite of its own; click a sprite to play its effect on a ghost copy (it stays put to play again).

const DIR := "res://addons/sprite_fx/effects/"


func _ready() -> void:
	var x := 100.0
	for f in DirAccess.get_files_at(DIR):
		if not f.ends_with(".tres"):
			continue
		var s := Sprite2D.new()
		s.texture = load("res://icon.svg") if ResourceLoader.exists("res://icon.svg") else PlaceholderTexture2D.new()
		s.scale = Vector2(0.5, 0.5)
		s.position = Vector2(x, 200)
		s.set_meta("fx", load(DIR + f))
		add_child(s)
		var label := Label.new()
		label.text = f.get_basename()
		label.position = Vector2(x - 30, 280)
		add_child(label)
		x += 160.0


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed:
		for s in get_children():
			if s is Sprite2D and s.get_rect().has_point(s.to_local(e.position)):
				SpriteFX.play_on_ghost(s.get_meta("fx"), s, self)
