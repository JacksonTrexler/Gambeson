extends Behaviour

# Strike: a hit at a time (Battle._chain()): up to rank hits, each rolling on its own; a miss ends it and each hit in a row is -1
# to hit and damage after it. Its Strike passives shape the chain (Behaviour.StrikeRider). Any skill carrying it chains the same
# way. Was Skill.chain (docs/plans/w83-cast-b1d.md).


func chains() -> bool:
	return true


func foresees() -> bool:
	return false


func impact() -> StringName:
	return &""  # priced as the field was: the chain is the skill's own rule, not an extra effect


func describe(_rank: int) -> String:
	return "Attacks cease on a miss. -1 to hit and damage for each hit in a row"
