class_name ForgeLog
extends RefCounted

# The forge kit's one history (docs/plans/forges.md 3.1; R20-R25): every edit is an event {t: title, v: the values shown, p: the
# property path, b: before, a: after, at: msec}, so a thing can be undone, redone, rewound to any event, rebuilt from blank() by
# replaying the events, and written as a recipe: the log compacted to its last event per title ("Range": "3"), a few lines a
# person or an agent can read. There is no second undo stack: the cursor is the position, and an edit after an undo drops the tail.
#
#   var log := ForgeLog.new()
#   log.record("range", 2.0, 3.0, "Range", ["3"])   # (Form.note() does this from a field's edit)
#   log.undo(skill)   # range is 2.0 again
#   log.replay(blank_skill)   # the same edits from nothing
#
# A title names one path for as long as it holds it ("Curly Hair" for a hair slot), and is unique within one log; a path whose
# atom changes takes the new atom's title, and the recipe keeps the last event per path, so the compaction always replays true.
# Values are held as copies (copy()): the log never shares a sub-resource with the thing being edited. A resource with a file is
# kept by reference, in JSON by ref() (a path now; the hidden id when Content.gid() lands: the one seam).
#
# Verbs (Ops, Scripts/Forge/Ops.gd): a verb's event also carries `verb` (the word), `w` (its words as said) and `k` (its slot key: "tint robe"),
# and, when it wrote more than one path, `g` ([[path, before, after], ...], one undo step: group()). Its recipe line is a `say` ("species dwarf"):
# apply_recipe() runs it through the verb (gates checked) when given an Ops, else writes its paths exactly, as for any other event.

signal changed

const BASE := ""  # the path of a whole-object event: Start from, a resumed draft (its before and after are state())
const VERB := ">"  # a verb's slot key in titles (">tint robe"), never a property path

var events: Array[Dictionary] = []
var cursor := 0  # how many events are applied
var titles := {}  # path -> its title now
var _open := false  # the last event may still take a merge (no undo, redo or other path since)


# --- Recording

# Notes an edit of `path` from `before` to `after`. Edits to one path within ForgeTuning.merge_ms of each other are one event (a drag,
# typing); one that ends where it began is no event at all. `label` is the title wanted ("" for the path as a heading); `shown` the
# values as a person reads them; `now` the time in msec (tests pass their own).
func record(path: String, before: Variant, after: Variant, label := "", shown: Array = [], now := -1) -> Dictionary:
	if now < 0:
		now = Time.get_ticks_msec()
	var a: Variant = copy(after)
	if _open and cursor > 0 and cursor == events.size():
		var last := events[cursor - 1]
		if last.p == path and path != BASE and now - int(last.at) <= ForgeTuning.current().merge_ms:
			last.a = a
			last.v = shown
			last.at = now
			last.t = _title(path, label)
			if same(last.a, last.b):
				events.pop_back()
				cursor -= 1
				_open = false
			changed.emit()
			return last
	events.resize(cursor)
	var e := {t = _title(path, label), v = shown, p = path, b = copy(before), a = a, at = now}
	events.append(e)
	cursor += 1
	_open = true
	changed.emit()
	return e


# A verb's change as one event (Ops.run): `writes` the [path, before, after] it made, in order; one undo step, one recipe line. `key` names its
# slot for the recipe ("tint robe": the last tint of the robe is kept, the hair's too); `shown` the values in words. `each`: every saying is a
# recipe line of its own (a paint stroke: strokes add up, the last isn't the whole); `shared`: the title is used as given, several slots may hold
# it (every stroke of a map is titled by the map, both sides' anchors "Anchor").
func group(title: String, verb: StringName, words: Array, writes: Array, shown: Array = [], key := "", now := -1, each := false, shared := false) -> Dictionary:
	if now < 0:
		now = Time.get_ticks_msec()
	if key == "":
		key = String(verb)
	events.resize(cursor)
	var first: Array = writes[0]
	var e := {t = title if shared or each else _title(VERB + key, title), v = shown, p = first[0], b = copy(first[1]), a = copy(first[2]), at = now,
			verb = verb, w = words.map(func(x: Variant) -> String: return str(x)), k = key}
	if each:
		e.each = true
	if shared or each:
		e.shared = true
	if writes.size() > 1:
		e.g = writes.map(func(x: Array) -> Array: return [x[0], copy(x[1]), copy(x[2])])
	events.append(e)
	cursor += 1
	_open = false
	changed.emit()
	return e


