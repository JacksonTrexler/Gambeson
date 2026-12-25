class_name Stats
extends Node

# Statistics, cheaply: one of these sits under each Battle, listens to its signals (used, taking_hit, died, phase_changed) and keeps
# counters in a fixed-size table per skill, class, unit, item and behaviour: no event is logged. At the battle's end it merges the table
# into a bucket file, user://stats/<patch>_<week>.json, kept small (StatsTuning: max_rows, keep_weeks, max_total_kb). A "meta" is such a
# bucket read as win rates per choice: your own games' (mine()), or a shipped one a sim wrote (Tuning/meta.json; Tests/sims/meta_sim.gd).
# Loosely held: it names no Battle or Unit type, so it never tangles their scripts, and Battle only hands it itself (watch()).

enum {USES, HITS, DAMAGE, KILLS, TAKEN, DEATHS, FIELDED, WINS, LOSSES}  # a row's counters, then the damage-per-use histogram
const FIELDS := 9
# Later counters sit past the histogram's room (EXTRA on), so older buckets, which have the histogram right after FIELDS, still read true.
const EXTRA := 24
enum {ASSISTS = EXTRA, HEALED, MITIGATED, SURVIVED, TURNS}  # assists; HP healed (net); damage mitigated (raw minus taken); fights lived through; turn changes lived through
const ROW := EXTRA + 5
const SHIPPED := "res://Tuning/meta.json"

# A -s script (a driver, the tests) keeps to a folder of its own, as Prefs.SAVE.
static var root := "user://stats_driver" if not Engine.get_main_loop() or Engine.get_main_loop().get_script() else "user://stats"
static var enabled := true  # Battle watches itself only while on
static var persist := true  # a battle's end writes to root; off: nowhere (the test runner)
static var sink := Callable()  # if valid, a flush goes here (table, games) instead of to disk: the meta sim's own tally
static var now_unix := -1  # a test's clock; -1: the real one

var battle: Node
var table := {}  # "kind:id" -> PackedInt32Array(FIELDS + histogram buckets)
var events := 0  # handled so far and the microseconds they took (the budget: StatsTuning.event_budget_us)
var cost_us := 0
var done := false
var _seen := {}  # unit -> {faction, keys: [what it carries, "kind:id"], skills: [...]}
var _last := {}  # unit -> the skill key it last used (a kill's credit)
var _turn := 0  # turn changes so far: the assist window's clock, and a unit's turns alive
var _hurt := {}  # victim -> {unit that hurt or hexed it: _turn it last did}: who may share a kill's credit
var _aided := {}  # unit -> {unit that healed it: _turn}: who may share its kills' credit (StatsTuning.assist_heals)


# Puts a collector under a battle, unless stats are off.
static func watch(b: Node) -> Stats:
	if not enabled:
		return null
	var s := Stats.new()
	s.name = "Stats"
	s.battle = b
	b.add_child(s)
	b.used.connect(s._on_used)
	b.phase_changed.connect(s._on_phase)
	b.turn_changed.connect(func(_was: Object, _now: Object): s._turn += 1)
	b.get_node("Units").child_entered_tree.connect(func(n: Node): s._see(n))
	for u in b.get_node("Units").get_children():
		s._see(u)
	return s


static func key_of(r: Resource) -> String:
	if r == null:
		return ""
	if r.resource_path:
		return r.resource_path.get_file().get_basename()
	return String(r.get("name")).to_lower().replace(" ", "_")


static func row_size() -> int:
	return ROW


static func row(t: Dictionary, key: String) -> PackedInt32Array:
	var r: PackedInt32Array = t.get(key, PackedInt32Array())
	if r.is_empty():
		r.resize(row_size())
		t[key] = r
	return r


static func hist_bucket(n: int) -> int:
	var bounds := StatsTuning.current().hist_bounds
	for i in bounds.size():
		if n <= bounds[i]:
			return i
	return bounds.size()


# One skill used for `dealt` HP of damage (0: no hurt): the table's own rule, apart from any battle.
static func add_use(t: Dictionary, skill: String, dealt: int) -> void:
	var r := row(t, skill)
	r[USES] += 1
	if dealt > 0:
		r[HITS] += 1
		r[DAMAGE] += dealt
		r[FIELDS + hist_bucket(dealt)] += 1


static func add_to(t: Dictionary, keys: Array, field: int, n: int) -> void:
	for k in keys:
		row(t, k)[field] += n


