class_name SkillTweak
extends Resource

# What a thing a unit carries does to the skills it uses (F282, the user's "skill tweak"; docs/plans/w84-skill-tweak.md): it rides an Effect
# (Effect.tweak), so anything that carries effects carries tweaks - an item, a status, a passive, ground, a property - with no field of its own.
# The Effect says which skills (its `tags`, `skills` and `min_rank`, matched as its stat is) and whatever else it does (stat=rank,
# per_rank: "+ this item's rank"); the tweak adds what only a tweak does:
#   adds: tags those skills gain as their user uses them (Unit.skill_tags(): every rule that asks a skill's tags, through the unit);
#   tint: the colour their effects draw in (Unit.tint_for(): a blow's damage number; alpha 0: their own).
# One pass: a tweak matches a skill's own and emblem tags, never another tweak's adds (no chains, no order to get wrong).
# The Ring of Blue Blazes: Effect{stat = rank, tags = [fire], per_rank, tweak = {adds = [water], tint = blue}}.

@export var adds: Array[StringName] = []
@export var tint := Color(0, 0, 0, 0)

static var seen := false  # any tweak loaded at all: until one is, Unit.skill_tags() skips looking (the cheap path, every fight without one)


func _init() -> void:
	seen = true


func tinted() -> bool:
	return tint.a > 0.0


# Its part of an effect's line, in Glossary markup: "gains water; drawn blue".
func markup() -> String:
	var bits: Array[String] = []
	if not adds.is_empty():
		bits.append("gains " + ", ".join(adds.map(func(t: StringName): return "{k:%s}" % t)))
	if tinted():
		bits.append("drawn " + hue_name(tint))
	return "; ".join(bits)


const HUES := ["red", "orange", "yellow", "green", "teal", "blue", "purple", "pink"]  # by hue, in equal steps from red round to pink


# The plain word for a colour: grey, white or black where it has little hue, else its hue's (#2f6bff: blue).
static func hue_name(c: Color) -> String:
	if c.s < 0.2:
		return "white" if c.v > 0.8 else ("black" if c.v < 0.2 else "grey")
	return HUES[posmod(roundi(c.h * HUES.size()), HUES.size())]
