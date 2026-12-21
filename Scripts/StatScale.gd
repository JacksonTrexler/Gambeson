class_name StatScale

# The one reference table for what an ability score is called (w28 Difficulty.ABILITY, grown; the user, 2026-12-08: "use reference table
# (we should have this as a constant / object rather than just a .md table at this point"). word -> [floor, typical]: a score reaches
# a level at its floor; `typical` is the score a hand-written unit means by the word (Util/unit.py --stats "wis=low"). Ascending. An adult
# averages 10 (middling), the adventurer's 12 is serviceable. Below `low` the old "nonexistent" splits into negative and dismal (the user's
# words for the two lowest judging tiers: Judgement). Util/unit.py, Glossary and Judgement all read it here, never restate it.
# First guesses for low 6 (w28), negative 3 and dismal, the typical scores, and the finer split.
const LEVELS := {
	&"dismal": [0, 1],
	&"negative": [3, 4],
	&"low": [6, 7],
	&"middling": [8, 10],
	&"serviceable": [12, 12],
	&"high": [14, 15],
}
const NONE := &"dismal"  # the bottom: a score under every floor but its own

# The six core stats in hexagon order: the physical three on top (str upper left, dex the top point, con upper right), the mental three
# below (int lower right, wis the bottom, cha lower left). Judgement and StatHexagon share it, and the shorts the HUD prints.
const RING: Array[StringName] = [&"strength", &"dexterity", &"constitution", &"intelligence", &"wisdom", &"charisma"]
# What each stat is for, in the user's words (2026-12-21, word for word bar one typo): the tooltip on its icon (StatHexagon) and the Guide's Character page say these.
const MEANING := {&"intelligence": "intelligence is important to deeper academics and strategy",
		&"wisdom": "wisdom is important to perception and general wherewithal, streetsmarts etc",
		&"strength": "strength is important for physical skills and checks, lifting heavy loads and moving heavy objects",
		&"dexterity": "dexterity is important for evasion, accuracy, how fast and well a unit can do things with their hands",
		&"constitution": "constitution is important for how much strain a unit can handle, whether that's when attacked or when introducing foreign substances to the body",
		&"charisma": "charisma determines force of personality and people skills"}
const SHORT := {&"strength": "STR", &"dexterity": "DEX", &"constitution": "CON", &"intelligence": "INT", &"wisdom": "WIS", &"charisma": "CHA"}


# The words, lowest first.
static func words() -> Array:
	return LEVELS.keys()


# The score a level starts at (0 for a word that is not one).
static func at(word: StringName) -> int:
	return LEVELS[word][0] if word in LEVELS else 0


# The score a hand-written unit means by `word` (Util/unit.py), 10 for a word that is not one.
static func typical(word: StringName) -> int:
	return LEVELS[word][1] if word in LEVELS else 10


# The highest level whose floor `score` meets.
static func level(score: float) -> StringName:
	var got: StringName = NONE
	for w: StringName in LEVELS:
		if score >= LEVELS[w][0]:
			got = w
	return got


# Where a level stands in the table, lowest 0.
static func rank(word: StringName) -> int:
	return LEVELS.keys().find(word)


# Whether `score` reaches `word`'s floor.
static func able(score: float, word: StringName) -> bool:
	return score >= at(word)


# The table as the Glossary prints it: "dismal 0, negative 3, ...".
static func text() -> String:
	return ", ".join(LEVELS.keys().map(func(w: StringName) -> String: return "%s %d" % [w, LEVELS[w][0]]))
