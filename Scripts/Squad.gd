class_name Squad
extends Resource

# A combat group (F132): the player's party is one, an allied faction's another, an opposing faction's a third; an
# encounter is built of them, sized by the area's difficulty (of(), through a Formation) or by luck. Off screen a squad is
# one entity (a cell and a head count): it moves as one (step()) and, as the sight of one it isn't friends with nears
# (near()) or an information skill reaches it (Battle.scried), it explodes (explode()) into its units, which carry its id in
# Unit.squad ever after, so what remembers a force (Memories) tells squads, not stray units.
const PACE := 2  # tiles a squad off screen covers a turn
const EXPLODE_MARGIN := 1.0  # tiles beyond a viewer's perception at which it explodes
const UNLIMITED_SIGHT := 12.0  # the perception taken where sight isn't limited

@export var name := ""
@export var faction: Faction
@export var scenes: Array[PackedScene] = []  # its units, in order
@export var offsets: Array[Vector2i] = []  # where each stands from the squad's cell once it explodes
@export var keepers: Array[int] = []  # per unit: the index of the unit that keeps it (a general's Ranger partner: Unit.keeper), -1 none; short: none
var army: StringName = &""  # the army it is one of (Army.muster()), empty: none
var id: StringName = &""
var cell := Vector2i.ZERO
var members: Array[Unit] = []  # its units once exploded
var exploded := false


# A squad of formation f's roster at difficulty d (a harder area brings more: Formation.count()), under faction, at c.
static func of(f: Formation, d: float, under: Faction, c: Vector2i, key: StringName, luck := 0) -> Squad:
	var s := Squad.new()
	s.name = f.name
	s.faction = under
	s.scenes = f.roster(d, luck)
	s.offsets = f.offsets
	s.cell = c
	s.id = key
	return s


# What a unit's squad is called in memory: its id, or a squad of one named for it.
static func key(u: Unit) -> String:
	return String(u.squad) if u.squad != &"" else "unit:" + String(u.name)


static func label(u: Unit) -> String:
	return String(u.squad) if u.squad != &"" else String(u.name)


# Its head count: the units it will explode into, then those of them still alive.
func size() -> int:
	if not exploded:
		return scenes.size()
	return members.filter(func(u: Unit): return is_instance_valid(u) and u.is_alive()).size()


# Moves PACE tiles straight towards c (off screen it needs no path).
func step(c: Vector2i) -> void:
	var d := Vector2(c - cell)
	if d.length() > PACE:
		cell += Vector2i((d.normalized() * PACE).round())
	elif d.length() > 0.0:
		cell = c


# Whether one of eyes perceives to within EXPLODE_MARGIN of it.
func near(b: Battle, eyes: Array[Unit]) -> bool:
	for u in eyes:
		var reach := b.perception_range(u)
		if Vector2(u.cell).distance_to(Vector2(cell)) <= (reach if reach >= 0.0 else UNLIMITED_SIGHT) + EXPLODE_MARGIN:
			return true
	return false


# Into its units (unseen by a side where given), each marked with the squad's id.
func explode(b: Battle, unseen_by: Faction = null) -> Array[Unit]:
	if exploded:
		return []
	exploded = true
	var made: Array[Unit] = []  # by scene index (null where there was no room)
	for i in scenes.size():
		var off: Vector2i = offsets[i] if i < offsets.size() else Vector2i(i % 3, i / 3)
		var u := b.summon(scenes[i], faction, cell + off, unseen_by)
		made.append(u)
		if u:
			u.squad = id
			u.army = army
			members.append(u)
			var k: int = keepers[i] if i < keepers.size() else -1
			if k >= 0 and made[k]:
				u.keeper = made[k]
				made[k].pet = u
				b.bonds.set_bond(made[k], u, PartnerTuning.current().start_bond)
	return members
