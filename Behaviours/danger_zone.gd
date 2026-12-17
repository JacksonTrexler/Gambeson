class_name DangerZone
extends Illusion

# Danger Zone: lays illusory hazards as ground (Mirage: `trap`, a Terrain tagged illusion, over a layer like any other tile) on a share of a
# Locale's tiles by rank (IllusionTuning.danger_density x rank, at most danger_cap). They hold the skill's turns and carry its guile (rank + the
# caster's mod) as trickery: viewers roll investigation against it (Mirage.look()). Aimed outside any Locale, it makes one first: a Point of
# Interest, the `poi` set piece about the aim (SetPieces.make(), the same generator the Arena's modifiers use; the `danger` piece is the same
# place sown ready-made, for a scenario or an Arena configuration).

@export var trap: Terrain  # the illusion laid (Terrain/illusory_spikes.tres)


func apply_at(c: Cast, cell: Vector2i) -> void:
	var b := c.battle
	var place := b.locale_at(cell)
	if place == null:
		place = poi(b, cell)
	if place == null or trap == null:
		return
	var tuning := IllusionTuning.current()
	var free: Array[Vector2i] = []
	for x in range(place.area.position.x, place.area.end.x):
		for y in range(place.area.position.y, place.area.end.y):
			var at := Vector2i(x, y)
			if b.on_map(at) and b.unit_at(at) == null and b.footing(c.caster, at) and Mirage.mirages(b, at).is_empty():
				free.append(at)
	var n := clampi(ceili(free.size() * tuning.danger_density * c.impact_rank()), 1, tuning.danger_cap)
	var turns := maxi(c.skill.lasts(c.rank, c.caster) + (1 if c.caster.faction == b.turn else 0), 1)  # this turn's end doesn't count
	for i in mini(n, free.size()):
		var k := b.rng.randi_range(0, free.size() - 1)
		b.lay_mirage(free[k], trap, c.caster, guile(c), turns)
		free.remove_at(k)


# The Point of Interest it makes about cell: the shared set-piece generator's (SetPieces, the `poi` piece: its Locale's name, tags and size).
func poi(b: Battle, cell: Vector2i) -> Locale:
	var made := SetPieces.current().make(b, [&"poi"], b.rng, {at = cell, bounds = b.map.get_used_rect()})
	return made.pieces[0] if not made.pieces.is_empty() else null


func describe_as(c: Cast) -> String:
	return "Fills the place it is aimed at (a Point of Interest, made if there is none) with illusory hazards laid as ground, %d%% of its tiles, for %s: those it fools take it as %s and a blow through one, or a look (trickery {r:%d} + %s), unmasks it" % [
			roundi(IllusionTuning.current().danger_density * c.impact_rank() * 100.0), "{t:%d turns}" % c.skill.lasts(c.rank, c.caster) if c.skill else "its turns",
			"Illusion Damage" if trap == null else trap.name.trim_suffix(" ??").to_lower(), c.impact_rank(), c.mod_text(c.skill.stat() if c.skill else &"intelligence")]


# Its part of its skill's gist (Gist.parts()).
func gist_parts(_c: Cast, p: Gist.Parts) -> void:
	p.verb = "Conjures"
	p.target = "illusory hazards"
	p.add("slowing foes they fool")
