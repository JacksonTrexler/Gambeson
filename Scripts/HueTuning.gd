class_name HueTuning
extends Resource

# The numbers of the shared stat and bar colouring (Hue; Tuning/hue.tres): edit in the Inspector. A player's own stat colours (Settings >
# Visual) are kept in Prefs over these defaults.
# The rainbow order follows the hexagon's ring (StatScale.RING) so the chart reads as one; strength's orange is the user's ("a high strength
# character should have a strike skill with a brilliant orange / str color"). *The other five hues, and every number here, are first guesses.*

@export var stat_colors: Dictionary[StringName, Color] = {
	&"strength": Color("#ff8a1f"),
	&"dexterity": Color("#f2d43a"),
	&"constitution": Color("#5fd068"),
	&"intelligence": Color("#3fb8e8"),
	&"wisdom": Color("#6f7dff"),
	&"charisma": Color("#d06be0"),
}
@export var neutral := Color(0.56, 0.58, 0.63)  # a score of 0, and the hexagon's centre: the hue drained out
@export_range(0.0, 1.0, 0.05) var floor_share := 0.2  # how much of its hue a stat keeps at a score of 0 (Hue.level())
@export_range(0.0, 1.0, 0.05) var curve := 0.8  # level share ^ this: under 1, the hue comes in early
@export var layers: Array[HueLayer] = []  # the states, in the order they apply (Hue.paint())
@export_range(0.0, 1.0, 0.05) var impact_alpha := 0.55  # a skill's stat fill at its strongest (SkillSlot: under the name, so text still reads)
@export_range(0.0, 12.0, 0.5) var impact_fade := 5.0  # px over which the fill fades into the slot's usual look
@export_range(0.2, 1.5, 0.05) var impact_curve := 1.0  # the fill's width is share ^ this (1: as it is). Strike is 1 + str mod: a strength of 18 (+4) fills four fifths, "most of it" as the user put it; under 1 widens a small share
@export_range(0.0, 1.0, 0.05) var impact_floor := 0.15  # a stat share under this draws no fill (a mod of +1 on a big die is noise)

static var _current: HueTuning


static func current() -> HueTuning:
	if _current == null:
		_current = load("res://Tuning/hue.tres")
	return _current
