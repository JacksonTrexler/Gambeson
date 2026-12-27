class_name WorldOps
extends Ops

# The Set piece and Map tabs' verbs (docs/plans/tileparts.md 2.2, 2.7): one layer the painter's clicks, a recipe and an agent's
# `god map Moat paint stone 3,4-8,4 stamp shrine 10,2` all go through. The target is a SetPiece (its ground is `locale`, as big as its rows) or an
# ArenaSetup (its ground is `ground`, made when first painted and dropped when nothing is left on it, as big as the map). Over existing fields only:
# a Locale's rows, key and heights, the map's size and its sides' anchors, the piece's tags and its name.
#
#   var ops := WorldOps.new(map, history)
#   ops.say("paint stone 3,4-8,4 stamp shrine 10,2")   # (a line of several verbs is each of them) two events: "Moat": "Stone", "Stamp": "Shrine", "10,2"
#
# Cells are said `x,y`, `x,y-x2,y2` (every tile of that rectangle) or `all`; `brush 2` after them paints each as a 2x2 (3: 3x3, centred; to 5). `line`
# and `rect` take `brush n` too, and `rect` `outline` (its border only: `rect stone 1,1 6,4 outline brush 2`). Grounds are
# said by id ("stone", a player's "user:bog") or name, `clear` the brush that gives a tile back. A stroke keeps the title its tab always wrote: the
# map's or the piece's name, valued by the ground (and a piece's size word), a shape word after when it isn't a plain brush ("Line", "Rect", "Fill",
# "Brush 2"), so a recipe from before the verbs replays as it did (plain events, by path). Every stroke, stamp and resize is its own recipe line
# (`each`: strokes add up and a resize crops); a verb's words go in canonical (ids, cells as row runs), so a drag and the same cells typed say one line.

const CHARS := "#~,sS&%@+*=o^"  # the key characters a ground takes, in order (a space leaves the tile as it is)
const SIZES: Array[Array] = [[5, "Small"], [9, "Medium"], [24, "Large"]]  # a piece's longer side up to, and its word
const PIECE_MIN := Vector2i(2, 2)  # a set piece's tiles across and down, least and most
const PIECE_MAX := Vector2i(24, 24)
const MAP_MIN := Vector2i(8, 8)  # a map's
const MAP_MAX := Vector2i(96, 96)
const BRUSH_MAX := 5  # the widest brush (the card w97-map-tools: 1 to 5)
const CLEAR := "clear"  # the ground word that gives a tile back
const NOISE := "noise"  # the height word that gives a tile back to the generator
const RING := "ring"  # the anchor word that sends every side back to the ring
const BRUSH := "brush"  # the word before a brush's size
const OUTLINE := "outline"  # the word that makes a rect its border only (filled by default)


func verbs() -> Dictionary:
	return {
		&"name": {args = ["name"], rest = true, min = 0, title = "Name", doc = "what it is called"},
		&"size": {args = ["across", "down"], min = 1, each = true, shared = true, doc = "tiles across and down (12 9 or 12x9): crops or pads"},
		&"tags": {args = ["tag"], rest = true, min = 0, title = "Tags", doc = "a set piece's tags: what calls for it"},
		&"paint": {args = ["ground", "cells"], rest = true, min = 2, each = true, shared = true, doc = "ground on cells (x,y  x,y-x,y  all; brush 2)"},
		&"line": {args = ["ground", "from", "to"], rest = true, min = 3, each = true, shared = true, doc = "ground along a line through the points"},
		&"rect": {args = ["ground", "from", "to", "options"], rest = true, min = 3, each = true, shared = true, doc = "ground over a rectangle (outline: its border only; brush 2: thicker)"},
		&"fill": {args = ["ground", "cell"], min = 1, each = true, shared = true, doc = "ground over the patch round a cell (none: every tile)"},
		&"height": {args = ["height", "cells"], rest = true, min = 2, each = true, shared = true, doc = "a map's height on cells (noise: the generator's)"},
		&"stamp": {args = ["piece", "cell"], each = true, shared = true, title = "Stamp", doc = "a set piece's rows laid from a cell"},
		&"anchor": {args = ["side", "cell"], min = 1, key = 1, shared = true, title = "Anchor", doc = "where a map's side stands (ring: all back)"},
	}


