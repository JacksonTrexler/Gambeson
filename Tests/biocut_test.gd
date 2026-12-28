extends Test

# Bioforge's Cut tab (docs/plans/bio-cut.md): a sprite cut into folk parts by verbs the screen's gestures say, holes a covering part left filled
# cheaply, and parts saved the way uv.py check wants them.

const SKIRMISHER := "res://Assets/sorted/sheet-base-sprites-void-shades-monsters-auto/unit-skirmisher.png"
const SCRATCH := "user://test_biocut/"


func _state(d: CutDoc) -> Dictionary:
	return {source = d.source, tones = d.tones, masks = d.masks.duplicate(true), overs = d.overs.duplicate(true), holes = d.holes.duplicate(true)}


func _same(a: Dictionary, b: Dictionary) -> bool:
	return var_to_str(a) == var_to_str(b)


# A gesture on the canvas: press on the first cell, drag over the rest, release on the last.
func _gesture(t: BioforgeCut, tool: String, slot: String, cells: Array) -> void:
	t.tool = tool
	t.slot = slot
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = t.pos_of(cells[0])
	t._canvas_input(press)
	for c: Vector2i in cells.slice(1):
		var m := InputEventMouseMotion.new()
		m.position = t.pos_of(c)
		t._canvas_input(m)
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.position = t.pos_of(cells.back())
	t._canvas_input(up)


# Every gesture and button says the line an agent would: the same doc after, one event, undo back, redo the same; bad words offer near ones.
func test_gestures_and_lines_are_one() -> void:
	var t := BioforgeCut.new()
	tree.root.add_child(t)
	t.canvas.size = Vector2(400, 420)
	var d := CutDoc.new()
	var o := CutOps.new(d, ForgeLog.new())
	for l in ["import " + SKIRMISHER, "guess"]:
		t.say(l)
		o.say(l)
	ok(_same(_state(t.doc), _state(d)) and d.mask("helmet").has(1) and d.mask("weapon").has(1), "import and guess: the same cut; the guess finds a helmet and a weapon")
	var rows := [
		["box", "helmet", [Vector2i(2, 5), Vector2i(3, 5), Vector2i(3, 6)], "box helmet 2,5 3,6"],
		["paint", "hair", [Vector2i(6, 5), Vector2i(7, 5), Vector2i(9, 4)], "paint hair 6,5 7,5 9,4"],
		["erase", "", [Vector2i(5, 0), Vector2i(6, 0)], "erase 5,0 6,0"],
		["hole", "hair", [Vector2i(5, 1), Vector2i(6, 1)], "hole hair 5,1 6,1"],
		["brush", "hair", [Vector2i(7, 1)], "brush hair #5a3a20 7,1"],
		["button", "hair", [], "fill hair continue"],
	]
	for r: Array in rows:
		var before := _state(t.doc)
		var n := t.history.cursor
		if r[0] == "button":
			t.slot = r[1]
			t.fill_how = "continue"
			(t.find_child("Fillslot", true, false) as Button).pressed.emit()
		else:
			t.brush_colour = Color("#5a3a20")
			_gesture(t, r[0], r[1], r[2])
		o.say(r[3])
		var after := _state(t.doc)
		ok(_same(after, _state(d)), "%s: the gesture is the line `%s`" % [r[0], r[3]])
		ok(t.history.cursor == n + 1 and not _same(before, after), "%s: one event" % r[0])
		t.undo()
		ok(_same(_state(t.doc), before), "%s: undo puts it back" % r[0])
		t.redo()
		ok(_same(_state(t.doc), after), "%s: redo again" % r[0])
	var hair := t.doc.layer("hair")
	ok(hair.get_pixel(5, 1).a > 0 and hair.get_pixel(6, 1).a > 0 and hair.get_pixel(5, 2).a == 0, "the fill reaches the hole marked, not past it")
	var n2 := t.history.cursor
	for bad: Array in [["box hed 1,1 2,2", "head"], ["fill hair smear", "mirror"], ["paint hair 99,1", "0,0"], ["gues", "guess"]]:
		var r := t.say(bad[0])
		ok(not r.ok and bad[1] in r.near and t.history.cursor == n2, "`%s` changes nothing and offers %s (%s)" % [bad[0], bad[1], r.near])
	t.free()


