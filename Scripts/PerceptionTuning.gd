class_name PerceptionTuning
extends Resource

# The numbers of perception's two ranks (w76-consolidate): Recon rank (Perception.recon_rank(): wis mod + recon) against concealment and
# Trickery rank (Perception.trick_rank(): cha mod + trickery + clout + Conspire). Tuning/perception.tres: edit in the Inspector.
# Guesses until tuned in play (the user, 2026-12-10: "parametize it, we'll test and tweak it"). The skills' own amounts (Hide, Disguise
# Self...) are on their effects.
@export var net_floor := 0.0  # the least a wis mod brings to a look at concealment (Perception.net_recon()): low wisdom is punished by _dim() and Judgement, not by missing what hides; recon penalties still count
@export var deceive_margin := 2.0  # a lie fools a viewer when the liar's Trickery rank reaches its Recon rank plus this (Perception.outwits()): 0, a tie fools (a cha-10 front fooled every wis-10 foe)

static var _current: PerceptionTuning


static func current() -> PerceptionTuning:
	if _current == null:
		_current = load("res://Tuning/perception.tres")
	return _current