# Folds the last event into the one before it when both are one verb's slot said within ForgeTuning.merge_ms (a name typed a key at a time
# through its verb): one undo step, as record() merges a drag; back where it began, no event. Opt-in: the caller says when typing is typing.
func fold_last() -> void:
	if cursor < 2 or cursor != events.size():
		return
	var a := events[cursor - 2]
	var b := events[cursor - 1]
	if not a.has("verb") or not b.has("verb") or a.k != b.k or int(b.at) - int(a.at) > ForgeTuning.current().merge_ms:
		return
	var befores := {}
	for w: Array in (a.g if a.has("g") else [[a.p, a.b, a.a]]):
		befores[w[0]] = w[1]
	var writes: Array = b.g if b.has("g") else [[b.p, b.b, b.a]]
	for w: Array in writes:
		if befores.has(w[0]):
			w[1] = befores[w[0]]
	for w: Array in (a.g if a.has("g") else [[a.p, a.b, a.a]]):
		if not writes.any(func(x: Array) -> bool: return x[0] == w[0]):
			writes.append(w)
	writes = writes.filter(func(x: Array) -> bool: return not same(x[1], x[2]))
	events.remove_at(cursor - 2)
	cursor -= 1
	if writes.is_empty():
		events.pop_back()
		cursor -= 1
		changed.emit()
		return
	b.p = writes[0][0]
	b.b = writes[0][1]
	b.a = writes[0][2]
	b.erase("g")
	if writes.size() > 1:
		b.g = writes
	changed.emit()


# A verb event's line as said: "species dwarf".
static func line_of(e: Dictionary) -> String:
	return " ".join(PackedStringArray([String(e.verb)] + Array(e.get("w", []))))


# The next edit is its own event, whatever came before it.
func seal() -> void:
	_open = false


# A title for path: the label wanted, kept unique among the other paths' ("Range", then "Range 2" for a second path asking for it).
func _title(path: String, label: String) -> String:
	if label == "":
		label = titles.get(path, path.trim_prefix("@").capitalize() if path != BASE else "Start from")
	var want := label
	var n := 2
	while true:
		var clash := false
		for p: String in titles:
			if p != path and titles[p] == want:
				clash = true
		if not clash:
			break
		want = "%s %d" % [label, n]
		n += 1
	titles[path] = want
	return want


# --- Moving through it

func can_undo() -> bool:
	return cursor > 0


func can_redo() -> bool:
	return cursor < events.size()


# Takes back the last applied event on `o` (its `b` written through the field's setter): the event, or {}.
func undo(o: Object) -> Dictionary:
	if cursor == 0:
		return {}
	cursor -= 1
	_open = false
	var e := events[cursor]
	_apply(o, e, true)
	changed.emit()
	return e


func redo(o: Object) -> Dictionary:
	if cursor >= events.size():
		return {}
	var e := events[cursor]
	cursor += 1
	_open = false
	_apply(o, e, false)
	changed.emit()
	return e


# Moves the cursor to `to` events applied (0: nothing; events.size(): all), undoing or redoing each between.
func rewind(o: Object, to: int) -> void:
	to = clampi(to, 0, events.size())
	while cursor > to:
		undo(o)
	while cursor < to:
		redo(o)


