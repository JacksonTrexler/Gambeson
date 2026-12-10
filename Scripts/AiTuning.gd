class_name AiTuning
extends Resource

# Bounds on the AI's planning work (Tuning/ai.tres): edit it in the Inspector, or live in the Remote scene tree, no recompile. Guesses until
# tuned in play (w40-ai-perf; w30: parametize everything). A cap here trades a little coordination for a turn that stays inside its frame budget.
@export var claim_allies := 4  # the allies a retreat that ties (AI._retreat()) leaves their tiles to: the nearest this many that could end on one of its tiles (AI._claimed(); each runs a retreat of its own, ~0.2 s on an M3)


static var _current: AiTuning


static func current() -> AiTuning:
	if _current == null:
		_current = load("res://Tuning/ai.tres")
	return _current
