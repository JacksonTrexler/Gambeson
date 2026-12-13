class_name Blast

# An explosion around a tile, shared by every skill that has one (Fireball; Metea's strike is the same area): its size by rank, the
# tiles it covers, and the blow on each unit in it through Battle.area_blow() (the reaction moments of an area skill), every tile
# exposed to its tags (Battle.expose()). The caller says what a blow does (`strike`) and what share of it gets through (`tries`).



# The explosion's radius in tiles at a rank: base + curve x ln(rank).
static func size(rank: int, extra := 0.0) -> float:
	var t := AreaTuning.current()
	return t.blast_base + t.blast_curve * log(float(maxi(rank, 1))) + extra


# The tiles within `radius` of `cell` (round, as Battle.cells_near() with the same cut).
static func tiles(b: Battle, cell: Vector2i, radius: float) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for at in b.cells_near(cell, radius):
		if Vector2(at).distance_to(Vector2(cell)) <= radius + 0.0001:
			out.append(at)
	return out


# Strikes every living unit but the caster within `radius` of `cell`: area_blow(c, unit, strike, tries). Returns the tiles it
# covered. `strike(unit, share)` records what it dealt itself; the caller emits `exploded`.
static func blow(c: Behaviour.Cast, cell: Vector2i, radius: float, strike: Callable, tries := Callable()) -> Array[Vector2i]:
	var b := c.battle
	var out := tiles(b, cell, radius)
	for u: Unit in b.units_in(cell, radius, func(u: Unit): return u != c.caster, true, true):
		if u.is_alive():  # (one an earlier blow of this strike felled is not struck again)
			b.area_blow(c, u, strike, tries)
	b._lose_cover(c.caster)
	for at in out:
		b.expose(at, c.tags, c.caster)
	return out
