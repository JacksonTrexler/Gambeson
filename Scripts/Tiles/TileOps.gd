class_name TileOps
extends Ops

# The Tile tab's verbs on a Terrain (or the TileDraft the tab edits; docs/plans/tileparts.md 2.2): one layer the tab's chips, a recipe and an
# agent's `god tile Bog green wet glowy --on-turn-end poison` all go through. Over existing fields only: name, art (TileLook: ground, parts,
# ramps, edge, priority) with look its icon (TileCompose.icon), tags, enter/exit, the Effects lists (afflicts, at_end, effects) and the save.
# Each verb reaches rules through what already reads those fields (Battle applies at_end at turn end; `wet` is read wherever wet is); none
# adds a flag. Words resolve through TileWords (colours, adjectives, tags, parts, effects); a line that isn't a verb is read word by word (expand).
#
#   var ops := TileOps.new(draft, history)
#   ops.say("Bog green wet glowy")   # (no verb first: each word's lines) tint green, tag wet, part sheen, glow 1
#   ops.say("on_turn_end poison")    # at_end += Effects/venom.tres (poison is venom's stat), said as "on_turn_end venom"

const STATS: Array[String] = ["strength", "dexterity", "constitution", "intelligence", "wisdom", "charisma"]  # what a save is made with (Terrain.save_stat)
const GLOW_MAX := 3  # TilePart.glow_level's range
const ONS := {"on_step": "afflicts", "on_turn_end": "at_end", "while_on": "effects"}  # an effect verb -> the Terrain list it fills
const MARKS: Array[StringName] = [&"decal", &"prop", &"drawn"]
const TUNE := {  # a part's sliders, `part <part> <setting> <value>`: setting -> [TilePart field, kinds it tunes, lowest, highest] (offset "x,y", each in range; alpha in percent)
	"density": ["density", MARKS, 0, 8],
	"scale": ["size", MARKS, 1, 3],
	"offset": ["offset", MARKS, -12, 12],
	"shift": ["shift", [&"ground", &"decal", &"prop", &"drawn"], -3, 3],
	"alpha": ["alpha", MARKS, 0, 100],
}


func verbs() -> Dictionary:
	return {
		&"name": {args = ["name"], rest = true, min = 0, title = "Name", doc = "what it is called"},
		&"ground": {args = ["part"], title = "Ground", doc = "the ground part its look is made on"},
		&"part": {args = ["part", "setting", "value"], min = 1, key = 1, title = "Part", doc = "a part drawn over the ground; with a setting, its slider (density, scale, offset, shift, alpha)"},
		&"px": {args = ["part", "tone", "cells"], min = 2, rest = true, key = 1, each = true, title = "Pixels", doc = "a drawn part's canvas: tone 0-3 of its ramp (or clear) at cells x,y x,y; clear alone wipes it"},
		&"unpart": {args = ["part"], key = 1, title = "No part", doc = "takes a part away"},
		&"tint": {args = ["colour"], title = "Tint", doc = "the ground's colour: a word, a ramp or #rrggbb"},
		&"glow": {args = ["level"], title = "Glow", doc = "glows 0-3 (and is light)"},
		&"edge": {args = ["edge"], title = "Edge", doc = "how it meets lower ground"},
		&"over": {args = ["priority"], title = "Over", doc = "who draws over whom at a transition"},
		&"cost": {args = ["movement"], title = "Enter", doc = "movement to step onto it"},
		&"exit": {args = ["movement"], title = "Exit", doc = "extra movement to step off it"},
		&"tag": {args = ["tag"], key = 1, title = "Tag", doc = "a tag the rules read"},
		&"untag": {args = ["tag"], key = 1, title = "Untag", doc = "takes a tag away"},
		&"on_step": {args = ["effect", "amount"], min = 1, key = 1, title = "On step", doc = "put on whoever steps here"},
		&"on_turn_end": {args = ["effect", "amount"], min = 1, key = 1, title = "On turn end", doc = "put on whoever ends a turn here"},
		&"while_on": {args = ["effect", "amount"], min = 1, key = 1, title = "While on", doc = "on whoever stands here"},
		&"save": {args = ["stat", "difficulty"], min = 1, title = "Save", doc = "the save a step allows"},
	}


# The lines `god tile <name> <words...> [--on-step W] [--on-turn-end W]` says (Util/recipe.gd, and the tests' copy of it).
static func lines_for(tile_name: String, words: Array, on_step := "", on_turn_end := "") -> PackedStringArray:
	var out := PackedStringArray()
	if tile_name != "":
		out.append("name " + tile_name)
	if not words.is_empty():
		out.append(" ".join(PackedStringArray(words.map(func(x: Variant) -> String: return str(x)))))
	if on_step != "":
		out.append("on_step " + on_step)
	if on_turn_end != "":
		out.append("on_turn_end " + on_turn_end)
	return out


