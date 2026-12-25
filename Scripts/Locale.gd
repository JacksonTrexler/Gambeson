class_name Locale
extends Resource

# A place units may remember (F132): a set piece within a larger map (the urlo shrine and its yard), as data on the map
# (Battle.locales). A unit remembers it as one place, however many of its tiles it saw.
@export var name := ""
@export var area := Rect2i()  # the tiles it covers
@export var tags: Array[StringName] = []  # what kind of place it is (shrine, camp, ruin...): shared tags, as everything's
@export var rows: PackedStringArray = []  # ground to lay when the map is made, a row a line from the area's corner: a character per tile, a space leaves it as painted
@export var key: Dictionary[String, Terrain] = {}  # what each character of `rows` is
@export var heights: PackedStringArray = []  # a ground's heights (ArenaSetup.ground), laid out like `rows`: a character per tile, "0" to "9" then "a" to "z" the height, a space a tile left to the generator's own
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


const DIGITS := "0123456789abcdefghijklmnopqrstuvwxyz"  # a height's character in `heights`


# The painted height of map cell `c`, or -1 where `heights` leaves it to the generator.
func height_at(c: Vector2i) -> int:
	var at := c - area.position
	if at.x < 0 or at.y < 0 or at.y >= heights.size() or at.x >= heights[at.y].length():
		return -1
	return DIGITS.find(heights[at.y][at.x])


# `ch` written at (x, y) of `lines`, which grow with spaces to reach it.
static func put(lines: PackedStringArray, x: int, y: int, ch: String) -> void:
	while lines.size() <= y:
		lines.append("")
	var row := lines[y]
	lines[y] = row.rpad(x, " ").left(x) + ch + row.substr(x + 1)


# Paints `rows` onto the battle's map (Battle._ready(); w36: the museum's temples). `within`, when it has a size, is the only ground laid (a map's own bounds).
func lay(battle: Battle, within := Rect2i()) -> void:
	for y in rows.size():
		for x in rows[y].length():
			var ch := rows[y][x]
			var c := area.position + Vector2i(x, y)
			if key.has(ch) and (within.size == Vector2i.ZERO or within.has_point(c)):
				battle.paint(c, key[ch])
				if rank > 0:
					battle.tile_ranks[c] = rank
