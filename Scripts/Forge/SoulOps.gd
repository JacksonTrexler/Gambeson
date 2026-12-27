class_name SoulOps
extends Ops

# Soulforge's verbs on a unit (docs/plans/soulforge-2.md 2.1, wave 1): who it is, its species and body, its figure, the folk figure's style,
# build, colours and facial hair. Over existing fields only (Unit, UvDoll); words resolve through the tables the game already has: Races/,
# Roles/, Factions/ by file name or shown name, bodies.json and the folk rig's bodies (lanky<->tall at LookSeam), folk.json styles, FolkBuildUi.KEYS,
# ramps.json, Tavern.presets(), Tavern.BEARD_LENGTHS. Gates are LookSeam.unlock (species, facial hair) and Expanded (any body).
#
#   var ops := SoulOps.new(unit, history)
#   ops.say("species dwarf")   # race, the folk doll's species and body: one event, one undo step

const KINDS := {&"pose": "Pose sheet", &"prefab": "Prefab doll", &"uv": "UV doll", &"folk": "Folk"}  # figure kinds (LookSeam.STYLES and the folk rig)
const GARMENTS := {"hat": "cloth", "robe": "cloth", "circlet": "metal"}  # a garment's colour and the material its ramps come from (FolkGarb's palette)

var stem := ""  # the art a unit's scene file is named after (LookSeam.stem_of): where a prefab or UV sibling figure is found


func verbs() -> Dictionary:
	return {
		&"name": {args = ["name"], rest = true, title = "Name", doc = "what it is called"},
		&"epithet": {args = ["epithet"], rest = true, title = "Epithet", doc = "the words after its name"},
		&"side": {args = ["faction"], title = "Side", doc = "the faction it fights for"},
		&"class": {args = ["class"], title = "Class", doc = "its class (Roles/)"},
		&"species": {args = ["species"], title = "Species", doc = "its species and figure's"},
		&"body": {args = ["body"], title = "Body", doc = "its figure's body type"},
		&"figure": {args = ["kind", "preset"], min = 1, title = "Figure", doc = "pose sheet, doll or folk"},
		&"style": {args = ["style"], title = "Style", doc = "a folk figure's way of moving"},
		&"build": {args = ["part", "amount"], key = 1, title = "Build", doc = "a folk figure's proportions"},
		&"tint": {args = ["material", "colour"], key = 1, title = "Tint", doc = "a colour slot or garment"},
		&"beard": {args = ["length"], title = "Facial hair", doc = "facial hair, by length"},
	}.merged(SoulOpsUnit.verbs())  # the unit's persona and skill verbs (SoulOps_unit.gd)


func unit() -> Unit:
	return target as Unit


# The unit's folk figure (a UV doll on the folk rig), or null.
func folk() -> UvDoll:
	var d: Variant = unit().doll
	return d if d is UvDoll and (d as UvDoll).rig_name() == UvFolk.RIG else null


# --- Words

func words_for(verb: StringName, arg: int, said: Array = []) -> PackedStringArray:
	var u := unit()
	match verb:
		&"side":
			return _ids(&"Faction")
		&"class":
			return _ids(&"Role") + PackedStringArray(["none"])
		&"species":
			var out := _ids(&"Race")
			if folk() and Expanded.open(&"soulforge"):
				for s: String in _folk_species():
					if s not in out:
						out.append(s)
			return out
		&"body":
			return u.doll.bodies() if u.doll is UvDoll else PackedStringArray(LookSeam.bodies())
		&"figure":
			if arg == 0:
				return PackedStringArray(KINDS.keys())
			return PackedStringArray(_presets().keys()) if said.size() > 0 and str(said[0]) == "folk" else PackedStringArray()
		&"style":
			return PackedStringArray(["class"]) + UvFolk.styles()
		&"build":
			if arg == 0:
				return PackedStringArray(FolkBuildUi.KEYS.map(func(k: Array) -> String: return _key_word(k)))
			var k := _build_key(str(said[0]) if said.size() > 0 else "")
			return PackedStringArray([str(k[2]), str(k[3])]) if not k.is_empty() else PackedStringArray()
		&"tint":
			if arg == 0:
				return _tintables()
			var m := str(said[0]) if said.size() > 0 else ""
			return PackedStringArray(["own"]) + PartData.ramp_names(GARMENTS.get(m, m))
		&"beard":
			return PackedStringArray(["none"]) + PackedStringArray(Tavern.BEARD_LENGTHS)
	return SoulOpsUnit.words_for(self, verb, arg, said)


