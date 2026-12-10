class_name Loot
extends Resource

# What a unit drops as it falls (Unit.loot; Battle._on_died()): with `chance`, one of `items`, picked
# by weight (the Astral Princess: Heart Up 1, a Heart 3 - 25% and 75%).
@export var items: Array[Item] = []
@export var weights: Array[float] = []  # one per item; missing ones weigh 1
@export var chance := 1.0
@export var tomes: Array[Skill] = []  # skills it may drop as a Skill Tome (Item.tome(): `tome`'s template), listed after `items` for the weights
@export var tome: Item  # the Skill Tome template (Items/skill_tome.tres)
@export var tome_slot := "trinket"  # what a tome of it is worn as: weapon or trinket


# Everything it may drop: its items, then a Skill Tome of each of its skills.
func entries() -> Array[Item]:
	var out: Array[Item] = items.duplicate()
	if tome:
		for s in tomes:
			out.append(Item.tome(tome, s, tome_slot))
	return out


func roll(rng: RandomNumberGenerator) -> Item:
	var all := entries()
	if all.is_empty() or rng.randf() >= chance:
		return null
	var total := 0.0
	for i in all.size():
		total += weight(i, all)
	var at := rng.randf() * total
	for i in all.size():
		at -= weight(i, all)
		if at < 0.0:
			return all[i]
	return all[-1]


func weight(i: int, all: Array[Item] = []) -> float:
	var list := all if not all.is_empty() else entries()
	var w: float = weights[i] if i < weights.size() else 1.0
	return w * (list[i].rarity_pull() if i < list.size() and list[i] else 1.0)


# "Heart Up (25%) or Heart (75%)".
func describe() -> String:
	var all := entries()
	var total := 0.0
	for i in all.size():
		total += weight(i, all)
	var parts := []
	for i in all.size():
		parts.append("%s (%d%%)" % [all[i].name, roundi(100.0 * chance * weight(i, all) / total)])
	return " or ".join(parts)