# Applies the first `upto` events (the cursor's by default) in order to `o`, a blank(): the thing as the log built it.
func replay(o: Object, upto := -1) -> void:
	for i in cursor if upto < 0 else mini(upto, events.size()):
		_apply(o, events[i], false)


# An event's values on o: its after (or, going back, its before), every path of a verb's group (backwards when going back).
func _apply(o: Object, e: Dictionary, back: bool) -> void:
	if not e.has("g"):
		_write(o, e.p, e.b if back else e.a)
		return
	var g: Array = e.g.duplicate()
	if back:
		g.reverse()
	for w: Array in g:
		_write(o, w[0], w[1] if back else w[2])


# A path "bio/behaviour" is the property of the resource a property holds (a form on a sub-resource records under its prefix, Form option `at`).
func _write(o: Object, path: String, v: Variant) -> void:
	write(o, path, v)


static func write(o: Object, path: String, v: Variant) -> void:
	if path == BASE:
		set_state(o, v)
	elif path.contains("/"):
		var held: Variant = o.get(path.get_slice("/", 0))
		if held is Object:
			write(held, path.substr(path.find("/") + 1), v)
	else:
		o.set(path, copy(v))


# What path holds on o now (write()'s reverse; null when a resource on the way is missing).
static func read(o: Object, path: String) -> Variant:
	if path == BASE:
		return state(o)
	if path.contains("/"):
		var held: Variant = o.get(path.get_slice("/", 0))
		return read(held, path.substr(path.find("/") + 1)) if held is Object else null
	return o.get(path)


# --- The recipe

# The applied events compacted: from the last whole-object event, the last event of each path, in the order the paths were first
# touched. Replayed on blank() it ends where the whole log does.
func recipe() -> Array[Dictionary]:
	var from := 0
	var verbs := false
	for i in cursor:
		if events[i].p == BASE and not events[i].has("verb"):
			from = i
	var last := {}
	var order: Array[String] = []
	for i in range(from, cursor):
		var p := _slot(events[i]) if not events[i].get("each", false) else "#%d" % i
		verbs = verbs or events[i].has("verb")
		if p not in last:
			order.append(p)
		last[p] = i
	var kept: Array = order.map(func(p: String) -> int: return last[p])
	if verbs:  # (a verb writes several paths, and a later one may write some of them again: the kept events go in the order they were made)
		kept.sort()
	var out: Array[Dictionary] = []
	for i: int in kept:
		out.append(events[i])
	return out


# What a recipe keeps one of: a path, or a verb's slot ("tint robe").
static func _slot(e: Dictionary) -> String:
	return VERB + str(e.k) if e.has("verb") else str(e.p)


# The recipe as the file a person reads: [{t, v, a, p}] under the kind (a is the exact value, v the words).
func recipe_text(kind: String) -> String:
	var out := []
	var kept := recipe()
	var last_image := {}  # path -> the last event that wrote a drawn image to it
	for i in kept.size():
		for w: Array in (kept[i].g if kept[i].has("g") else []):
			if w[2] is ImageTexture:
				last_image[w[0]] = i
	for i in kept.size():
		var e := kept[i]
		var r := {t = e.t, v = e.v, p = e.p, a = encode(e.a)}
		if e.has("verb"):
			r.say = line_of(e)
			r.k = e.k
			_flags_to(e, r)
			if e.has("g"):  # (an image a verb derived, a tile's icon, is kept once, in the last event that wrote it: the earlier ones' are regenerated on replay)
				r.g = e.g.filter(func(x: Array) -> bool: return not x[2] is ImageTexture or last_image.get(x[0]) == i).map(func(x: Array) -> Array: return [x[0], encode(x[2])])
		out.append(r)
	return JSON.stringify({kind = kind, events = out}, "\t")


