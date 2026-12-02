class_name SwarmTuning
extends Resource

# How a herd or squad takes its turn on one plan (AI._herd_plan(), _herded(); Tuning/swarm.tres: edit it in the Inspector, or
# live in the Remote scene tree). All guesses until tuned in play (the user, 2026-12-02: a squad or herd decides once a turn,
# its commander or the herd's mentality setting the plan, members following unless something extenuating: low HP, a threat
# beside them, a broken line of command).
@export var herd_min := 3  # like units (class and race) or squad members a side must field, alive, to move as one on a plan
@export var cohesion := 3.0  # tiles a member may get ahead of its herd's centre toward the goal before it waits for the rest
@export var squad_herds := true  # units sharing Unit.squad herd as one, whatever their classes; its commander (highest charisma) sets the plan
@export var low_hp_share := 0.5  # a member below this share of its max HP takes a turn of its own (0: never)
@export var alert_margin := 1.0  # tiles past the herd's walk and reach a foe still counts as in reach of a member (a full turn, unless it strikes the pick: strike_plan)
@export var adjacent := 1.5  # tiles within which a foe is a threat beside a member (a full turn whatever else): 1.5 reaches the diagonal
@export var strike_plan := true  # a member whose herd's pick is within its own walk and blow strikes it (AI.assault: its leftmost attack, no reads) in place of a full turn
@export var hurt_breaks := true  # a member hurt since its last turn takes a turn of its own

static var _current: SwarmTuning


static func current() -> SwarmTuning:
	if _current == null:
		_current = load("res://Tuning/swarm.tres")
	return _current
