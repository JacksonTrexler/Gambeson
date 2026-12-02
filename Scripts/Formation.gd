class_name Formation
extends Resource

# A group of units that spawns together (the Meadows' demons): a prefab to tweak, scale and reuse. Its
# units stand at their offsets from where it's placed, beside the feature it keeps to; harder areas
# bring more of them (count()).
@export var name := ""
@export var units: Array[PackedScene] = []
@export var offsets: Array[Vector2i] = []  # where each stands from the anchor, in order; past the end: wherever's free nearby
@export var near := &""  # ground it spawns beside, by tag (water: a pond or stream); empty: anywhere
@export var weight := 1.0  # how often it's picked against the others
@export var scales := true  # more units at a harder area (Battle.difficulty), fewer at an easier one


@export var least := 1  # fewest it brings at any difficulty (a pack: 2)
@export var most := 0  # most it brings; 0: no limit (a pack: 6)


static var _tuning: SpawnTuning
static var _seeking := {}  # scene path -> whether its unit seeks a challenge (spawn_tuning().seek_*)


# The spawn numbers (Tuning/spawn.tres), loaded once.
static func tuning() -> SpawnTuning:
	if _tuning == null:
		_tuning = load("res://Tuning/spawn.tres")
	return _tuning


# Whether a unit of scene s seeks a challenge: a bio behaviour, tag or adjective the tuning names.
static func seeks(s: PackedScene) -> bool:
	if _seeking.has(s.resource_path):
		return _seeking[s.resource_path]
	var t := tuning()
	var u: Unit = s.instantiate()
	var yes := false
	if u.bio:
		yes = u.bio.behaviour in t.seek_behaviours or u.bio.also.any(func(b: StringName): return b in t.seek_behaviours)
		yes = yes or u.bio.adjectives.any(func(a: String): return a in t.seek_adjectives)
	yes = yes or u.tags.any(func(g: StringName): return g in t.seek_tags)
	u.free()
	_seeking[s.resource_path] = yes
	return yes


# How many it brings at difficulty d for a party of luck `luck`: its own count scaled, within least and most (most 0:
# unlimited), at least 1; then luck trims it (or, unlucky, adds), by at most tuning().luck_max; a group that seeks a
# challenge (seeking()) gains seek_raise instead. Never below least or above most.
func count(d: float, luck := 0) -> int:
	var n := maxi(roundi(units.size() * d), 1) if scales else units.size()
	n = maxi(n, least)
	n = mini(n, most) if most > 0 else n
	var t := tuning()
	if seeking():
		n += t.seek_raise
	else:
		var shift := clampi(roundi(luck * t.luck_step), -t.luck_max, t.luck_max)
		n -= shift if (shift > 0 or t.unlucky_adds) else 0
	n = maxi(n, least)
	return mini(n, most) if most > 0 else n


# Whether enough of its units (tuning().seek_share) seek a challenge.
func seeking() -> bool:
	if units.is_empty():
		return false
	var k := 0
	for s in units:
		if seeks(s):
			k += 1
	return k > 0 and float(k) / units.size() >= tuning().seek_share


# The unit scenes it brings at difficulty d and luck: its own, repeated as it scales up.
func roster(d: float, luck := 0) -> Array[PackedScene]:
	var out: Array[PackedScene] = []
	for i in count(d, luck):
		out.append(units[i % units.size()])
	return out
