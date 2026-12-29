class_name Journal
extends RefCounted

# A battle's action log (Battle.journal; docs/plans/w79-replay.md): every move or action anyone takes through
# Battle's action methods (ACTIONS: a walk, a cast, an item, a turn's end...), one compact entry each, in order -
# {k: the method, a: its arguments (encode()), rng: the rng's state as it began, by: who acted ("" for none)} -
# plus what the battle began from (start: its scene, seed and the Game state the scene reads). What happens
# inside an action (a reaction, a blow, an ally's turn as the turn ends) is part of it, not an entry of its own;
# what another unit did inside it is noted in `sub` and seals it (no undo, F289 (4)).
#
# Undo: an action by a unit undo_for approves (Battle.undo_for) keeps a Snapshot of the battle as it began.
# undo() puts the last one back - the rng too, so a retry rolls the same dice (F289 (1)). The stack holds one
# unit's actions in a row: another unit acting, a turn ending or a sealed action clears it.
#
# Replays: save() writes start + entries as JSON; play() rebuilds the battle from a file's start and calls each
# entry again, its rng set to the state the entry recorded, so the same battle comes out (digest()).

signal logged(entry: Dictionary)  # an action began (the combat log; entry.sub fills as it resolves)
signal undone(entry: Dictionary)  # undo() took this action back

const VERSION := 1
const DIR := "user://replays/"
const HELD: Array[StringName] = [&"cast", &"cast_at"]  # actions that are one stretch of their own, each change in them ending it (Unit.changed()): a cast's many reads between its changes find each unit's values once (wt16-castp95)
const NEUTRAL: Array[StringName] = [&"looks_done", &"look_ahead", &"cmd"]  # a side's opening looks: no one's move, they neither seal nor keep a snapshot

var b: Battle
var start := {}
var entries: Array[Dictionary] = []
var depth := 0  # action methods under way: only the outermost is an entry
var drift := 0  # play(): entries the replay began from another rng state than the record did, with nothing drawn between actions there (gap): it went its own way
var snapshot_ms := 0.0  # time spent capturing snapshots this battle
var snapshots := 0
var _cmds := {}  # replay: leader -> its Command
var _open: Dictionary  # the outermost entry under way
var _last_end := ""  # the rng's state as the last entry ended: another as the next begins means something drew between them (gap)
var undone_last := {}  # the entry undo() took back last (what `undone` carried)
var _undo: Array[Dictionary] = []  # {entry, snap, by: Unit}, oldest first
var _held := Vector3i.ZERO  # the read stretch the outermost action put by (Unit.suspend()), taken up again as it closes
var _level: Variant = null  # a HELD action's own stretch (Unit.hold_action()): what release_action() takes as it closes; null: none


func _init(battle: Battle) -> void:
	b = battle


# What the battle begins from (Battle._ready(), before the scene uses Game's starter up).
func begin() -> void:
	var root := b.get_parent()
	start = {version = VERSION, scene = root.scene_file_path if root else "", seed = str(b.rng.seed), state = str(b.rng.state),
			starter = encode(Game.starter), roster = Game.roster.duplicate(true), party = Array(Game.party), difficulty = Game.difficulty}
	b.reacted.connect(func(u: Unit, skill: Skill, _r: Behaviour.Reaction): _note(u, &"react", [skill]))
	b.interrupt_began.connect(func(u: Unit): _note(u, &"interrupt", []))


# An action method begins: its entry if it is the outermost, else {} (a note in the outermost's `sub`).
func open(kind: StringName, args: Array) -> Dictionary:
	depth += 1
	if depth == 1:
		_held = Unit.suspend()  # an action changes things: no stretch (AI._act()'s) holds what it found across it
		_level = Unit.hold_action() if kind in HELD else null
	var by: Unit = args[0] if not args.is_empty() and args[0] is Unit else null
	if depth > 1:
		_note(by, kind, args.slice(1))
		return {}
	var e := {k = String(kind), a = encode(args), rng = str(b.rng.state), by = String(by.name) if by else "", turn = b.turns_begun}
	if _last_end != "" and _last_end != e.rng:
		e.gap = true  # drawn on between actions (an AI's own pick: AI._make_way's check, cast_at's landing): play() takes the rng from here
	if kind not in NEUTRAL:
		if by == null or (not _undo.is_empty() and _undo.back().by != by):
			_undo.clear()
		if by and b.undo_for.is_valid() and b.undo_for.call(by):
			var s := Snapshot.capture(b)
			snapshot_ms += s.ms
			snapshots += 1
			_undo.append({entry = e, snap = s, by = by})
	entries.append(e)
	_open = e
	logged.emit(e)
	return e


