class_name FeedbackTuning
extends Resource

# How the game's feedback sounds and warns, one resource to tweak (Tuning/feedback.tres; FeedbackTuning.current()): the volumes a new
# player starts at, the turn clock's countdown cues and its panel tint, the music's tension layers. All guesses until tuned in play.

@export_group("Volume")
@export_range(0, 100, 1) var master_default := 80  # percent a new player's sliders start at (Settings, Audio)
@export_range(0, 100, 1) var ui_default := 80
@export_range(0, 100, 1) var sfx_default := 80
@export_range(0, 100, 1) var music_default := 50  # the placeholder drones sit under the rest
@export_range(1.0, 4.0, 0.1) var volume_curve := 2.0  # a slider's percent is raised to this before it becomes dB: 50% reads as half as loud, not a whisper away from full
@export_range(4, 32, 1) var voices := 12  # pooled players the cues share (Feedback)
@export_range(0.0, 0.2, 0.005) var jitter := 0.02  # +- pitch every sound varies by, so a repeat never sounds pasted

@export_group("Turn clock")
@export var amber_at := 7.0  # seconds left when the panels' borders warm to amber and the first tick sounds (the spec's 7 s)
@export var red_at := 3.0  # ...and turn red, with a tick and a heartbeat each second from here to the end
@export var amber := Color("#f0a830")
@export var red := Color("#e8305a")  # the clock's own red, not Ui.FOE: a warning, not an enemy
@export_range(0.0, 1.0, 0.05) var tint_rest := 0.55  # the tinted border's opacity between pulses: a subtle shift, not an alarm
@export_range(0.0, 1.0, 0.05) var tint_peak := 1.0  # ...and at a pulse's height
@export_range(0.05, 1.0, 0.05) var pulse_secs := 0.35  # how long a pulse takes to fade after each second
@export_range(1, 16, 1) var pulse_steps := 6  # shades a pulse fades through: each one restyles every panel, so a few, not one a frame
@export_range(0, 3, 1) var label_grow := 1  # design px the clock's numbers grow by on a pulse (steady under Reduce motion): the warning without colour
@export_range(0, 3, 1) var contrast_border := 1  # px High contrast adds to a tinted border

@export_group("Cast fill cues")
@export var fill_cues := {&"ready": &"lock_ready", &"committed": &"confirm", &"held": &"held", &"cancelled": &"cancel", &"invalid": &"invalid", &"half_baked": &"half_baked", &"fizzled": &"fizzled"}  # HUD.fill_event kind -> the cue it fires (FillCues); progress is lock_fill's, gated below. The cues' pitch, volume and buzz are in Cues/<name>.tres
@export_range(0.0, 0.5, 0.01) var lock_fill_after := 0.08  # seconds into a fill before its rising tone starts: a quick pass stays silent
@export_range(0.02, 0.5, 0.01) var lock_fill_every := 0.1  # seconds between the tone's re-fires (the fill ticks each frame; the tone doesn't)

@export_group("Music")
@export var layers: Array[AudioStream] = []  # synced loops of one length, the calmest first (MusicLayers)
@export var layer_in := PackedFloat32Array([0.0, 0.35, 0.7])  # tension (0..1) at which each layer starts to come in; 0 or less: always in
@export_range(0.05, 1.0, 0.05) var layer_ramp := 0.25  # tension a layer takes to come all the way in
@export_range(0.1, 10.0, 0.1) var music_fade := 1.5  # how fast a layer's gain moves to where tension puts it, per second (a crossfade, not a cut)
@export_range(1.0, 60.0, 1.0) var tension_span := 15.0  # seconds left on the clock at which tension starts to rise from 0; 1 at none left

static var _current: FeedbackTuning


static func current() -> FeedbackTuning:
	if _current == null:
		_current = load("res://Tuning/feedback.tres")
	return _current
