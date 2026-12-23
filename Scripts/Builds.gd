class_name Builds

# The Library's state and its builds (Game.library, kept in the save): the Library is sealed until LibraryTuning.cost Libranium are
# spent on it, once; a build is a named plan for one class - its learned skills with ranks, purchases, trees and picks, and
# its hotbar - taken from a unit's Unit.to_dict() and put back on a roster member of that class (a roster entry, also a
# to_dict()) whose level can pay for it. A build is plain JSON, as a roster entry is. Two lists, apart on purpose (w87): Game.library.builds is the
# shared shelf (named, any member of the class takes one: fits()/apply); a member's letters (letters()/make()) are its own slots, swapped in battle prep.

const LIBRANIUM := "res://Items/libranium.tres"
const KEYS: Array[String] = ["learned", "purchases", "trees", "picked", "bar"]  # what of a unit's dict a build keeps, beside its class and level


# The Libranium in the stash (an item to a piece).
static func libranium() -> int:
	return _held().size()


static func _held() -> Array:
	return Game.stash.filter(func(it: Item) -> bool: return it.resource_path == LIBRANIUM)


static func unlocked() -> bool:
	return level() >= 1


# The Library's level: 0 sealed, 1 open (the desk), then one more for each upgrade bought (LibraryTuning.upgrades). Kept in Game.library
# (`open` is level 1 for a save from before levels). Unlocked by setting (LibraryTuning.locked off) it is level 1 at least.
static func level() -> int:
	var l := int(Game.library.get("level", 1 if Game.library.get("open", false) else 0))
	return l if LibraryTuning.current().locked else maxi(l, 1)


# Whether the sim desk is open: the Library at LibraryTuning.sim_level.
static func sims() -> bool:
	return level() >= LibraryTuning.current().sim_level


# What the next level costs in Libranium, or -1 where the Library stands at its top (or is sealed: the gate's cost is `cost`).
static func upgrade_cost() -> int:
	var ups := LibraryTuning.current().upgrades
	var at := level() - 1
	return ups[at] if level() >= 1 and at < ups.size() else -1


# Spends n Libranium out of the stash; false (nothing spent) if it falls short.
static func _spend(n: int) -> bool:
	if libranium() < n:
		return false
	for it in _held().slice(0, n):
		Game.stash.erase(it)
	return true


# Spends the unlock cost out of the stash and opens the Library, for good. False if it's open already or the stash falls short.
static func unlock() -> bool:
	if unlocked() or not _spend(LibraryTuning.current().cost):
		return false
	Game.library.open = true
	Game.library.level = 1
	return true


# Spends upgrade_cost() on the next level. False at the top, sealed, or short of Libranium.
static func upgrade() -> bool:
	var cost := upgrade_cost()
	if cost < 0 or not _spend(cost):
		return false
	Game.library.level = level() + 1
	return true


# --- Lettered builds (the user, F286: "create lettered builds for them to use as presets during preparation. available build options is
# unit int mod (lowest 0) + library level. A would be a units default build until swapped"). A roster entry (or a unit's to_dict()) holds
# `builds`, an Array with a build for each letter A, B, C... ({} for one not made), and `build`, the index it is in: its own KEYS are that
# one's, and letters() writes them back into it, so what it learns in battle stays with its letter.

const LETTERS := "ABCDEFGHIJKLMNOPQRSTUVWXYZ"


# How many builds a unit of this int mod may hold: the mod (lowest 0) plus the Library's level, at least 1.
static func count(int_mod: int) -> int:
	return maxi(maxi(int_mod, 0) + level(), 1)


# Roster member i's mod in a stat by its class's score (its items and levels don't enter: the desk reads the roster, not a unit).
static func mod(i: int, stat: StringName) -> int:
	var e: Dictionary = Game.roster[i]
	var role: Role = load(e.role) if ResourceLoader.exists(str(e.get("role", ""))) else null
	var score: Variant = role.stats.get(stat, 10) if role else 10
	return floori((float(score) - 10.0) / 2.0)


# The count for roster member i, by its class's int.
static func slots(i: int) -> int:
	return count(mod(i, &"intelligence"))


static func letter(k: int) -> String:
	return LETTERS[clampi(k, 0, LETTERS.length() - 1)]


# The part of d (a unit's dict or a roster entry) a build keeps.
static func pick(d: Dictionary) -> Dictionary:
	var out := {}
	for k in KEYS:
		if d.has(k):
			out[k] = d[k].duplicate(true)
	return out


# The letter d is in (A, 0, until it swaps).
static func at(d: Dictionary) -> int:
	return maxi(int(d.get("build", 0)), 0)


# d's builds by letter, the one it is in as it stands now. {} for a letter not made; just the one for a dict that has none.
static func letters(d: Dictionary) -> Array:
	var out: Array = []
	var held: Variant = d.get("builds")
	if held is Array:
		out = held.duplicate(true)
	while out.size() <= at(d):
		out.append({})
	out[at(d)] = pick(d)
	return out


