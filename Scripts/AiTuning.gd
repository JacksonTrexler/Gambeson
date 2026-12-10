class_name AiTuning
extends Resource

# Bounds on the AI's planning work (Tuning/ai.tres): edit it in the Inspector, or live in the Remote scene tree, no recompile. Guesses until
# tuned in play (w40-ai-perf; w30: parametize everything). A cap here trades a little coordination for a turn that stays inside its frame budget.
@export var claim_allies := 4  # the allies a retreat that ties (AI._retreat()) leaves their tiles to: the nearest this many that could end on one of its tiles (AI._claimed(); each runs a retreat of its own, ~0.2 s on an M3)

@export var leader_ms := 200  # a leader's planning budget in wall-clock ms (F222: "200ms OK for now per leader"): past it its optional lookahead (claims, a command) is skipped. 0: none
@export var unit_ms := 50  # any other unit's (a unit turn's target is 200 ms on the target device, ~50 on an M3). 0: none
@export var command_worth := 6.0  # what a unit commanded is worth the order's weight to its caster, in the HP a blow takes (AI._command()): it casts when the sum beats the skill's AP and cost
@export var command_hurt := 0.5  # a commanded unit below this share of its HP counts as one to support: a defensive order is for them, an aggressive one for the rest
@export var parallel := false  # score candidate strikes on WorkerThreadPool threads (AI.score_all()): an experiment, off unless the spike's risks (docs/plans/w42-ai-command.md) are taken


static var _current: AiTuning


static func current() -> AiTuning:
	if _current == null:
		_current = load("res://Tuning/ai.tres")
	return _current
