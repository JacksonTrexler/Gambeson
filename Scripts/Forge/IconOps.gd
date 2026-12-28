class_name IconOps
extends Ops

# The Icon tab's verbs on a PixelCanvas (docs/plans/wt12-iconops.md; the pixel editor of IconBuilder.gd): a stroke made with the mouse, the keys or
# the pad, a recipe's line and an agent's `god build icon --for skill:hex --say "pen e0705a 1,1 5,1"` all go through them: the same image, the
# same one "Pixel" event (undo, redo and rewind are the canvas's history), the same recipe line. The target is the canvas; the owner (the thing whose
# icon it is) is the builder's: `--for kind:id`, the Pick button.
#
#   var ops := IconOps.new(canvas, canvas.history)
#   ops.say("pen e0705a 1,1 5,1")        # a pencil stroke through those cells (the cells it visited, a line between each)
#   ops.say("pen mirror white 2,3")      # `mirror` first: the other side too (the Mirror toggle's state when the stroke was made)
#   ops.say("line clear 0,0 9,9")        # a line from the first cell to the last ("clear" erases: right click)
#   ops.say("fill 74b4e8 20,20")         # the cells that touch that one in colour, up to the strokes' edge
# A colour is `clear`, `white`, `black` or hex (rrggbb or rrggbbaa, `#` allowed): any palette swatch's, the eyedrop's own. Choosing a colour, a tool or
# the mirror, the eyedrop, zoom and undo are the canvas's own state or history, not verbs: a stroke's line carries the colour and the mirror it was made with.

const VERB_OF := {&"pencil": &"pen", &"fill": &"fill", &"line": &"line"}  # a canvas tool -> its verb
const TOOL_OF := {&"pen": &"pencil", &"fill": &"fill", &"line": &"line"}


func verbs() -> Dictionary:
	return {
		&"pen": {args = ["colour", "cells"], rest = true, min = 2, each = true, title = PixelCanvas.TITLE, doc = "a pencil stroke: a colour (or clear) through cells x,y x,y; `mirror` first paints the other side too"},
		&"line": {args = ["colour", "cells"], rest = true, min = 2, each = true, title = PixelCanvas.TITLE, doc = "a line from the first cell to the last; `mirror` first paints the other side too"},
		&"fill": {args = ["colour", "cell"], rest = true, min = 2, each = true, title = PixelCanvas.TITLE, doc = "fills the cells touching that cell in colour; `mirror` first fills its mirror too"},
	}


# --- Words

func words_for(_verb: StringName, arg: int, _said: Array = []) -> PackedStringArray:
	if arg != 0:
		return PackedStringArray()
	var out := PackedStringArray(["mirror", "clear"])
	var canvas := target as PixelCanvas
	if canvas:
		for c in canvas.palette:
			if c.a > 0.0:
				out.append(c.to_html(c.a < 1.0))
	return out


func shown(_verb: StringName, word: String) -> String:
	return word if word.length() >= 6 else word.capitalize()


# A colour as its word: clear, white, black, or hex (with its alpha when it has some).
static func word_of(c: Color) -> String:
	if c.a == 0.0:
		return "clear"
	return "white" if c == Color.WHITE else ("black" if c == Color.BLACK else c.to_html(c.a < 1.0))


# The words of a stroke through cells: [mirror,] colour, "x,y" each.
static func words_of_stroke(ink: Color, mirrored: bool, cells: Array) -> Array:
	var out: Array = ["mirror"] if mirrored else []
	out.append(word_of(ink))
	for c: Vector2i in cells:
		out.append("%d,%d" % [c.x, c.y])
	return out


static func colour_of(word: String) -> Variant:
	var w := word.to_lower().trim_prefix("#")
	if w == "clear":
		return Color(0, 0, 0, 0)
	if w == "white" or w == "black":
		return Color.WHITE if w == "white" else Color.BLACK
	if (w.length() == 6 or w.length() == 8) and w.is_valid_hex_number():
		return Color.html(w)
	return null


func plan(verb: StringName, words: Array) -> Dictionary:
	var canvas := target as PixelCanvas
	if canvas == null or canvas.image == null:
		return {why = &"no_room"}
	var w := words.duplicate()
	var mirrored: bool = str(w[0]) == "mirror"
	if mirrored:
		w.pop_front()
	if w.size() < 2:
		return refuse(&"bad_word", verb, 1 if w.size() == 1 else 0)
	var ink: Variant = colour_of(str(w[0]))
	if ink == null:
		return refuse(&"bad_word", verb, 0, str(w[0]))
	var cells: Array[Vector2i] = []
	var rect := Rect2i(Vector2i.ZERO, canvas.image.get_size())
	for c in w.slice(1):
		var xy := str(c).split(",")
		if xy.size() != 2 or not xy[0].is_valid_int() or not xy[1].is_valid_int() or not rect.has_point(Vector2i(int(xy[0]), int(xy[1]))):
			return refuse(&"bad_word", verb, 1, str(c))
		cells.append(Vector2i(int(xy[0]), int(xy[1])))
	if verb == &"fill" and cells.size() > 1:
		return refuse(&"bad_word", verb, 1, str(w[2]))
	var img := canvas.image.duplicate() as Image
	var tool: StringName = TOOL_OF[verb]
	PixelCanvas.stroke_on(img, tool, cells, ink, mirrored)
	return {writes = [["pixels", Marshalls.raw_to_base64(img.get_data())]], shown = [PixelCanvas.NAMES[tool], "Clear" if ink.a == 0.0 else "#" + ink.to_html(false)]}
