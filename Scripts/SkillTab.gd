class_name SkillTab
extends Resource

# A tab of a class's skill tree (Role.trees()): its own first, then any beside it (Role.tabs: the
# Rogue's and Bard's Calling: Freedom, a Warlock's patrons, a Wizard's pacts, a Mage's schools). Laid out the same way - a centre,
# a core ring and roots - and drawn as a wheel of its own on the skills screen.
@export var name := ""
@export var kind := ""  # the kind of path it is, shown before its name ("Calling"); empty: the class's own
@export var radial := false  # drawn as a wheel (the Adventurer's own: SkillWheel) rather than growing from the bottom (SkillGrid)
@export var category := &""  # a general tree's (kind General): martial, specialist or magical (the Caster tree); empty: the base General tree (Unit.general_trees())
@export var grant := &""  # a general tree only some units get (kind General): the key a class lists in Role.general, or a unit is granted at run time (Unit.grant_tree(): an adventure's reward) - Student, Journeyman. Empty: by its category. Its category still sets what its tiers need
@export var flex_kind := &""  # a flex tree's type, if not its category: martial, specialist or magical (caster) - what an inverted page takes for it (Unit.FLEX_PAY; Journeyman: specialist)
@export var needs: Dictionary[StringName, int] = {}  # a flex tree's prereqs: base-stat floors its picker must meet to take it up (Unit.flex_needs(): slackened for a generalist, none for a jack; Scout: dexterity 10, wisdom 11)
@export var color := Color(0, 0, 0, 0)  # its colour, if set; else by what it is (tone())
@export var center: Skill
@export var core: Array[Skill] = []
@export var roots: Array[SkillRoot] = []
@export var god := &""  # the god its devotees worship (a Cleric's Luun, Sol: Unit.deity())
@export var devotes := false
@export var reserves: Dictionary[Reserve, int] = {}  # reserves its picker gets, by max (a Druid's Astral: mana 10; Unit.pools())
@export var kin: Array[String] = []  # names of other classes' trees it's kin to (a Druid's Astral: Stars): picked, they're no guests to its picker (TreeChoice.spares_kin)
@export var glyph := ""  # up to 2 characters for its tier 0 root in a choice's box (Role.choices); empty: its name's first two letters
@export var satisfied_by := &""  # what wins its devotees Sweet Nothings back (Hogel: rest_whole, resting a turn out at full HP; Battle.end_turn())  # learning a skill on its roots devotes its learner to it: other devoting tabs close (a Warlock's patron; Unit.devotion())


const GENERAL := {&"": Color("#7a7d85"), &"martial": Color("#d27a70"), &"specialist": Color("#82b86e"), &"magical": Color("#a98bdb")}
const GODS := {&"ramut": Color("#c08a5a"), &"eros": Color("#ee95c0"), &"sol": Color("#f08a55"), &"urlo": Color("#6fd8e4"),
		&"luun": Color("#8f86d6"), &"drael": Color("#68aee8"), &"vetruvis": Color("#b8935e"), &"garbulon": Color("#7a4a8c")}
const PATRONS := {"Elmon": Color("#5fc4b0"), "Hogel": Color("#d6d27a"), "Jovia": Color("#e08fc4")}
const KINDS := {"Prowess": Color("#d9935e"), "Path": Color("#9fc7a3"), "World": Color("#a6c46a"), "Biome": Color("#7fb87a"), "Calling": Color("#7cc4d8"), "Species": Color("#b59a78"), "Knowledge": Color("#c9b98a"), "Inverted": Color("#b0803a")}
const CLASSES := {"Adventurer": Color("#c9a66b"), "Fighter": Color("#a7b1bd"), "Paladin": Color("#e3c873"), "Rogue": Color("#7fa6a0"),
		"Bard": Color("#d98bb0"), "Wizard": Color("#6f9be0"), "Warlock": Color("#9a7bd1"), "Cleric": Color("#e8dcb0"),
		"Berserker": Color("#c25a3c"), "Mage": Color("#d8655f"), "Ranger": Color("#8fae6a"), "Druid": Color("#6fae8c"),
		"Sorcerer": Color("#9fc4f0"),
		"Jester": Color("#d8a03c"),
		"Monster": Color("#7a9a6a")}


# Its tier 0 root's placeholder icon in a choice's box.
func mark() -> String:
	return glyph if glyph else name.left(2)


# "Calling: Freedom"; one named for its kind, just "Trickster".
func title() -> String:
	return "%s: %s" % [kind, name] if kind and kind != name else name


func offers(s: Skill) -> bool:
	return s == center or s in core or roots.any(func(r: SkillRoot): return r and r.branch(s))


# A general tree (kind General): its tiers are set on its branches, and its skills are anyone's whose
# class opens it (Role.general), or who has learned what opens it (Martialist, Thaumaturgist).
func general() -> bool:
	return kind == "General"


# A flex tree's type (flex_kind, else its category): what an inverted page takes for it (Unit.buy_flex()).
func flex_type() -> StringName:
	return flex_kind if flex_kind else category


# What opens it: its grant key, else its category (&"": the base General tree, everyone's).
func key() -> StringName:
	return grant if grant else category


# Its colour (its primary) on the skills screen: its own text in it, its background and its tree's in
# it darker. Set (color), or by what it is: a general tree by category (Martial a light, muted red,
# Specialist green, Caster light purple, the base tree dark gray), a god's by domain, a patron's, a
# calling's, species and knowledge, else its class's.
func tone() -> Color:
	if color.a > 0.0:
		return color
	if general():
		return GENERAL.get(category, GENERAL[&""])
	if god in GODS:
		return GODS[god]
	for table in [PATRONS, KINDS, CLASSES]:
		if name in table:
			return table[name]
		if kind in table:
			return table[kind]
	return Color(0.6, 0.63, 0.7)


# The tier of s on it: its branch's set tier, or 0 for what's on its core (Strike, learned from the start).
func tier_of(s: Skill) -> int:
	if s in core or s == center:
		return 0
	for r in roots:
		if r and r.branch(s):
			return r.branch(s).tier
	return -1