# The thing a recipe's text makes: `o` (a blank()) with each event applied. Given `ops` (an Ops on o), a `say` line goes through its verb, gates
# and all, and so does a words recipe's top-level `say` list ({"kind": "unit", "say": ["class cleric", "species dwarf"]}); refusals land in
# ops.refused and the rest still apply. Without one, a verb event's paths are written as recorded (exact) and a words recipe can't be read.
# Into ops.log, when it has one, go the plain events too, so the log rebuilt is the recipe.
static func apply_recipe(o: Object, text: String, ops: Ops = null) -> bool:
	var d: Variant = JSON.parse_string(text)
	if not d is Dictionary or not (d.get("events") is Array or d.get("say") is Array):
		return false
	if d.get("say") is Array and not d.get("events") is Array and ops == null:
		return false
	var log := ops.log if ops and ops.log else null
	for e: Dictionary in d.get("events", []):
		if e.has("say") and ops:
			ops.say(str(e.say))
			continue
		var writes: Array = e.g if e.get("g") is Array else [[e.p, e.a]]
		for w: Array in writes:
			var after: Variant = decode(w[1])
			if log:
				log.record(str(w[0]), copy(read(o, str(w[0]))), after, str(e.get("t", "")), e.v if e.get("v") is Array else [])
				log.seal()
			write(o, str(w[0]), after)
	if ops:
		for line: Variant in d.get("say", []):
			ops.say(str(line))
	return true


# Whether a recipe's text has words to say (a verb's line or a words recipe): it then needs its forge's Ops to replay (Builder.rebuild).
static func says(text: String) -> bool:
	var d: Variant = JSON.parse_string(text)
	if not d is Dictionary:
		return false
	if d.get("say") is Array:
		return true
	return d.get("events") is Array and (d.events as Array).any(func(e: Variant) -> bool: return e is Dictionary and e.has("say"))


# A recipe's text as a log (its events applied, each at its own value): what a headless rebuild (Util/recipe.gd) saves beside the thing it makes.
static func from_recipe(text: String) -> ForgeLog:
	var d: Variant = JSON.parse_string(text)
	if not d is Dictionary or not d.get("events") is Array:
		return null
	var log := ForgeLog.new()
	for e: Dictionary in d.events:
		var v: Array = e.v if e.get("v") is Array else []
		var ev := {t = str(e.t), v = v, p = str(e.p), at = 0, b = null, a = decode(e.a)}
		if e.has("say"):
			var pw := Ops.parse(str(e.say))
			ev.verb = pw[0]
			ev.w = pw[1]
			ev.k = str(e.get("k", pw[0]))
			_flags_to(e, ev)
			if e.get("g") is Array:
				ev.g = (e.g as Array).map(func(x: Array) -> Array: return [str(x[0]), null, decode(x[1])])
		log.events.append(ev)
		if not ev.has("shared"):
			log.titles[_slot(ev)] = str(e.t)
	log.cursor = log.events.size()
	return log


# --- Saving the whole log (the resume file, user://forge/logs/)

func to_text() -> String:
	var out := []
	for e in events:
		var r := {t = e.t, v = e.v, p = e.p, at = e.at, b = encode(e.b), a = encode(e.a)}
		if e.has("verb"):
			r.verb = String(e.verb)
			r.w = e.w
			r.k = e.k
			_flags_to(e, r)
			if e.has("g"):
				r.g = e.g.map(func(x: Array) -> Array: return [x[0], encode(x[1]), encode(x[2])])
		out.append(r)
	return JSON.stringify({cursor = cursor, events = out})


static func from_text(text: String) -> ForgeLog:
	var d: Variant = JSON.parse_string(text)
	if not d is Dictionary or not d.get("events") is Array:
		return null
	var log := ForgeLog.new()
	for e: Dictionary in d.events:
		var v: Array = e.v if e.get("v") is Array else []
		var ev := {t = str(e.t), v = v, p = str(e.p), at = int(e.at), b = decode(e.b), a = decode(e.a)}
		if e.has("verb"):
			ev.verb = StringName(e.verb)
			ev.w = e.w
			ev.k = str(e.k)
			_flags_to(e, ev)
			if e.get("g") is Array:
				ev.g = (e.g as Array).map(func(x: Array) -> Array: return [str(x[0]), decode(x[1]), decode(x[2])])
		log.events.append(ev)
		if not ev.has("shared"):
			log.titles[_slot(ev)] = str(e.t)
	log.cursor = clampi(int(d.get("cursor", log.events.size())), 0, log.events.size())
	return log


