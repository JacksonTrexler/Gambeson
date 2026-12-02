class_name Locale
extends Resource

# A place units may remember (F132): a set piece within a larger map (the urlo shrine and its yard), as data on the map
# (Battle.locales). A unit remembers it as one place, however many of its tiles it saw.
@export var name := ""
@export var area := Rect2i()  # the tiles it covers
@export var tags: Array[StringName] = []  # what kind of place it is (shrine, camp, ruin...): shared tags, as everything's


func covers(c: Vector2i) -> bool:
	return area.has_point(c)


func center() -> Vector2i:
	return area.position + area.size / 2
