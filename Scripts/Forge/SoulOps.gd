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

# Wave 2 (ws2-dress): what a figure wears and holds. `garb` keys a key-value line by the key too ("garb robe sleeves"), so a recipe keeps each.
const DRESS := {
	&"wear": {args = ["slot", "piece"], key = 1, title = "Wear", doc = "a piece in a slot"},
	&"hair": {args = ["style", "ramp"], min = 1, title = "Hair", doc = "hair made for its face"},
	&"garb": {args = ["garment", "sample", "key", "value"], min = 2, key = 1, title = "Garb", doc = "a hat or robe, its choices"},
	&"hold": {args = ["hand", "item"], key = 1, rest = true, title = "Hold", doc = "an item in either hand (\"light <element>\": a light orb)"},
	&"staff": {args = ["hand", "part"], min = 2, key = 1, rest = true, title = "Staff", doc = "a staff built from parts in a hand: shaft, head, foot, wood, metal, gem, core"},
	&"face": {args = ["part", "choice"], key = 1, title = "Face", doc = "the face's shape, anchors, eyes, brows, nose, mouth, accessories, jewelry"},
}
# face's parts (FolkFaceKit, docs/folk/face.md): a pick from a list, a number in its range, accessories as names joined by "+", a metal
const FACE_PICKS := {"shape": "shapes", "eyes": "eyes", "brows": "brows"}
const FACE_NUMBERS := ["eye_distance", "eye_height", "nose_y", "mouth_y", "ear_y"]
const FACE_PARTS := ["shape", "eyes", "brows", "nose", "mouth", "eye_distance", "eye_height", "nose_y", "mouth_y", "ear_y", "accessories", "earrings", "necklace"]
const HANDS := {"main": "weapon", "off": "offhand"}  # hold's hand words -> the figure's hand slots (FolkItems.MAIN, OFF)
const GARB_KINDS := {"hat": ["hat", "circlet"], "robe": ["robe"]}  # a garb slot's garment kinds (the Tavern's hat grid holds circlets too)

var stem := ""  # the art a unit's scene file is named after (LookSeam.stem_of): where a prefab or UV sibling figure is found


func verbs() -> Dictionary:
	var t := {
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
	}
	t.merge(DRESS)  # wave 2: what a figure wears and holds
	t.merge(SoulOpsUnit.verbs())  # the unit's persona and skill verbs (SoulOps_unit.gd)
	return t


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
		&"wear", &"hair", &"garb", &"hold":
			return _dress_words(verb, arg, said)
		&"staff":
			return PackedStringArray(HANDS.keys()) if arg == 0 else staff_words()
		&"face":
			return _face_words(arg, said)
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
		&"wear":
			return _wear(w0, str(words[1]).to_lower())
		&"hair":
			return _hair(w0, str(words[1]).to_lower() if words.size() > 1 else "")
		&"garb":
			return _garb(w0, str(words[1]).to_lower(), str(words[2]).to_lower() if words.size() > 2 else "", str(words[3]) if words.size() > 3 else "")
		&"hold":
			if words.size() > 2 and str(words[1]).to_lower() != "light":
				return refuse(&"bad_word", &"hold", 2, str(words[2]), words)
			return _hold(w0, str(words[1]).to_lower(), str(words[2]).to_lower() if words.size() > 2 else "")
		&"staff":
			return _staff(w0, words.slice(1))
		&"face":
			return _face(w0, str(words[1]).to_lower() if words.size() > 1 else "")
	return SoulOpsUnit.plan(self, verb, words)


# The base's plan, then a plan's own slot key when it gives one (a garb key-value line: "garb robe sleeves").
func _plan(verb: StringName, words: Array) -> Dictionary:
	var p := super(verb, words)
	if p.get("why", &"") == &"" and p.has("slot_key"):
		p.key = p.slot_key
	return p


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
		writes.append_array(_doll_writes(d, c))
	return {writes = writes, shown = [length.capitalize()]}


# --- Dress (wave 2): pieces, hair, garb and hand items, each made on a copy of the doll by the Tavern's own mutators (the legacy shim below);
# the copy's changed fields are the writes, so the doll itself only changes through Ops.run.

