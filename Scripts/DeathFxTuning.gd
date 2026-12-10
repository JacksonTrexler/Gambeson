class_name DeathFxTuning
extends Resource

# What leaves the map how: the death effect (SpriteFXEffect) a unit gets from its type when neither it nor an item it wears names
# one (Unit.death_fx()). Tuning/death_fx.tres: edit in the Inspector. Faction first, then the first of the unit's tags listed here.
# Guesses until a person reviews them (w38): the astral faction is retrieved, astral things burst into a supernova.
@export var by_faction: Dictionary[Faction, SpriteFXEffect] = {}
@export var by_tag: Dictionary[StringName, SpriteFXEffect] = {}

static var _current: DeathFxTuning


static func current() -> DeathFxTuning:
	if _current == null:
		_current = load("res://Tuning/death_fx.tres")
	return _current


# The type default for u, or null: its faction's, else its first tag in by_tag.
func of(u: Unit) -> SpriteFXEffect:
	if u.faction != null and by_faction.has(u.faction):
		return by_faction[u.faction]
	for t in u.tags:
		if by_tag.has(t):
			return by_tag[t]
	return null