# --- Words

# A line that starts with a verb is itself; any other is its words', each through TileWords.line() (one that names nothing stays, to be refused).
func expand(line: String) -> PackedStringArray:
	var ws := line.strip_edges().split(" ", false)
	if ws.is_empty() or verbs().has(StringName(ws[0].to_lower())):
		return PackedStringArray([line])
	var out := PackedStringArray()
	for w in ws:
		var l := TileWords.line(w)
		out.append_array(l if not l.is_empty() else PackedStringArray([w]))
	return out


# A bare word that names nothing is refused with the nearest words a tile is said in (not the nearest verbs); a verb's words go in as their
# canonical ids, so a chip and a word say the same line ("poison" is said "venom").
func run(verb: StringName, words: Array) -> Dictionary:
	if not verbs().has(verb) and words.is_empty():
		return {ok = false, why = &"bad_word", events = [], near = suggest(String(verb), TileWords.vocabulary()), problems = []}
	return super(verb, canon(verb, words))


func canon(verb: StringName, words: Array) -> Array:
	var out := words.duplicate()
	if out.is_empty():
		return out
	var w := str(out[0]).to_lower()
	match verb:
		&"ground", &"part", &"unpart", &"edge", &"px":
			var p := _part_word(verb, w)
			if p:
				out[0] = String(p.id)
		&"on_step", &"on_turn_end", &"while_on":
			var e := TileWords.effect(w)
			if e:
				out[0] = e.resource_path.get_file().get_basename()
		&"tint", &"tag", &"untag", &"save":
			out[0] = w
	if verb in [&"part", &"px"] and out.size() > 1:
		out[1] = str(out[1]).to_lower()
	return out


func words_for(verb: StringName, arg: int, said: Array = []) -> PackedStringArray:
	var t := terrain()
	match verb:
		&"ground":
			return TileWords.part_ids([&"ground"])
		&"part" when arg == 1:  # a part's settings: those its kind takes
			var p := _tuned_part(str(said[0]) if said.size() > 0 else "")
			return PackedStringArray(TUNE.keys().filter(func(k: String) -> bool: return p != null and p.kind in TUNE[k][1]))
		&"part" when arg == 2:
			var tn: Array = TUNE.get(str(said[1]) if said.size() > 1 else "", [])
			return PackedStringArray(range(tn[2], tn[3] + 1).map(func(i: int) -> String: return str(i))) if not tn.is_empty() and tn[0] != "offset" else PackedStringArray()
		&"part":  # (not a power sigil: the dresser draws one from the tile's effects, so a picked one could lie; tiles.d/25-sigils.json)
			var sigils := {}
			for w: String in TileCompose.knobs().get("sigil_helpful", []) + TileCompose.knobs().get("sigil_harmful", []):
				for pid: String in TileCompose.knobs().get("dress", {}).get(w, []):
					sigils[pid] = true
			return PackedStringArray(Array(TileWords.part_ids([&"decal", &"sheen", &"liquid", &"prop", &"drawn"])).filter(func(id: String) -> bool: return not sigils.has(id)))
		&"px":
			if arg == 0:
				return TileWords.part_ids([&"drawn"])
			var p := _tuned_part(str(said[0]) if said.size() > 0 else "")
			if arg != 1 or p == null or p.kind != &"drawn" or p.slots.is_empty():
				return PackedStringArray()
			return PackedStringArray(range(_tones(p)).map(func(i: int) -> String: return str(i)) + ["clear"])
		&"unpart":
			var out := PackedStringArray()
			for p in (t.art.parts if t.art else []):
				if p and p.kind != &"ground":
					out.append(String(p.id))
			return out
		&"tint":  # one chip a ramp, its first word (Grey, not Grey and Gray; the others still said)
			var seen := {}
			var out := PackedStringArray()
			var cs: Dictionary = TileWords.colours()
			for w: String in cs:
				if not seen.has(cs[w]):
					seen[cs[w]] = true
					out.append(w)
			return out
		&"glow":
			return PackedStringArray(range(GLOW_MAX + 1).map(func(i: int) -> String: return str(i)))
		&"edge":
			return PackedStringArray(Array(TileWords.part_ids([&"edge"])).map(func(id: String) -> String: return id.trim_prefix("edge_")))
		&"over":
			return PackedStringArray(range(7).map(func(i: int) -> String: return str(i)))
		&"cost", &"exit":
			return PackedStringArray(range(5).map(func(i: int) -> String: return str(i)))
		&"tag":
			return PackedStringArray(TileWords.table().get("tag_chips", []))
		&"untag":
			return PackedStringArray(t.tags.map(func(x: StringName) -> String: return String(x)))
		&"on_step", &"on_turn_end", &"while_on":
			return TileWords.effect_ids() if arg == 0 else PackedStringArray()
		&"save":
			return PackedStringArray(STATS + ["none"]) if arg == 0 else PackedStringArray(Difficulty.LADDER.keys().map(func(k: StringName) -> String: return String(k)))
	return PackedStringArray()