# A verb event's group() flags (each, shared) carried from one form of it to another (the log, its file, the recipe).
static func _flags_to(from: Dictionary, to: Dictionary) -> void:
	for f in ["each", "shared"]:
		if from.get(f, false):
			to[f] = true


# --- Values

# The hidden id's seam: how a resource with a file is named in JSON, and found again.
static func ref(r: Resource) -> Dictionary:
	return {res = r.resource_path, gid = Content.gid(r)}


# The file's resource, unless the file now holds another thing (a gid of its own that isn't the one named).
static func resolve(d: Dictionary) -> Resource:
	var r: Resource = load(d.res)
	return null if r != null and d.has("gid") and r.has_meta(&"gid") and r.get_meta(&"gid") != d.gid else r


static func _internal(r: Resource) -> bool:
	return r.resource_path == "" or r.resource_path.contains("::")


# A copy of v the log may keep: containers and the resources inside them (those with no file of their own) copied, the rest shared
# (a dictionary's keys stay as they are: Dictionary.duplicate_deep() copies a reserve used as a key, and it is then no key of anything).
static func copy(v: Variant) -> Variant:
	match typeof(v):
		TYPE_ARRAY:
			var out: Array = v.duplicate()
			for i in out.size():
				out[i] = copy(out[i])
			return out
		TYPE_DICTIONARY:
			var out: Dictionary = v.duplicate()
			for k in out.keys():
				out[k] = copy(out[k])
			return out
		TYPE_PACKED_STRING_ARRAY:
			return v.duplicate()  # (packed arrays are passed by reference: a row written later must not reach the log's copy)
		TYPE_OBJECT:
			if v is Resource and _internal(v):
				return deep(v)
	return v


# A copy of r whatever file it has, its exported properties copied the same way.
static func deep(r: Resource) -> Resource:
	var c: Resource = r.duplicate()
	for p in Form.properties(r):
		c.set(p.name, copy(r.get(p.name)))
	return c


# Whether two values are the same edit-wise: numbers by value, a resource with a file by that file, one without by its exported fields.
static func same(a: Variant, b: Variant) -> bool:
	var ta := typeof(a)
	var tb := typeof(b)
	if ta != tb:
		if (ta == TYPE_INT or ta == TYPE_FLOAT) and (tb == TYPE_INT or tb == TYPE_FLOAT):
			return _near(float(a), float(b))
		if (ta == TYPE_STRING or ta == TYPE_STRING_NAME) and (tb == TYPE_STRING or tb == TYPE_STRING_NAME):
			return str(a) == str(b)
		return false
	match ta:
		TYPE_FLOAT:
			return _near(a, b)
		TYPE_COLOR, TYPE_VECTOR2:
			return a.is_equal_approx(b)
		TYPE_ARRAY:
			if a.size() != b.size():
				return false
			for i in a.size():
				if not same(a[i], b[i]):
					return false
			return true
		TYPE_DICTIONARY:
			if a.size() != b.size():
				return false
			for k in a:
				if not b.has(k) or not same(a[k], b[k]):
					return false
			return true
		TYPE_OBJECT:
			if a == b:
				return true
			if a == null or b == null or not a is Resource or not b is Resource:
				return false
			if a is Image and b is Image:  # a drawn part's canvas: by its pixels
				return a.get_size() == b.get_size() and a.get_format() == b.get_format() and a.get_data() == b.get_data()
			if a is ImageTexture and b is ImageTexture:  # a drawn look: by its pixels
				var ia: Image = a.get_image()
				var ib: Image = b.get_image()
				return ia != null and ib != null and ia.get_size() == ib.get_size() and ia.get_data() == ib.get_data()
			if not _internal(a) or not _internal(b):
				return a.resource_path == b.resource_path
			if a.get_script() != b.get_script() or a.get_class() != b.get_class():
				return false
			var props := Form.properties(a)
			for p in props:
				if not same(a.get(p.name), b.get(p.name)):
					return false
			return not props.is_empty()
	return a == b


