class_name LibraryTuning
extends Resource

# The numbers the Library runs on (Library.gd, Builds.gd; Tuning/library.tres: edit in the Inspector). The user, 2026-12-22 (F286): "2 to unlock library
# in home area". How often Libranium drops is the Librarium's own Loot (Loot/libranium.tres `chance`, Dungeons/librarium.tres `prize`).
# Every number is a guess until tuned in play.
@export var locked := false  # whether the Library is sealed until `cost` Libranium are spent (the user, 2026-12-22 (F286): "library will be locked later but leave it open for now"); off: it stands open at level 1 at least
@export var cost := 2  # Libranium spent to unlock the Library, once (when `locked`)
@export var upgrades: Array[int] = [2]  # Libranium for each level past the first, in order (the user, 2026-12-22: "a precious metal used to enhance libraries"): [2] is one upgrade, to level 2; more entries, more levels
@export var sim_level := 2  # the Library level that opens the sim desk (F286: "once upgraded, run configurable battle simulations")
@export_group("Sims")  # the sim desk's limits (BuildSim.gd): its fights run a round a frame, so the screen stays live
@export var sim_seeds := 6  # fights a run makes, seeded 1 up (the desk's default; its steps go up to sim_seeds_max)
@export var sim_seeds_max := 20
@export var sim_side_max := 6  # most units a side fields
@export var sim_rounds := 30  # rounds before a fight is called (no win, the build's hit points left as they stand)
@export var sim_field := Vector2i(24, 14)  # the grass the sides meet on
@export var sim_gap := 8  # tiles between the sides' lines at the start
@export var sim_ms := 25000  # run time cap: a run stops here and reports the fights it finished
@export_group("Ideas")  # a unit's own build ideas (Ideas.gd; the user, F286: "wis: more ideas, int: better ideas")
@export var ideas_base := 1  # ideas a unit offers with no wisdom to spare
@export var ideas_per_wis := 1  # more for each point of its wis mod (lowest 0)
@export var ideas_max := 6  # the most it offers
@export var samples_base := 2  # builds it tries out, drawn by its auto-spend weights (Unit.spec_options()), keeping the best by score: more tries, a better best
@export var samples_per_int := 4  # more tries for each point of its int mod (lowest 0)
@export var sample_noise := 6.0  # how far a draw strays from its weights (a preference weighs AiTuning.prefer_weight, 10)
@export var cost_weight := 1.0  # a purchase's cost counted against it in a draw (cheap first, as auto-spend ties go)
@export var posture_weight := 4.0  # score for each posture (offensive, supportive, defensive) a build has an active for
@export var synergy_weight := 1.0  # score for each skill beyond the first sharing a tag with others it holds
@export var depth_weight := 0.5  # score for each rank beyond the first in what it holds
@export var bar_weight := 1.0  # score for each skill on its hotbar
@export var trend_weight := 3.0  # score for a skill the AI casts every turn it holds it, from the nightly analytics (0 to 1 of it by cast rate; none without reports)
@export var trend_min_held := 10  # unit-turns a skill must have been held for its rate to count
@export var trend_days := 14  # newest report days read
@export var ideas_ms := 4.0  # ms of a frame the desk spends thinking up ideas (Ideas.Run.step): the rest is the screen's; a purchase of a draw is the smallest piece
@export var study_weight := 6.0  # for each skill of a studied tree a build holds (and a draw's lean toward it), times the studies of it in the stash
@export_group("Dust")  # "the standard skill UI, colour-shifted and dimmed to look older and dustier" (Scenes/UI/dust.gdshader, over the whole place)
@export var tint := Color(0.86, 0.74, 0.52)  # what it fades toward: old paper
@export_range(0.0, 1.0, 0.01) var fade := 0.55  # how far its colours go toward the tint (1: all of it, a grey-brown wash)
@export_range(0.0, 1.0, 0.01) var dim := 0.74  # its brightness left
@export_range(0.0, 0.3, 0.005) var grain := 0.05  # the dust: speckle strength

static var _current: LibraryTuning


static func current() -> LibraryTuning:
	if _current == null:
		_current = load("res://Tuning/library.tres")
	return _current