# The lines `god map <name> <words...>` / `god piece` say: the name, then the words (a line of several verbs is each of them).
static func lines_for(thing_name: String, words: Array) -> PackedStringArray:
	var out := PackedStringArray()
	if thing_name != "":
		out.append("name " + thing_name)
	if not words.is_empty():
		out.append(" ".join(PackedStringArray(words.map(func(x: Variant) -> String: return str(x)))))
	return out


# `god map Moat paint stone 3,4 stamp shrine 10,2`: the name is the words before the first verb.
static func split_name(words: Array) -> Array:
	var table := WorldOps.new().verbs()
	var i := 0
	while i < words.size() and not table.has(StringName(str(words[i]).to_lower())):
		i += 1
	return [" ".join(PackedStringArray(words.slice(0, i).map(func(x: Variant) -> String: return str(x)))), words.slice(i)]


# --- What it is painting

func is_map() -> bool:
	return target is ArenaSetup


func ground_path() -> String:
	return "ground" if is_map() else "locale"


func ground() -> Locale:
	return (target as ArenaSetup).ground if is_map() else (target as SetPiece).locale


# The tiles across and down it has.
func bounds() -> Vector2i:
	if is_map():
		return (target as ArenaSetup).size
	var l := ground()
	return l.footprint() if l else Vector2i.ZERO


func thing_name() -> String:
	if is_map():
		return (target as ArenaSetup).name
	return ground().name if ground() else ""


# A stroke's title: the thing's name (the tabs' title since w95/w96).
func stroke_title() -> String:
	return thing_name() if thing_name() != "" else ("Map" if is_map() else "Piece")


# A copy of the ground to change (a map's made when it has none, as big as the map).
func _work() -> Locale:
	var l: Locale = ForgeLog.copy(ground()) if ground() else Locale.new()
	if is_map():
		l.area = Rect2i(Vector2i.ZERO, bounds())
	return l


# The ground as written: its key without what no row uses, and a map's none at all when nothing is painted on it.
func _settled(l: Locale) -> Variant:
	tidy(l)
	if is_map() and l.key.is_empty() and "".join(l.heights).strip_edges() == "":
		return null
	return l


# --- Words

# A line holding several verbs is each of them ("tags hut paint stone 3,4 stamp shrine 10,2"); a name is every word after it, whatever they are.
func expand(line: String) -> PackedStringArray:
	var ws := line.strip_edges().split(" ", false)
	var table := verbs()
	if ws.is_empty() or not table.has(StringName(ws[0].to_lower())) or ws[0].to_lower() == "name":
		return PackedStringArray([line])
	var out := PackedStringArray()
	var cur := PackedStringArray()
	for w in ws:
		if not cur.is_empty() and table.has(StringName(w.to_lower())):
			out.append(" ".join(cur))
			cur = PackedStringArray()
		cur.append(w)
	out.append(" ".join(cur))
	return out


# The tiles a verb would touch (its ghost: what a gesture shows before it is released); [] when it would be refused. Changes nothing.
func ghost(verb: StringName, words: Array) -> Array[Vector2i]:
	var p := _plan(StringName(String(verb).to_lower()), canon(StringName(String(verb).to_lower()), words))
	var out: Array[Vector2i] = []
	if p.why == &"":
		out.assign(p.get("cells", []))
	return out


# A verb's words go in canonical, so a drag and the same cells typed are one line: grounds by id, cells as row runs, a side by its number.
func run(verb: StringName, words: Array) -> Dictionary:
	return super(StringName(String(verb).to_lower()), canon(StringName(String(verb).to_lower()), words))


