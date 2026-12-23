extends Behaviour

# Darkstone, cast on a tile: lays concealment of its `kind` on the tiles of its pattern (a burst rank impact wide, a level less a
# tile out: Scripts/Pattern.gd), rank deep at the centre, on every tile it leaves above 0, for the skill's turns. Its rank is rank
# impact; a pattern of size -1 reaches rank impact.

@export var kind := &""  # the concealment it lays (dark: Perception reads it)
@export var pattern: Pattern  # none: SPREAD

static var SPREAD := Pattern.of(&"burst", -1, 1)


func apply_at(c: Cast, cell: Vector2i) -> void:
	var b := c.battle
	b.zones.append(Battle.Zone.new(kind, levels(c, cell), c.skill.turns, c.caster.faction))


# Each tile it conceals -> its depth there (rank impact less its falloff a tile out; a tile left at 0 isn't in it).
func levels(c: Cast, cell: Vector2i) -> Dictionary[Vector2i, int]:
	var out := (pattern if pattern else SPREAD).cells(c, cell, c.impact_rank())
	for at: Vector2i in out.keys():
		if out[at] <= 0:
			out.erase(at)
	return out


func footprint(c: Cast, cell: Vector2i) -> Array[Vector2i]:
	return levels(c, cell).keys()


# Concealment its levels deep at the centre for the skill's turns: a level an HP to whoever hides in it, a guess (LEVEL_WORTH).
const LEVEL_WORTH := 1.0


func leaves(c: Cast) -> Dictionary:
	return {turns = c.skill.turns, worth = LEVEL_WORTH * c.impact_rank()}


func tile_target() -> StringName:
	return &"area"


# Its levels are rank impact; laying concealment is a rider (tame).
func terms(t: SkillTerms) -> void:
	t.add(&"rank_impact", "zone")
	if t.impact == &"":
		t.impact = &"tame"


func describe(_rank: int) -> String:
	return "Lays %s %s around a tile" % [kind, Glossary.term(&"concealment", "concealment")]


func describe_as(c: Cast) -> String:
	var turns: int = c.skill.turns if c.skill else 0
	return "Lays %s %s around a tile, {r:%d} deep at its centre and one less a tile out, for {t:%d turn%s}" % [
			kind, Glossary.term(&"concealment", "concealment"), c.impact_rank(), turns, Prep.s(turns)]


# Its part of its skill's gist (Gist.parts()).
func gist_parts(_c: Cast, p: Gist.Parts) -> void:
	p.key(&"conceal")
	p.add("laying %s concealment around it" % ("{x:%s}" % kind if kind else "plain"))