func shown(verb: StringName, word: String) -> String:
	match verb:
		&"ground", &"part", &"unpart", &"edge":
			var p := _part_word(verb, word)
			return p.name if p else word
		&"on_step", &"on_turn_end", &"while_on":
			var e := TileWords.effect(word)
			return e.name if e and e.name != "" else word.capitalize()
		&"glow":
			return "Off" if word == "0" else word
	return word.capitalize()


func words_of(_verb: StringName, value: Variant) -> Array:
	return [str(value)]


func terrain() -> Terrain:
	return target as Terrain


# --- Plans

func plan(verb: StringName, words: Array) -> Dictionary:
	var t := terrain()
	var w0 := str(words[0]) if words.size() > 0 else ""
	match verb:
		&"name":
			var n := " ".join(PackedStringArray(words.map(func(x: Variant) -> String: return str(x))))
			return {writes = [["name", n]], shown = [n]}
		&"ground":
			var p := _part_word(verb, w0)
			if p == null:
				return refuse(&"bad_word", verb, 0, w0)
			var lk := _look()
			for i in lk.parts.size():
				if lk.parts[i] and lk.parts[i].kind == &"ground":
					lk.parts[i] = p
			return _art(lk, p.tags, [p.name])
		&"part" when words.size() > 1:
			return _tune(words)
		&"part":
			var p := _part_word(verb, w0)
			if p == null:
				return refuse(&"bad_word", verb, 0, w0)
			var lk := _look()
			if p.kind == &"glow":  # (one glow a look, at one level: "part glow" is "glow 1")
				lk.parts.assign(lk.parts.filter(func(x: TilePart) -> bool: return not x or x.kind != &"glow"))
			if not lk.parts.any(func(x: TilePart) -> bool: return x and x.id == p.id):
				lk.parts.append(p)
			return _art(lk, p.tags, [p.name])
		&"px":
			return _px(words)
		&"unpart":
			var named := func(x: TilePart) -> bool: return x != null and x.kind != &"ground" and (String(x.id) == w0 or w0 == "glow" and x.kind == &"glow")
			if not t.art or not t.art.parts.any(named):
				return refuse(&"bad_word", verb, 0, w0)
			var lk := _look()
			lk.parts.assign(lk.parts.filter(func(x: TilePart) -> bool: return not named.call(x)))
			return _art(lk, [], [w0.capitalize()])
		&"tint":
			var r := TileWords.ramp(w0)
			if r == &"":
				return refuse(&"bad_word", verb, 0, w0)
			var lk := _look()
			lk.ramps[&"ground"] = r
			return _art(lk, [], [w0.capitalize()])
		&"glow":
			if not w0.is_valid_int() or int(w0) < 0 or int(w0) > GLOW_MAX:
				return refuse(&"bad_word", verb, 0, w0)
			var n := int(w0)
			var lk := _look()
			lk.parts.assign(lk.parts.filter(func(x: TilePart) -> bool: return not x or x.kind != &"glow"))
			var tags: Array = []
			if n > 0:
				var g: TilePart = TileWords.parts().get("glow")
				if g.glow_level != n:  # (a level is its own part: its id says which, so a look's key and the composer's cache tell glow 2 from glow 1)
					g = ForgeLog.deep(g)
					g.glow_level = n
					g.id = StringName("glow%d" % n)
				lk.parts.append(g)
				tags = g.tags
			return _art(lk, tags, [shown(verb, w0)])
		&"edge":
			var p := _part_word(verb, w0)
			if p == null:
				return refuse(&"bad_word", verb, 0, w0)
			var lk := _look()
			lk.edge = p
			return _art(lk, [], [p.name])
		&"over", &"cost", &"exit":
			if not w0.is_valid_int() or int(w0) < 0:
				return refuse(&"bad_word", verb, 0, w0)
			if verb == &"over":
				var lk := _look()
				lk.priority = int(w0)
				return _art(lk, [], [w0])
			return {writes = [["enter" if verb == &"cost" else "exit", int(w0)]], shown = [w0]}
		&"tag", &"untag":
			if verb == &"tag" and not TileWords.is_tag(w0):
				var near := nearest(w0, PackedStringArray(TileWords.tags().keys()))  # (every tag the rules know; none near: the chips')
				return {why = &"bad_word", near = near if not near.is_empty() else suggest(w0, words_for(verb, 0))}
			var tags := t.tags.duplicate()
			if verb == &"tag" and StringName(w0) not in tags:
				tags.append(StringName(w0))
			elif verb == &"untag":
				if StringName(w0) not in tags:
					return refuse(&"bad_word", verb, 0, w0)
				tags.erase(StringName(w0))
			return {writes = [["tags", tags]], shown = [w0.capitalize()]}
		&"on_step", &"on_turn_end", &"while_on":
			return _on(verb, w0, str(words[1]) if words.size() > 1 else "")
		&"save":
			if w0 != "none" and w0 not in STATS:
				return refuse(&"bad_word", verb, 0, w0)
			var d := str(words[1]).to_lower() if words.size() > 1 else String(t.save_diff)
			if not Difficulty.LADDER.has(StringName(d)):
				return refuse(&"bad_word", verb, 1, d, words)
			return {writes = [["save_stat", &"" if w0 == "none" else StringName(w0)], ["save_diff", StringName(d)]], shown = [w0.capitalize(), d.capitalize()]}
	return {why = &"unknown"}


