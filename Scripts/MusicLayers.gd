class_name MusicLayers
extends Node

# The music as synced layers (FeedbackTuning.layers: loops of one length, the calmest first) in one AudioStreamSynchronized on the
# Music bus, each layer's volume following Feedback's &"tension" param (gain()), crossfaded at music_fade a second. It plays while the
# &"battle" param is on (the battle HUD's clock sets it, ClockFeedback) and stops when it goes off.

var player := AudioStreamPlayer.new()
var _sync: AudioStreamSynchronized
var _gains := PackedFloat32Array()


func _ready() -> void:
	var t := FeedbackTuning.current()
	player.name = "Layers"
	player.bus = &"Music"
	add_child(player)
	if t.layers.is_empty():
		return
	_sync = AudioStreamSynchronized.new()
	_sync.stream_count = t.layers.size()
	for i in t.layers.size():
		_sync.set_sync_stream(i, t.layers[i])
		_gains.append(gain(i, 0.0, t))
		_sync.set_sync_stream_volume(i, _db(_gains[i]))
	player.stream = _sync


# How loud layer i stands at tension (0..1): 0 to 1 as tension crosses its layer_in over layer_ramp; a layer_in of 0 or less: always 1.
static func gain(i: int, tension: float, t := FeedbackTuning.current()) -> float:
	var at := t.layer_in[i] if i < t.layer_in.size() else 1.0
	if at <= 0.0:
		return 1.0
	return clampf((tension - at) / t.layer_ramp, 0.0, 1.0)


func _process(delta: float) -> void:
	if _sync == null:
		return
	var on := Feedback.param(&"battle") > 0.5
	if on != player.playing:
		if on:
			player.play()
		else:
			player.stop()
	if not on:
		return
	var t := FeedbackTuning.current()
	var tension := Feedback.param(&"tension")
	for i in _gains.size():
		_gains[i] = move_toward(_gains[i], gain(i, tension, t), t.music_fade * delta)
		_sync.set_sync_stream_volume(i, _db(_gains[i]))


static func _db(g: float) -> float:
	return -60.0 if g <= 0.001 else linear_to_db(g)
