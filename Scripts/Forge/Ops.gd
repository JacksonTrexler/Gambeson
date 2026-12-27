class_name Ops
extends RefCounted

# The verb layer (docs/plans/soulforge-2.md 2.1; the tile side's TileOps/WorldOps extend it too, docs/plans/tileparts.md 2.2): the one way a forge's
# controls, a recipe and an agent's CLI change a thing. Same words, same gates, same events, same undo, whoever says them.
#
# Contract (what a subclass gives, what every caller may rely on):
# - A line is `verb word word` ("species dwarf", "tint robe crimson", "build arms 1"), split on spaces; a verb whose last argument is `rest`
#   takes every word left ("name Hob Warden").
# - An instance holds the target and its history: `var ops := SoulOps.new(unit, history)` (GDScript statics aren't virtual, so the verbs are
#   instance methods; the target and the log are the instance's, not arguments).
# - run(verb, words) -> {ok: bool, why: StringName, events: Array[Dictionary], near: PackedStringArray, problems: Array}
#     why: &"" (done), &"unknown" (no such verb), &"bad_word" (a word that names nothing here, or too few words), &"locked" (behind an unlock
#     or a key), &"no_room" (known, but the thing has no place for it now). A refusal changes nothing and records nothing; `near` holds the
#     nearest known words, or some allowed ones when none is near (the same list a search box and the CLI show). `problems` is check()'s after a change (ContentCheck style, [] by default).
# - say(line): expand(line) first (a subclass's hook: "Bog green wet glowy" may become "tint green", "tag wet", "glow 1"), then each line is run.
# - Events: a verb that changes anything records ONE ForgeLog event through ForgeLog.group (its title, the verb and its words as said as
#   `verb`/`w`, every path it wrote with before and after), so it is one undo step and one recipe line (`say`). A verb that changes nothing
#   records nothing and is ok.
# - can(verb, words) -> the refusal run() would give, without changing anything (&"" when it would go): what greys a chip with a Form.Lock.
# - words_for(verb, arg, said) -> what argument `arg` may be now (a chip row, the CLI's `god soul words`); shown(verb, word) -> how a chip reads it.
#
# A subclass overrides verbs() (the table: {verb: {args = ["arg", ...], title = "Title", key = 0, rest = false, doc = "few words"}}; `key`: how
# many leading words name the slot, so "tint robe" and "tint hair" are two recipe lines; `each`: every saying is its own recipe line, a stroke;
# `shared`: the title as given, several slots may hold it: ForgeLog.group), plan(verb, words) (the gate and the writes, never
# touching the target: {why, writes = [[path, after], ...], shown = [words], title = "", key_words = n (a slot wider than the table's key)}), words_for, shown, words_of and, if it wants, expand
# and check. Paths are ForgeLog's ("doll/body" writes the doll's body), so undo, rewind and replay need nothing new.

const NEAR_MAX := 4  # nearest words a refusal offers
const NEAR_MIN := 0.34  # how alike a word must be to be offered (String.similarity)

var target: Object
var log: ForgeLog  # null: verbs still change the target, nothing is recorded
var refused: Array[Dictionary] = []  # every refusal say() met: {line, why, near} (what a recipe replay prints, one line each)


func _init(t: Object = null, l: ForgeLog = null) -> void:
	target = t
	log = l


# --- What a subclass gives

func verbs() -> Dictionary:
	return {}


func plan(_verb: StringName, _words: Array) -> Dictionary:
	return {why = &"unknown"}


# What argument `arg` may be, the words before it `said` (a tint's colours hang on its material).
func words_for(_verb: StringName, _arg: int, _said: Array = []) -> PackedStringArray:
	return PackedStringArray()


# How a chip shows a word ("dwarf" -> "Dwarf").
func shown(_verb: StringName, word: String) -> String:
	return word.capitalize()


# The words that say value for verb (a form's field routed through a verb: Form option `ops`).
func words_of(_verb: StringName, value: Variant) -> Array:
	return [str(value)]


# A line as the lines it stands for (the tile side's adjectives); itself by default.
func expand(line: String) -> PackedStringArray:
	return PackedStringArray([line])


# Problems with the target after a change (ContentCheck style); none by default.
func check() -> Array:
	return []


# --- The one way in

