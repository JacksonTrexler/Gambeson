class_name Feedback
extends Node

# The game's feedback, one door: Feedback.fire(&"<cue>", ctx) plays Cues/<cue>.tres (its sounds, buzzes, later its flashes) and
# Feedback.set_param(&"<name>", value) moves a continuous one (&"tension": the music's layers, MusicLayers). Anything may fire; nothing
# needs a reference: the node is the FeedbackHub autoload, and with none running (a headless test) a cue still decides what it would play
# (cooldowns, picks) but plays nothing. Sounds go through a pool of players on the buses (default_bus_layout.tres: Master -> UI, SFX,
# Music) at the volumes in Prefs (Settings, Audio); a toggle a part names (timer ticks, haptics) is read from Prefs once and kept current
# through pref_changed(), which SettingsPanel calls on every change.

signal param_changed(name: StringName, value: float)

const CUES := "res://Cues/"
const BUSES := {&"Master": "vol_master", &"UI": "vol_ui", &"SFX": "vol_sfx", &"Music": "vol_music"}  # bus -> its Prefs key (percent)
const LOG := 32  # cues kept in fired, the latest last

static var hub: Feedback  # the running node, or null
static var fired: Array[Dictionary] = []  # the latest cues fired, {cue, ctx}: what a test asks of the wiring
static var params := {}  # name -> value (set_param())
static var _cues := {}  # name -> Cue (or null: none such, warned once)
static var _flags := {}  # Prefs toggles read so far (flag())

var _pool: Array[AudioStreamPlayer] = []
var music: MusicLayers


func _enter_tree() -> void:
	hub = self


func _exit_tree() -> void:
	if hub == self:
		hub = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var t := FeedbackTuning.current()
	for i in t.voices:
		var p := AudioStreamPlayer.new()
		p.name = "Voice%d" % i
		add_child(p)
		_pool.append(p)
	music = MusicLayers.new()
	music.name = "Music"
	add_child(music)
	apply_volumes()


static func now() -> float:
	return Time.get_ticks_msec() / 1000.0


# Fires a cue by name (Cues/<name>.tres); ctx carries what its parts read (progress, stat, side, left...).
static func fire(cue: StringName, ctx := {}) -> void:
	fired.append({cue = cue, ctx = ctx})
	if fired.size() > LOG:
		fired.pop_front()
	var c := find(cue)
	if c:
		c.fire(hub, ctx, now())


static func find(cue: StringName) -> Cue:
	if not _cues.has(cue):
		var path := CUES + String(cue) + ".tres"
		_cues[cue] = load(path) if ResourceLoader.exists(path) else null
		if _cues[cue] == null:
			push_warning("Feedback: no cue %s" % path)
	return _cues[cue]


static func set_param(name: StringName, value: float) -> void:
	if is_equal_approx(params.get(name, NAN), value):
		return
	params[name] = value
	if hub:
		hub.param_changed.emit(name, value)


static func param(name: StringName, default := 0.0) -> float:
	return params.get(name, default)


# A Prefs toggle (on when never saved), as a part's pref reads it.
static func flag(key: String) -> bool:
	if not _flags.has(key):
		_flags[key] = bool(Prefs.get_pref(key, true))
	return _flags[key]


# A setting changed (SettingsPanel._put, any key): a toggle's cache, a bus's volume.
static func pref_changed(key: String, value: Variant) -> void:
	if _flags.has(key):
		_flags[key] = bool(value)
	for bus: StringName in BUSES:
		if BUSES[bus] == key:
			set_volume(bus, float(value))


# A volume slider's percent as the bus's dB: on a curve (FeedbackTuning.volume_curve), silent at 0.
static func volume_db(percent: float) -> float:
	if percent <= 0.0:
		return -80.0
	return linear_to_db(pow(clampf(percent / 100.0, 0.0, 1.0), FeedbackTuning.current().volume_curve))


# A bus's volume as a new player has it (FeedbackTuning), and as the player set it.
static func volume_default(bus: StringName) -> int:
	var t := FeedbackTuning.current()
	return {&"Master": t.master_default, &"UI": t.ui_default, &"SFX": t.sfx_default, &"Music": t.music_default}[bus]


static func volume_pref(bus: StringName) -> float:
	return float(Prefs.get_pref(BUSES[bus], volume_default(bus)))


static func set_volume(bus: StringName, percent: float) -> void:
	var i := AudioServer.get_bus_index(bus)
	if i < 0:
		return
	AudioServer.set_bus_volume_db(i, volume_db(percent))
	AudioServer.set_bus_mute(i, percent <= 0.0)


static func apply_volumes() -> void:
	for bus: StringName in BUSES:
		set_volume(bus, volume_pref(bus))


# A CueSound plays (CueSound.play()): a free player from the pool, or, past its voices or with none free, the oldest busy one.
func play_sound(by: CueSound, stream: AudioStream, pitch: float) -> void:
	var mine: Array[AudioStreamPlayer] = []
	var free: AudioStreamPlayer = null
	var oldest: AudioStreamPlayer = null
	for p in _pool:
		if not p.playing:
			free = p if free == null else free
		else:
			if p.get_meta(&"by", null) == by:
				mine.append(p)
			if oldest == null or p.get_meta(&"at", 0.0) < oldest.get_meta(&"at", 0.0):
				oldest = p
	var p: AudioStreamPlayer = mine[0] if mine.size() >= by.voices else (free if free else oldest)
	if p == null:
		return
	var j := FeedbackTuning.current().jitter
	p.stop()
	p.stream = stream
	p.bus = by.bus
	p.volume_db = by.volume_db
	p.pitch_scale = maxf(pitch * randf_range(1.0 - j, 1.0 + j), 0.05)
	p.set_meta(&"by", by)
	p.set_meta(&"at", now())
	p.play()
