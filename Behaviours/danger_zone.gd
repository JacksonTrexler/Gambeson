class_name DangerZone
extends Hazard

# Danger Zone: fills a Locale with illusory hazards (Hazard's images, in the battle's default nature), a share of its tiles by rank
# (IllusionTuning.danger_density x rank, at most danger_cap). Aimed outside any Locale, it makes one first: a Point of Interest, a square
# of IllusionTuning.danger_reach either side of the aim (Locale, as a set piece is; Memories sees it as one place).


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


# The Point of Interest it makes about cell.
func poi(b: Battle, cell: Vector2i) -> Locale:
	var r := IllusionTuning.current().danger_reach
	var l := Locale.new()
	l.name = IllusionTuning.current().poi_name
	l.tags = [&"poi"]
	l.area = Rect2i(cell - Vector2i(r, r), Vector2i(2 * r + 1, 2 * r + 1)).intersection(b.map.get_used_rect())
	b.locales.append(l)
	return l


func describe_as(c: Cast) -> String:
	return "Fills the place it is aimed at (a Point of Interest, made if there is none) with illusory hazards, %d%% of its tiles: %s" % [roundi(IllusionTuning.current().danger_density * c.impact_rank() * 100.0), super.describe_as(c)]


func describe(rank: int) -> String:
	return describe_as(Cast.at(rank))