func canon(verb: StringName, words: Array) -> Array:
	var out := words.map(func(x: Variant) -> String: return str(x))
	if out.is_empty():
		return out
	match verb:
		&"paint", &"line", &"rect", &"fill":
			var g := ground_word(out[0])
			if g != "":
				out[0] = g
			if verb == &"paint":
				var c := _cells(out.slice(1))
				if c.bad == "" and not c.cells.is_empty():
					return [out[0]] + cells_words(c.cells, c.brush)
			if verb == &"rect" and out.size() >= 3 and _cell(out[1]).x >= 0 and _cell(out[2]).x >= 0:
				var a := _cell(out[1])
				var b := _cell(out[2])
				var o := _rect_options(out.slice(3))
				if o.bad == "":
					return [out[0], _cw(a.min(b)), _cw(a.max(b))] + (([OUTLINE] if o.outline else []) + ([BRUSH, str(o.brush)] if o.brush > 1 else []))
		&"height":
			out[0] = out[0].to_lower()
			if out[0] == "x":
				out[0] = NOISE
			var c := _cells(out.slice(1))
			if c.bad == "" and not c.cells.is_empty():
				return [out[0]] + cells_words(c.cells, c.brush)
		&"stamp":
			var p := piece_of(out[0])
			if p:
				out[0] = piece_id(p)
		&"anchor":
			var i := side_of(out[0])
			out[0] = RING if out[0].to_lower() == RING else (str(i + 1) if i >= 0 else out[0])
		&"size":
			if out.size() == 1 and out[0].to_lower().contains("x"):
				return Array(out[0].to_lower().split("x", false))
		&"tags":
			return out.map(func(x: String) -> String: return x.to_lower())
	return out


func words_for(verb: StringName, arg: int, _said: Array = []) -> PackedStringArray:
	match verb:
		&"paint", &"line", &"rect", &"fill":
			if arg == 0:
				return PackedStringArray([CLEAR] + grounds().keys())
			if verb == &"rect" and arg >= 3:
				return PackedStringArray([OUTLINE, BRUSH])
			return PackedStringArray(["0,0", _cw(bounds() - Vector2i.ONE), "all", BRUSH])
		&"height":
			if arg == 0:
				return PackedStringArray([NOISE] + range(ArenaTuning.current().max_height + 1).map(func(i: int) -> String: return str(i)))
			return PackedStringArray(["0,0", _cw(bounds() - Vector2i.ONE), "all", BRUSH])
		&"stamp":
			if arg == 0:
				return PackedStringArray(SetPieces.current().all().filter(func(p: SetPiece) -> bool: return p.locale != null).map(piece_id))
			return PackedStringArray(["0,0"])
		&"anchor":
			if arg == 0 and is_map():
				var out := PackedStringArray()
				for i in (target as ArenaSetup).sides.size():
					out.append(str(i + 1))
				out.append(RING)
				return out
			return PackedStringArray(["0,0"])
		&"size":
			var lo := MAP_MIN if is_map() else PIECE_MIN
			var hi := MAP_MAX if is_map() else PIECE_MAX
			return PackedStringArray([str(lo[arg]), str(hi[arg])])
		&"tags":
			return PackedStringArray(SetPieces.current().known_tags().map(func(t: StringName) -> String: return String(t)))
	return PackedStringArray()


func shown(verb: StringName, word: String) -> String:
	match verb:
		&"paint", &"line", &"rect", &"fill":
			var t: Terrain = grounds().get(word)
			return t.name if t else "Clear"
		&"height":
			return "Noise" if word == NOISE else "Height %s" % word
		&"stamp":
			var p := piece_of(word)
			return p.locale.name if p else word
	return word.capitalize()


func words_of(verb: StringName, value: Variant) -> Array:
	match verb:
		&"size":
			return [str(value.x), str(value.y)]
		&"tags", &"name":
			return Array(value).map(func(x: Variant) -> String: return str(x)) if value is Array else Array(str(value).split(" ", false))
	return [str(value)]


# Every ground a brush can lay, by the word it is said by: the game's by file id, the player's as `user:<id>` (R26), in Content's order.
static func grounds() -> Dictionary:
	if _grounds_read != Content.stamp:
		_grounds_read = Content.stamp
		_grounds.clear()
		for path in Content.all(&"terrain"):
			var t := Content.load_path(path) as Terrain
			if t:
				_grounds[("user:" if path.begins_with("user://") else "") + path.get_file().get_basename()] = t
	return _grounds


