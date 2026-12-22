extends Behaviour

# Well Up, aimed at a tile: floods it rank deep and the tiles beside it a rank less, for rank of its
# side's turns (Battle.flood()). Its rank is rank impact.


func apply_at(c: Cast, cell: Vector2i) -> void:
	var r := c.impact_rank()  # its depth and turns
	for at in footprint(c, cell):
		c.battle.flood(at, r if at == cell else r - 1, r, c.caster)


# The tile and the eight beside it.
func footprint(_c: Cast, cell: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for dx in [-1, 0, 1]:
		for dy in [-1, 0, 1]:
			out.append(cell + Vector2i(dx, dy))
	return out


# Water rank deep for rank turns: wading, a grip's drowning; half an HP a rank, a guess (WATER_WORTH).
const WATER_WORTH := 0.5


func leaves(c: Cast) -> Dictionary:
	return {turns = c.impact_rank(), worth = WATER_WORTH * c.impact_rank()}


func tile_target() -> StringName:
	return &"tile"


func terms(t: SkillTerms) -> void:
	t.add(&"rank_impact", "wells")


func describe(rank: int) -> String:
	return _say(rank)


func describe_as(c: Cast) -> String:
	return _say(c.impact_rank())


func _say(ri: int) -> String:
	return "Floods the tile {r:%d} deep and the tiles beside it {r:%d}, for {t:%d turns}" % [ri, maxi(ri - 1, 0), ri]


# Its part of its skill's gist (Gist.parts()).
func gist_parts(_c: Cast, p: Gist.Parts) -> void:
	p.verb = "Floods"
	p.add("raising water around it")
