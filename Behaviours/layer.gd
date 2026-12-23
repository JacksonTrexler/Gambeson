extends Behaviour

# A ranked terrain laid over a shape of tiles, cast on a tile: one component for the lay-a-layer family (review-cast-composition.md
# finding 6; docs/plans/w85-cast-b4b.md). Was fog_bank.gd (Fogbank) and well_up.gd (Well Up). Shape and payload are separate data, so a
# fog wall or a flood in a ring is a .tres.
# - terrain: what it lays, a copy at each tile's level (Battle.lay_ranked(): a Flood rank deep, Brainfog at rank), for rank impact of its
#   side's turns; whoever stands there meets it at once (Battle.ground_afflicts(): a save or its afflictions).
# - pattern: where it lays (Scripts/Pattern.gd): kind, size (-1: rank range, plus the caster's mod in the skill's radius_mod past 0:
#   Fogbank's charisma), falloff (level lost a tile out from the centre: Well Up 1; a tile left at 0 is in its footprint but gets
#   nothing). None: a burst of rank range.
# - harm: what a tile is to a foe a turn, per level of rank impact (the AI's zone path, AI._lay()): a guess.
# - term: its name in the skill's rank channels (SkillTerms).
# - says: its describe line, "$reach", "$r" (rank impact) and "$less" (a tile out) filled in; empty, a line from its parts. verb, gist: its part of the skill's gist.

@export var terrain: Terrain
@export var pattern: Pattern
@export var harm := 0.5
@export var term := ""
@export var says := ""
@export var verb := ""
@export var gist := ""

static var BURST := Pattern.of(&"burst")  # no pattern of its own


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


# Its pattern: a burst of rank range unless it has its own.
func shape() -> Pattern:
	return pattern if pattern else BURST


# Its reach in tiles for the cast `c`.
func reach(c: Cast) -> int:
	return int(shape().reach(c))


# Each tile of its pattern about cell -> the level laid there (rank impact less falloff a tile out), in the order it lays them.
func levels(c: Cast, cell: Vector2i) -> Dictionary[Vector2i, int]:
	return shape().cells(c, cell)


func footprint(c: Cast, cell: Vector2i) -> Array[Vector2i]:
	return levels(c, cell).keys()


func leaves(c: Cast) -> Dictionary:
	return {turns = c.impact_rank(), worth = harm * c.impact_rank()}


func tile_target() -> StringName:
	return &"tile"


func terms(t: SkillTerms) -> void:
	shape().terms(t, term)
	t.add(&"rank_impact", term)


func describe(rank: int) -> String:
	return _say(rank, rank)


func describe_as(c: Cast) -> String:
	return _say(c.range_rank() if shape().size < 0 else shape().size, c.impact_rank())


func _say(wide: int, r: int) -> String:
	if says == "":  # a bare one: its parts
		var what := terrain.name.trim_suffix(" ??") if terrain else "ground"
		return "Lays %s %s, for {t:%d turns}" % [what, shape().describe(wide), r]
	return says.replace("$reach", str(wide)).replace("$less", str(maxi(r - shape().falloff, 0))).replace("$r", str(r))


func gist_parts(_c: Cast, p: Gist.Parts) -> void:
	if verb:
		p.verb = verb
	if gist:
		p.add(gist)