# (a float written to JSON and read back may differ in its last digits)
static func _near(a: float, b: float) -> bool:
	return absf(a - b) <= 1e-9 * maxf(1.0, absf(a))


# Every exported property of o as copies: the whole-object value of a Start from or a resumed draft.
static func state(o: Object) -> Dictionary:
	var out := {}
	for p in Form.properties(o):
		out[p.name] = copy(o.get(p.name))
	return out


static func set_state(o: Object, s: Dictionary) -> void:
	for k in s:
		o.set(k, copy(s[k]))


# Whether two things have the same exported properties.
static func same_state(a: Object, b: Object) -> bool:
	return same(state(a), state(b))


# v in a few words, a list of them: a pick's name, "On", "Scarlet", "Stone", "Large"; a list as its items, then "+N".
static func shown(v: Variant) -> Array:
	var t := ForgeTuning.current()
	var out := []
	match typeof(v):
		TYPE_NIL:
			out.append("None")
		TYPE_BOOL:
			out.append("On" if v else "Off")
		TYPE_INT:
			out.append(str(v))
		TYPE_FLOAT:
			out.append(str(snappedf(v, 0.01)))
		TYPE_COLOR:
			out.append("#" + v.to_html(v.a < 1.0))
		TYPE_VECTOR2I, TYPE_VECTOR2:
			out.append("%s, %s" % [snappedf(v.x, 0.01), snappedf(v.y, 0.01)])
		TYPE_ARRAY:
			for x in v:
				out.append_array(shown(x))
			if out.is_empty():
				out.append("None")
		TYPE_DICTIONARY:
			for k in v:
				out.append("%s %s" % [" ".join(shown(k)), " ".join(shown(v[k]))])
			if out.is_empty():
				out.append("None")
		TYPE_OBJECT:
			out.append(Catalogue.label_of(v) if v is Resource else Catalogue.name_of(v))
		_:
			out.append(str(v))
	var cut: Array = out.slice(0, t.shown_max)
	if out.size() > cut.size():
		cut.append("+%d" % (out.size() - cut.size()))
	return cut.map(func(s: String) -> String: return s if s.length() <= t.shown_len else s.left(t.shown_len - 1) + "…")


