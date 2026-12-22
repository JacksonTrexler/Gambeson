class_name Builds

# The Library's state and its builds (Game.library, kept in the save): the Library is sealed until LibraryTuning.cost Libranium are
# spent on it, once; a build is a named plan for one class - its learned skills with ranks, purchases, trees and picks, and
# its hotbar - taken from a unit's Unit.to_dict() and put back on a roster member of that class (a roster entry, also a
# to_dict()) whose level can pay for it. A build is plain JSON, as a roster entry is.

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
# (`open` is level 1 for a save from before levels).
static func level() -> int:
	return int(Game.library.get("level", 1 if Game.library.get("open", false) else 0))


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
	for k in KEYS:
		if b.has(k):
			e[k] = b[k].duplicate(true)
		else:
			e.erase(k)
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
