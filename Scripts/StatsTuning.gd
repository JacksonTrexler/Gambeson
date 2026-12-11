class_name StatsTuning
extends Resource

# Stats collection (Tuning/stats.tres; Scripts/Stats.gd). Guesses until tuned in play.
@export var enabled := true  # collect at all (Stats.enabled starts from it)
@export var patch := "0.1"  # the game version a bucket is filed under when the project sets none (application/config/version)
@export var hist_bounds := PackedInt32Array([1, 5, 10, 20, 40, 80, 160])  # a skill's damage per use: the top of each histogram bucket but the last (one more bucket past the end)
@export var max_rows := 600  # rows (a skill, role, unit, item, behaviour each) a bucket keeps; the least used go
@export var max_bucket_kb := 1024  # a bucket file's size budget
@export var keep_weeks := 8  # buckets older than this many weeks roll up into their patch's "old" bucket
@export var max_total_kb := 2048  # everything under user://stats/: past it the oldest buckets go
@export var event_budget_us := 100  # per event, on this machine (measured by the collector, tested in sims)
@export var assist_window := 4  # turn changes (two a round with two sides): who hurt or hexed a victim this recently shares its kill as an assist
@export var assist_heals := true  # a healer of the killer within the window assists too
@export var top_n := 8  # rows a view shows a list
@export var min_games := 20  # a win rate means little under this many games (view, meta)

static var _current: StatsTuning


static func current() -> StatsTuning:
	if _current == null:
		_current = load("res://Tuning/stats.tres")
	return _current