# v as JSON-safe data: a resource with a file by ref(), one without by its class and exported fields, a typed container with its
# types, and the kinds JSON lacks as one-key dictionaries. A float that is whole is {f}, so decode() can tell it from an int.
static func encode(v: Variant) -> Variant:
	match typeof(v):
		TYPE_OBJECT:
			if v == null or not v is Resource:
				return null
			if not _internal(v):
				return ref(v)
			if v is Image:  # a drawn part's canvas
				var im: Image = v.duplicate()
				im.convert(Image.FORMAT_RGBA8)
				return {px = Marshalls.raw_to_base64(im.get_data()), w = im.get_width(), h = im.get_height()}
			if v is ImageTexture:  # a drawn look (a tile's): its pixels
				var img: Image = v.get_image()
				if img and img.get_format() != Image.FORMAT_RGBA8:
					img.convert(Image.FORMAT_RGBA8)
				return {img = Marshalls.raw_to_base64(img.get_data()), w = img.get_width(), h = img.get_height()} if img else null
			var props := {}
			for p in Form.properties(v):
				props[p.name] = encode(v.get(p.name))
			var sc: Script = v.get_script()
			return {obj = v.get_class(), script = sc.resource_path if sc else "", props = props}
		TYPE_FLOAT:
			return {f = v} if v == floorf(v) and absf(v) < 1e15 else v
		TYPE_STRING_NAME:
			return {sn = String(v)}
		TYPE_PACKED_STRING_ARRAY:
			return {pss = Array(v)}
		TYPE_VECTOR2I:
			return {v2i = [v.x, v.y]}
		TYPE_VECTOR2:
			return {v2 = [v.x, v.y]}
		TYPE_RECT2I:
			return {r2i = [v.position.x, v.position.y, v.size.x, v.size.y]}
		TYPE_COLOR:
			return {col = [v.r, v.g, v.b, v.a]}
		TYPE_ARRAY:
			var out := (v as Array).map(encode)
			if v.is_typed():
				var sc: Script = v.get_typed_script()
				return {arr = out, of = [v.get_typed_builtin(), String(v.get_typed_class_name()), sc.resource_path if sc else ""]}
			return out
		TYPE_DICTIONARY:
			var pairs := []
			for k in v:
				pairs.append([encode(k), encode(v[k])])
			var d := {dict = pairs}
			if v.is_typed_key() or v.is_typed_value():
				d.types = [_type_of(v.get_typed_key_builtin(), v.get_typed_key_class_name(), v.get_typed_key_script()),
						_type_of(v.get_typed_value_builtin(), v.get_typed_value_class_name(), v.get_typed_value_script())]
			return d
	return v


static func _type_of(builtin: int, cls: StringName, script: Variant) -> Array:
	return [builtin, String(cls), (script as Script).resource_path if script else ""]


static func decode(v: Variant) -> Variant:
	if v is Array:
		return v.map(decode)
	if v is float:
		return int(v) if v == floorf(v) and absf(v) < 1e15 else v
	if not v is Dictionary:
		return v
	if v.has("res"):
		return resolve(v)
	if v.has("px"):
		return Image.create_from_data(int(v.w), int(v.h), false, Image.FORMAT_RGBA8, Marshalls.base64_to_raw(v.px))
	if v.has("img"):
		return ImageTexture.create_from_image(Image.create_from_data(int(v.w), int(v.h), false, Image.FORMAT_RGBA8, Marshalls.base64_to_raw(v.img)))
	if v.has("pss"):
		return PackedStringArray(v.pss)
	if v.has("obj"):
		var sc: Script = load(v.script) if v.script != "" else null
		var r: Resource = sc.new() if sc else ClassDB.instantiate(v.obj)
		for k: String in v.props:
			r.set(k, decode(v.props[k]))
		return r
	if v.has("f"):
		return float(v.f)
	if v.has("sn"):
		return StringName(v.sn)
	if v.has("v2i"):
		return Vector2i(int(v.v2i[0]), int(v.v2i[1]))
	if v.has("v2"):
		return Vector2(v.v2[0], v.v2[1])
	if v.has("r2i"):
		return Rect2i(int(v.r2i[0]), int(v.r2i[1]), int(v.r2i[2]), int(v.r2i[3]))
	if v.has("col"):
		return Color(v.col[0], v.col[1], v.col[2], v.col[3])
	if v.has("arr"):
		var of: Array = v.of
		var out := Array([], int(of[0]), StringName(of[1]), load(of[2]) if of[2] != "" else null)
		for x in v.arr:
			out.append(decode(x))
		return out
	if v.has("dict"):
		var out := {}
		if v.has("types"):
			var k: Array = v.types[0]
			var t: Array = v.types[1]
			out = Dictionary({}, int(k[0]), StringName(k[1]), load(k[2]) if k[2] != "" else null, int(t[0]), StringName(t[1]), load(t[2]) if t[2] != "" else null)
		for pair: Array in v.dict:
			out[decode(pair[0])] = decode(pair[1])
		return out
	return null