func _pattern(path: String, h: int, f: Callable) -> void:
	var img := Image.create_empty(7, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in 7:
			img.set_pixel(x, y, f.call(x, y))
	DirAccess.make_dir_recursive_absolute(SCRATCH)
	img.save_png(path)


# A known image with a hole: mirror gives back a symmetric picture's hidden half, continue a checked one's hidden cells (its period-2
# rows carried on, not smeared).
func test_fill_estimates() -> void:
	var sym := SCRATCH + "sym.png"
	_pattern(sym, 4, func(x: int, y: int) -> Color: return Color8(20 + 40 * absi(x - 3), 20 + 50 * y, 100))
	var stripes := SCRATCH + "stripes.png"
	_pattern(stripes, 8, func(x: int, y: int) -> Color: return Color8(20 + 30 * x, 60 + 20 * (y % 2), 90))
	for case: Array in [[sym, "mirror", ["5,1", "6,1", "5,2", "6,2", "4,3"]], [stripes, "continue", ["2,3", "2,4", "4,0", "6,6"]]]:
		var d := CutDoc.new()
		var o := CutOps.new(d, ForgeLog.new())
		o.say("import " + case[0])
		o.say("box torso 0,0 6,%d" % (d.h - 1))
		o.say("hole torso " + " ".join(PackedStringArray(case[2])))
		var r := o.say("fill torso " + case[1])
		var lay := d.layer("torso")
		var right := 0
		for w: String in case[2]:
			var c := Vector2i(int(w.get_slice(",", 0)), int(w.get_slice(",", 1)))
			var want := d.src.get_pixel(c.x, c.y)
			if lay.get_pixel(c.x, c.y).is_equal_approx(want) and d.over("torso")[(c.y * d.w + c.x) * 4 + 3] == 255:
				right += 1
		ok(r.ok and right == case[2].size(), "%s fills its %d hidden cells with the pixels hidden there (%d right)" % [case[1], case[2].size(), right])


# The example recipe through the CLI under --to: parts with sidecars and .tres that biocut.py check (uv.py check's rules) passes; a shipped
# part's name is refused.
func test_save_is_check_clean() -> void:
	var res := ProjectSettings.globalize_path("res://")
	var to := ProjectSettings.globalize_path(SCRATCH + "to")
	var out := []
	var code := OS.execute(OS.get_executable_path(), ["--headless", "--path", res, "-s", "res://Util/recipe.gd", "--", "cut", "--recipe", res + "docs/recipes/cut-example.json", "--to", to], out, true)
	ok(code == 0 and FileAccess.file_exists(to + "/Assets/uv/parts/folk/skirmisher-hair-ai.tres") and FileAccess.file_exists(to + "/Assets/parts/weapon/skirmisher-nne-ai.png"), "the example cut writes head, hair, helmet, torso and weapon parts (exit %d)" % code)
	var chk := []
	var c2 := OS.execute("python3", [res + "Util/biocut.py", "check", to], chk, true)
	ok(c2 == 0 and str(chk).contains("6 parts, 0 errors"), "and they pass the part checks (%s)" % str(chk).right(160))
	var tres := FileAccess.get_file_as_string(to + "/Assets/uv/parts/folk/skirmisher-helmet-ai.tres")
	ok(tres.contains('path="res://Assets/uv/parts/folk/skirmisher-helmet-ai.png"') and tres.contains('slot = &"helmet"'), "a .tres names its PNG where the game will find it")
	var d := CutDoc.new()
	var o := CutOps.new(d, ForgeLog.new())
	o.say("import " + SKIRMISHER)
	o.say("guess")
	var r := o.say("save head brown-hair")
	ok(not r.ok and r.why == &"locked" and d.outs.is_empty(), "a shipped part's name is never overwritten")