func _on_used(caster: Object, skill: Resource, at: Variant, dealt: int) -> void:
	var t0 := Time.get_ticks_usec()
	_see(caster)
	var sk := "skill:" + key_of(skill)
	add_use(table, sk, dealt)
	_last[caster] = sk
	if dealt > 0 and _seen.has(caster):
		var keys: Array = _seen[caster].keys
		add_to(table, keys, HITS, 1)
		add_to(table, keys, DAMAGE, dealt)
	elif dealt < 0 and _seen.has(caster):  # HP went up: a heal
		add_to(table, _seen[caster].keys, HEALED, -dealt)
		if _at_ally(caster, at):
			_note(_aided, at, caster)
	elif dealt == 0 and at is Object and at != caster and _seen.has(caster) and not _at_ally(caster, at):
		_note(_hurt, at, caster)  # a skill on a foe that did no damage: a debuff
	_tick(t0)


func _on_hit(u: Object, blow: Dictionary) -> void:
	var t0 := Time.get_ticks_usec()
	_see(u)
	if blow.damage > 0 and _seen.has(u):
		add_to(table, _seen[u].keys, TAKEN, blow.damage)
	var by: Object = blow.get("by")
	if blow.damage > 0 and by != null and by != u:
		_note(_hurt, u, by)
	if _seen.has(u):
		var saved := roundi(float(blow.get("raw", blow.damage))) - int(blow.damage)
		if saved > 0:
			add_to(table, _seen[u].keys, MITIGATED, saved)
	_tick(t0)


func _on_died(u: Object) -> void:
	var t0 := Time.get_ticks_usec()
	_see(u)
	if _seen.has(u):
		add_to(table, _seen[u].keys, DEATHS, 1)
		_seen[u].dead = true
		add_to(table, _seen[u].keys, TURNS, _turn - _seen[u].born)
	var by: Object = u.get("last_hit_by")
	if by != null and is_instance_valid(by) and by != u and _seen.has(by):
		add_to(table, _seen[by].keys, KILLS, 1)
		if _last.has(by):
			row(table, _last[by])[KILLS] += 1
		_assist(u, by)
	_hurt.erase(u)
	_aided.erase(u)
	_tick(t0)


# `who` did something to `to` just now (a hurt or a heal), on the turn clock.
func _note(book: Dictionary, to: Object, who: Object) -> void:
	if not book.has(to):
		book[to] = {}
	book[to][who] = _turn


func _at_ally(a: Object, b: Variant) -> bool:
	return b is Object and a.get("faction") != null and Faction.friends(a.faction, b.get("faction"))


# An assist for each unit (not the killer, not on the victim's side) that hurt or hexed the victim within the window, and, if
# StatsTuning.assist_heals, each that healed the killer within it.
func _assist(victim: Object, killer: Object) -> void:
	var tune := StatsTuning.current()
	var got := {}
	for who in _hurt.get(victim, {}):
		if _turn - _hurt[victim][who] <= tune.assist_window:
			got[who] = true
	if tune.assist_heals:
		for who in _aided.get(killer, {}):
			if _turn - _aided[killer][who] <= tune.assist_window:
				got[who] = true
	for who in got:
		if who != killer and who != victim and _seen.has(who) and not _at_ally(victim, who):
			add_to(table, _seen[who].keys, ASSISTS, 1)


func _on_phase(_was: int, now: int) -> void:
	if now == battle.Phase.OVER:
		finish()


func _tick(t0: int) -> void:
	events += 1
	cost_us += Time.get_ticks_usec() - t0


# What a unit carries, noted the first time it does anything (or the battle ends with it still there).
func _see(n: Object) -> void:
	if n == null or _seen.has(n) or not n.has_method("temper"):
		return
	var keys: Array[String] = []
	var skills: Array[String] = []
	var role: Resource = n.get("role")
	if role:
		keys.append("role:" + key_of(role))
	var scene := String(n.get("scene_file_path")).get_file().get_basename()
	if scene:
		keys.append("unit:" + scene)
	var temper := String(n.temper())
	if temper:
		keys.append("behaviour:" + temper)
	for it_name in ["armor", "weapon", "trinket"]:
		var it: Resource = n.get(it_name)
		if it:
			keys.append("item:" + key_of(it))
	for s in n.get("slots"):
		if s != null and s.skill != null:
			var k := "skill:" + key_of(s.skill)
			if k not in skills:
				skills.append(k)
	_seen[n] = {faction = n.get("faction"), keys = keys, skills = skills, born = _turn, dead = false}
	n.taking_hit.connect(_on_hit)
	n.died.connect(_on_died)