static var _grounds := {}
static var _grounds_read := -1


# The word a ground is said by (its id, `clear`), from an id, a name or a word of either; "" when it names none.
static func ground_word(word: String) -> String:
	var w := word.to_lower()
	if w in [CLEAR, "none", "x"]:
		return CLEAR
	var all := grounds()
	if all.has(w):
		return w
	for id: String in all:
		var t: Terrain = all[id]
		if Catalogue.id_of(t.name) == Catalogue.id_of(w) or id.trim_prefix("user:") == w:
			return id
	return ""


# The word for ground `t` (null: clear).
static func word_of(t: Terrain) -> String:
	if t == null:
		return CLEAR
	var all := grounds()
	for id: String in all:
		if all[id] == t or (t.resource_path != "" and all[id].resource_path == t.resource_path):
			return id
	return ground_word(t.name)


# The set piece said by `word`: its file's id, or its name as an id ("Pillared Hall ??" is pillared_hall).
static func piece_of(word: String) -> SetPiece:
	var w := Catalogue.id_of(word)
	for p in SetPieces.current().all():
		if p.locale and (piece_id(p) == w or Catalogue.id_of(p.locale.name) == w):
			return p
	return null


static func piece_id(p: SetPiece) -> String:
	if p.resource_path != "" and not p.resource_path.contains("::"):
		return p.resource_path.get_file().get_basename()
	return Catalogue.id_of(p.locale.name)


# The side said by `word`: its number from 1, or its faction's id or name; -1 when none.
func side_of(word: String) -> int:
	if not is_map():
		return -1
	var sides := (target as ArenaSetup).sides
	if word.is_valid_int() and int(word) >= 1 and int(word) <= sides.size():
		return int(word) - 1
	for i in sides.size():
		var f := sides[i].faction
		if f and (Catalogue.id_of(f.name) == Catalogue.id_of(word) or f.resource_path.get_file().get_basename() == word.to_lower()):
			return i
	return -1


# --- Cells

static func _cw(c: Vector2i) -> String:
	return "%d,%d" % [c.x, c.y]


# "x,y" as a cell, or (-1, -1).
static func _cell(word: String) -> Vector2i:
	var p := word.split(",")
	if p.size() != 2 or not p[0].strip_edges().is_valid_int() or not p[1].strip_edges().is_valid_int():
		return Vector2i(-1, -1)
	var c := Vector2i(int(p[0]), int(p[1]))
	return c if c.x >= 0 and c.y >= 0 else Vector2i(-1, -1)


# Cell words as cells (in bounds) and the brush: {cells: Array[Vector2i], brush: int, bad: the first word that isn't one}.
func _cells(words: Array) -> Dictionary:
	var out: Array[Vector2i] = []
	var brush := 1
	var b := Rect2i(Vector2i.ZERO, bounds())
	var i := 0
	while i < words.size():
		var w := str(words[i]).to_lower()
		if w == BRUSH:
			if i + 1 >= words.size() or not words[i + 1].is_valid_int() or int(words[i + 1]) < 1 or int(words[i + 1]) > BRUSH_MAX:
				return {cells = out, brush = brush, bad = words[i + 1] if i + 1 < words.size() else w}
			brush = int(words[i + 1])
			i += 2
			continue
		if w == "all":
			for y in b.size.y:
				for x in b.size.x:
					out.append(Vector2i(x, y))
		elif w.contains("-"):
			var a := _cell(w.get_slice("-", 0))
			var z := _cell(w.get_slice("-", 1))
			if a.x < 0 or z.x < 0:
				return {cells = out, brush = brush, bad = w}
			for y in range(mini(a.y, z.y), maxi(a.y, z.y) + 1):
				for x in range(mini(a.x, z.x), maxi(a.x, z.x) + 1):
					out.append(Vector2i(x, y))
		else:
			var c := _cell(w)
			if c.x < 0:
				return {cells = out, brush = brush, bad = w}
			out.append(c)
		i += 1
	return {cells = out.filter(func(c: Vector2i) -> bool: return b.has_point(c)), brush = brush, bad = ""}