# (hair's and garb's menus are the tables' whatever the figure, for an agent asking first; wear's are the figure's rig's, hold's FolkItems')
func _dress_words(verb: StringName, arg: int, said: Array) -> PackedStringArray:
	var d: Variant = unit().doll if unit().doll is UvDoll else UvDoll.new()
	var w0 := str(said[0]).to_lower() if said.size() > 0 else ""
	match verb:
		&"wear":
			if not unit().doll is UvDoll:
				return PackedStringArray()
			if arg == 0:
				return _wear_slots(d)
			var out := PackedStringArray() if w0 in Tavern.KEEP else PackedStringArray(["none"])
			for p: SpritePart in UvCatalog.options((d as UvDoll).rig_name(), w0):
				out.append(_stem(p))
			return out
		&"hair":
			return (PackedStringArray(["none"]) + PackedStringArray(Tavern.HAIR_STYLES)) if arg == 0 else PartData.ramp_names("hair")
		&"garb":
			if arg > 0 and not GARB_KINDS.has(w0):
				return PackedStringArray()
			if arg == 0:
				return PackedStringArray(GARB_KINDS.keys())
			if arg == 1:
				var out := PackedStringArray(["none"])
				if _own_garb(d, w0) != "":
					out.append("own")
				for k: String in GARB_KINDS[w0]:
					out.append_array(PackedStringArray(_samples(k).keys()))
				return out
			var kind := _garb_kind(d, w0, str(said[1]).to_lower())
			if arg == 2:
				return PackedStringArray(_garb_picks(kind).keys()) + PackedStringArray(Tavern.GARB_COLOURS.get(kind, []))
			var key := str(said[2]).to_lower() if said.size() > 2 else ""
			if _garb_picks(kind).has(key):
				return PackedStringArray(_garb_picks(kind)[key].map(func(x: Variant) -> String: return str(x)))
			return PartData.ramp_names(GARMENTS.get(kind, "cloth"))
		&"hold":
			var fi: Variant = folk_items()
			if fi == null or folk() == null:
				return PackedStringArray()
			if arg == 0:
				return PackedStringArray(HANDS.keys())
			if arg == 2:  # hold off light <element> (FolkLightOrb's elements and their words)
				return FolkLightOrb.words() if said.size() > 1 and str(said[1]).to_lower() == "light" else PackedStringArray()
			var out := PackedStringArray(["none", "light"])
			for p: SpritePart in fi.options(UvFolk.RIG):  # (by the catalogue's id: "staff", "orb")
				var id := str(fi.entry(UvDoll.part_path(p)).get("id", _stem(p)))
				if id not in out:
					out.append(id)
			return out
	return PackedStringArray()


# The slots a piece may be worn in: the rig's, those with something to wear (Tavern.slot_list's rule; hair and beard made for the face are `hair`/`beard`).
func _wear_slots(d: UvDoll) -> PackedStringArray:
	var out := PackedStringArray()
	for s: Dictionary in UvCatalog.slots(d.rig_name()):
		if not UvCatalog.options(d.rig_name(), s["slot"]).is_empty():
			out.append(String(s["slot"]))
	return out


# A part's word: the file it is saved as (UvDoll.part_path), without its folder and extension.
static func _stem(p: SpritePart) -> String:
	return UvDoll.part_path(p).get_file().get_basename()


# The part a word names among parts: its file stem, its shown name, then a tag it carries (its sidecar's, or FolkItems' when given).
static func _part_of(parts: Array, w: String, fi: Variant = null) -> SpritePart:
	var id := Catalogue.id_of(w)
	for p: SpritePart in parts:
		var names := [_stem(p), p.shown().replace("??", "")] + ([str(fi.entry(UvDoll.part_path(p)).get("id", ""))] if fi else [])
		if _stem(p) == w or (id != "" and names.any(func(n: String) -> bool: return Catalogue.id_of(n) == id)):
			return p
	for p: SpritePart in parts:
		var tags: Array = fi.tags(UvDoll.part_path(p)) if fi else p.info().get("tags", [])
		if w in tags:
			return p
	return null


# The doll's fields that differ on its changed copy c, as writes.
static func _doll_writes(d: UvDoll, c: UvDoll) -> Array:
	var out := []
	for prop in ["pieces", "bare", "beard_spec", "hair_spec", "garb"]:
		if not ForgeLog.same(d.get(prop), c.get(prop)):
			out.append(["doll/" + prop, c.get(prop)])
	return out