func close(e: Dictionary, result: Variant = true) -> void:
	depth -= 1
	if depth == 0:
		if _level != null:
			Unit.release_action(_level)
			_level = null
		Unit.resume(_held)
	if e.is_empty():
		return
	e.ok = not (result == null or (result is bool and not result) or (result is Array and result.is_empty()) or (result is Dictionary and result.is_empty()) or (result is StringName and result == &""))
	if e.get("sealed", false):
		_undo.clear()
	_open = {}
	_last_end = str(b.rng.state)


# Something happened inside the open action: noted, and another unit's doing seals it.
func _note(by: Unit, what: StringName, args: Array) -> void:
	if _open.is_empty():
		return
	_open.get_or_add("sub", []).append([String(by.name) if by else "", String(what)] + encode(args))
	if by and String(by.name) != _open.by:
		_open.sealed = true


# Whether undo(u) would take an action back (u: only if it was u's; null: whoever's).
func can_undo(u: Unit = null) -> bool:
	return depth == 0 and not _undo.is_empty() and (u == null or _undo.back().by == u)


# The unit whose last step undo() would take back, or null.
func undoer() -> Unit:
	return _undo.back().by if can_undo() else null


# Takes the last kept action back (F289: same rolls on a retry, nothing after another unit acted). False if it can't.
func undo(u: Unit = null) -> bool:
	if not can_undo(u):
		return false
	var last: Dictionary = _undo.back()
	var was := str(b.rng.state)
	if not last.snap.restore(b):  # a unit it held is gone for good (an illusion faded): nothing to go back to
		_undo.clear()
		return false
	_undo.pop_back()
	last.entry.undone = true
	var e := {k = "undo", a = encode([last.by]), rng = was, by = String(last.by.name), turn = b.turns_begun}
	if _last_end != "" and _last_end != was:
		e.gap = true
	entries.append(e)
	_last_end = str(b.rng.state)
	logged.emit(e)
	undone_last = last.entry
	undone.emit(last.entry)
	return true


# --- Arguments as JSON

# v as JSON-safe data: a unit by name, a cell as {cell}, a resource with a file by path, an item by Save's form and
# where it is, a typed array with its type; containers through, plain values as they are.
func encode(v: Variant) -> Variant:
	match typeof(v):
		TYPE_OBJECT:
			if v == null:
				return null
			if v is Unit:
				return {unit = String(v.name)}
			if v is Item and v.resource_path == "":
				return _item_out(v)
			if v is Resource and v.resource_path != "":
				return {res = v.resource_path}
			return {obj = v.get_class()}
		TYPE_VECTOR2I:
			return {cell = [v.x, v.y]}
		TYPE_STRING_NAME:
			return {sn = String(v)}
		TYPE_ARRAY:
			var out := (v as Array).map(encode)
			if v.is_typed():
				var sc: Script = v.get_typed_script()
				return {arr = out, of = [v.get_typed_builtin(), String(v.get_typed_class_name()), sc.resource_path if sc else ""]}
			return out
		TYPE_DICTIONARY:
			var out := {}
			for k in v:
				out[str(k)] = encode(v[k])
			return {dict = out}
	return v


func decode(v: Variant) -> Variant:
	if v is Array:
		return v.map(decode)
	if not v is Dictionary:
		return int(v) if v is float and v == floorf(v) and absf(v) < 1e15 else v
	if v.has("unit"):
		return _unit(v.unit)
	if v.has("cell"):
		return Vector2i(int(v.cell[0]), int(v.cell[1]))
	if v.has("res"):
		return load(v.res)
	if v.has("sn"):
		return StringName(v.sn)
	if v.has("item"):
		return _item_in(v)
	if v.has("arr"):
		var of: Array = v.of
		var sc: Script = load(of[2]) if of[2] != "" else null
		var out := Array([], int(of[0]), StringName(of[1]), sc)
		for x in v.arr:
			out.append(decode(x))
		return out
	if v.has("dict"):
		var out := {}
		for k in v.dict:
			out[StringName(k)] = decode(v.dict[k])
		return out
	return null


func _unit(name: String) -> Unit:
	var n := b.get_node_or_null("Units/" + name)
	if n:
		return n
	for u in b.inside.keys() + b.units.values():
		if String(u.name) == name:
			return u
	return null


func _item_out(it: Item) -> Dictionary:
	var out := {item = Save.item_out(it)}
	for u: Unit in b.get_node("Units").get_children():
		for slot in ["armor", "weapon", "trinket"]:
			if u.get(slot) == it:
				out.of = String(u.name)
				out.at = slot
				return out
		for slot in u.plating:
			if u.plating[slot] == it:
				out.of = String(u.name)
				out.at = String(slot)
				return out
		var i := u.pack.find(it)
		if i >= 0:
			out.of = String(u.name)
			out.pack = i
			return out
	var i := Game.stash.find(it)
	if i >= 0:
		out.stash = i
	return out