# A rect's words after its corners: {outline: bool, brush: int, bad: the first word that isn't one}.
func _rect_options(words: Array) -> Dictionary:
	var out := {outline = false, brush = 1, bad = ""}
	var i := 0
	while i < words.size():
		var w := str(words[i]).to_lower()
		if w == OUTLINE:
			out.outline = true
		elif w == BRUSH and i + 1 < words.size() and str(words[i + 1]).is_valid_int() and int(words[i + 1]) >= 1 and int(words[i + 1]) <= BRUSH_MAX:
			out.brush = int(words[i + 1])
			i += 1
		else:
			out.bad = str(words[i + 1]) if w == BRUSH and i + 1 < words.size() else str(words[i])
			return out
		i += 1
	return out


# The border tiles of the rectangle between a and z.
static func outline_cells(a: Vector2i, z: Vector2i) -> Array[Vector2i]:
	var lo := a.min(z)
	var hi := a.max(z)
	var out: Array[Vector2i] = []
	for y in range(lo.y, hi.y + 1):
		for x in range(lo.x, hi.x + 1):
			if x == lo.x or x == hi.x or y == lo.y or y == hi.y:
				out.append(Vector2i(x, y))
	return out


# Cells as the fewest words: each row's runs ("3,4-8,4"), rows in order, the brush after.
static func cells_words(cells: Array, brush := 1) -> Array:
	var seen := {}
	for c: Vector2i in cells:
		seen[c] = true
	var sorted: Array = seen.keys()
	sorted.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x))
	var out: Array = []
	var i := 0
	while i < sorted.size():
		var a: Vector2i = sorted[i]
		var z := a
		while i + 1 < sorted.size() and sorted[i + 1] == z + Vector2i.RIGHT:
			i += 1
			z = sorted[i]
		out.append(_cw(a) if z == a else "%s-%s" % [_cw(a), _cw(z)])
		i += 1
	if brush > 1:
		out.append_array([BRUSH, str(brush)])
	return out