static func parse(line: String) -> Array:
	var parts := line.strip_edges().split(" ", false)
	if parts.is_empty():
		return [&"", []]
	var words := Array(parts.slice(1))
	return [StringName(parts[0].to_lower()), words]


func can(verb: StringName, words: Array) -> StringName:
	return _plan(verb, words).why


func run(verb: StringName, words: Array) -> Dictionary:
	var p := _plan(verb, words)
	if p.why != &"":
		return {ok = false, why = p.why, events = [], near = p.get("near", PackedStringArray()), problems = []}
	var done: Array = []
	for w: Array in p.get("writes", []):
		var before: Variant = ForgeLog.read(target, w[0])
		if ForgeLog.same(before, w[1]):
			continue
		before = ForgeLog.copy(before)
		ForgeLog.write(target, w[0], w[1])
		done.append([w[0], before, w[1]])
	var events: Array = []
	if not done.is_empty() and log:
		var spec: Dictionary = verbs()[verb]
		events.append(log.group(p.title, verb, words, done, p.get("shown", []), p.key, -1, spec.get("each", false), spec.get("shared", false)))
	return {ok = true, why = &"", events = events, near = PackedStringArray(), problems = check() if not done.is_empty() else []}


func run_value(verb: StringName, value: Variant) -> Dictionary:
	return run(verb, words_of(verb, value))


func say(line: String) -> Dictionary:
	var out := {ok = true, why = &"", events = [], near = PackedStringArray(), problems = []}
	for one in expand(line):
		var pw := parse(one)
		var r := run(pw[0], pw[1])
		out.events.append_array(r.events)
		out.problems = r.problems
		if not r.ok:
			refused.append({line = one, why = r.why, near = r.near})
			if out.ok:
				out.ok = false
				out.why = r.why
				out.near = r.near
	return out


func say_all(lines: PackedStringArray) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for l in lines:
		out.append(say(l))
	return out


# The nearest of menu to word: those it begins or that begin with it, then the most alike.
static func nearest(word: String, menu: PackedStringArray) -> PackedStringArray:
	var w := word.to_lower()
	var scored: Array = []
	for m in menu:
		var s := m.to_lower().similarity(w)
		if w != "" and (m.to_lower().begins_with(w) or w.begins_with(m.to_lower())):
			s += 1.0
		if s >= NEAR_MIN:
			scored.append([s, m])
	scored.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var out := PackedStringArray()
	for x: Array in scored.slice(0, NEAR_MAX):
		out.append(x[1])
	return out


# A refusal for word at argument arg: why, and the nearest of what arg may be.
func refuse(why: StringName, verb: StringName = &"", arg := -1, word := "", said: Array = []) -> Dictionary:
	return {why = why, near = suggest(word, words_for(verb, arg, said)) if arg >= 0 else PackedStringArray()}


# What a refusal offers: the nearest of menu to word, or, when none is close, the first NEAR_MAX of it (an agent always learns what's allowed).
static func suggest(word: String, menu: PackedStringArray) -> PackedStringArray:
	var out := nearest(word, menu)
	return out if not out.is_empty() else menu.slice(0, NEAR_MAX)


# The verb's plan with the shared checks first: a known verb, enough words; then the title and the key the event takes.
func _plan(verb: StringName, words: Array) -> Dictionary:
	var table := verbs()
	if not table.has(verb):
		return {why = &"unknown", near = suggest(String(verb), PackedStringArray(table.keys()))}
	var spec: Dictionary = table[verb]
	var args: Array = spec.get("args", [])
	if words.size() < int(spec.get("min", args.size())):
		return refuse(&"bad_word", verb, words.size(), "", words)
	if words.size() > args.size() and not spec.get("rest", false):
		return refuse(&"bad_word", verb, args.size(), str(words[args.size()]), words)
	var p := plan(verb, words)
	if p.get("why", &"") != &"":
		return p
	var k := int(p.get("key_words", spec.get("key", 0)))  # (a plan may widen its slot by its words: `part cracks density 3` is its own line)
	var key := " ".join(PackedStringArray([String(verb)] + words.slice(0, k).map(func(x: Variant) -> String: return str(x).to_lower())))
	p.key = key
	if str(p.get("title", "")) == "":
		var t: String = spec.get("title", String(verb).capitalize())
		for i in k:
			t += " " + str(words[i]).capitalize()
		p.title = t
	p.why = &""
	return p
