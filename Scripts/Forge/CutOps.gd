class_name CutOps
extends Ops

# The Cut tab's verbs on a CutDoc (docs/plans/bio-cut.md): a box dragged, a brush stroke, a button and an agent's line are the same line, so
# the same event and the same undo. A gesture says its line once, when it ends (one stroke, one event).
#   ops.say("import res://Assets/sorted/sheet-x/unit-y.png")      # or path@x,y,w,h: one frame of a sheet
#   ops.say("guess")                     # every slot's first guess (colour clusters and place)
#   ops.say("box head 3,1 12,9")         # a box of source pixels to a slot (taken from any other)
#   ops.say("paint hair 3,4 4,4 5,4")    # pixels to a slot, a brush stroke
#   ops.say("erase 6,2 7,2")             # pixels out of every slot (and their fills)
#   ops.say("hole hair auto")            # the hidden cells to fill: auto (under the slots over it), none, or x,y cells added
#   ops.say("fill hair mirror")          # mirror | continue | tone: the hole estimated (CutPx.fill)
#   ops.say("brush hair #5a3a20 4,1 5,1")  # the cleanup brush: pixels of a slot in a colour (the screen's pick takes it off the image)
#   ops.say("tones own")                 # ramp (snapped to ramps.json, the default) | own (the sprite's own, four a material)
#   ops.say("save all skirmisher")       # file lines (no event): a slot or all as folk parts, then CutPx.save writes them

const FILES := [&"save"]


func doc() -> CutDoc:
	return target as CutDoc


func verbs() -> Dictionary:
	return {
		&"import": {args = ["path", "x,y,w,h"], min = 1, each = true, title = "Import", doc = "a PNG, or one frame of a sheet (x,y,w,h); clears the cut"},
		&"guess": {args = [], each = true, title = "Guess", doc = "every slot's first guess from colour clusters and place"},
		&"box": {args = ["slot", "x,y", "x,y"], each = true, title = "Box", doc = "a box of the image's pixels to a slot"},
		&"paint": {args = ["slot", "x,y"], rest = true, each = true, title = "Paint", doc = "pixels of the image to a slot (a stroke)"},
		&"erase": {args = ["x,y"], rest = true, each = true, title = "Erase", doc = "pixels out of every slot, fills too"},
		&"hole": {args = ["slot", "auto|none|x,y"], rest = true, each = true, title = "Hole", doc = "cells a covering part hid: auto, none, or cells added"},
		&"fill": {args = ["slot", "how"], each = true, title = "Fill", doc = "the hole estimated: mirror, continue (row/column) or tone"},
		&"brush": {args = ["slot", "#rrggbb", "x,y"], rest = true, each = true, title = "Brush", doc = "the cleanup brush: pixels of a slot in a colour"},
		&"clear": {args = ["slot"], each = true, title = "Clear", doc = "a slot's pixels, fills and hole"},
		&"tones": {args = ["mode"], title = "Tones", doc = "ramp (snapped to the material ramps) or own colours"},
		&"save": {args = ["slot|all", "name", "class"], min = 2, title = "Save", doc = "a slot (or all) as folk parts named name (file action)"},
	}


func words_for(verb: StringName, arg: int, _said: Array = []) -> PackedStringArray:
	match [verb, arg]:
		[&"box", 0], [&"paint", 0], [&"hole", 0], [&"fill", 0], [&"brush", 0], [&"clear", 0]:
			return PackedStringArray(CutDoc.SLOTS)
		[&"save", 0]:
			return PackedStringArray(["all"] + CutDoc.SLOTS)
		[&"save", 2]:
			return PackedStringArray((PartData.table("weapons").get("classes", {}) as Dictionary).keys())
		[&"fill", 1]:
			return PackedStringArray(CutPx.FILLS)
		[&"tones", 0]:
			return PackedStringArray(["ramp", "own"])
		[&"hole", 1]:
			return PackedStringArray(["auto", "none", "x,y"])
		[&"brush", 1]:
			return PackedStringArray(["#rrggbb"])
		[&"import", 0]:
			return PackedStringArray(["res://Assets/sorted/<sheet>/<sprite>.png"])
		[&"import", 1]:
			return PackedStringArray(["x,y,w,h"])
		[&"save", 1]:
			return PackedStringArray(["<name>"])
	if verb in [&"box", &"paint", &"erase", &"brush", &"hole"]:
		return PackedStringArray(["0,0", "%d,%d" % [doc().w - 1, doc().h - 1]])
	return PackedStringArray()