# The battle is over: everyone fielded gets a win or a loss, and the table goes to the store.
func finish() -> void:
	if done:
		return
	done = true
	for u in battle.get_node("Units").get_children():
		_see(u)
	var victor: Object = battle.victor()
	for u in _seen:
		var snap: Dictionary = _seen[u]
		var all: Array = snap.keys + snap.skills
		add_to(table, all, FIELDED, 1)
		if victor != null and snap.faction != null:
			add_to(table, all, WINS if Faction.friends(victor, snap.faction) else LOSSES, 1)
		if not snap.dead:
			add_to(table, snap.keys, SURVIVED, 1)
			add_to(table, snap.keys, TURNS, _turn - snap.born)
	var player: Object = battle.get("player")  # the scenario's and the difficulty's win rate: did the player's side win
	var mine: Variant = player.get("faction") if player else null
	var tags := ["scenario:" + scenario(), "difficulty:" + Difficulty.AREA_NAMES.get(snappedf(clampf(battle.difficulty, 0.5, 1.5), 0.5), "Standard").to_lower()]
	add_to(table, tags, FIELDED, 1)
	if victor != null and mine != null:
		add_to(table, tags, WINS if Faction.friends(victor, mine) else LOSSES, 1)
	store(table, 1)


# The scenario this battle is: the scene it was loaded from (play, bedlam_play...; Play.key_of), else the running one.
func scenario() -> String:
	var path := String(battle.scene_file_path)
	if path.is_empty() and battle.is_inside_tree() and battle.get_tree().current_scene:
		path = Play.key_of(battle.get_tree().current_scene)  # (a Play is filed by its map's old wrapper name)
	return path.get_file().get_basename() if path else "unknown"


# ---- the store ----

static func patch() -> String:
	var v := String(ProjectSettings.get_setting("application/config/version", ""))
	return (v if v else StatsTuning.current().patch).validate_filename().replace("_", "-")


static func week_of(unix: int) -> int:
	return (unix / 86400 + 3) / 7  # weeks from the epoch, each starting on a Monday


static func _now() -> int:
	return now_unix if now_unix >= 0 else int(Time.get_unix_time_from_system())


static func path_of(patch_id: String, week: Variant) -> String:
	return "%s/%s_%s.json" % [root, patch_id, week]


# Merges a battle's table (or a sim's, `games` battles) into this week's bucket of this patch, then keeps the store small.
static func store(t: Dictionary, games: int) -> void:
	if sink.is_valid():
		sink.call(t, games)
		return
	if not persist or t.is_empty():
		return
	DirAccess.make_dir_recursive_absolute(root)
	var path := path_of(patch(), week_of(_now()))
	var b := load_bucket(path)
	b.games += games
	merge(b.rows, t)
	save_bucket(path, b)
	roll_up()
	prune()


static func merge(into: Dictionary, add: Dictionary) -> void:
	for k in add:
		var src: PackedInt32Array = add[k]
		var r: PackedInt32Array = into.get(k, PackedInt32Array())
		if r.size() < src.size():
			r.resize(src.size())
		for i in src.size():
			r[i] += src[i]
		into[k] = r


static func activity(r: PackedInt32Array) -> int:
	return r[USES] + r[FIELDED]


static func load_bucket(path: String) -> Dictionary:
	var out := {games = 0, rows = {}}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return out
	var d: Variant = JSON.parse_string(f.get_as_text())
	if d is Dictionary:
		out.games = int(d.get("games", 0))
		for k in d.get("rows", {}):
			var r := PackedInt32Array()
			r.resize(row_size())
			var a: Array = d.rows[k]
			for i in mini(a.size(), r.size()):
				r[i] = int(a[i])
			out.rows[k] = r
	return out


static func save_bucket(path: String, b: Dictionary, extra := {}) -> void:
	var tune := StatsTuning.current()
	var rows: Dictionary = b.rows
	var cap := tune.max_rows
	var text := ""
	while true:
		rows = cap_rows(b.rows, cap)
		var packed := {}
		for k in rows:
			var a: Array = Array(rows[k])
			while not a.is_empty() and a.back() == 0:
				a.pop_back()
			packed[k] = a
		var d := {games = b.games, rows = packed}
		d.merge(extra)
		text = JSON.stringify(d)
		if text.length() <= tune.max_bucket_kb * 1024 or cap <= 1:
			break
		cap = int(cap * 0.8)
	b.rows = rows
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(text)


