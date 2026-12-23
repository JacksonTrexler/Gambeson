class_name SoundExport
extends RefCounted

# What the Sound Lab writes (SoundLibrary.dirs() picks the folders): the working Cue as a .tres (its CueSound still points at the
# source streams, the shaping kept as fields, so it stays editable), a baked 16-bit WAV, and a ready AudioStreamPlayer scene (the
# baked stream inside it, the cue's bus, volume and pitch) to drop into any scene. OGG waits on an encoder.


# A typed name as a file id: lower case, a-z 0-9 and _.
static func id(name: String) -> String:
	var out := ""
	for ch in name.strip_edges().to_lower():
		out += ch if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9") else "_"
	while out.contains("__"):
		out = out.replace("__", "_")
	out = out.trim_prefix("_").trim_suffix("_")
	return out if out != "" else "sound"


# The cue's first sound (a new one when it has none).
static func sound_of(cue: Cue) -> CueSound:
	for c in cue.components:
		if c is CueSound:
			return c
	var s := CueSound.new()
	cue.components.append(s)
	return s


static func save_cue(cue: Cue, name: String, d: Dictionary) -> String:
	DirAccess.make_dir_recursive_absolute(d.cues)
	var path: String = d.cues + id(name) + ".tres"
	var copy: Cue = cue.duplicate(true)
	return path if ResourceSaver.save(copy, path) == OK else ""


# The baked stream of the cue's sound (stream i).
static func baked(cue: Cue, i := 0) -> AudioStreamWAV:
	var s := sound_of(cue)
	if s.streams.is_empty():
		return null
	return SoundShape.bake(s.streams[clampi(i, 0, s.streams.size() - 1)], s.shaping())


# Writes all three; returns {cue, wav, scene} paths ("" where one failed).
static func write_all(cue: Cue, name: String, d: Dictionary, i := 0) -> Dictionary:
	var out := {cue = save_cue(cue, name, d), wav = "", scene = ""}
	var wav := baked(cue, i)
	if wav == null:
		return out
	var s := sound_of(cue)
	var file := id(name)
	var sources := s.streams.map(func(st: AudioStream) -> String: return st.resource_path if st else "")
	if d.audio + file + ".wav" in sources:  # never bake over the stream the cue shapes
		file += "_shaped"
	DirAccess.make_dir_recursive_absolute(d.audio)
	if wav.save_to_wav(d.audio + file + ".wav") == OK:
		out.wav = d.audio + file + ".wav"
	DirAccess.make_dir_recursive_absolute(d.scenes)
	var p := AudioStreamPlayer.new()
	p.name = id(name).to_pascal_case()
	p.stream = wav
	p.bus = s.bus
	p.volume_db = s.volume_db
	p.pitch_scale = s.pitch_from
	var scene := PackedScene.new()
	if scene.pack(p) == OK and ResourceSaver.save(scene, d.scenes + id(name) + ".tscn") == OK:
		out.scene = d.scenes + id(name) + ".tscn"
	p.free()
	return out
