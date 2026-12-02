class_name RestTuning
extends Resource

# What resting gives back, as one resource to tweak (Tuning/rest.tres; Vigil.tuning()): edit it in the Inspector, or live in
# the Remote scene tree, no recompile. All guesses until tuned in play (the user, F134: natural regeneration from con, small).
@export var hp_base := 0.01  # share of max HP a resting turn heals at con mod 0 (Unit.recover()), before Rest Efficiency
@export var hp_per_con := 0.005  # more (or less, below 0) share per point of con mod
@export var hp_min := 0.0  # the least share a resting turn heals, whatever its con
@export var hp_max := 0.05  # the most share a resting turn heals
