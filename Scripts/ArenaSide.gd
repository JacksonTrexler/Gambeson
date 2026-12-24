class_name ArenaSide
extends Resource

# One side of an Arena (ArenaSetup.sides): a faction and who it fields. Combatants are a query by tags over the unit pool, as an Army's
# are (Army.profile()): units of `faction` carrying every tag in `tags` (empty: any), drawn `count` times by Army.pick(); `scenes` are
# fielded first by name. With nothing in the pool, class units at `level` (Bedlam.class_unit()) make up the count.
@export var faction: Faction
@export var tags: Array[StringName] = []  # what each drawn combatant must carry (general, martial, ranged...)
@export var count := 6  # combatants in all (named scenes included)
@export var level := 5  # the level of class units
@export var scenes: Array[PackedScene] = []  # combatants named outright
@export var player := false  # the player's starter joins this side (it takes the starter's faction)
@export var anchor := Vector2i(-1, -1)  # the cell it stands round (off the map's edge: its place on the ring round the middle, Arena.anchors_for())


# In a few words, for a list of sides: "Lancin: 4 at lv 6, you".
func label() -> String:
	var named := scenes.filter(func(x: PackedScene) -> bool: return x != null).size()
	return "%s: %d at lv %d%s%s" % [faction.name if faction else "No side", count, level,
			", %d named" % named if named else "", ", you" if player else ""]
