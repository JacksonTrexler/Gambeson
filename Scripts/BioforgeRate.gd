class_name BioforgeRate
extends RefCounted

# Bioforge's draw rate (docs/folk/runtime.md, "Draw rate"; Jackson, 2026-12-27: "configurable by animation via slider or write in within
# bioforge. / key poses should get frame priority"), on its Animate tab under Play: the animation's rate as Default (the rig's or the
# project's), Auto (from its keys) or a number (a slider, or typed), live in the preview, and Save rate writes it to the rig's draw_rate
# table (Assets/rigs/folk.d/80-rate.json, Bioforge.save_rig_edit). Play shows the live tree playing the animation as saved, at that rate,
# every key drawn at its own time (FolkTree.play).

const MODES := ["Default", "Auto", "Fixed"]
const RATE_OVERLAY := "res://Assets/rigs/folk.d/80-rate.json"
const SLIDER_MAX := 30.0


static func build(bio: Node, parent: Control) -> void:
	var l := Label.new()
	l.text = "Draw rate"
	l.theme_type_variation = &"Muted"
	l.tooltip_text = "drawings a second the live tree makes for this animation; a key is always drawn at its own time"
	parent.add_child(l)
	var mode := OptionButton.new()
	mode.name = "RateMode"
	for m: String in MODES:
		mode.add_item(m)
	mode.tooltip_text = "Default: the rig's or the project's (gambeson/folk/draw_rate); Auto: from how far the joints move between keys; Fixed: the number below"
	parent.add_child(mode)
	var line := HBoxContainer.new()
	parent.add_child(line)
	var slider := HSlider.new()
	slider.name = "RateSlider"
	slider.min_value = 0
	slider.max_value = SLIDER_MAX
	slider.step = 1
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.tooltip_text = "drawings a second (0: keys only)"
	line.add_child(slider)
	var spin := SpinBox.new()
	spin.name = "RateValue"
	spin.min_value = 0
	spin.max_value = FolkRate.MOST
	spin.step = 1
	spin.custom_minimum_size = Vector2(52, 0)
	spin.tooltip_text = "type a rate: drawings a second (0: keys only)"
	line.add_child(spin)
	var shown := Label.new()
	shown.name = "RateShown"
	shown.theme_type_variation = &"Small"
	shown.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(shown)
	var save := Button.new()
	save.name = "SaveRate"
	save.text = "Save rate"
	save.theme_type_variation = &"SmallButton"
	parent.add_child(save)
	bio.set_meta(&"rate_ui", {"mode": mode, "slider": slider, "spin": spin, "shown": shown})
	mode.item_selected.connect(func(i: int) -> void: set_rate(bio, null if i == 0 else ("auto" if i == 1 else float(spin.value))))
	slider.value_changed.connect(func(v: float) -> void:
		if float(bio.rate_value) != v or bio.rate_mode != "fixed":
			set_rate(bio, v))
	spin.value_changed.connect(func(v: float) -> void:
		if float(bio.rate_value) != v or bio.rate_mode != "fixed":
			set_rate(bio, v))
	save.pressed.connect(func() -> void: save_rate(bio))
	build_tempo(bio, parent)


# The tempo (docs/folk/runtime.md "Tempo"; Jackson, 2026-12-28: "in general, lower fps somewhat without dropping frames per animation"):
# Default (the rig's or the project's gambeson/folk/tempo) or Fixed (a slider, or typed), live in the preview; Save tempo writes the
# rig's tempo.anims entry into 80-rate.json beside the rate.
const TEMPO_MODES := ["Default", "Fixed"]
const TEMPO_SLIDER := Vector2(0.25, 2.0)


static func build_tempo(bio: Node, parent: Control) -> void:
	var l := Label.new()
	l.text = "Tempo"
	l.theme_type_variation = &"Muted"
	l.tooltip_text = "how fast the keys come: 1 as written, below 1 slower (each drawing held longer); no key or drawing is dropped"
	parent.add_child(l)
	var mode := OptionButton.new()
	mode.name = "TempoMode"
	for m: String in TEMPO_MODES:
		mode.add_item(m)
	mode.tooltip_text = "Default: the rig's or the project's (gambeson/folk/tempo); Fixed: the number below"
	parent.add_child(mode)
	var line := HBoxContainer.new()
	parent.add_child(line)
	var slider := HSlider.new()
	slider.name = "TempoSlider"
	slider.min_value = TEMPO_SLIDER.x
	slider.max_value = TEMPO_SLIDER.y
	slider.step = 0.05
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.tooltip_text = "the tempo (1 as written)"
	line.add_child(slider)
	var spin := SpinBox.new()
	spin.name = "TempoValue"
	spin.min_value = FolkRate.TEMPO_MIN
	spin.max_value = FolkRate.TEMPO_MAX
	spin.step = 0.05
	spin.custom_minimum_size = Vector2(52, 0)
	spin.tooltip_text = "type a tempo (1 as written, 0.75 three quarters as fast)"
	line.add_child(spin)
	var shown := Label.new()
	shown.name = "TempoShown"
	shown.theme_type_variation = &"Small"
	shown.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(shown)
	var save := Button.new()
	save.name = "SaveTempo"
	save.text = "Save tempo"
	save.theme_type_variation = &"SmallButton"
	parent.add_child(save)
	bio.set_meta(&"tempo_ui", {"mode": mode, "slider": slider, "spin": spin, "shown": shown})
	mode.item_selected.connect(func(i: int) -> void: set_tempo(bio, null if i == 0 else float(spin.value)))
	slider.value_changed.connect(func(v: float) -> void:
		if not is_equal_approx(float(bio.tempo_value), v) or bio.tempo_mode != "fixed":
			set_tempo(bio, v))
	spin.value_changed.connect(func(v: float) -> void:
		if not is_equal_approx(float(bio.tempo_value), v) or bio.tempo_mode != "fixed":
			set_tempo(bio, v))
	save.pressed.connect(func() -> void: save_tempo(bio))


