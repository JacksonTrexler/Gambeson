class_name MemoryTuning
extends Resource

# How much a unit remembers of places and forces, as one resource to tweak (Tuning/memory.tres; Memories.tuning()): edit it in the
# Inspector, or live in the Remote scene tree, no recompile. All guesses until tuned in play (w29).
@export var place_mod_weight := 1.0  # places kept in the short term = (wisdom mod + intelligence mod) x this, never below none
@export var force_mod_weight := 1.0  # forces kept in the short term = (wisdom mod + charisma mod) x this, never below none
@export var rank_slots := 1.0  # more slots of each tier's short term per rank of Surveyor (places) or Spy (forces)
@export var place_floor := 0  # places every unit keeps in the short term, whatever its mods
@export var force_floor := 0  # forces every unit keeps in the short term, whatever its mods
@export var long_factor := 5.0  # the long-term tier holds this many times the short-term slots (and so grows with Surveyor and Spy)
@export var long_floor := 0  # the least the long-term tier holds of each kind
@export var slots := -1  # memories a unit keeps; -1: unlimited. The oldest go first when a new one needs room
@export var easier := 1  # rungs easier a check against a known trick is (Battle.doubt(), Difficulty.shifted())
@export var rung_at := &"difficult"  # the rung the easing is measured on: the check's DC at the trick's rank
@export var fuzz := 3  # tiles a recalled place is off by with no detail; each rank of detail takes one off
@export var sight := 6.0  # tiles a unit takes in at a turn's end where sight isn't limited
@export var count_step := 4  # a count is told to the nearest of this many with no detail; each rank of detail takes one off
@export var condition_steps := 2  # a condition (HP share) is told to the nearest 1/(this + detail): 2 with no detail is whole, half, spent
@export var defeated := 1.0  # ranks of a known trick's trickery that a viewer sees through outright (Perception.trickery())
@export var pull_reach := 6.0  # tiles within which a recalled force draws or repels a unit (AI._approach())
@export var pull := 2.0  # the most it weighs, in tiles of walking, at the force's remembered spot