# The letters of d with a build, in order.
static func made(d: Dictionary) -> Array[int]:
	var out: Array[int] = []
	var all := letters(d)
	for k in all.size():
		if not all[k].is_empty():
			out.append(k)
	return out


# Whether member d (at `lvl`) can take build b up: its points a level past the first pay for it.
static func affords(b: Dictionary, lvl: int) -> bool:
	return lvl - 1 >= spent(b)


# d swapped to letter k: it must be made and paid for by d's level. False (d untouched) otherwise; else its KEYS are k's, the old letter kept.
static func swap(d: Dictionary, k: int) -> bool:
	var all := letters(d)
	if k < 0 or k >= all.size() or all[k].is_empty() or not affords(all[k], int(d.get("level", 1))):
		return false
	d.builds = all
	d.build = k
	_apply(d, all[k])
	return true


# Build b made for letter k of roster member i (bare or planned; slots(i) letters at most): kept under its letter, and put on the member
# if it is the letter it is in. False where the letter is out of range or the member can't pay for it.
static func make(i: int, k: int, b: Dictionary) -> bool:
	if i < 0 or i >= Game.roster.size() or k < 0 or k >= slots(i) or not affords(b, int(Game.roster[i].get("level", 1))):
		return false
	var e: Dictionary = Game.roster[i]
	var all := letters(e)
	while all.size() <= k:
		all.append({})
	all[k] = pick(b)
	e.builds = all
	if k == at(e):
		_apply(e, all[k])
		if i == 0:
			Game.equipped = Array(e.get("bar", [])).map(Skill.by_id)
	return true


# Roster member i in letter k (swap()); the leader's bar is Game.equipped, which wins over its entry, so it follows.
static func swap_member(i: int, k: int) -> bool:
	if i < 0 or i >= Game.roster.size() or not swap(Game.roster[i], k):
		return false
	if i == 0:
		Game.equipped = Array(Game.roster[0].get("bar", [])).map(Skill.by_id)
	return true


# b's keys onto d (what it lacks, d lacks too).
static func _apply(d: Dictionary, b: Dictionary) -> void:
	for key in KEYS:
		if b.has(key):
			d[key] = b[key].duplicate(true)
		else:
			d.erase(key)


# The saved builds, in order.
static func all() -> Array:
	var b: Variant = Game.library.get("builds")
	return b if b is Array else []


# A build from a unit's dict d (Unit.to_dict()) under name: a deep copy, so the unit's later changes don't reach it.
static func record(d: Dictionary, title: String) -> Dictionary:
	var out := {name = title, role = d.get("role", ""), level = int(d.get("level", 1))}
	for k in KEYS:
		if d.has(k):
			out[k] = d[k].duplicate(true)
	return out


# Saves b; a build of the same name is replaced. Its place in the list.
static func keep(b: Dictionary) -> int:
	if not Game.library.has("builds") or not Game.library.builds is Array:
		Game.library.builds = []
	var list: Array = Game.library.builds
	for i in list.size():
		if list[i].get("name") == b.name:
			list[i] = b
			return i
	list.append(b)
	return list.size() - 1


static func forget(i: int) -> void:
	if i >= 0 and i < all().size():
		Game.library.builds.remove_at(i)


# Skill points b has spent.
static func spent(b: Dictionary) -> int:
	return b.get("purchases", []).reduce(func(n: int, p: Array) -> int: return n + int(p[1]), 0)


# Whether b goes onto roster member i: the same class, and a level whose points (one a level past the first) pay for it.
static func fits(b: Dictionary, i: int) -> bool:
	if i < 0 or i >= Game.roster.size():
		return false
	var e: Dictionary = Game.roster[i]
	return e.get("role", "") == b.get("role", "x") and int(e.get("level", 1)) - 1 >= spent(b)


# b onto roster member i: its skills, ranks, trees, picks and bar replace the member's; level, XP, items and the rest stay. The
# leader's bar is Game.equipped, which wins over its entry, so it follows. False where it doesn't fit.
static func load_onto(b: Dictionary, i: int) -> bool:
	if not fits(b, i):
		return false
	var e: Dictionary = Game.roster[i]
	_apply(e, b)
	if i == 0:
		Game.equipped = Array(e.get("bar", [])).map(Skill.by_id)
	return true


# A unit standing for roster member i, at its level, holding b's skills (none: bare, with all its points to spend); in the tree
# is the caller's to do. The Library's plan screen works on it.
static func plan_unit(i: int, b: Dictionary = {}) -> Unit:
	var e: Dictionary = Game.roster[i]
	var f: Faction = load(e.faction) if ResourceLoader.exists(str(e.get("faction", ""))) else null
	var u := Battle.from_role(f, load(e.role), str(e.get("name", "")))
	var d := {level = int(e.get("level", 1))}
	for k in KEYS:
		if b.has(k):
			d[k] = b[k]
	u.from_dict(d)
	return u