# Each cell as a brush of `size` lays it (2: it and right and down; 3: centred), in bounds.
func _brushed(cells: Array, size: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var b := Rect2i(Vector2i.ZERO, bounds())
	var lo := -(size - 1) / 2
	for c: Vector2i in cells:
		for dy in size:
			for dx in size:
				var at := c + Vector2i(lo + dx, lo + dy)
				if b.has_point(at) and at not in out:
					out.append(at)
	return out


# The cells of a line from a to b (Bresenham).
static func line_cells(a: Vector2i, b: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var d := Vector2i(absi(b.x - a.x), -absi(b.y - a.y))
	var s := Vector2i(1 if a.x < b.x else -1, 1 if a.y < b.y else -1)
	var err := d.x + d.y
	var c := a
	while true:
		out.append(c)
		if c == b:
			break
		var e2 := 2 * err
		if e2 >= d.y:
			err += d.y
			c.x += s.x
		if e2 <= d.x:
			err += d.x
			c.y += s.y
	return out


# The patch of `l` round `at`: the tiles reached through neighbours holding the same character.
func _patch(l: Locale, at: Vector2i) -> Array[Vector2i]:
	var b := Rect2i(Vector2i.ZERO, bounds())
	var want := _char_at(l.rows, at)
	var out: Array[Vector2i] = []
	var seen := {at: true}
	var todo: Array[Vector2i] = [at]
	while not todo.is_empty():
		var c: Vector2i = todo.pop_back()
		out.append(c)
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n: Vector2i = c + d
			if b.has_point(n) and not seen.has(n) and _char_at(l.rows, n) == want:
				seen[n] = true
				todo.append(n)
	return out


static func _char_at(lines: PackedStringArray, c: Vector2i) -> String:
	return lines[c.y][c.x] if c.y < lines.size() and c.x < lines[c.y].length() else " "


# --- The plans

func plan(verb: StringName, words: Array) -> Dictionary:
	match verb:
		&"name":
			var n := " ".join(PackedStringArray(words))
			return {writes = [["name" if is_map() else "locale/name", n]], shown = [n]}
		&"tags":
			if is_map():
				return refuse(&"no_room")
			var tags: Array[StringName] = []
			for w: String in words:
				if StringName(w) not in tags:
					tags.append(StringName(w))
			return {writes = [["tags", tags]], shown = words}
		&"size":
			return _plan_size(words)
		&"paint", &"line", &"rect", &"fill":
			return _plan_ground(verb, words)
		&"height":
			return _plan_height(words)
		&"stamp":
			return _plan_stamp(words)
		&"anchor":
			return _plan_anchor(words)
	return {why = &"unknown"}


func _plan_size(words: Array) -> Dictionary:
	if words.size() < 2 or not str(words[0]).is_valid_int() or not str(words[1]).is_valid_int():
		return refuse(&"bad_word", &"size", 0 if words.is_empty() or not str(words[0]).is_valid_int() else 1, str(words[-1]))
	var to := Vector2i(int(words[0]), int(words[1]))
	var lo := MAP_MIN if is_map() else PIECE_MIN
	var hi := MAP_MAX if is_map() else PIECE_MAX
	if to != to.clamp(lo, hi):
		return refuse(&"bad_word", &"size", 0 if to.x != clampi(to.x, lo.x, hi.x) else 1, str(to.x if to.x != clampi(to.x, lo.x, hi.x) else to.y))
	var shape := [str(to.x), str(to.y)]
	if not is_map():
		var l := _work()
		l.rows = _cropped(l.rows, to, true)
		return {writes = [["locale", _settled(l)]], shown = [size_word(to)], title = stroke_title()}
	var s: ArenaSetup = target
	var writes: Array = [["size", to]]
	if s.ground:
		var l: Locale = ForgeLog.copy(s.ground)
		l.rows = _cropped(l.rows, to, false)
		l.heights = _cropped(l.heights, to, false)
		l.area = Rect2i(Vector2i.ZERO, to)
		writes.append(["ground", _settled(l)])
	if s.sides.any(func(x: ArenaSide) -> bool: return x.anchor.x >= 0 and not Rect2i(Vector2i.ZERO, to).has_point(x.anchor)):
		var sides: Array = ForgeLog.copy(s.sides)
		for x: ArenaSide in sides:
			if x.anchor.x >= 0 and not Rect2i(Vector2i.ZERO, to).has_point(x.anchor):
				x.anchor = Vector2i(-1, -1)  # (a side cropped off the map goes back to the ring)
		writes.append(["sides", sides])
	return {writes = writes, shown = ["x".join(PackedStringArray(shape))], title = "Size"}


# Lines cut to `to` (and, `pad`, filled out to it with spaces: a piece's rows are its footprint; a map's are only what is painted).
static func _cropped(lines: PackedStringArray, to: Vector2i, pad: bool) -> PackedStringArray:
	var out := PackedStringArray()
	for y in (to.y if pad else mini(to.y, lines.size())):
		var r: String = lines[y] if y < lines.size() else ""
		out.append(r.left(to.x) + (" ".repeat(maxi(to.x - r.length(), 0)) if pad else ""))
	return out


func _plan_ground(verb: StringName, words: Array) -> Dictionary:
	var gw := ground_word(str(words[0]))
	if gw == "":
		return refuse(&"bad_word", verb, 0, str(words[0]))
	var t: Terrain = null if gw == CLEAR else grounds()[gw]
	var l := _work()
	var cells: Array[Vector2i] = []
	var shape := ""
	match verb:
		&"paint":
			var c := _cells(words.slice(1))
			if c.bad != "":
				return refuse(&"bad_word", verb, 1, c.bad)
			cells = _brushed(c.cells, c.brush)
			shape = "" if c.brush == 1 else "Brush %d" % c.brush
		&"line":
			var pts: Array[Vector2i] = []
			var brush := 1
			var i := 1
			while i < words.size():
				if str(words[i]).to_lower() == BRUSH and i + 1 < words.size() and str(words[i + 1]).is_valid_int():
					brush = clampi(int(words[i + 1]), 1, BRUSH_MAX)
					i += 2
					continue
				var p := _cell(str(words[i]))
				if p.x < 0:
					return refuse(&"bad_word", verb, mini(i, 2), str(words[i]))
				pts.append(p)
				i += 1
			if pts.size() < 2:
				return refuse(&"bad_word", verb, 2, "")
			var along: Array = []
			for j in pts.size() - 1:
				along.append_array(line_cells(pts[j], pts[j + 1]))
			cells = _brushed(along, brush)
			shape = "Line" if brush == 1 else "Line %d" % brush
		&"rect":
			var a := _cell(str(words[1]))
			var z := _cell(str(words[2]))
			if a.x < 0 or z.x < 0:
				return refuse(&"bad_word", verb, 1 if a.x < 0 else 2, str(words[1] if a.x < 0 else words[2]))
			var o := _rect_options(words.slice(3))
			if o.bad != "":
				return refuse(&"bad_word", verb, 3, o.bad)
			cells = _brushed(outline_cells(a, z) if o.outline else _cells(["%s-%s" % [_cw(a), _cw(z)]]).cells, o.brush)
			shape = ("Outline" if o.outline else "Rect") + ("" if o.brush == 1 else " %d" % o.brush)
		&"fill":
			if words.size() > 1:
				var at := _cell(str(words[1]))
				if at.x < 0 or not Rect2i(Vector2i.ZERO, bounds()).has_point(at):
					return refuse(&"bad_word", verb, 1, str(words[1]))
				cells = _patch(l, at)
			else:
				cells = _cells(["all"]).cells
			shape = "Fill"
	if cells.is_empty():
		return refuse(&"no_room")
	var ch := " " if t == null else key_for(l, t)
	if ch == "":
		return refuse(&"no_room")
	for c in cells:
		Locale.put(l.rows, c.x, c.y, ch)
	var said: Array = [shown(&"paint", gw)]
	if not is_map():
		said.append(size_word(bounds()))
	if shape != "":
		said.append(shape)
	return {writes = [[ground_path(), _settled(l)]], shown = said, title = stroke_title(), cells = cells}


func _plan_height(words: Array) -> Dictionary:
	if not is_map():
		return refuse(&"no_room")
	var hw := str(words[0]).to_lower()
	var top := mini(ArenaTuning.current().max_height, Locale.DIGITS.length() - 1)
	if hw != NOISE and (not hw.is_valid_int() or int(hw) < 0 or int(hw) > top):
		return refuse(&"bad_word", &"height", 0, hw)
	var c := _cells(words.slice(1))
	if c.bad != "":
		return refuse(&"bad_word", &"height", 1, c.bad)
	var cells := _brushed(c.cells, c.brush)
	if cells.is_empty():
		return refuse(&"no_room")
	var l := _work()
	for at in cells:
		Locale.put(l.heights, at.x, at.y, " " if hw == NOISE else Locale.DIGITS[int(hw)])
	var said: Array = [shown(&"height", hw)]
	if c.brush > 1:
		said.append("Brush %d" % c.brush)
	return {writes = [["ground", _settled(l)]], shown = said, title = stroke_title(), cells = cells}


# A set piece's rows (and heights, on a map) laid with their corner at a cell, cut to the edges; its grounds join the key.
func _plan_stamp(words: Array) -> Dictionary:
	var p := piece_of(str(words[0]))
	if p == null:
		return refuse(&"bad_word", &"stamp", 0, str(words[0]))
	var at := _cell(str(words[1]))
	var b := Rect2i(Vector2i.ZERO, bounds())
	if at.x < 0 or not b.has_point(at):
		return refuse(&"bad_word", &"stamp", 1, str(words[1]))
	var l := _work()
	var src := p.locale
	var placed: Array[Vector2i] = []
	for y in src.rows.size():
		for x in src.rows[y].length():
			var ch := src.rows[y][x]
			var c := at + Vector2i(x, y)
			if ch == " " or not src.key.has(ch) or not b.has_point(c):
				continue
			var mine := key_for(l, src.key[ch])
			if mine == "":
				return refuse(&"no_room")
			Locale.put(l.rows, c.x, c.y, mine)
			placed.append(c)
	if is_map():
		for y in src.heights.size():
			for x in src.heights[y].length():
				var c := at + Vector2i(x, y)
				if src.heights[y][x] != " " and b.has_point(c):
					Locale.put(l.heights, c.x, c.y, src.heights[y][x])
	return {writes = [[ground_path(), _settled(l)]], shown = [src.name, _cw(at)], cells = placed}


func _plan_anchor(words: Array) -> Dictionary:
	if not is_map():
		return refuse(&"no_room")
	var s: ArenaSetup = target
	var sides: Array = ForgeLog.copy(s.sides)
	if str(words[0]) == RING:
		for x: ArenaSide in sides:
			x.anchor = Vector2i(-1, -1)
		return {writes = [["sides", sides]], shown = ["Ring"], title = "Anchor"}
	var i := side_of(str(words[0]))
	if i < 0:
		return refuse(&"bad_word", &"anchor", 0, str(words[0]))
	var at := _cell(str(words[1])) if words.size() > 1 else Vector2i(-1, -1)
	if at.x < 0 or not Rect2i(Vector2i.ZERO, s.size).has_point(at):
		return refuse(&"bad_word", &"anchor", 1, str(words[1]) if words.size() > 1 else "")
	(sides[i] as ArenaSide).anchor = at
	return {writes = [["sides", sides]], shown = [s.sides[i].faction.name if s.sides[i].faction else "Side %d" % (i + 1)], title = "Anchor", cells = [at]}  # (the tab's title: the side is the value)


# --- The ground's key

# The key character of `t` in `l` (made when it has none: the first of CHARS no ground has), or "" when there is none left.
static func key_for(l: Locale, t: Terrain) -> String:
	for k in l.key:
		if l.key[k] == t or (t.resource_path != "" and l.key[k] and l.key[k].resource_path == t.resource_path):
			return k
	for ch in CHARS:
		if not l.key.has(ch):
			l.key[ch] = t
			return ch
	return ""


# The key without the characters no row uses.
static func tidy(l: Locale) -> void:
	var used := "".join(l.rows)
	for k in l.key.keys():
		if not used.contains(k):
			l.key.erase(k)


# "Small", "Medium" or "Large": how big a piece of this size is called.
static func size_word(size: Vector2i) -> String:
	for s in SIZES:
		if maxi(size.x, size.y) <= int(s[0]):
			return s[1]
	return SIZES[-1][1]


# --- What the painter's gestures say (the tabs' skin: a drag, a line, a box, a click)

# The line a gesture says: `tool` ground or height (or anchor: `value` the side, its last cell where it stands), `value` its word, `shape` brush, line, rect or outline, `cells` the cells it went over (a line's and a
# box's first and last are its ends), `size` the brush.
static func stroke(tool: StringName, value: String, shape: StringName, cells: Array, size := 1) -> Array:
	if cells.is_empty():
		return []
	var a: Vector2i = cells[0]
	var z: Vector2i = cells[-1]
	var brush: Array = [BRUSH, str(size)] if size > 1 else []
	if tool == &"anchor":
		return [&"anchor", [value, _cw(z)]]
	if tool == &"stamp":  # (a piece's id, laid from the cell)
		return [&"stamp", [value, _cw(z)]]
	if tool == &"height":
		match shape:
			&"line":
				return [&"height", [value] + cells_words(line_cells(a, z), size)]
			&"rect":
				return [&"height", [value, "%s-%s" % [_cw(a.min(z)), _cw(a.max(z))]] + brush]
			&"outline":
				return [&"height", [value] + cells_words(outline_cells(a, z), size)]
		return [&"height", [value] + cells_words(cells, size)]
	match shape:
		&"line":
			return [&"line", [value, _cw(a), _cw(z)] + brush]
		&"rect":
			return [&"rect", [value, _cw(a), _cw(z)] + brush]
		&"outline":
			return [&"rect", [value, _cw(a), _cw(z), OUTLINE] + brush]
		&"fill":
			return [&"fill", [value, _cw(a)]]
	return [&"paint", [value] + cells_words(cells, size)]