func _wear(slot: String, w: String) -> Dictionary:
	var d: Variant = unit().doll
	if not d is UvDoll:
		return refuse(&"no_room")
	var doll := d as UvDoll
	if slot not in _wear_slots(doll):
		return refuse(&"bad_word", &"wear", 0, slot)
	var p: SpritePart = null
	if w != "none" or slot in Tavern.KEEP:
		p = _part_of(UvCatalog.options(doll.rig_name(), slot), w)
		if p == null:
			return refuse(&"bad_word", &"wear", 1, w, [slot])
	var folk_rig := doll.rig_name() == UvFolk.RIG
	if p and folk_rig and slot == "offhand" and not FolkGrip.fits(doll.spec(), slot, UvDoll.part_path(p).trim_prefix("res://")):
		return refuse(&"no_room")  # both hands on the weapon (docs/folk/weapons.md; the Tavern greys it)
	var c := doll.copy()
	_folk_put(c, slot, p)
	if folk_rig and slot in ["weapon", "offhand"]:  # a two-handed weapon put on lets go of the off hand (FolkGrip.settled, the Tavern's rule)
		for s: String in FolkGrip.settled(c.spec(), slot):
			if s in ["weapon", "offhand"]:
				_folk_put(c, s, null)
	return {writes = _doll_writes(doll, c), shown = [p.shown() if p else "None"]}


func _hair(style: String, ramp: String) -> Dictionary:
	var d := folk()
	if d == null:
		return refuse(&"no_room")
	if style != "none" and style not in Tavern.HAIR_STYLES:
		return refuse(&"bad_word", &"hair", 0, style)
	if ramp != "" and ramp not in PartData.ramp_names("hair"):
		return refuse(&"bad_word", &"hair", 1, ramp, [style])
	var c := d.copy()
	if style == "none":
		if ramp != "":
			return refuse(&"bad_word", &"hair", 1, ramp, [style])
		_folk_put(c, "hair", null)
	else:  # (the Tavern's spec for a style: long hair is long; the hair's colour as the figure shows it unless one is said)
		var sp := {"style": "long", "length": "long"} if style == "long" else {"style": style}
		var hr: Variant = ramp if ramp != "" else (d.spec().get("ramps", {}) as Dictionary).get("hair", "")
		if hr is String and hr != "":
			sp["ramp"] = hr
		sp["seed"] = 1
		_folk_spec(c, "hair", sp)
	return {writes = _doll_writes(d, c), shown = [style.capitalize()] + ([ramp.capitalize()] if ramp != "" else [])}


func _samples(kind: String) -> Dictionary:
	var s: Variant = FolkGarb.samples(kind + "s")
	return s if s is Dictionary else {}


# A garb kind's choices: the Tavern's picks (key -> FolkGarb list) as {key: [words]}.
static func _garb_picks(kind: String) -> Dictionary:
	var out := {}
	for pk: Array in Tavern.GARB_PICKS.get(kind, []):
		var c: Variant = FolkGarb.samples(String(pk[1]))
		if c is Array:
			out[String(pk[0])] = c
	return out


# The kind of garment a garb slot's sample word is (a circlet sample on the hat slot is a circlet); for none/own, what is worn there now.
func _garb_kind(d: UvDoll, slot: String, sample: String) -> String:
	for k: String in GARB_KINDS.get(slot, []):
		if _samples(k).has(sample):
			return k
	if sample == "own":
		return _own_garb(d, slot)
	for k: String in GARB_KINDS.get(slot, []):
		if not _worn(d, k).is_empty():
			return k
	return String(GARB_KINDS.get(slot, [""])[0])


# The kind of garment the figure's own spec wears in a garb slot ("" for none).
func _own_garb(d: UvDoll, slot: String) -> String:
	for k: String in GARB_KINDS.get(slot, []):
		if not (_spec_garb(d).get(k, {}) as Dictionary).is_empty():
			return k
	return ""


# A garment as the figure wears it: the doll's own, else its spec's ({} for none) (Tavern.garb_cfg's reading).
static func _worn(d: UvDoll, kind: String) -> Dictionary:
	return d.garb[kind] if d.garb.has(kind) else _spec_garb(d).get(kind, {})


