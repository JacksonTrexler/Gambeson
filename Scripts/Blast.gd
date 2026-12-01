class_name Blast

# An explosion around a tile, shared by every skill that has one (Fireball; Metea's strike is the same area): its size by rank, the
# tiles it covers, and the blow on each unit in it through Battle.area_blow() (the reaction moments of an area skill), every tile
# exposed to its tags (Battle.expose()). The caller says what a blow does (`strike`) and what share of it gets through (`tries`).

static var base := 1.0  # the size at rank 1 (and the least)
static var curve := 1.0  # x the natural log of the rank, added: size 1 + log(rank), widening ever more slowly


# The explosion's radius in tiles at a rank: base + curve x ln(rank).
static func size(rank: int, extra := 0.0) -> float:
	return base + curve * log(float(maxi(rank, 1))) + extra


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
	for u: Unit in b.units.values():
		if u == c.caster or not u.is_alive() or Vector2(u.cell).distance_to(Vector2(cell)) > radius + 0.0001:
			continue
		b.area_blow(c, u, strike, tries)
	b._lose_cover(c.caster)
	for at in out:
		b.expose(at, c.tags, c.caster)
	return out
