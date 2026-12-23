class_name CastFillTuning
extends Resource

# The cast fill's numbers (CastFill; Tuning/cast_fill.tres): edit in the Inspector or live in the Remote tree. The user, 2026-12-23: "doing things
# in a turn takes time. Fill speed scales with the unit's stats"; "each extra target slows how fast each one fills"; a half-baked cast "completes as
# is, with a hefty nonlinear % penalty, even at high proficiency ... about 80% impact at 99% charge". docs/plans/cast-fill-feedback.md R1-R6.
@export_group("Fill time (fill = clamp(base x decay^m, floor, cap))")
@export var base := 0.45  # seconds a fill takes at a stat mod of 0
@export var decay := 0.85  # x per point of the stat mod (m): a higher mod fills faster, a negative one slower
@export var floor_seconds := 0.12  # the quickest a fill gets
@export var cap_seconds := 0.8  # the slowest
@export_enum("skill", "dex_wis") var stat_source := "skill"  # m: the skill's own stat mod (a two-stat skill: the better), or the better of dex and wis (the spec's)
@export var extra_slow := 0.5  # each stuck target fills at rate / (1 + extra_slow x (n - 1)) (R3)
@export_group("Half-baked (impact = cap x ((c - t) / (1 - t))^p)")
@export var fail_below := 0.5  # t: a charge under this fails outright (fizzles: nothing paid, R5)
@export var impact_cap := 0.8  # the most a half-baked cast lands at (just under full)
@export var curve := 1.5  # p: how hard the penalty bends (1 linear)
@export var rank_cap_bonus := 0.0  # + to the cap per rank of the skill past I ("even at high proficiency": 0)
@export var full_at := 0.999  # a charge this high counts as full (100%)
@export_group("Tests")
@export var instant := false  # no fill: casts commit at once, as before the fill (Tests/run.gd sets it for the suite; a fill test clears it)

static var _current: CastFillTuning


static func current() -> CastFillTuning:
	if _current == null:
		_current = load("res://Tuning/cast_fill.tres")
	return _current
