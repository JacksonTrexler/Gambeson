class_name CueHaptic
extends CueComponent

# A Cue's buzz on a phone (Input.vibrate_handheld; nothing elsewhere), behind the Haptics setting by default.

@export_range(1, 200, 1) var ms := 20


func _init() -> void:
	pref = "haptics"


func play(hub: Feedback, _ctx: Dictionary, _now: float) -> void:
	if hub:
		Input.vibrate_handheld(ms)