# The `cap` most active rows.
static func cap_rows(rows: Dictionary, cap: int) -> Dictionary:
	if rows.size() <= cap:
		return rows
	var keys := rows.keys()
	keys.sort_custom(func(a: String, b: String): return activity(rows[a]) > activity(rows[b]))
	var out := {}
	for k in keys.slice(0, cap):
		out[k] = rows[k]
	return out


# (patch, week or "old") of each bucket file in the store.
static func buckets() -> Array:
	var out := []
	if not DirAccess.dir_exists_absolute(root):  # a fresh install has no store yet: no error in the log
		return out
	for fn in DirAccess.get_files_at(root):
		if fn.ends_with(".json") and "_" in fn:
			var base := fn.get_basename()
			var i := base.rfind("_")
			var w := base.substr(i + 1)
			out.append([base.left(i), -1 if w == "old" else int(w), fn])
	return out


# Buckets older than keep_weeks fold into their patch's "old" bucket.
static func roll_up() -> void:
	var cutoff := week_of(_now()) - StatsTuning.current().keep_weeks
	for e in buckets():
		if e[1] >= 0 and e[1] < cutoff:
			var old_path := path_of(e[0], "old")
			var old := load_bucket(old_path)
			var b := load_bucket("%s/%s" % [root, e[2]])
			old.games += b.games
			merge(old.rows, b.rows)
			save_bucket(old_path, old)
			DirAccess.remove_absolute("%s/%s" % [root, e[2]])


# Past max_total_kb the oldest buckets (the "old" ones first) go.
static func prune() -> void:
	var cap := StatsTuning.current().max_total_kb * 1024
	var list := buckets()
	list.sort_custom(func(a: Array, b: Array): return a[1] < b[1])
	var sizes := {}
	var total := 0
	for e in list:
		var f := FileAccess.open("%s/%s" % [root, e[2]], FileAccess.READ)
		sizes[e[2]] = f.get_length() if f else 0
		total += sizes[e[2]]
	for e in list:
		if total <= cap or list.size() <= 1:
			break
		total -= sizes[e[2]]
		DirAccess.remove_absolute("%s/%s" % [root, e[2]])
		list = list.filter(func(x: Array): return x != e)


# ---- meta: win rates per choice ----

# The buckets of this patch from the last `weeks` weeks (and its "old" one when weeks is 0: all of them), merged.
static func mine(weeks := 1) -> Dictionary:
	var out := {games = 0, rows = {}}
	var now_w := week_of(_now())
	for e in buckets():
		if e[0] == patch() and ((weeks > 0 and e[1] > now_w - weeks) or weeks == 0):
			var b := load_bucket("%s/%s" % [root, e[2]])
			out.games += b.games
			merge(out.rows, b.rows)
	return out


# What the shipped sim wrote (Tuning/meta.json), or an empty bucket.
static func shipped() -> Dictionary:
	return load_bucket(SHIPPED)


# {"kind:id" -> {games, wins, rate}} for rows with at least min_games games (wins + losses).
static func meta(b: Dictionary, min_games := 1) -> Dictionary:
	var out := {}
	for k in b.rows:
		var r: PackedInt32Array = b.rows[k]
		var g := r[WINS] + r[LOSSES]
		if g >= min_games:
			out[k] = {games = g, wins = r[WINS], rate = float(r[WINS]) / g}
	return out


# The top n keys of one kind ("skill", "role"...) by `field` (a counter) or "rate".
static func top(b: Dictionary, kind: String, by: Variant, n: int, min_games := 0) -> Array:
	var rows: Array = []
	var m := meta(b, 0)
	for k in b.rows:
		if k.begins_with(kind + ":"):
			var r: PackedInt32Array = b.rows[k]
			var g: int = m[k].games if m.has(k) else 0
			if g >= min_games:
				var v: float = (m[k].rate if g > 0 else 0.0) if by is String else float(r[by])
				rows.append([k.substr(kind.length() + 1), v, r, g])
	rows.sort_custom(func(a: Array, c: Array): return a[1] > c[1])
	return rows.slice(0, n)