# An effect verb: the effect file the word names (by id, shown name, then its stat: poison -> venom), or an inline one of that stat; an amount
# makes it an inline copy at that amount ("while_on regen 0.1").
func _on(verb: StringName, w: String, amount: String) -> Dictionary:
	var e := TileWords.effect(w)
	if e == null and w not in TileWords.stats():
		var near := nearest(w, TileWords.effect_ids() + TileWords.stats())  # (an effect's file or a stat; none near: some effects)
		return {why = &"bad_word", near = near if not near.is_empty() else suggest(w, TileWords.effect_ids())}
	if amount != "" and not amount.is_valid_float():
		return refuse(&"bad_word", verb, 1, amount, [w])
	if e == null or amount != "":
		var made: Effect = Effect.new() if e == null else ForgeLog.deep(e)
		if e == null:
			made.stat = w
		if amount != "":
			made.amount = float(amount)
		e = made
	var field: String = ONS[String(verb)]
	var list: Array = terrain().get(field).duplicate()
	if not list.any(func(x: Effect) -> bool: return ForgeLog.same(x, e)):
		list.append(e)
	return {writes = [[field, list]], shown = [e.name if e.name != "" else w.capitalize()]}


# `part <part> <setting> <value>`: a slider of a part of the look (the part added first when it hasn't it; the ground's shift too). The part becomes
# its own copy (TilePart.token() tells it from its file in the look's key); one recipe line a part and setting.
func _tune(words: Array) -> Dictionary:
	var w0 := str(words[0])
	if words.size() < 3:
		return refuse(&"bad_word", &"part", words.size(), "", words)
	var lk := _look()
	var at := -1
	for i in lk.parts.size():
		if lk.parts[i] and String(lk.parts[i].id) == w0:
			at = i
	var p: TilePart = lk.parts[at] if at >= 0 else _part_word(&"part", w0)
	if p == null:
		return refuse(&"bad_word", &"part", 0, w0)
	var setting := str(words[1])
	if not TUNE.has(setting) or p.kind not in TUNE[setting][1]:
		return refuse(&"bad_word", &"part", 1, setting, [w0])
	var tn: Array = TUNE[setting]
	var v := str(words[2])
	var value: Variant
	if setting == "offset":
		var xy := v.split(",")
		if xy.size() != 2 or not xy[0].is_valid_int() or not xy[1].is_valid_int() or absi(int(xy[0])) > tn[3] or absi(int(xy[1])) > tn[3]:
			return refuse(&"bad_word", &"part", 2, v, words.slice(0, 2))
		value = Vector2i(int(xy[0]), int(xy[1]))
	else:
		if not v.is_valid_int() or int(v) < tn[2] or int(v) > tn[3]:
			return refuse(&"bad_word", &"part", 2, v, words.slice(0, 2))
		value = int(v) / 100.0 if setting == "alpha" else int(v)
	var q: TilePart = ForgeLog.deep(p)
	q.set(tn[0], value)
	if at >= 0:
		lk.parts[at] = q
	else:
		lk.parts.append(q)
	var r := _art(lk, p.tags, [p.name, setting.capitalize(), v])
	r.key_words = 2
	return r


