extends Behaviour

# A ranked terrain laid over a shape of tiles, cast on a tile: one component for the lay-a-layer family (review-cast-composition.md
# finding 6; docs/plans/w85-cast-b4b.md). Was fog_bank.gd (Fogbank) and well_up.gd (Well Up). Shape and payload are separate data, so a
# fog wall or a flood in a ring is a .tres.
# - terrain: what it lays, a copy at each tile's level (Battle.lay_ranked(): a Flood rank deep, Brainfog at rank), for rank impact of its
#   side's turns; whoever stands there meets it at once (Battle.ground_afflicts(): a save or its afflictions).
# - shape: &"disk" (tiles whose centre is within reach), &"square" (within reach either way), &"line" (the tile and reach to either side,
#   across the caster's line to it).
# - size: its reach in tiles; -1: rank range, plus the caster's mod in the skill's radius_mod past 0 (Fogbank: charisma).
# - falloff: level lost a tile out from the centre (Well Up: 1); a tile it leaves at 0 is in its footprint but gets nothing.
# - harm: what a tile is to a foe a turn, per level of rank impact (the AI's zone path, AI._lay()): a guess.
# - term: its name in the skill's rank channels (SkillTerms).
# - says: its describe line, "$reach", "$r" (rank impact) and "$less" (a tile out) filled in; empty, a line from its parts. verb, gist: its part of the skill's gist.

@export var terrain: Terrain
@export var shape := &"disk"
@export var size := -1
@export var falloff := 0
@export var harm := 0.5
@export var term := ""
@export var says := ""
@export var verb := ""
@export var gist := ""


func apply_at(c: Cast, cell: Vector2i) -> void:
	if terrain == null:
		return
	var b := c.battle
	var r := c.impact_rank()  # its level at the centre and its turns
	var lv := levels(c, cell)
	for at: Vector2i in lv:
		var l := b.lay_ranked(at, terrain, lv[at], r, c.caster)
		var u := b.unit_at(at)
		if l and u and u.is_alive():
			b.ground_afflicts(u, l.terrain)


# Its reach in tiles for the cast `c`.
func reach(c: Cast) -> int:
	if size >= 0:
		return size
	return c.range_rank() + (maxi(c.caster.mod(c.skill.radius_mod), 0) if c.skill and c.skill.radius_mod else 0)


# Each tile of its shape about cell -> the level laid there (rank impact less falloff a tile out), in the order it lays them.
func levels(c: Cast, cell: Vector2i) -> Dictionary[Vector2i, int]:
	var out: Dictionary[Vector2i, int] = {}
	var n := reach(c)
	var r := c.impact_rank()
	if shape == &"line":
		var d := Vector2i(signi(cell.x - c.caster.cell.x), signi(cell.y - c.caster.cell.y))
		var across := Vector2i(-d.y, d.x) if d != Vector2i.ZERO else Vector2i(1, 0)
		out[cell] = r
		for i in range(1, n + 1):
			out[cell + across * i] = r - falloff * i
			out[cell - across * i] = r - falloff * i
	else:
		for dx in range(-n, n + 1):
			for dy in range(-n, n + 1):
				var off := Vector2(dx, dy)
				if shape == &"square" or off.length() <= n:
					out[cell + Vector2i(dx, dy)] = r - falloff * (maxi(absi(dx), absi(dy)) if shape == &"square" else floori(off.length()))
	for at: Vector2i in out.keys():
		if not c.battle.on_map(at):
			out.erase(at)
	return out


func footprint(c: Cast, cell: Vector2i) -> Array[Vector2i]:
	return levels(c, cell).keys()


func leaves(c: Cast) -> Dictionary:
	return {turns = c.impact_rank(), worth = harm * c.impact_rank()}


func tile_target() -> StringName:
	return &"tile"


func terms(t: SkillTerms) -> void:
	if size < 0:
		t.add(&"rank_range", term)
	t.add(&"rank_impact", term)


func describe(rank: int) -> String:
	return _say(rank, rank)


func describe_as(c: Cast) -> String:
	return _say(c.range_rank() if size < 0 else size, c.impact_rank())


func _say(wide: int, r: int) -> String:
	if says == "":  # a bare one: its parts
		var what := terrain.name.trim_suffix(" ??") if terrain else "ground"
		return "Lays %s %s, for {t:%d turns}" % [what, {&"line": "along a line {r:%d} to either side of the tile", &"square": "on the tiles within {r:%d} of the tile either way"}.get(shape, "on every tile within {r:%d} of the tile") % wide, r]
	return says.replace("$reach", str(wide)).replace("$less", str(maxi(r - falloff, 0))).replace("$r", str(r))


func gist_parts(_c: Cast, p: Gist.Parts) -> void:
	if verb:
		p.verb = verb
	if gist:
		p.add(gist)
