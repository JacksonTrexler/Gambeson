class_name RestTuning
extends Resource

# What resting gives back, as one resource to tweak (Tuning/rest.tres; Vigil.tuning()): edit it in the Inspector, or live in
# the Remote scene tree, no recompile. All guesses until tuned in play (the user, F134: natural regeneration from con, small).
@export var hp_base := 0.01  # share of max HP a resting turn heals at con mod 0 (Unit.recover()), before Rest Efficiency
@export var hp_per_con := 0.005  # more (or less, below 0) share per point of con mod
@export var hp_min := 0.0  # the least share a resting turn heals, whatever its con
@export var hp_max := 0.05  # the most share a resting turn heals
@export var rest_rung := 2.0  # recovery a resting turn x this ^ Rest Efficiency (+1 doubles, -1 halves, -2 a quarter)
@export var wary_rest := -1.0  # Rest Efficiency a Wary unit loses (Unit.wary(): it rests half as well)
@export var proof := 1.0  # hypervigilance at or above: it can't be ambushed, a hidden foe never gets the drop (Battle.ambushes())
@export var hostile := 1.0  # hypervigilance at or above: it takes every unit not of its side for a foe (Read.attitude())
@export var distrust := 1.0  # hypervigilance at or above: it trusts no other unit, allies included (Battle._trusts())