func _item_in(d: Dictionary) -> Item:
	if d.has("of"):
		var u := _unit(d.of)
		if u and d.has("at"):
			return u.get(d.at) if d.at in ["armor", "weapon", "trinket"] else u.plating.get(StringName(d.at))
		if u and d.has("pack") and int(d.pack) < u.pack.size():
			return u.pack[int(d.pack)]
	if d.has("stash") and int(d.stash) < Game.stash.size():
		return Game.stash[int(d.stash)]
	return Save.item_in(d.item)


# --- Replays

# start and entries as a flat JSON file (DIR, or a path of the caller's). The path written, "" if it couldn't.
func save(path := "") -> String:
	if path == "":
		path = DIR + "%s.json" % Time.get_datetime_string_from_system().replace(":", "-")
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	if not f:
		return ""
	f.store_string(JSON.stringify({start = start, entries = entries}, "", false))
	return path


static func read(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	var d: Variant = JSON.parse_string(f.get_as_text()) if f else null
	return d if d is Dictionary and d.get("start", {}).get("version", 0) == VERSION else {}


# Builds a replay's battle under `parent` from its start (the Game state it read, its seed) and plays its entries.
# The Battle, or null if the file names no scene. `dress`: called with the Battle once it is built, before the first entry (a test's edits to
# its units, which a file does not hold).
static func play(data: Dictionary, parent: Node, dress := Callable()) -> Battle:
	var st: Dictionary = data.start
	if not ResourceLoader.exists(st.scene):
		return null
	var scene: Node = load(st.scene).instantiate()
	var b: Battle = scene.get_node("Battle")
	var j := b.journal
	b.rng.seed = int(st.seed)
	Game.starter = j.decode(st.starter)
	Game.roster.assign(st.roster)
	Game.party.assign(st.party.map(func(x): return int(x)))
	Game.difficulty = st.difficulty
	if data.entries.any(func(e): return e.k == "undo"):
		b.undo_for = func(_u: Unit) -> bool: return true  # every action kept: an undo it replays finds the snapshot it took back to
	if str(b.rng.state) != st.state:
		j.drift += 1
	parent.add_child(scene)
	if dress.is_valid():
		dress.call(b)
	for e in data.entries:
		j.replay(e)
	return b


# The Command a replay gives `leader` (the HUD's own does not exist there): made the first time an entry names it.
func commander(leader: Unit) -> Command:
	if not _cmds.has(leader):
		_cmds[leader] = Command.new(b, leader)
	return _cmds[leader]


# Calls one entry's action again, as it began (its rng state).
func replay(e: Dictionary) -> void:
	if str(b.rng.state) != e.rng and not e.get("gap", false):
		drift += 1
	b.rng.state = int(e.rng)
	var args: Array = decode(e.a)
	match e.k:
		"undo":
			if e.get("mind", false):
				b.mind.rewind(args[0], true)  # Mindpalace's: its strain too
			else:
				b.undo_last(args[0])
		"cmd":
			commander(args[0]).callv(args[1], args.slice(2))  # a player's order bookkeeping (Command): caps, overdrive, party, standing orders
		_:
			b.callv(e.k, args)


# The battle's outcome as one number: each unit's HP, Energy, AP, cell and timed effects, the turn, the board's
# layers and tiles, the rng. Read from the game's own state, not a Snapshot, so it checks Snapshot too.
static func digest(b: Battle) -> int:
	var parts := [b.turns_begun, b.phase, b.turn.resource_path if b.turn else "", b.rng.state, hash(b.map.tile_map_data)]
	for u: Unit in b.get_node("Units").get_children():
		parts.append([String(u.name), u.hp, u.energy, u.cell, u.is_alive(), u.ap.map(func(p: AP): return snappedf(p.amount, 0.001)),
				u.timed.keys().map(func(e: Effect): return [e.resource_path if e.resource_path else e.stat, u.timed[e].turns, u.timed[e].rank]),
				u.directive.get("strategy").resource_path if u.directive.get("strategy") else "", String(u.directive.by.name) if u.directive.get("by") else "", u.directive.get("cell"), u.overdriven, String(u.follows.name) if u.follows else ""])
	for c in b.layers:
		parts.append([c, b.layers[c].map(func(l): return l.terrain.resource_path if l.get("terrain") else str(l))])
	return hash(parts)