func run(verb: StringName, words: Array) -> Dictionary:
	if verb in FILES:
		var p := _plan(verb, words)
		if p.why == &"":
			doc().outs.append([str(words[0]).to_lower(), str(words[1]), str(words[2]).to_lower() if words.size() > 2 else ""])
			doc().dirty["out"] = true
		return {ok = p.why == &"", why = p.why, events = [], near = p.get("near", PackedStringArray()), problems = []}
	return super(verb, words)


# "x,y" inside the image, or Vector2i(-1, -1).
func _cell(word: String) -> Vector2i:
	var p := word.split(",")
	if p.size() != 2 or not p[0].is_valid_int() or not p[1].is_valid_int():
		return Vector2i(-1, -1)
	var v := Vector2i(int(p[0]), int(p[1]))
	return v if doc().inside(v) else Vector2i(-1, -1)


func _slot(_verb: StringName, words: Array, k := 0) -> String:
	var s := str(words[k]).to_lower() if words.size() > k else ""
	return s if s in CutDoc.SLOTS else ""


# Cells from words[from..]: [cells] or a refusal.
func _cells(verb: StringName, words: Array, from: int) -> Variant:
	var out: Array[Vector2i] = []
	for i in range(from, words.size()):
		var c := _cell(str(words[i]))
		if c.x < 0:
			return refuse(&"bad_word", verb, from, str(words[i]), words)
		out.append(c)
	return out


# Masks with cells given to slot (taken from every other slot): the writes.
func _take(slot: String, cells: Array[Vector2i]) -> Array:
	var d := doc()
	var n := d.w * d.h
	var writes: Array = []
	var mine := d.mask(slot)
	mine = mine.duplicate() if not mine.is_empty() else CutPx.blank(n)
	for c in cells:
		mine[c.y * d.w + c.x] = 1 if d.src.get_pixel(c.x, c.y).a > 0 else 0
	writes.append(["mask:" + slot, mine])
	for s: String in d.masks:
		if s == slot:
			continue
		var m := (d.masks[s] as PackedByteArray).duplicate()
		for c in cells:
			m[c.y * d.w + c.x] = 0
		writes.append(["mask:" + s, m])
	return writes