# The tempo as set here: null (Default) or a number.
static func tempo_spec(bio: Node) -> Variant:
	return float(bio.tempo_value) if String(bio.tempo_mode) == "fixed" else null


# The tempo the preview plays at, and in words where it comes from and what it makes of the animation.
static func tempo_resolved(bio: Node) -> Array:
	var f := fig_of(bio)
	if f.is_empty():
		return [FolkRate.project_tempo(), "no figure"]
	var K := FolkTreePose.table_keys(f, String(bio.anim))
	var t := float(K.get("tempo", FolkRate.project_tempo()))
	var secs := 0.0
	for d: Variant in FolkTreePose.key_durs(K):
		secs += float(d)
	var how := "%.2f s, keys %d a second" % [secs, roundi(float(K.get("fps", 8)))]
	return [t, ("Default: %.2f, %s" % [t, how]) if tempo_spec(bio) == null else ("%.2f, %s" % [t, how])]


static func set_tempo(bio: Node, v: Variant) -> void:
	if v == null:
		bio.tempo_mode = "default"
	else:
		bio.tempo_mode = "fixed"
		bio.tempo_value = clampf(float(v), FolkRate.TEMPO_MIN, FolkRate.TEMPO_MAX)
	sync(bio)
	if bio.playing:
		play(bio, true)


static func sync_tempo(bio: Node) -> void:
	if not bio.has_meta(&"tempo_ui"):
		return
	var ui: Dictionary = bio.get_meta(&"tempo_ui")
	(ui["mode"] as OptionButton).select(0 if bio.tempo_mode != "fixed" else 1)
	var r: Array = tempo_resolved(bio)
	var shown := float(bio.tempo_value) if bio.tempo_mode == "fixed" else float(r[0])
	(ui["slider"] as HSlider).set_value_no_signal(clampf(shown, TEMPO_SLIDER.x, TEMPO_SLIDER.y))
	(ui["spin"] as SpinBox).set_value_no_signal(shown)
	(ui["shown"] as Label).text = String(r[1])


# Save the tempo set for the animation (Default takes the entry away) into the rig's tempo table, beside its rate.
static func save_tempo(bio: Node) -> Dictionary:
	var edit := {"tempo": {"anims": {String(bio.anim): tempo_spec(bio)}}}
	if bio.travels or String(bio.rate_path) != RATE_OVERLAY:  # a test writes only to a file of its own
		write(String(bio.rate_path), String(bio.anim), tempo_spec(bio), "tempo")
	bio.status.text = "Saved the tempo of %s: %s." % [bio.anim, String((tempo_resolved(bio))[1])]
	sync(bio)
	return edit


# The look the preview plays: the body's figure in Bioforge's style and weapon set.
static func fig_of(bio: Node) -> Dictionary:
	var f: Dictionary = (bio.body._fig() as Dictionary).duplicate()
	if f.is_empty():
		return f
	f["style"] = bio.style
	if String(bio.wset) != "":
		f["weapon_set"] = bio.wset
	if String(bio.tempo_mode) == "fixed":  # the tempo set here, as the figure's own for this animation (FolkRate.tempo_of)
		f["tempo"] = {String(bio.anim): float(bio.tempo_value)}
	return f


# The rate as set here: null (Default), "auto" or a number.
static func spec(bio: Node) -> Variant:
	match String(bio.rate_mode):
		"auto":
			return "auto"
		"fixed":
			return float(bio.rate_value)
	return null


# The rate the preview plays at (drawings a second), and in words where it comes from.
static func resolved(bio: Node) -> Array:
	var f := fig_of(bio)
	if f.is_empty():
		return [FolkRate.DEFAULT, "no figure"]
	var K := FolkTreePose.table_keys(f, String(bio.anim))
	var s: Variant = spec(bio)
	var kr := float(K.get("fps", 8))
	var keys := "keys %d a second" % roundi(kr)
	if s == null:
		var w: Variant = FolkRate.spec(f, String(bio.anim), K)
		var r := FolkRate.rate_of(f, String(bio.anim), K)
		return [r, "Default: %s%d a second, %s" % ["auto, " if w is String else "", roundi(r), keys]]
	if s is String:
		var r := FolkRate.auto(f, K)
		var b := FolkRate.bounds()
		return [r, "Auto: %d a second (from the keys, %d..%d), %s" % [roundi(r), roundi(b.x), roundi(b.y), keys]]
	return [float(s), ("%d a second, %s" % [roundi(float(s)), keys]) if float(s) > 0.0 else "keys only, " + keys]


