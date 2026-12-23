class_name CueComponent
extends Resource

# One part of a Cue (CueSound, CueHaptic; a visual part joins the same way): play() does its thing when the cue fires, unless it is
# gated out. The gate is generic: a ctx value that must sit in a range (a tick's haptic only in the last seconds) and a Settings toggle
# that must be on (timer ticks, haptics).

@export var gate := &""  # a ctx key: the part plays only when ctx[gate] lies in gate_min..gate_max ("" : always)
@export var gate_min := -INF
@export var gate_max := INF
@export var pref := ""  # a Prefs toggle that must be on (missing: on), e.g. "timer_ticks", "haptics" ("" : none)


# This part plays for ctx (the gate and the toggle allow it).
func open(ctx: Dictionary) -> bool:
	if pref != "" and not Feedback.flag(pref):
		return false
	if gate == &"":
		return true
	var v: Variant = ctx.get(gate)
	return v != null and float(v) >= gate_min and float(v) <= gate_max


# Does its thing (now: seconds, Feedback.now()). hub is null when no Feedback node runs (a headless test): decide, don't play.
func play(_hub: Feedback, _ctx: Dictionary, _now: float) -> void:
	pass