# `px <part> <tone|clear> <x,y>...`: one stroke on a drawn part's canvas (the part added first when the look hasn't it): each cell opaque grey whose
# luma TileCompose.canvas reads back as that tone of the part's first-slot ramp, or clear. `px <part> clear` alone wipes the canvas (a blank one is no canvas).
func _px(words: Array) -> Dictionary:
	var w0 := str(words[0])
	var lk := _look()
	var at := -1
	for i in lk.parts.size():
		if lk.parts[i] and String(lk.parts[i].id) == w0:
			at = i
	var p: TilePart = lk.parts[at] if at >= 0 else _part_word(&"px", w0)
	if p == null or p.kind != &"drawn" or p.slots.is_empty():
		return refuse(&"bad_word", &"px", 0, w0)
	var tone := str(words[1])
	var n := _tones(p)
	var clear := tone == "clear"
	if not clear and (not tone.is_valid_int() or int(tone) < 0 or int(tone) >= n):
		return refuse(&"bad_word", &"px", 1, tone, [w0])
	var T := TileCompose.TILE
	var img: Image = p.pixels.duplicate() if p.pixels != null and not p.pixels.is_empty() else Image.create_empty(T, T, false, Image.FORMAT_RGBA8)
	img.convert(Image.FORMAT_RGBA8)
	if words.size() == 2:
		if not clear:
			return refuse(&"bad_word", &"px", 2, "", [w0, tone])
		img.fill(Color(0, 0, 0, 0))
	var grey := (int(tone) * 256 + n - 1) / n if not clear else 0  # (its luma lands in tone: luma * n / 256 rounds down)
	for c in words.slice(2):
		var xy := str(c).split(",")
		if xy.size() != 2 or not xy[0].is_valid_int() or not xy[1].is_valid_int() or int(xy[0]) < 0 or int(xy[1]) < 0 or int(xy[0]) >= T or int(xy[1]) >= T:
			return refuse(&"bad_word", &"px", 2, str(c), [w0, tone])
		img.set_pixel(int(xy[0]), int(xy[1]), Color(0, 0, 0, 0) if clear else Color8(grey, grey, grey, 255))
	var q: TilePart = ForgeLog.deep(p)
	q.pixels = null if _alpha_free(img) else img
	if at >= 0:
		lk.parts[at] = q
	else:
		lk.parts.append(q)
	return _art(lk, p.tags, [p.name, tone, str(words.size() - 2)])


# Whether no px of img shows (every alpha 0).
static func _alpha_free(img: Image) -> bool:
	var d := img.get_data()
	for i in d.size() / 4:
		if d[i * 4 + 3] != 0:
			return false
	return true


# The tones a drawn part's first slot has (its ramp's length, a look's override first: the look the part is in is the tile's).
func _tones(p: TilePart) -> int:
	return TileCompose.ramp(p, p.slots.keys()[0], _look()).size()


# The part a word names in the tile's look, else as `part` would add it (a slider's words).
func _tuned_part(w: String) -> TilePart:
	var t := terrain()
	for p in (t.art.parts if t and t.art else []):
		if p and String(p.id) == w:
			return p
	return _part_word(&"part", w)


# The part a word names for verb, of the kinds that verb takes ("hard" is the hard edge), or null.
func _part_word(verb: StringName, w: String) -> TilePart:
	var p := TileWords.part(("edge_" + w) if verb == &"edge" and not w.begins_with("edge_") else w)
	if p == null:
		return null
	var kinds: Dictionary = {&"ground": [&"ground"], &"edge": [&"edge"]}
	var ok: Array = kinds.get(verb, [&"decal", &"sheen", &"liquid", &"prop", &"drawn", &"glow"])
	return p if p.kind in ok else null


# The look being changed: a copy of the tile's art, or a new one on the default ground (Words' default_ground) when it has none.
func _look() -> TileLook:
	var t := terrain()
	if t.art:
		return ForgeLog.deep(t.art)
	var lk := TileLook.new()
	lk.parts.append(TileWords.parts()[str(TileWords.table().get("default_ground", "loam"))])
	return lk


# A look's writes: the art, the icon drawn from it (look), and the tags its parts imply joined to the tile's (2.3).
func _art(lk: TileLook, implied: Array, said: Array) -> Dictionary:
	var tags := terrain().tags.duplicate()
	for x: StringName in implied:
		if x not in tags:
			tags.append(x)
	return {writes = [["art", lk], ["look", TileCompose.icon(lk)], ["tags", tags]], shown = said}
