class_name SoundShape
extends RefCounted

# A sound's shaping, one path (CueSound.shaped() plays it, the Sound Lab previews and bakes it): any AudioStream decoded to frames
# (its playback mixed at the audio server's rate, so WAV, QOA, Ogg and MP3 all take the same road), then trimmed, silenced in its dead
# zones, faded in and out, and handed back as a 16-bit AudioStreamWAV. Times are seconds of the source; trim_end 0 is its end.

const LONGEST := 60.0  # seconds a stream with no length of its own (a generator) is decoded to
const DECLICK := 0.004  # seconds a dead zone's edges ramp over, so a cut doesn't click
const CHUNK := 4096


static func rate() -> int:
	return int(AudioServer.get_mix_rate())


# The stream's frames at rate(): one stereo Vector2 per frame, as long as the stream once through (a loop is not followed round).
static func decode(stream: AudioStream) -> PackedVector2Array:
	var out := PackedVector2Array()
	if stream == null:
		return out
	var length := stream.get_length()
	var want := int(ceil((length if length > 0.0 else LONGEST) * rate()))
	var pb := stream.instantiate_playback()
	if pb == null:
		return out
	pb.start(0.0)
	while out.size() < want and pb.is_playing():
		out.append_array(pb.mix_audio(1.0, mini(CHUNK, want - out.size())))
	pb.stop()
	if length > 0.0 and out.size() < want:  # a playback ends a few frames early: padded, so the frames span the stream's length
		out.resize(want)
	return out


# How loud the source is at t (0..1) under the shaping: 0 outside the trim and inside a dead zone, ramping through the fades.
static func gain(t: float, s: Dictionary) -> float:
	var t0: float = s.get("trim_start", 0.0)
	var t1: float = s.get("trim_end", 0.0)
	if t < t0 or (t1 > 0.0 and t > t1):
		return 0.0
	var g := 1.0
	var fade_in: float = s.get("fade_in", 0.0)
	var fade_out: float = s.get("fade_out", 0.0)
	if fade_in > 0.0:
		g *= clampf((t - t0) / fade_in, 0.0, 1.0)
	if fade_out > 0.0 and t1 > 0.0:
		g *= clampf((t1 - t) / fade_out, 0.0, 1.0)
	for z: Vector2 in s.get("dead_zones", PackedVector2Array()):
		if t >= z.x and t <= z.y:
			return 0.0
		var d := minf(absf(t - z.x), absf(t - z.y))
		if d < DECLICK:
			g *= d / DECLICK
	return g


# The shaping fields as gain() reads them, trim_end made real (the source's length when 0).
static func fields(s: Dictionary, length: float) -> Dictionary:
	var f := s.duplicate()
	var t1: float = f.get("trim_end", 0.0)
	f.trim_end = length if t1 <= 0.0 or t1 > length else t1
	f.trim_start = clampf(f.get("trim_start", 0.0), 0.0, f.trim_end)
	return f


# The frames shaped: cut to the trim, every frame scaled by gain().
static func shape(frames: PackedVector2Array, s: Dictionary) -> PackedVector2Array:
	var r := float(rate())
	var f := fields(s, frames.size() / r)
	var a := int(round(f.trim_start * r))
	var b := mini(int(round(f.trim_end * r)), frames.size())
	var out := frames.slice(a, b)
	# Only the spans gain() can lower are walked (the fades and each zone with its declick), so a long sound shapes in a blink.
	var spans: Array[Vector2] = [Vector2(f.trim_start, f.trim_start + f.get("fade_in", 0.0)), Vector2(f.trim_end - f.get("fade_out", 0.0), f.trim_end)]
	for z: Vector2 in f.get("dead_zones", PackedVector2Array()):
		spans.append(Vector2(z.x - DECLICK, z.y + DECLICK))
	spans.sort_custom(func(p: Vector2, q: Vector2) -> bool: return p.x < q.x)
	var merged: Array[Vector2] = []
	for span in spans:  # overlapping spans merged, so no frame is scaled twice
		if merged.is_empty() or span.x > merged[-1].y:
			merged.append(span)
		else:
			merged[-1].y = maxf(merged[-1].y, span.y)
	var done := a  # the first frame not yet scaled
	for span in merged:
		var end := mini(int(ceil(span.y * r)) + 1, b)
		for i in range(maxi(int(span.x * r), done), end):
			out[i - a] = out[i - a] * gain(i / r, f)
		done = maxi(done, end)
	return out


# Frames as a 16-bit stereo WAV at rate(), looping whole when loop.
static func to_wav(frames: PackedVector2Array, loop := false) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(frames.size() * 4)
	for i in frames.size():
		data.encode_s16(i * 4, int(clampf(frames[i].x, -1.0, 1.0) * 32767.0))
		data.encode_s16(i * 4 + 2, int(clampf(frames[i].y, -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.stereo = true
	w.mix_rate = rate()
	w.data = data
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = frames.size()
	return w


# The stream shaped and baked.
static func bake(stream: AudioStream, s: Dictionary) -> AudioStreamWAV:
	return to_wav(shape(decode(stream), s), s.get("loop", false))


# A waveform's bins: per bin of frames[from, to), Vector2(min, max) of the louder channel.
static func peaks(frames: PackedVector2Array, from: int, to: int, bins: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	from = clampi(from, 0, frames.size())
	to = clampi(to, from, frames.size())
	if bins <= 0:
		return out
	out.resize(bins)
	var per := float(to - from) / bins
	for b in bins:
		var i0 := from + int(b * per)
		var i1 := maxi(from + int((b + 1) * per), i0 + 1)
		var lo := 0.0
		var hi := 0.0
		var step := maxi(1, (i1 - i0) / 256)  # a wide bin samples, so a zoomed-out minute draws in a frame
		var i := i0
		while i < mini(i1, to):
			var v := frames[i]
			var m := v.x if absf(v.x) >= absf(v.y) else v.y
			lo = minf(lo, m)
			hi = maxf(hi, m)
			i += step
		out[b] = Vector2(lo, hi)
	return out
