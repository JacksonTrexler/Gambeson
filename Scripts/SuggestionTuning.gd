class_name SuggestionTuning
extends Resource

# How a unit's suggestions look and carry (Suggestion; Tuning/suggestion.tres): edit in the Inspector or live in the Remote tree. All guesses
# (the user, F184: "player unit should indicate their preferred course of action via pulsing, subtle glow on tiles they want to move to and
# units they'd prefer to use offensive/supportive skills on"; F185: parametize it). docs/plans/w38-suggestions.md.
@export_group("Glow")
@export var enabled := true  # show suggestions at all
@export_range(0.0, 1.0, 0.01) var intensity := 0.28  # opacity of the glow at its brightest pulse (subtle)
@export_range(0.0, 1.0, 0.01) var floor_share := 0.45  # ...and how much of it is left at the dimmest point of the pulse
@export_range(0.1, 6.0, 0.05) var pulse_rate := 1.2  # pulses a second
@export var tile_color := Color("#e8c547")  # the tile it would move to
@export var foe_color := Color("#ff6b5e")  # the foe it would use its offensive skills on
@export var friend_color := Color("#6fdc8c")  # the ally it would use its supportive skills on
@export_group("Telling the leader (a commanded unit)")
@export var clarity_base := 1.0  # what a unit gets across with no cha on either side
@export var clarity_per_own_cha := 0.5  # ...plus this a point of its own cha mod
@export var clarity_per_leader_cha := 0.5  # ...plus this a point of the leader's command mod for it (Command.cha_for(): bond included)
@export var clarity_per_leader_wis := 0.25  # ...plus this a point of the leader's wis mod (it reads what it is told)
@export var foe_clarity := 1.0  # clarity it takes to point out a foe
@export var friend_clarity := 1.25  # ...an ally to help
@export var tile_clarity := 1.5  # ...a tile (the hardest to put across mid-fight)
@export var full_clarity := 3.0  # clarity at which its glow is as bright as the leader's own
@export_range(0.0, 1.0, 0.01) var min_share := 0.35  # the least of the glow a faint one gets
@export_group("Soundness and trust")
@export var sound_worth := 1.0  # a blow's worth (AI.score()) at or above which pointing at its target was sound
@export var sound_want := 0.25  # a heal's want (AI.want()) at or above which the same
@export_range(0.0, 1.0, 0.01) var sound_reply_share := 0.5  # a tile is sound when its expected replies (Anticipation.replies()) cost under this share of the unit's HP, in the planner's own price
@export var trust_bond := 3.0  # bond points a leader gains with a unit whose sound suggestion it followed (a rung is 25; Bonds.STEP); once a turn a unit

static var _current: SuggestionTuning


static func current() -> SuggestionTuning:
	if _current == null:
		_current = load("res://Tuning/suggestion.tres")
	return _current
