class_name Blast

# An explosion around a tile, shared by every skill that has one (Fireball; Metea's strike is the same area): its size by rank, the
# tiles it covers, and the blow on each unit in it through Battle.area_blow() (the reaction moments of an area skill), every tile
# exposed to its tags (Battle.expose()). The caller says what a blow does (`strike`) and what share of it gets through (`tries`).



# The explosion's radius in tiles at a rank: base + curve x ln(rank).
static func size(rank: int, extra := 0.0) -> float:
	var t := AreaTuning.current()
	return t.blast_base + t.blast_curve * log(float(maxi(rank, 1))) + extra


# Its pattern (Scripts/Pattern.gd): a burst `radius` wide; a caller with its own passes it to tiles().
static var BURST := Pattern.of(&"burst")


# The tiles of `pattern` (a burst by default) `radius` round `cell`, on the map.
static func tiles(b: Battle, cell: Vector2i, radius: float, pattern: Pattern = null, from := cell) -> Array[Vector2i]:
	return (pattern if pattern else BURST).levels(from, cell, 1, radius, b.on_map).keys()


# Strikes every living unit but the caster on the tiles of `pattern` (a burst by default) `radius` round `cell`: area_blow(c, unit,
# strike, tries). Returns the tiles it covered. `strike(unit, share)` records what it dealt itself; the caller emits `exploded`.
static func blow(c: Behaviour.Cast, cell: Vector2i, radius: float, strike: Callable, tries := Callable(), pattern: Pattern = null) -> Array[Vector2i]:
	var b := c.battle
	var out := tiles(b, cell, radius, pattern, c.caster.cell)
	var on := {}
	for at in out:
		on[at] = true
	for u: Unit in b.with_riders(b.units.values()):
		if u != c.caster and on.has(u.cell) and u.is_alive():  # (one an earlier blow of this strike felled is not struck again)
			b.area_blow(c, u, strike, tries)
	b._lose_cover(c.caster)
	for at in out:
		b.expose(at, c.tags, c.caster)
	return out