func plan(verb: StringName, words: Array) -> Dictionary:
	var d := doc()
	var n := d.w * d.h
	match verb:
		&"import":
			var spec := str(words[0])
			if words.size() > 1:
				var r := str(words[1]).split(",")
				if r.size() != 4 or Array(r).any(func(x: String) -> bool: return not x.is_valid_int()):
					return refuse(&"bad_word", verb, 1, str(words[1]), words)
				spec += "@" + str(words[1])
			if not CutPx.can_load(spec):
				return refuse(&"bad_word", verb, 0, str(words[0]), words)
			var writes: Array = [["source", spec]]
			for k: String in ["mask:", "over:", "hole:"]:
				for s: String in d._held(k):
					writes.append([k + s, PackedByteArray()])
			return {writes = writes}
		&"guess":
			var g := CutPx.guess(d.src)
			var writes: Array = []
			for s: String in CutDoc.SLOTS:
				writes.append(["mask:" + s, g.get(s, PackedByteArray())])
				writes.append(["over:" + s, PackedByteArray()])
				writes.append(["hole:" + s, PackedByteArray()])
			return {writes = writes}
		&"box", &"paint", &"brush", &"hole", &"fill", &"clear":
			var slot := _slot(verb, words)
			if slot == "":
				return refuse(&"bad_word", verb, 0, str(words[0]), words)
			match verb:
				&"box":
					var a := _cell(str(words[1]))
					var b := _cell(str(words[2]))
					if a.x < 0 or b.x < 0:
						return refuse(&"bad_word", verb, 1 if a.x < 0 else 2, str(words[1] if a.x < 0 else words[2]), words)
					var cells: Array[Vector2i] = []
					for y in range(mini(a.y, b.y), maxi(a.y, b.y) + 1):
						for x in range(mini(a.x, b.x), maxi(a.x, b.x) + 1):
							cells.append(Vector2i(x, y))
					return {writes = _take(slot, cells)}
				&"paint":
					var cells: Variant = _cells(verb, words, 1)
					return cells if cells is Dictionary else {writes = _take(slot, cells)}
				&"brush":
					var hex := str(words[1])
					if not hex.begins_with("#") or not Color.html_is_valid(hex):
						return refuse(&"bad_word", verb, 1, hex, words)
					var cells: Variant = _cells(verb, words, 2)
					if cells is Dictionary:
						return cells
					var col := Color(hex)
					var o := d.over(slot)
					o = o.duplicate() if not o.is_empty() else CutPx.blank(n * 4)
					for c: Vector2i in cells:
						var i := (c.y * d.w + c.x) * 4
						o[i] = col.r8
						o[i + 1] = col.g8
						o[i + 2] = col.b8
						o[i + 3] = 255
					return {writes = [["over:" + slot, o]]}
				&"hole":
					var w1 := str(words[1]).to_lower()
					if w1 == "none":
						return {writes = [["hole:" + slot, PackedByteArray()]]}
					if w1 == "auto":
						return {writes = [["hole:" + slot, CutPx.auto_hole(d, slot)]]}
					var cells: Variant = _cells(verb, words, 1)
					if cells is Dictionary:
						return cells
					var hl := d.hole(slot)
					hl = hl.duplicate() if not hl.is_empty() else CutPx.blank(n)
					for c: Vector2i in cells:
						hl[c.y * d.w + c.x] = 1
					return {writes = [["hole:" + slot, hl]]}
				&"fill":
					var how := str(words[1]).to_lower()
					if not how in CutPx.FILLS:
						return refuse(&"bad_word", verb, 1, how, words)
					return {writes = [["over:" + slot, CutPx.fill(d, slot, how)]], title = "Fill %s %s" % [slot.capitalize(), how]}
				&"clear":
					return {writes = [["mask:" + slot, PackedByteArray()], ["over:" + slot, PackedByteArray()], ["hole:" + slot, PackedByteArray()]]}
		&"erase":
			var cells: Variant = _cells(verb, words, 0)
			if cells is Dictionary:
				return cells
			var writes: Array = []
			for s: String in d.masks:
				var m := (d.masks[s] as PackedByteArray).duplicate()
				for c: Vector2i in cells:
					m[c.y * d.w + c.x] = 0
				writes.append(["mask:" + s, m])
			for s: String in d.overs:
				var o := (d.overs[s] as PackedByteArray).duplicate()
				for c: Vector2i in cells:
					o[(c.y * d.w + c.x) * 4 + 3] = 0
				writes.append(["over:" + s, o])
			return {writes = writes}
		&"tones":
			var mode := str(words[0]).to_lower()
			if not mode in ["ramp", "own"]:
				return refuse(&"bad_word", verb, 0, mode, words)
			return {writes = [["tones", mode]]}
		&"save":
			var what := str(words[0]).to_lower()
			if what != "all" and not what in CutDoc.SLOTS:
				return refuse(&"bad_word", verb, 0, what, words)
			var name := str(words[1]).to_lower()
			if not name.is_valid_filename() or name.contains(" ") or name.contains("?") or name.ends_with("-ai"):
				return refuse(&"bad_word", verb, 1, name, words)
			if words.size() > 2 and not str(words[2]).to_lower() in words_for(verb, 2):
				return refuse(&"bad_word", verb, 2, str(words[2]), words)
			var slots := d.used() if what == "all" else PackedStringArray([what])
			if slots.is_empty() or not slots[0] in d.used():
				return {why = &"no_room", near = d.used()}  # nothing cut there yet: the slots that have pixels
			for s in slots:
				if CutPx.shipped(CutPx.path_of(s, name, str(words[2]).to_lower() if words.size() > 2 else "", d)):
					return {why = &"locked", near = PackedStringArray([name + "-cut"])}  # a shipped part: never overwritten
			return {writes = []}
	return {why = &"unknown"}
