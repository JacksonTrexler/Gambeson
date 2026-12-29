class_name SetPieces
extends Resource

# The one set-piece generator (Tuning/setpieces.tres: Inspector): give it tags and a Battle, it lays whatever pieces answer them, as
# Locales a unit remembers (Locale; Battle.locales) and scattered ground. The Arena's modifiers and the Danger Zone skill's Point of
# Interest both call make(); any scenario or map may. Guesses until tuned in play (F185).
@export var pieces: Array[SetPiece] = []
@export var tries := 60  # placements tried for a piece before it is given up on
@export var spacing := 1  # tiles kept empty between two pieces

static var _current: SetPieces
static var trying: SetPiece  # a piece a forge is trying out: laid once, by the next make(), whatever its tags, then forgotten
var _files: Array[SetPiece] = []  # the folders' pieces, read again when Content.stamp moves
var _read := -1


static func current() -> SetPieces:
	if _current == null:
		_current = load("res://Tuning/setpieces.tres")
	return _current


# Every piece in its fixed order: the inline ones, then SetPieces/ and the player's folder, each by file name. A file that won't load, or whose
# player scan fails (Content), is left out.
func all() -> Array[SetPiece]:
	if _read != Content.stamp:
		_read = Content.stamp
		_files.clear()
		for path in Content.all(&"setpiece"):
			var p := Content.load_path(path) as SetPiece
			if p:
				_files.append(p)
	return pieces + _files


# Every tag some piece answers to (the Arena setup screen's list).
func known_tags() -> Array[StringName]:
	var out: Array[StringName] = []
	for p in all():
		for t in p.tags:
			if t not in out:
				out.append(t)
	return out


# The ground make() would lay for `tags`, as resource paths: each answering piece's locale key then its scatter, no repeats (GroundLayer.warm_first).
func terrains_for(tags: Array) -> PackedStringArray:
	var out := PackedStringArray()
	for p in all():
		if not p.tags.any(func(t: StringName) -> bool: return t in tags):
			continue
		var ts: Array = p.locale.key.values() if p.locale else []
		ts.append(p.terrain)
		for t: Terrain in ts:
			if t and t.resource_path and not t.resource_path in out:
				out.append(t.resource_path)
	return out


# Lays what `tags` call for on `battle`. `where` (all optional): bounds (Rect2i, default the map's used rect), at (Vector2i: one piece per matching entry, centred
# on this cell, no search), keep_clear (Array[Vector2i]) and clear (radius round each, in tiles), used (Array[Rect2i]
# of places already taken; grows as pieces are placed), size (Vector2i: overrides a piece's footprint).
# Returns {pieces: Array[Locale], scatters: int}.
func make(battle: Battle, tags: Array, rng: RandomNumberGenerator, where := {}) -> Dictionary:
	var bounds: Rect2i = where.get("bounds", battle.map.get_used_rect())
	var keep: Array = where.get("keep_clear", [])
	var clear: float = where.get("clear", 0.0)
	var used: Array = where.get("used", [])
	var made: Array[Locale] = []
	var scatters := 0
	var on := all()
	var tried := trying
	trying = null
	if tried:
		on = on.duplicate()
		on.append(tried)
	for p in on:
		if p != tried and not p.tags.any(func(t: StringName) -> bool: return t in tags):
			continue
		var places: Array[Locale] = []
		if p.locale:
			for n in 1 if where.has("at") else rng.randi_range(p.count.x, p.count.y):  # (`at` names the one place)
				var l := _place(battle, p.locale, bounds, keep, clear, used, rng, where)
				if l:
					places.append(l)
					made.append(l)
		if p.terrain and p.share > 0.0:
			var cells: Array[Vector2i] = []
			if p.locale:
				for l in places:
					cells.append_array(_cells(l.area))
			else:
				for c in _cells(bounds):
					if not _near(c, keep, clear) and not used.any(func(r: Rect2i) -> bool: return r.has_point(c)):
						cells.append(c)
			for c in cells:
				if rng.randf() < p.share:
					if &"illusion" in p.terrain.tags:
						battle.lay_mirage(c, p.terrain)  # an illusion is laid over the ground, as ambient trickery (the terrain's level), lasting
					else:
						battle.paint(c, p.terrain)
					scatters += 1
	return {pieces = made, scatters = scatters}


func _place(battle: Battle, proto: Locale, bounds: Rect2i, keep: Array, clear: float, used: Array, rng: RandomNumberGenerator, where: Dictionary) -> Locale:
	var sz: Vector2i = where.get("size", proto.footprint())
	var box := Rect2i()
	if where.has("at"):
		box = Rect2i(Vector2i(where.at) - sz / 2, sz).intersection(bounds)
	else:
		var slack := bounds.size - sz - Vector2i(2, 2)
		if slack.x < 0 or slack.y < 0:
			return null
		for i in tries:
			var cand := Rect2i(bounds.position + Vector2i(1, 1) + Vector2i(rng.randi_range(0, slack.x), rng.randi_range(0, slack.y)), sz)
			if used.any(func(r: Rect2i) -> bool: return r.grow(spacing).intersects(cand)):
				continue
			if keep.any(func(a: Vector2i) -> bool: return Vector2(a).distance_to(Vector2(cand.get_center())) <= clear + maxf(sz.x, sz.y) * 0.5):
				continue
			box = cand
			break
	if box.size == Vector2i.ZERO:
		return null
	var l: Locale = proto.duplicate()
	l.area = box
	l.lay(battle)
	battle.locales.append(l)
	used.append(box)
	return l


func _cells(r: Rect2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for x in range(r.position.x, r.end.x):
		for y in range(r.position.y, r.end.y):
			out.append(Vector2i(x, y))
	return out


func _near(c: Vector2i, points: Array, clear: float) -> bool:
	return points.any(func(a: Vector2i) -> bool: return Vector2(a).distance_to(Vector2(c)) <= clear)
