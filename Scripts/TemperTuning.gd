class_name TemperTuning
extends Resource

# The numbers a temper (Bio.behaviour) runs on, as one resource to tweak (Tuning/temper.tres; Bio.tuning()): edit it in the
# Inspector, or live in the Remote scene tree while the game runs, no recompile. Bio.param() scales them by a temper's rank.
@export var steps: Dictionary[StringName, float] = {&"harm": 0.25, &"feed": -0.2, &"hunger": 0.25, &"grudge": 0.25, &"grudged": 0.25, &"grudges": 0.34, &"grow": 0.25}  # how much a rank above 1 moves each number: value = default * (1 + step * (rank - 1))
@export var flippant := 0.18  # the share of its max HP a flippant unit loses in a fight before it turns aggressive (Unit.temper())
@export var opportunist_start := 0.25  # boldness on its first turn (Bio.boldness()); 1 is an ordinary unit
@export var opportunist_grow := 0.1  # boldness gained per turn lived
@export var opportunist_risk := 3.0  # a dash for a likely kill is allowed while no more than floor(boldness x this) other foes can reach the tile