# Set the rate (null Default, "auto", a number) and show it: the controls, the words, the preview playing at it.
static func set_rate(bio: Node, v: Variant) -> void:
	if v == null:
		bio.rate_mode = "default"
	elif v is String:
		bio.rate_mode = "auto"
	else:
		bio.rate_mode = "fixed"
		bio.rate_value = clampf(float(v), 0.0, FolkRate.MOST)
	sync(bio)
	if bio.playing:
		play(bio, true)


# The controls from the rate set (and the words).
static func sync(bio: Node) -> void:
	if not bio.has_meta(&"rate_ui"):
		return
	var ui: Dictionary = bio.get_meta(&"rate_ui")
	(ui["mode"] as OptionButton).select(["default", "auto", "fixed"].find(String(bio.rate_mode)))
	var r: Array = resolved(bio)
	var shown := float(bio.rate_value) if bio.rate_mode == "fixed" else float(r[0])
	(ui["slider"] as HSlider).set_value_no_signal(minf(shown, SLIDER_MAX))
	(ui["spin"] as SpinBox).set_value_no_signal(shown)
	(ui["slider"] as HSlider).editable = true
	(ui["shown"] as Label).text = String(r[1])
	sync_tempo(bio)


# The rate saved for the animation now chosen (the rig's draw_rate.anims entry): Default when there is none.
static func load_saved(bio: Node) -> void:
	var anims: Variant = FolkRate.table().get("anims", {})
	var v: Variant = FolkRate._norm((anims as Dictionary).get(String(bio.anim))) if anims is Dictionary else null
	if v == null:
		bio.rate_mode = "default"
	elif v is String:
		bio.rate_mode = "auto"
	else:
		bio.rate_mode = "fixed"
		bio.rate_value = float(v)
	var ta: Variant = FolkRate.tempo_table().get("anims", {})
	var tv: Variant = FolkRate._tnorm((ta as Dictionary).get(String(bio.anim))) if ta is Dictionary else null
	bio.tempo_mode = "default" if tv == null else "fixed"
	if tv != null:
		bio.tempo_value = float(tv)
	sync(bio)
	if bio.playing:
		play(bio, true)


# Save the rate set for the animation (Default takes the entry away), as Bioforge saves its other animation edits (an overlay of the rig).
static func save_rate(bio: Node) -> Dictionary:
	var edit := {"draw_rate": {"anims": {String(bio.anim): spec(bio)}}}
	if bio.travels or String(bio.rate_path) != RATE_OVERLAY:  # a test writes only to a file of its own
		write(String(bio.rate_path), String(bio.anim), spec(bio))
	bio.status.text = "Saved the draw rate of %s: %s." % [bio.anim, String((resolved(bio))[1])]
	sync(bio)
	return edit


# Play on (the live tree in the stage, the animation as saved at the rate set, every key at its own time) or off (the editable body).
static func play(bio: Node, on: bool) -> void:
	var t: FolkTree = bio.preview
	if not on:
		if t:
			t.queue_free()
			bio.preview = null
		bio.body.visible = true
		bio.overlay.visible = true
		return
	var f := fig_of(bio)
	if f.is_empty() or not UvFolk.is_folk(f):
		return
	if not t:
		t = FolkTree.new()
		t.name = "Preview"
		t.repeat = true
		bio.stage.add_child(t)
		bio.preview = t
	if t.fig != f:
		t.build(f)
	var z := float(Bioforge.ZOOM)
	t.scale = Vector2(z, z)
	var cell := float(UvFolk.R()["cell"])
	t.position = (bio.stage.size / 2.0 - Vector2(cell, cell) * z / 2.0).floor()
	t.play(String(bio.anim), float(resolved(bio)[0]))
	bio.body.visible = false
	bio.overlay.visible = false


# Write an animation's rate (or, table "tempo", its tempo) into the overlay at path: a number or "auto", or null to take the entry away (back to Default). Then the rig is
# read again (Bioforge.forget_rig).
static func write(path: String, an: String, v: Variant, table := "draw_rate") -> void:
	if v != null:
		Bioforge.save_rig_edit({table: {"anims": {an: v}}}, path)
		return
	var o := UvFigure.json(path)
	var dr: Variant = o.get(table, {})
	if dr is Dictionary and (dr as Dictionary).get("anims") is Dictionary:
		((dr as Dictionary)["anims"] as Dictionary).erase(an)
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(Bioforge._whole(o), " ", false) + "\n")
		f.close()
	Bioforge.forget_rig()