func shown(verb: StringName, word: String) -> String:
	match verb:
		&"side":
			var f: Resource = _res(&"Faction", word)
			return f.name if f else word
		&"class":
			var r: Resource = _res(&"Role", word)
			return r.name if r else "None"
		&"species":
			var r: Resource = _res(&"Race", word)
			return r.name if r else String((UvFolk.R().get("species", {}) as Dictionary).get(word, {}).get("title", word)).capitalize()
		&"figure":
			return KINDS.get(StringName(word), "") if KINDS.has(StringName(word)) else String(UvFigure.json(_presets().get(word, "")).get("title", word))
		&"style":
			if word == "class":
				var role := unit().role
				return "From class (%s)" % role.name if role else "From class"
			return String((UvFolk.R().get("styles", {}) as Dictionary).get(word, {}).get("title", word)).capitalize()
		&"build":
			var k := _build_key(word)
			return str(k[1]) if not k.is_empty() else word
	return SoulOpsUnit.shown(self, verb, word) if SoulOpsUnit.owns(verb) else word.capitalize()


func words_of(verb: StringName, value: Variant) -> Array:
	if SoulOpsUnit.owns(verb):
		return SoulOpsUnit.words_of(verb, value)
	if value == null:
		return ["none"]
	if value is Resource:
		return [(value as Resource).resource_path.get_file().get_basename()]
	if value is String:
		return Array((value as String).split(" ", false))
	return [str(value)]


# --- Plans

func plan(verb: StringName, words: Array) -> Dictionary:
	var u := unit()
	var w0 := str(words[0]).to_lower() if words.size() > 0 else ""
	match verb:
		&"name":
			var n := " ".join(PackedStringArray(words.map(func(x: Variant) -> String: return str(x))))
			return {writes = [["nick", n]], shown = [n]}
		&"epithet":
			var n := " ".join(PackedStringArray(words.map(func(x: Variant) -> String: return str(x))))
			return {writes = [["title", n]], shown = [n]}
		&"side":
			var f: Resource = _res(&"Faction", w0)
			return {writes = [["faction", f]], shown = [f.name]} if f else refuse(&"bad_word", verb, 0, w0)
		&"class":
			var r: Resource = null if w0 == "none" else _res(&"Role", w0)
			if r == null and w0 != "none":
				return refuse(&"bad_word", verb, 0, w0)
			return {writes = [["role", r]], shown = [r.name if r else "None"]}
		&"species":
			return _species(w0)
		&"body":
			if not LookSeam.settable(u):
				return refuse(&"no_room")
			var b := LookSeam.body_for(u.doll, StringName(w0))
			if String(b) not in words_for(verb, 0):
				return refuse(&"bad_word", verb, 0, w0)
			if b != LookSeam.body_for(u.doll, LookSeam.default_body(LookSeam.race_of(u))) and not Expanded.open(&"soulforge"):
				return refuse(&"locked")
			return {writes = [["doll/body", b]], shown = [String(b).capitalize()]}
		&"figure":
			return _figure(w0, str(words[1]).to_lower() if words.size() > 1 else "")
		&"style":
			var d := folk()
			if d == null:
				return refuse(&"no_room")
			var st := "" if w0 == "class" else _style_word(w0)
			if st == "" and w0 != "class":
				return refuse(&"bad_word", verb, 0, w0)
			return {writes = [["doll/style", StringName(st)]], shown = [shown(verb, w0)]}
		&"build":
			var d := folk()
			if d == null:
				return refuse(&"no_room")
			var k := _build_key(w0)
			if k.is_empty():
				return refuse(&"bad_word", verb, 0, w0)
			var t := str(words[1])
			if not t.is_valid_float() or float(t) < float(k[2]) - 1e-6 or float(t) > float(k[3]) + 1e-6:
				return refuse(&"bad_word", verb, 1, t, words)
			var n: Variant = int(round(float(t))) if float(k[4]) >= 1.0 else snappedf(float(t), float(k[4]))
			var b := d.build.duplicate()
			b[str(k[0])] = n
			return {writes = [["doll/build", b]], shown = [str(n)]}
		&"tint":
			return _tint(w0, str(words[1]).to_lower())
		&"beard":
			return _beard(w0)
	return SoulOpsUnit.plan(self, verb, words)