func _garb(slot: String, sample: String, key: String, value: String) -> Dictionary:
	var d := folk()
	if d == null:
		return refuse(&"no_room")
	if not GARB_KINDS.has(slot):
		return refuse(&"bad_word", &"garb", 0, slot)
	var kind := _garb_kind(d, slot, sample)
	var c := d.copy()
	if sample == "none":
		if key != "":
			return refuse(&"bad_word", &"garb", 2, key, [slot, sample])
		for k: String in GARB_KINDS[slot]:
			_folk_garb(c, k, {})
		return {writes = _doll_writes(d, c), shown = ["None"]}
	var cfg := {}
	if sample == "own":
		if kind == "":
			return refuse(&"no_room")
		cfg = UvDoll._ints(_spec_garb(d)[kind])
	elif _samples(kind).has(sample):
		cfg = UvDoll._ints(_samples(kind)[sample])  # (whole numbers whole, as a save reads them back: UvDoll.from_dict)
		cfg["id"] = sample
	else:
		return refuse(&"bad_word", &"garb", 1, sample, [slot])
	var out := {shown = [sample.replace("-", " ").capitalize()]}
	if key != "":  # one choice or colour of that garment, on it as worn when it is the one said, else on it fresh
		var worn := _worn(d, kind)
		if not worn.is_empty() and String(worn.get("id", "")) == String(cfg.get("id", "")):
			cfg = worn.duplicate(true)
		var picks := _garb_picks(kind)
		if picks.has(key):
			if value not in picks[key].map(func(x: Variant) -> String: return str(x)):
				return refuse(&"bad_word", &"garb", 3, value, [slot, sample, key])
		elif key in Tavern.GARB_COLOURS.get(kind, []):
			var hex := value.begins_with("#") and value.length() == 7 and Color.html_is_valid(value)
			value = value.to_lower()
			if not hex and value not in PartData.ramp_names(GARMENTS.get(kind, "cloth")):
				return refuse(&"bad_word", &"garb", 3, value, [slot, sample, key])
		else:
			return refuse(&"bad_word", &"garb", 2, key, [slot, sample])
		cfg[key] = value
		out.slot_key = "garb %s %s" % [slot, key]
		out.title = "Garb %s %s" % [slot.capitalize(), key.replace("_", " ").capitalize()]
		out.shown = [value]
	_folk_garb(c, kind, cfg)
	out.writes = _doll_writes(d, c)
	return out


# FolkItems (PR 18: any item in either hand) when the game has it, else null: looked up by name so this compiles before it lands.
static func folk_items() -> Script:
	for c: Dictionary in ProjectSettings.get_global_class_list():
		if c.get("class") == &"FolkItems":
			return load(String(c["path"]))
	return null


func _hold(hand: String, w: String, el := "") -> Dictionary:
	var fi: Variant = folk_items()
	var d := folk()
	if fi == null or d == null:
		return refuse(&"no_room")  # (no hand items before PR 18; a doll that isn't folk has no hands to hold with)
	if not HANDS.has(hand):
		return refuse(&"bad_word", &"hold", 0, hand)
	var slot: String = HANDS[hand]
	var p: SpritePart = null
	if w == "light":  # a light orb: "hold off light flame" (its element by any of its words; the plain light by none)
		var e := FolkLightOrb.element_word(el) if el != "" else "light"
		if e == "":
			return refuse(&"bad_word", &"hold", 2, el, [hand, w])
		p = _part_of(fi.options(UvFolk.RIG), FolkLightOrb.id_of(e), fi)
		if p == null:
			return refuse(&"bad_word", &"hold", 2, el, [hand, w])
		if not fi.fits(d.spec(), slot, UvDoll.part_path(p).trim_prefix("res://")):
			return refuse(&"no_room")
	elif w != "none":
		p = _part_of(fi.options(UvFolk.RIG), w, fi)
		if p == null:
			return refuse(&"bad_word", &"hold", 1, w, [hand])
		if not fi.fits(d.spec(), slot, UvDoll.part_path(p).trim_prefix("res://")):
			return refuse(&"no_room")  # a two-hander in the off hand, or beside one (FolkItems.fits)
	var c := d.copy()
	_folk_put(c, slot, fi.in_hand(p, slot) if p else null)
	return {writes = _doll_writes(d, c), shown = [p.shown() if p else "None"]}


# The words a staff may be built from (FolkStaff's choices, every key's, in the table's order; "key=value" says one outright).
static func staff_words() -> PackedStringArray:
	var out := PackedStringArray()
	for k: String in FolkStaff.keys():
		for c: Variant in FolkStaff.choices(k):
			if String(c) not in out:
				out.append(String(c))
	return out


