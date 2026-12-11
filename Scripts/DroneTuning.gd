class_name DroneTuning
extends Resource

# How the AI reads a fight for the drone it should Request (Situation; Behaviours/request.gd; Tuning/drone.tres: edit in the Inspector).
# All guesses until tuned in play (the user, 2026-12-10: "request them as needed / intelligently based on battle needs").
@export var converge_tiles := 6  # tiles a foe may stand from the unit asking for it to count as converging on it
@export var melee_reach := 2.0  # the farthest a foe's blows reach, in tiles, for it to be taken for a melee foe (a foe it can't make the skills of is taken for one)
@export var jam_pull := 8.0  # how much more a unit with Jam wants a foe that is channeling (x1), or holds a magical skill (x caster_weight), in the AI's target score (Behaviour.pulls(); HUNT is 10)
@export var jam_caster := 0.5  # the share of that pull a foe that only holds a magical skill draws (a channeler draws it all)
@export var caster_weight := 0.25  # what a foe it makes out that holds a magical skill counts for beside one that is channeling a spell now (1)
@export var unread_weight := 0.25  # what a foe whose level it can't make out counts for as unreadable, beside one it suspects of trickery or whose HP is a guess (1)
@export var hidden_cap := 6.0  # the most the clues to hiding foes (AI.clues()) count for: a big search is a big sweep, not a bigger drone
@export var swap_margin := 3.0  # HP a new drone must be worth over the best one already out, for a Request at the limit to retire that one

static var _current: DroneTuning


static func current() -> DroneTuning:
	if _current == null:
		_current = load("res://Tuning/drone.tres")
	return _current
