class_name PerceptionTuning
extends Resource

# How a unit's recon rank (Perception.recon_rank(): wis mod + recon + insight) counts (Tuning/perception.tres: edit in the Inspector).
# Guesses until tuned in play (the user, 2026-12-10: "parametize it, we'll test and tweak it").
@export var wis_in_net := false  # the recon contest's net is max(rank, 0) (wisdom and insight in it) rather than the recon stat alone (Perception.net_recon()); off at first so no seeded read moves (w76-consolidate, card 5 turns it on)

# How a liar's Trickery rank (Perception.trick_rank(): cha mod + trickery + clout + Conspire + psychopathic) counts. All off at first, so no seeded
# read moves (w76-consolidate, card 5 turns them on with a balance pass).
@export var cha_in_trick := false  # the rank carries the liar's charisma mod (else the stat alone; Battle.doubt() rolls charisma itself while rank_deceives is off, and not again while on)
@export var rank_deceives := false  # deceived = trick_rank >= recon rank (replaces fronts_to() and conspires_with()), and doubt() rolls the two ranks (no persona branch)
@export var one_defeat := false  # exposure, ire, suspicion, memories and dissonance all defeat both concealment and trickery (Perception.defeated()); off: each keeps today's subset

static var _current: PerceptionTuning


static func current() -> PerceptionTuning:
	if _current == null:
		_current = load("res://Tuning/perception.tres")
	return _current