# A staff built from parts in a hand: "staff main gnarled crescent oak brass spell" (FolkStaff.from_words over the staff it holds, else
# the default), put there as the Tavern's builder puts it (Tavern._put_staff), so the words and the Tavern's picks make the same staff.
func _staff(hand: String, words: Array) -> Dictionary:
	var d := folk()
	if d == null:
		return refuse(&"no_room")
	if not HANDS.has(hand):
		return refuse(&"bad_word", &"staff", 0, hand)
	var menu := staff_words()
	for i in words.size():
		var w := str(words[i]).to_lower()
		var kv := w.contains("=") and FolkStaff.choices(w.get_slice("=", 0)).has(w.get_slice("=", 1))
		if not (kv or w in menu or w in ["plain", "staff", "orb", "forked", "branch", "moon", "metal-shod", "iron-shod"]):
			return refuse(&"bad_word", &"staff", i + 1, w, [hand])
	var slot: String = HANDS[hand]
	var held := ""
	for p: SpritePart in d.pieces:
		if p and UvDoll.slot_of(p) == slot:
			held = UvDoll.part_path(p)
	if held == "" and slot == "weapon":
		held = String(d.spec().get("weapon", ""))
	var spec := FolkStaff.from_words(words, FolkStaff.spec_of(held))
	var path := FolkStaff.path_of(spec)
	var fi: Variant = folk_items()
	if fi != null and not fi.fits(d.spec(), slot, path):
		return refuse(&"no_room")
	var c := d.copy()
	var p2 := Tavern._put_staff(c, slot, spec)
	return {writes = _doll_writes(d, c), shown = [p2.shown() if p2 else FolkStaff.title(spec)]}


# legacy: UvDoll.put / put_spec / put_garb (Duet A2). The Tavern's doll mutators, called on a copy (calling, not editing it); the copy's fields become the writes.
static func _folk_put(d: UvDoll, slot: String, p: SpritePart) -> void:
	Tavern._put(d, slot, p)


static func _folk_spec(d: UvDoll, slot: String, sp: Dictionary) -> void:
	Tavern._put_spec(d, slot, sp)


static func _folk_garb(d: UvDoll, kind: String, cfg: Dictionary) -> void:
	Tavern._put_garb(d, kind, cfg)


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
	if d.figure == "":
		return {}
	var g: Variant = UvFigure.json(UvFigure.res(d.figure)).get("garb", {})
	return g if g is Dictionary else {}


# --- Face (the face kit): its parts and their choices, each a change of the doll's face (UvDoll.face: what differs from the defaults)

func _face_words(arg: int, said: Array) -> PackedStringArray:
	if arg == 0:
		return PackedStringArray(FACE_PARTS)
	var k := str(said[0]).to_lower() if said.size() > 0 else ""
	if FACE_PICKS.has(k):
		return FolkFaceKit.names(FACE_PICKS[k])
	match k:
		"nose":
			return UvFolkFace.noses()
		"mouth":
			return UvFolkFace.mouth_kinds()
		"accessories":
			return PackedStringArray(["none"]) + FolkFaceKit.names("accessories")
		"earrings", "necklace":
			return PackedStringArray(["none"]) + FolkFaceKit.names("metals")
	if k in FACE_NUMBERS:
		var rg: Array = (FolkFaceKit.conf().get("ranges", {}) as Dictionary).get(k, [-1, 1])
		var out := PackedStringArray()
		for i in range(int(rg[0]), int(rg[1]) + 1):
			out.append(str(i))
		return out
	return PackedStringArray()


func _face(part: String, v: String) -> Dictionary:
	var d := folk()
	if d == null:
		return refuse(&"no_room")
	if part not in FACE_PARTS:
		return refuse(&"bad_word", &"face", 0, part)
	var f := d.face.duplicate(true)
	var shown_v := v.capitalize()
	if part in FACE_NUMBERS:
		var rg: Array = (FolkFaceKit.conf().get("ranges", {}) as Dictionary).get(part, [-1, 1])
		if not v.is_valid_int() or int(v) < int(rg[0]) or int(v) > int(rg[1]):
			return refuse(&"bad_word", &"face", 1, v, [part])
		f[part] = int(v)
		shown_v = v
	elif part == "accessories":
		var names := FolkFaceKit.names("accessories")
		var on: Array = []
		if v != "none":
			for n: String in v.split("+", false):
				if n not in names:
					return refuse(&"bad_word", &"face", 1, v, [part])
				if n not in on:
					on.append(n)
		if on.is_empty():
			f.erase("accessories")
		else:
			f["accessories"] = on
	elif part == "earrings" or part == "necklace":
		var J: Dictionary = (f.get("jewelry", {}) as Dictionary).duplicate(true) if f.get("jewelry") is Dictionary else {}
		if v == "none":
			J.erase(part)
		elif v in FolkFaceKit.names("metals"):
			J[part] = {"metal": v}
		else:
			return refuse(&"bad_word", &"face", 1, v, [part])
		if J.is_empty():
			f.erase("jewelry")
		else:
			f["jewelry"] = J
	else:
		if v not in _face_words(1, [part]):
			return refuse(&"bad_word", &"face", 1, v, [part])
		f[part] = v
	return {writes = [["doll/face", f]], shown = [shown_v]}
