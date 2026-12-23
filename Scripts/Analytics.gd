class_name Analytics
extends RefCounted

# Flat-file analytics, the Godot side (Util/ANALYTICS.md; the reader is Util/analytics.py). A sim sets `rec` to record, and nothing
# else changes: with `rec` null every static below returns at once, and no battle is listened to.
# First table, ai_skill_use: per skill, what the AI's units held, cast, and held through a turn without casting.
#   begin(u) / finish(u) bracket one unit's AI turn (Tests/sims/field.gd play()); watch(b) counts the casts (Battle.used).

const TABLE := "ai_skill_use"
const VERSION := 1

static var rec: Analytics = null  # set by a sim to record; null: off, free

var rows := {}  # skill id -> {name, held, cast, idle, units}: unit-turns holding it, casts, unit-turns it was held and not cast, unit-fights holding it
var _open := {}  # unit -> {skill id: cast this turn}, while its turn is bracketed
var _seen := {}  # unit -> true: counted into units


static func watch(b: Battle) -> void:
	if rec:
		b.used.connect(rec._on_used)


static func begin(u: Unit) -> void:
	if rec:
		rec._begin(u)


static func finish(u: Unit) -> void:
	if rec:
		rec._finish(u)


# What the sims' reports say of how often the AI casts a skill it holds: {skill id: casts per held unit-turn, 0 to 1}, over the newest `days` report
# days under `root`, for skills held `min_held` unit-turns or more. Optional (a pure read for the Library's build ideas): {} where there are no reports.
static func rates(root := "res://reports/analytics", days := 14, min_held := 10) -> Dictionary:
	var dir := DirAccess.open(root)
	if dir == null:
		return {}
	var folders := Array(dir.get_directories())
	folders.sort()
	folders.reverse()
	var held := {}
	var cast := {}
	for day in folders.slice(0, days):
		var sub := DirAccess.open("%s/%s" % [root, day])
		for f in sub.get_files() if sub else PackedStringArray():
			if not (f.begins_with(TABLE) and f.ends_with(".jsonl")):
				continue
			for line in FileAccess.get_file_as_string("%s/%s/%s" % [root, day, f]).split("\n", false):
				var row: Variant = JSON.parse_string(line)
				if row is Dictionary and row.has("skill"):
					held[row.skill] = int(held.get(row.skill, 0)) + int(row.get("held", 0))
					cast[row.skill] = int(cast.get(row.skill, 0)) + int(row.get("cast", 0))
	var out := {}
	for id in held:
		if held[id] >= min_held:
			out[id] = clampf(float(cast[id]) / held[id], 0.0, 1.0)
	return out


static func skill_id(s: Skill) -> String:
	return s.resource_path.get_file().get_basename() if s.resource_path else String(s.name).to_lower().replace(" ", "_")


func _row(s: Skill) -> Dictionary:
	var id := skill_id(s)
	if not rows.has(id):
		rows[id] = {name = String(s.name), held = 0, cast = 0, idle = 0, units = 0}
	return rows[id]


# Held: an active (a castable one) on its bar, not switched off.
func _begin(u: Unit) -> void:
	var mine := {}
	for s in u.hotbar:
		if s == null or s.passive or u.disabled.has(s):
			continue
		var r := _row(s)
		r.held += 1
		if not _seen.has(u):
			r.units += 1
		mine[skill_id(s)] = false
	_seen[u] = true
	_open[u] = mine


func _finish(u: Unit) -> void:
	var mine: Dictionary = _open.get(u, {})
	for id in mine:
		if not mine[id]:
			rows[id].idle += 1
	_open.erase(u)


func _on_used(caster: Unit, skill: Skill, _at: Variant, _dealt: int) -> void:
	_row(skill).cast += 1
	var mine: Dictionary = _open.get(caster, {})
	if mine.has(skill_id(skill)):
		mine[skill_id(skill)] = true


# The rows as JSON lines (one per skill) for one seed, then forgets them: the next seed starts clean.
func flush(seed: int) -> Array[String]:
	var out: Array[String] = []
	for id in rows:
		var r: Dictionary = rows[id]
		out.append(JSON.stringify({table = TABLE, v = VERSION, seed = seed, skill = id, name = r.name, held = r.held, cast = r.cast, idle = r.idle, units = r.units}))
	rows.clear()
	_open.clear()
	_seen.clear()
	return out
