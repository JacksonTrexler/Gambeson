class_name LocaleTuning
extends Resource

# The Meadows' locales (F139) and what brush does, as one resource to tweak (Tuning/locale.tres; Meadows.locale_tuning()): edit it in
# the Inspector, no recompile. All guesses until tuned in play. How many dwellers a lake and a perch bring is in Tuning/spawn.tres.
@export_group("Lake")
@export_range(0.0, 1.0, 0.01) var lake_chance := 0.3  # chance a 12x12 chunk holds a lake (its centre inside it)
@export var lake_radius := Vector2(2.0, 3.5)  # the open water's radius, least and most, in tiles
@export var shallows := 1.6  # the shallows' width round the water
@export var reed_band := 1.4  # width, beyond the shallows, in which reed patches grow on the bank
@export var wobble := 1.2  # how far the shore strays from a circle (a noise, tiles)
@export_range(-1.0, 1.0, 0.01) var reed_patch := 0.1  # the reed noise above which a patch grows on the bank (higher: fewer)
@export_range(-1.0, 1.0, 0.01) var reed_inner := 0.35  # the same among the shallows (higher: fewer)
@export_range(0.0, 1.0, 0.01) var perch_chance := 0.5  # chance a lake has a Siren's perch
@export_range(0.0, 1.0, 0.01) var undine_chance := 0.6  # chance a lake has Undines (how many: SpawnTuning.lake_undines)
@export_group("Meadow growth")  # Weeds and Foliage on dry ground (guesses)
@export_range(-1.0, 1.0, 0.01) var weeds_above := 0.55  # the fine noise above which weeds grow on open grass (higher: fewer)
@export_range(-1.0, 1.0, 0.01) var foliage_above := 0.62  # the patch noise above which tall grass thickens to Foliage (higher: fewer; 0.5 is where tall grass starts)
@export_group("Brush")
@export var screen_tiles := 1  # brush tiles between two units that hide each from the other (Battle.screened())
@export var lie_low: Skill  # what a unit resting on brush tries (Battle.lie_low(): Hide)
@export var lie_low_rank := 1  # the rank it tries at, at least (its own, if it has the skill and higher)


static var _tuning: LocaleTuning


static func tuning() -> LocaleTuning:
	if _tuning == null:
		_tuning = load("res://Tuning/locale.tres")
	return _tuning
