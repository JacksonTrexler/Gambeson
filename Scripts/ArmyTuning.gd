class_name ArmyTuning
extends Resource

# The numbers armies run on (Army, ArmyFocus; Tuning/army.tres: edit in the Inspector). All guesses until tuned in play (the user,
# 2026-12-07: an army is 3-5 squads under a general, a commander to each, 3-6 or more a squad by difficulty and strength: "8 goblins
# vs 1 dragon or 2 trolls").
@export_range(0.5, 4.0, 0.1) var strength_power := 2.0  # a unit's strength is its worth (Unit.xp_worth(): BST and level) to this power: 8 goblins of worth 6 (36) weigh a dragon of 15 (225)
@export_range(10.0, 5000.0, 10.0, "or_greater") var squad_budget := 400.0  # the strength a squad brings at difficulty 1, its commander's included; x the area's difficulty
@export var squad_most := 8  # the most rank and file a squad brings, whatever the budget
@export_range(0.0, 1.0, 0.01) var fit := 0.5  # a unit joins when what's left of its comp's share covers this much of its strength
@export var squads := Vector2i(3, 5)  # squads an army brings, least and most (the user: call it 3-5)
@export var gap := 4  # tiles between the squads of an army as they arrive
@export_range(0.0, 1.0, 0.01) var encounter_scale := 0.5  # a random encounter (Meadows) fields this share of an army's squad budget...
@export_range(0.0, 1.0, 0.01) var encounter_general := 0.25  # ...the general of one comes this often
@export_range(0.0, 1.0, 0.01) var encounter_weight := 0.25  # ...and an army enters a spawn's draw (Meadows) at its draw_weight() x this, against each formation's own weight: no percentage to retune as units or formations are added
@export_range(0.0, 2.0, 0.05) var pick_power := 0.5  # a candidate's pick weight is its strength to the power minus this (Army.pick_weight()): 0 all alike, 1 weak ones far likelier
@export var tag_weights: Dictionary[StringName, float] = {&"summon": 0.0, &"dangerous": 0.5}  # x a candidate's pick weight for each tag it carries (0: never drawn)
@export_range(0.0, 2.0, 0.05) var army_pool_power := 0.5  # an army's draw weight grows with the troops it has to draw on to this power (Army.draw_weight())
# What a class is, to fill a focus: role file name -> kind (martial, hybrid, ranged, specialist, magic, monstrous). A unit tagged
# monster is monstrous whatever its class; no class: martial.
@export var role_kinds: Dictionary[StringName, StringName] = {
	&"fighter": &"martial", &"berserker": &"martial", &"paladin": &"hybrid", &"ranger": &"ranged", &"rogue": &"specialist",
	&"bard": &"specialist", &"mage": &"magic", &"wizard": &"magic", &"sorcerer": &"magic", &"warlock": &"magic",
	&"cleric": &"magic", &"druid": &"magic", &"monster": &"monstrous"}
# Where it stands in a team (front, back, support): by role file name, else by kind.
@export var role_comps: Dictionary[StringName, StringName] = {&"cleric": &"support", &"bard": &"support", &"druid": &"support"}
@export var kind_comps: Dictionary[StringName, StringName] = {
	&"martial": &"front", &"hybrid": &"front", &"monstrous": &"front", &"specialist": &"front", &"ranged": &"back", &"magic": &"back"}

static var _current: ArmyTuning


static func current() -> ArmyTuning:
	if _current == null:
		_current = load("res://Tuning/army.tres")
	return _current
