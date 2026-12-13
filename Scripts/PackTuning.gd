class_name PackTuning
extends Resource

# How a pack hunts (Pack Hunt, Behaviours/pack_hunt.gd; Tuning/pack.tres: edit in the Inspector) and how it moves as one beat
# (AI.kin()). The user, 2026-12-12: "wolves are coordinated: they attack in sequence using Pack Hunt". All guesses until tuned in play.
@export var tags: Array[StringName] = [&"pack"]  # unit tags that make a packmate: an ally bearing one follows a Pack Hunter's blow
@export var kept := true  # a Pack Hunter's own pet or keeper (Unit.keeper) is a packmate whatever its tags
@export var reach := 4.0  # tiles from the Pack Hunter its packmates must stand within to follow (one that cannot reach the foe sits it out)
@export var followers_base := 0  # packmates that follow at rank 1: this plus per_rank x rank
@export var followers_per_rank := 1  # ...one more packmate for each rank of Pack Hunt
@export var close_in := 2  # free tiles a packmate may step toward the foe, out of turn, to bring it into reach before it strikes (Battle.close_in(); 0: it sits it out)
@export var flank := 1.0  # tiles of nearness a tile behind the foe is worth to a packmate closing in, half that on its flank (Battle.closing(): it takes the backstab tile over the nearest; 0: the nearest open one)
@export var once_per_turn := true  # a packmate follows at most once in its side's turn (else a pack's blows would chain on and on)
@export var as_one := true  # packmates (and a pack's keeper) share one beat in a side's turn: AI.kin() counts them kin, so none waits on another

static var _current: PackTuning


static func current() -> PackTuning:
	if _current == null:
		_current = load("res://Tuning/pack.tres")
	return _current
