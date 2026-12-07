class_name ArmyFocus
extends Resource

# What an army's troops are, as a rule any army shares (the user: "troop makeup based on leaders / generals: ranged focus? magic focus?
# martial? monsterous? functional team comps?"): the kinds of unit it fields (ArmyTuning.role_kinds), how many of another kind it
# lets in, and how a squad's strength splits between front, back and support. A comp no troop of the army fits hands its share to
# the others. Armies/focus_*.tres.
@export var name := ""
@export var kinds: Array[StringName] = []  # kinds of rank and file it fields
@export var outside := 0.0  # the most of a squad's rank and file that may be of another kind (martial: 1/3, part-casters and specialists)
@export var comp: Dictionary[StringName, float] = {&"front": 0.5, &"back": 0.3, &"support": 0.2}  # a squad's strength by place in the team (shares; re-scaled over the comps the army can fill)
