class_name FillCues
extends RefCounted

# What the cast fill sounds like (docs/plans/w90-cast-cues.md): HUD.fill_event(kind, ctx) answered with the cues Feedback plays. A listener,
# not HUD code: HUD connects `fill_event` to on_event() and nothing else in the input paths knows a cue exists. Which kind fires which cue is
# data (FeedbackTuning.fill_cues); a rising tone while a fill runs (progress), a chime when it locks, a stat-pitched click on the commit
# (ctx.stat), a tick when a commit is held, a swoop on a cancel, a thud on an invalid click, and a cue each for a half-baked and a fizzled cast.
# The lock's buzz on a phone rides lock_ready (CueHaptic, behind the Haptics setting).

var _last_fill := -INF  # Feedback.now() when lock_fill last fired (the fill's progress ticks every frame; the tone doesn't)


# A fill event. now: seconds (a test passes its own clock).
func on_event(kind: StringName, ctx: Dictionary, now := Feedback.now()) -> void:
	var t := FeedbackTuning.current()
	if kind == &"progress":
		if lock_audible(ctx, t) and now - _last_fill >= t.lock_fill_every:
			_last_fill = now
			Feedback.fire(&"lock_fill", {progress = ctx.progress})
		return
	var cue: Variant = t.fill_cues.get(kind)
	if cue != null:
		Feedback.fire(StringName(cue), ctx)


# Whether a fill's progress is past lock_fill_after seconds into it (a quick pass stays silent) and not yet full (the chime takes over).
# Seconds into it: the charge x its fill time x the slowing of every target filling at once (CastFill.rate()).
static func lock_audible(ctx: Dictionary, t := FeedbackTuning.current()) -> bool:
	var c: float = ctx.get("progress", 0.0)
	if c >= CastFillTuning.current().full_at or ctx.get("unit") == null or ctx.get("skill") == null:
		return false
	var secs := c / CastFill.rate(ctx.unit, ctx.skill, int(ctx.get("n", 1)))
	return secs >= t.lock_fill_after
