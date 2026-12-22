class_name Faction
extends Resource

@export var name := ""
@export var primary := Color.WHITE    # unit glow, bar trim (darkened)
@export var secondary := Color.BLACK  # HP bar backing
@export var icon: Texture2D  # stands for the side on menus (its champion's sprite)
@export var allies: Array[Faction] = []  # sides it fights beside: neither attacks the other, and they win together - but neither's leaders command the other's units
@export var sides_with_player := false  # allied with whichever side the player's starter is on (the Astral Envoy's Wayfarers; Battle._ready())
@export var neutral := false  # a side in the field but not the fight: the battle ends once one other side is left standing (Starmen)
@export var aloof := false  # it and its units leave everyone be, and are left be, until blows on it have cost the striker enough bond, by temper (Bonds.provoke(), Bonds.turned(); Read.attitude(): ignore; Read.grudge): Olent
@export var tags: Array[StringName] = []  # what every unit of it counts as (Unit.has_tag()): Olent are void
@export var temperaments: Dictionary[String, StringName] = {}  # the moods its units draw from, one each as they join the field (Battle.temper()): the word becomes an adjective, its Bio temper the unit's own or one beside it
@export var despises: Array[StringName] = []  # tags it despises (a side's own tag names that side, a race tag a race): a leader commanding across it, either way, loses Command rank (Command.despised())
@export var wears: Array[Item] = []  # worn by each of its units with nothing in that slot (Battle.outfit_faction()): a faction's standing issue (Olent: a gambeson, no trinket)


# A copy of this side in a different stance, for one scenario to field: the Olent are neutral and aloof everywhere but the Olentian
# Incursion, where they attack. The shared resource is untouched.
func stance(is_neutral: bool, is_aloof: bool) -> Faction:
	var f: Faction = duplicate()
	f.neutral = is_neutral
	f.aloof = is_aloof
	return f


# Whether it despises u: u carries a tag it names (Unit.has_tag(): its side's tags, its own, its role's...).
func despises_unit(u: Unit) -> bool:
	return despises.any(func(t: StringName) -> bool: return u.has_tag(t))


# The same side, or allied ones (either listing the other).
static func friends(a: Faction, b: Faction) -> bool:
	return a == b or (a != null and b != null and (b in a.allies or a in b.allies))