func _species(w: String) -> Dictionary:
	var u := unit()
	var r: Race = _res(&"Race", w)
	var d := folk()
	var writes := []
	if r:
		if LookSeam.unlock(u, &"species", LookSeam.species_id(r)) == &"locked":
			return refuse(&"locked")
		writes.append(["race", r])
		if LookSeam.settable(u):
			writes.append(["doll/body", LookSeam.body_for(u.doll, LookSeam.default_body(r))])
		if d:
			var fs := String(LookSeam.species_id(r))
			writes.append(["doll/species", StringName(fs) if fs in _folk_species() else &""])
		return {writes = writes, shown = [r.name]}
	if w in _folk_species():  # a folk species with no Race (orc): the figure's look only, behind the key
		if d == null:
			return refuse(&"no_room")
		if not Expanded.open(&"soulforge"):
			return refuse(&"locked")
		var fb := StringName(String((UvFolk.R().get("species", {}) as Dictionary)[w].get("body", d.body)))
		return {writes = [["doll/species", StringName(w)], ["doll/body", fb]], shown = [shown(&"species", w)]}
	return refuse(&"bad_word", &"species", 0, w)


func _figure(kind: String, preset: String) -> Dictionary:
	var u := unit()
	var body := LookSeam.body_of(u)
	if kind == "folk":
		var path: String = Tavern.BASES["folk"]
		if preset != "":
			var p := _presets()
			if not p.has(preset):
				var found := ""
				for k: String in p:
					if (p[k] as String).get_file().get_basename() == preset:
						found = k
				if found == "":
					return refuse(&"bad_word", &"figure", 1, preset, ["folk"])
				preset = found
			path = p[preset]
		var d := UvDoll.new()
		d.figure = path
		var r := LookSeam.race_of(u)
		var fig := UvFigure.json(path)
		d.body = LookSeam.body_for(d, LookSeam.default_body(r)) if r else StringName(String(fig.get("body", "medium")))
		var fs := String(LookSeam.species_id(r)) if r else ""
		d.species = StringName(fs) if fs in _folk_species() else &""
		return {writes = [["doll", d]], shown = [String(fig.get("title", "Folk")) if preset != "" else "Folk"]}
	if not KINDS.has(StringName(kind)):
		return refuse(&"bad_word", &"figure", 0, kind)
	if preset != "":
		return refuse(&"bad_word", &"figure", 1, preset, [kind])
	var fig: Variant = LookSeam.figure_for(u, StringName(kind), stem)
	if fig == null:
		return refuse(&"no_room")
	if StringName(kind) == LookSeam.style_of(u) and fig == u.doll:
		return {writes = [], shown = [KINDS[StringName(kind)]]}
	var nd: Variant = null if kind == "pose" else ForgeLog.deep(fig)
	if nd and "body" in nd:
		nd.body = LookSeam.body_for(nd, body)
	return {writes = [["doll", nd]], shown = [KINDS[StringName(kind)]]}


func _tint(m: String, c: String) -> Dictionary:
	var d: Variant = unit().doll
	if not d is UvDoll:
		return refuse(&"no_room")
	var doll := d as UvDoll
	if m not in _tintables():
		return refuse(&"bad_word", &"tint", 0, m)
	var hex := c.begins_with("#") and c.length() == 7 and Color.html_is_valid(c)
	if c != "own" and not hex and c not in PartData.ramp_names(GARMENTS.get(m, m)):
		return refuse(&"bad_word", &"tint", 1, c, [m])
	if GARMENTS.has(m):
		var g := doll.garb.duplicate(true)
		var cfg: Dictionary = (g[m] if g.has(m) else _spec_garb(doll).get(m, {})).duplicate(true)
		cfg["color"] = _spec_garb(doll).get(m, {}).get("color", cfg.get("color", "")) if c == "own" else c
		g[m] = cfg
		return {writes = [["doll/garb", g]], shown = [c.capitalize()]}
	var dye := doll.dye.duplicate()
	var cols := doll.colors.duplicate()
	cols.erase(m)
	if c == "own":
		dye.erase(m)
	else:
		dye[m] = c
	return {writes = [["doll/dye", dye], ["doll/colors", cols]], shown = [c.capitalize()]}


