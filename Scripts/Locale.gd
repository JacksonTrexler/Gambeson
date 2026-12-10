class_name Locale
extends Resource

# A place units may remember (F132): a set piece within a larger map (the urlo shrine and its yard), as data on the map
# (Battle.locales). A unit remembers it as one place, however many of its tiles it saw.
@export var name := ""
@export var area := Rect2i()  # the tiles it covers
@export var tags: Array[StringName] = []  # what kind of place it is (shrine, camp, ruin...): shared tags, as everything's
@export var rows: PackedStringArray = []  # ground to lay when the map is made, a row a line from the area's corner: a character per tile, a space leaves it as painted
@export var key: Dictionary[String, Terrain] = {}  # what each character of `rows` is
@export var rank := 0  # above 0: the rank (Battle.tile_ranks) of every tile it lays, over its terrain's own (a void pit set piece's reach)


func covers(c: Vector2i) -> bool:
	return area.has_point(c)


# The tiles `rows` span (the area's size when it has no rows).
func footprint() -> Vector2i:
	if rows.is_empty():
		return area.size
	var w := 0
	for r in rows:
		w = maxi(w, r.length())
	return Vector2i(w, rows.size())


func center() -> Vector2i:
	return area.position + area.size / 2


# Paints `rows` onto the battle's map (Battle._ready(); w36: the museum's temples).
func lay(battle: Battle) -> void:
	for y in rows.size():
		for x in rows[y].length():
			var ch := rows[y][x]
			if key.has(ch):
				battle.paint(area.position + Vector2i(x, y), key[ch])
				if rank > 0:
					battle.tile_ranks[area.position + Vector2i(x, y)] = rank
