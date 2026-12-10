class_name DangerZone
extends Hazard

# Danger Zone: fills a Locale with illusory hazards (Hazard's images, in the battle's default nature), a share of its tiles by rank
# (IllusionTuning.danger_density x rank, at most danger_cap). Aimed outside any Locale, it makes one first: a Point of Interest, the
# `poi` set piece about the aim (SetPieces.make(), the same generator the Arena's modifiers use; Memories sees it as one place).


func apply_at(c: Cast, cell: Vector2i) -> void:
	var b := c.battle
	var place := b.locale_at(cell)
	if place == null:
		place = poi(b, cell)
	var tuning := IllusionTuning.current()
	var free: Array[Vector2i] = []
	for x in range(place.area.position.x, place.area.end.x):
		for y in range(place.area.position.y, place.area.end.y):
			var at := Vector2i(x, y)
			if b.on_map(at) and b.unit_at(at) == null and b.footing(c.caster, at):
				free.append(at)
	var n := clampi(ceili(free.size() * tuning.danger_density * c.impact_rank()), 1, tuning.danger_cap)
	for i in mini(n, free.size()):
		var k := b.rng.randi_range(0, free.size() - 1)
		raise_at(c, free[k])
		free.remove_at(k)


# The Point of Interest it makes about cell: the shared set-piece generator's (SetPieces, the `poi` piece: its Locale's name, tags and size).
func poi(b: Battle, cell: Vector2i) -> Locale:
	var made := SetPieces.current().make(b, [&"poi"], b.rng, {at = cell, bounds = b.map.get_used_rect()})
	return made.pieces[0] if not made.pieces.is_empty() else null


func describe_as(c: Cast) -> String:
	return "Fills the place it is aimed at (a Point of Interest, made if there is none) with illusory hazards, %d%% of its tiles: %s" % [roundi(IllusionTuning.current().danger_density * c.impact_rank() * 100.0), super.describe_as(c)]


func describe(rank: int) -> String:
	return describe_as(Cast.at(rank))