func _beard(length: String) -> Dictionary:
	var u := unit()
	if length != "none" and length not in Tavern.BEARD_LENGTHS:
		return refuse(&"bad_word", &"beard", 0, length)
	if length != "none" and LookSeam.unlock(u, &"beard", StringName(length)) == &"locked":
		return refuse(&"locked")
	var tags := u.tags.duplicate()
	tags.erase(&"beard")
	if length != "none":
		tags.append(&"beard")
	var writes := [["tags", tags]]
	var d := folk()
	if d:
		var c: UvDoll = ForgeLog.deep(d)
		if length == "none":
			_folk_put(c, "beard", null)
		else:
			var sp := {"length": length, "seed": 1}
			var hr: Variant = (d.spec().get("ramps", {}) as Dictionary).get("hair", "")
			if hr is String and hr != "":
				sp["ramp"] = hr
			_folk_spec(c, "beard", sp)
		for prop in ["pieces", "bare", "beard_spec", "hair_spec", "garb"]:
			if not ForgeLog.same(d.get(prop), c.get(prop)):
				writes.append(["doll/" + prop, c.get(prop)])
	return {writes = writes, shown = [length.capitalize()]}


# legacy: UvDoll.put / put_spec (Duet A2). The Tavern's doll mutators, called on a copy (calling, not editing it); the copy's fields become the writes.
static func _folk_put(d: UvDoll, slot: String, p: SpritePart) -> void:
	Tavern._put(d, slot, p)


static func _folk_spec(d: UvDoll, slot: String, sp: Dictionary) -> void:
	Tavern._put_spec(d, slot, sp)


# --- Tables

# The file names of a class's resources (Races/dwarf.tres: dwarf), as Catalogue lists them.
func _ids(cls: StringName) -> PackedStringArray:
	var out := PackedStringArray()
	for e in Catalogue.of(cls):
		out.append(e.path.get_file().get_basename())
	return out


# A resource of class cls by its file name or its shown name ("stone_golem", "Stone Golem"), or null.
func _res(cls: StringName, word: String) -> Resource:
	var w := Catalogue.id_of(word)
	if w == "":
		return null
	for e in Catalogue.of(cls):
		if e.path.get_file().get_basename() == w or Catalogue.id_of(e.label) == w:
			return load(e.path)
	return null


func _folk_species() -> PackedStringArray:
	return PackedStringArray((UvFolk.R().get("species", {}) as Dictionary).keys())


func _style_word(w: String) -> String:
	var S: Dictionary = UvFolk.R().get("styles", {})
	for st: String in S:
		if st == w or Catalogue.id_of(String((S[st] as Dictionary).get("title", "")).replace("??", "")) == Catalogue.id_of(w):
			return st
	return ""


# A build key's word: its label as one word ("Arm len" -> arm-len), or its id.
static func _key_word(k: Array) -> String:
	return String(k[1]).to_lower().replace(" ", "-")


func _build_key(w: String) -> Array:
	for k: Array in FolkBuildUi.KEYS:
		if _key_word(k) == w or str(k[0]) == w:
			return k
	return []


# The preset looks by word: a title as one word ("battle cleric ??" -> battle-cleric), its path.
static func _presets() -> Dictionary:
	var out := {}
	for p in Tavern.presets():
		var t := String(UvFigure.json(p).get("title", p.get_file().get_basename())).replace("??", "").strip_edges()
		out[t.to_lower().replace(" ", "-")] = p
	return out


# What a tint may colour on this doll: its colour slots, then the garments it wears.
func _tintables() -> PackedStringArray:
	var d: Variant = unit().doll
	if not d is UvDoll:
		return PackedStringArray()
	var out := UvCatalog.materials((d as UvDoll).spec())
	for g: String in GARMENTS:
		var cfg: Variant = (d as UvDoll).garb.get(g, _spec_garb(d).get(g, {}))
		if cfg is Dictionary and not (cfg as Dictionary).is_empty():
			out.append(g)
	return out


static func _spec_garb(d: UvDoll) -> Dictionary:
	var g: Variant = UvFigure.json(UvFigure.res(d.figure)).get("garb", {})
	return g if g is Dictionary else {}
