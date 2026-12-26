extends Test

# The Sound Lab's seams (w92): one shaping path (SoundShape) that CueSound plays and the Lab previews and bakes; a default CueSound
# plays its stream untouched; export writes a Cue that shapes the same sound the Lab previewed; Keep/Reject writes only "review".
# Everything writes under a temp user:// folder: never in Assets/Sounds/.

var TMP := "user://sound_lab_test_%d/" % OS.get_process_id()  # (a folder per run: concurrent suites share user://)


# One second of a steady 0.5 tone (16-bit stereo at the mix rate): any shaping shows as a change in level.
func tone(secs := 1.0) -> AudioStreamWAV:
	var f := PackedVector2Array()
	f.resize(int(secs * SoundShape.rate()))
	f.fill(Vector2(0.5, 0.5))
	return SoundShape.to_wav(f)


func dirs() -> Dictionary:
	var d := {}
	for k in ["audio", "cues", "scenes", "library", "user", "user_cues", "draft"]:
		d[k] = TMP + k + "/"
	d.manifest = TMP + "library/manifest.json"
	return d


func clean(dir := TMP) -> void:
	if not DirAccess.dir_exists_absolute(dir):
		return
	for sub in DirAccess.get_directories_at(dir):
		clean(dir + sub + "/")
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir + f)
	DirAccess.remove_absolute(dir)


# Trim cuts to its frames; a dead zone is silent; fades ramp from and to silence; the rest stays as it was.
func test_shape() -> void:
	var r := SoundShape.rate()
	var src := SoundShape.decode(tone())
	ok(absi(src.size() - r) <= 1 and absf(src[r / 2].x - 0.5) < 0.001, "decoded: a second of 0.5 (%d frames, %.4f)" % [src.size(), src[r / 2].x])
	var s := {trim_start = 0.1, trim_end = 0.6, fade_in = 0.05, fade_out = 0.1, dead_zones = PackedVector2Array([Vector2(0.3, 0.35)])}
	var out := SoundShape.shape(src, s)
	ok(absi(out.size() - r / 2) <= 1, "trim 0.1..0.6: half a second (%d frames)" % out.size())
	var at := func(t: float) -> float: return out[int((t - 0.1) * r)].x
	ok(at.call(0.325) == 0.0 and at.call(0.301) == 0.0, "dead zone 0.3..0.35: silent")
	ok(absf(at.call(0.2) - 0.5) < 0.001 and absf(at.call(0.45) - 0.5) < 0.001, "outside the zones and fades: untouched")
	ok(out[0].x < 0.01 and at.call(0.125) > 0.2 and at.call(0.125) < 0.3 and at.call(0.149) > at.call(0.125), "fade in: from silence, half way at half its length")
	ok(out[-1].x < 0.01 and at.call(0.55) > 0.2 and at.call(0.55) < 0.3, "fade out: to silence at the trim's end")


# A default CueSound plays its stream as it is (no decode); once shaped, a baked stream cached until a field changes.
func test_default_untouched() -> void:
	var s := CueSound.new()
	var t := tone()
	ok(s.shaped(t) == t and not s.is_shaped(), "default shaping: the stream itself")
	s.fade_in = 0.1
	var a := s.shaped(t)
	ok(a != t and a is AudioStreamWAV and s.shaped(t) == a, "shaped: baked once, then cached")
	s.fade_in = 0.2
	ok(s.shaped(t) != a, "a field changed: baked again")


# Export writes the Cue (pointing at the source, shaping as fields), a baked WAV and a player scene; the saved Cue shapes the same
# sound the Lab previewed.
func test_export_round_trip() -> void:
	clean()
	var lab: SoundLab = load("res://Scenes/SoundLab/sound_lab.tscn").instantiate()
	lab.dirs = dirs()
	tree.root.add_child(lab)
	lab.open({path = "res://Assets/Audio/confirm.wav", name = "confirm", kind = &"sound", from = "audio", record = {}})
	lab._edit({trim_start = 0.01, fade_out = 0.03, dead_zones = PackedVector2Array([Vector2(0.05, 0.06)]), volume_db = -6.0}, "")
	lab._name.text = "Test Ding"
	var heard: AudioStreamWAV = lab.preview_stream()
	var out := lab.export_all()
	ok(out.cue == TMP + "cues/test_ding.tres" and out.wav == TMP + "audio/test_ding.wav" and out.scene == TMP + "scenes/test_ding.tscn", "three files: %s" % out)
	var saved: Cue = ResourceLoader.load(out.cue, "", ResourceLoader.CACHE_MODE_IGNORE)
	var s: CueSound = saved.components[0] if saved else null
	ok(s and s.streams[0].resource_path == "res://Assets/Audio/confirm.wav" and is_equal_approx(s.trim_start, 0.01) and s.volume_db == -6.0,
			"the Cue keeps its source and its shaping as fields")
	ok(s and (s.shaped(s.streams[0]) as AudioStreamWAV).data == heard.data, "the saved Cue plays what the Lab previewed")
	var wav := AudioStreamWAV.load_from_file(ProjectSettings.globalize_path(out.wav))
	ok(wav and wav.data == heard.data, "the WAV is the preview, baked")
	var p := (load(out.scene) as PackedScene).instantiate() as AudioStreamPlayer
	ok(p and (p.stream as AudioStreamWAV).data == heard.data and p.volume_db == -6.0 and p.bus == &"SFX", "the scene's player: baked stream, volume, bus")
	if p:
		p.free()
	lab.undo_step()
	ok(lab.sound.trim_start == 0.0 and lab.sound.dead_zones.is_empty(), "undo takes the edit back")
	lab.free()
	clean()


# Keep/Reject writes "review" into that record and leaves the rest of the manifest as it was (an id stays an integer).
func test_review() -> void:
	clean()
	var d := dirs()
	DirAccess.make_dir_recursive_absolute(d.library)
	var recs := [{filename = "a.wav", id = 1234, duration_seconds = 0.5, review = "unreviewed"}, {filename = "b.wav", id = 7}]
	var f := FileAccess.open(d.manifest, FileAccess.WRITE)
	f.store_string(JSON.stringify(recs))
	f.close()
	ok(SoundLibrary.set_review(d.manifest, "a.wav", "kept") and not SoundLibrary.set_review(d.manifest, "c.wav", "kept"), "only a record that exists")
	var text := FileAccess.get_file_as_string(d.manifest)
	var back := SoundLibrary.read_manifest(d.manifest)
	ok(back[0].review == "kept" and not back[1].has("review") and text.contains("1234") and not text.contains("1234.0") and text.contains("0.5"),
			"review set, the rest kept: %s" % text.replace("\n", " "))
	clean()


# The sliders sit in two columns at the design widths of the desktop sizes (wide 480, mac 504, mac_big 512), so the last row (Fade out) stays in
# view at 1920x1080 (?873); a narrow, landscape-shaped screen keeps one column.
func test_sliders_two_columns_on_desktop_widths() -> void:
	var lab: SoundLab = load("res://Scenes/SoundLab/sound_lab.tscn").instantiate()
	lab.dirs = dirs()
	tree.root.add_child(lab)
	for w in [480.0, 504.0, 512.0]:
		lab.size = Vector2(w, 270)
		lab._layout()
		ok(lab._grid.columns == 6, "two columns of sliders at %d design px" % w)
	lab.size = Vector2(300, 200)
	lab._layout()
	ok(lab._grid.columns == 3, "one column when narrow")
	lab.free()
	clean()
