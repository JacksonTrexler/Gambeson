class_name CueSound
extends CueComponent

# A Cue's sound: one of its streams on a bus, pitched by a ctx value (a fill's progress, a skill's stat, the seconds left) and jittered a
# little, no more often than its cooldown and no more of it at once than its voices. The streams are paths (Assets/Audio/<cue>.wav
# placeholders, Util/sfx.py): a real sound replaces one by changing the path, as real art replaces a placeholder PNG.

@export var streams: Array[AudioStream] = []
@export var pick_by := &""  # a ctx key choosing the stream: an index, or a name in pick_keys (turn_start: side ally or foe); "" : random, never the same twice running
@export var pick_keys: Array[StringName] = []
@export var bus := &"SFX"
@export var volume_db := 0.0
@export var pitch_by := &""  # a ctx key whose value sets the pitch: a number, or a name in pitch_keys (its index); "" : pitch_from
@export var pitch_keys: Array[StringName] = []
@export var by_from := 0.0  # the value that plays at pitch_from...
@export var by_to := 1.0  # ...and the one that plays at pitch_to (clamped between)
@export var pitch_from := 1.0
@export var pitch_to := 1.0
@export var cooldown := 0.0  # seconds before it plays again (a repeat inside is dropped)
@export_range(1, 8, 1) var voices := 2  # of it at once; one more takes the oldest's player
@export_range(-1.0, 0.5, 0.005) var pitch_variance := -1.0  # +- pitch each play varies by (-1: FeedbackTuning.jitter)

@export_group("Shaping")  # non-destructive (SoundShape): the streams stay as they are; what plays is shaped from them, and cached
@export var trim_start := 0.0  # seconds of the stream before this are cut
@export var trim_end := 0.0  # ...and after this (0: its end)
@export var fade_in := 0.0  # seconds from the trim's start to full volume
@export var fade_out := 0.0  # seconds from full volume to silence at the trim's end
@export var dead_zones := PackedVector2Array()  # silenced spans, (from, to) seconds of the stream
@export var loop := false  # plays round until stopped (the Lab, a scene's player); the pool's voices take it back as for any sound

var _last_at := -INF  # when it last played (Feedback.now() seconds)
var _last_pick := -1
var _shaped := {}  # stream -> [shaping key, its shaped AudioStreamWAV]


# The pitch ctx puts it at, before jitter.
func pitch(ctx: Dictionary) -> float:
	if pitch_by == &"" or not ctx.has(pitch_by):
		return pitch_from
	var v: Variant = ctx[pitch_by]
	var x := float(pitch_keys.find(StringName(v))) if (v is StringName or v is String) else float(v)
	if x < 0.0 or is_equal_approx(by_from, by_to):
		return pitch_from
	return lerpf(pitch_from, pitch_to, clampf((x - by_from) / (by_to - by_from), 0.0, 1.0))


# The index of the stream ctx picks (-1: none to play).
func pick(ctx: Dictionary) -> int:
	if streams.is_empty():
		return -1
	if pick_by != &"" and ctx.has(pick_by):
		var v: Variant = ctx[pick_by]
		var i := pick_keys.find(StringName(v)) if (v is StringName or v is String) else int(v)
		return clampi(i, 0, streams.size() - 1)
	if streams.size() == 1:
		return 0
	var i := randi() % (streams.size() - 1)
	if i >= _last_pick:
		i += 1
	return i


# Off cooldown at now; true marks it played.
func take(now: float) -> bool:
	if now - _last_at < cooldown:
		return false
	_last_at = now
	return true


func play(hub: Feedback, ctx: Dictionary, now: float) -> void:
	var i := pick(ctx)
	if i < 0 or not take(now):
		return
	_last_pick = i
	if hub:
		hub.play_sound(self, shaped(streams[i]), pitch(ctx))


# The shaping fields as SoundShape reads them.
func shaping() -> Dictionary:
	return {trim_start = trim_start, trim_end = trim_end, fade_in = fade_in, fade_out = fade_out, dead_zones = dead_zones, loop = loop}


# Shaped at all (a default CueSound plays its streams as they are, never decoded).
func is_shaped() -> bool:
	return trim_start > 0.0 or trim_end > 0.0 or fade_in > 0.0 or fade_out > 0.0 or not dead_zones.is_empty() or loop


# What plays for one of its streams: the stream itself, or it shaped (cached until a shaping field changes).
func shaped(stream: AudioStream) -> AudioStream:
	if stream == null or not is_shaped():
		return stream
	var key := var_to_str(shaping())
	var hit: Array = _shaped.get(stream, [])
	if hit.is_empty() or hit[0] != key:
		hit = [key, SoundShape.bake(stream, shaping())]
		_shaped[stream] = hit
	return hit[1]


# The +- pitch a play varies by.
func variance() -> float:
	return FeedbackTuning.current().jitter if pitch_variance < 0.0 else pitch_variance
