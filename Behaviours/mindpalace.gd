extends Behaviour

# Mindpalace (the user, F289): takes its user's last move or action back, the dice with it (Mindpalace, Battle.mind). Uses a battle:
# the lesser of its rank and its wis and int mods. The clock gets back rank x int mod % of the time the step took, and every wis check
# for the rest of the turn is a rung harder per undo. Pressing the undo key does the same (HUD).


func rewinds() -> bool:
	return true


# Battle.cast() takes a rewinding skill before it is a cast at all; the sweep and a modifier's use of apply() land here, the same.
func apply(c: Cast) -> void:
	c.battle.mind.rewind(c.caster)


func describe(rank: int) -> String:
	return "Takes back your last move or action, dice and all: %d a battle, no more than your wisdom and intelligence mods. The turn clock gets back %d x your intelligence mod percent of the time it took; each undo makes your wisdom checks a rung harder until the turn ends." % [rank, rank]


func gist_parts(_c: Cast, p: Gist.Parts) -> void:
	p.verb = "Takes back"
	p.target = "last step"
	p.reach = false
	p.add("dice and all")
