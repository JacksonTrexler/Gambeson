class_name ScoutTuning
extends Resource

# What Scout (Behaviours/scout.gd) sends a unit out to do, as one resource to tweak (Tuning/scout.tres; ScoutTuning.current()): edit it in
# the Inspector, or live in the Remote scene tree. All guesses until tuned in play (w30; the user, 2026-12-04b: "visits rank squads in a
# chosen direction, then reports back in tiles traveled / (dex total + (rank * dex mod)) turns").
@export var cone := 60.0  # degrees either side of the chosen direction within which a squad may be visited
@export var squads_per_rank := 1.0  # squads visited = rank x this (rounded, at least one)
@export var detail_per_rank := 1.0  # the detail of what it reports of each squad = rank x this (Memories: how nearly its count and condition are told)
@export var min_turns := 1  # the fewest turns it is away, however fast it travels
@export var round_trip := true  # the tiles it travels include the way back to where it set out from
@export var report_up := true  # what it reports also goes to its commander (the squad's, AI._commander) and its party's leader (Unit.follows), not just the scout

static var _current: ScoutTuning


static func current() -> ScoutTuning:
	if _current == null:
		_current = load("res://Tuning/scout.tres")
	return _current
