class_name MetaAdviceTuning
extends Resource

# How well a unit reads the meta (MetaAdvice; Tuning/meta_advice.tres): edit in the Inspector. All guesses (the user, 2026-12-10: "units with
# high int keep themselves appraised of current meta (weekly / patch stats) and can give player recommendations when completing builds.
# units with high wis + skill stat mod get hunches from meta, it'll highlight as a rank up / unlock choice if doing so improves win rate";
# F185: parametize it). docs/plans/w39-meta-advice.md.
@export_group("Source")
@export var weeks := 1  # how many weeks of this patch's own games it keeps up with
@export var min_own_games := 20  # fewer games than this of its own and it reads the shipped meta (Tuning/meta.json) instead
@export var min_games := 10  # decided games a skill's row needs before the meta says anything of it
@export_group("Recommendations (int)")
@export var min_int := 1  # int mod it takes to keep up with the meta at all
@export var picks_base := 1  # picks it names at min_int...
@export var picks_per_int := 0.5  # ...plus this a mod above it
@export var picks_max := 4
@export_range(0.0, 0.5, 0.005) var min_edge := 0.01  # a pick must beat the average win rate by this much
@export_group("Hunches (wis + the skill's stat)")
@export var min_hunch := 1  # wis mod (not below 0) plus the skill's stat mod over it (Insight.over()) it takes to feel anything
@export_range(0.0, 0.5, 0.005) var margin_base := 0.1  # the win rate over average a choice must show for a dull mind to feel it...
@export_range(0.0, 0.1, 0.001) var margin_per_point := 0.01  # ...less this a point of hunch ability...
@export_range(0.0, 0.5, 0.005) var margin_min := 0.02  # ...never under this
@export_group("Look")
@export var enabled := true
@export var hunch_color := Color("#b48cff")  # a hunch's pulse (the suggestion glow's style; its own colour)
@export_range(0.0, 1.0, 0.01) var intensity := 0.5  # a hunch ring's opacity at its brightest pulse (SuggestionTuning's floor and rate)

static var _current: MetaAdviceTuning


static func current() -> MetaAdviceTuning:
	if _current == null:
		_current = load("res://Tuning/meta_advice.tres")
	return _current
