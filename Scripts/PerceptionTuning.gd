class_name PerceptionTuning
extends Resource

# How a unit's recon rank (Perception.recon_rank(): wis mod + recon + insight) counts (Tuning/perception.tres: edit in the Inspector).
# Guesses until tuned in play (the user, 2026-12-10: "parametize it, we'll test and tweak it").
@export var wis_in_net := false  # the recon contest's net is max(rank, 0) (wisdom and insight in it) rather than the recon stat alone (Perception.net_recon()); off at first so no seeded read moves (w76-consolidate, card 5 turns it on)

static var _current: PerceptionTuning


static func current() -> PerceptionTuning:
	if _current == null:
		_current = load("res://Tuning/perception.tres")
	return _current
