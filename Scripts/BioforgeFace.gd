class_name BioforgeFace
extends RefCounted

# Bioforge's face tools (docs/folk/face.md), on its Animate tab: pickers for the frame's eyes (open, half, closed, wide, squint, droopy),
# mouth and nose (saved with the frame), and the emotes (folk.json emotes) to play over the pose at a strength, as a unit plays them.

const EYES := ["open", "half", "closed", "wide", "squint", "droopy"]
static var MOUTHS: Array = ["own"] + FolkTables.strings("face.mouths")  # "own": the head's own; the rest are Assets/rigs/tables/folk.json (the FolkBody enums repeat them: folk.py check)
static var NOSES: Array = FolkTables.strings("face.noses")


static func build(bio: Node, left: Control, right: Control) -> void:
	var fl := Label.new()
	fl.text = "face"
	fl.theme_type_variation = &"Small"
	right.add_child(fl)
	for row: Array in [["Eyes", EYES, "eyes"], ["Mouth", MOUTHS, "mouth"], ["Nose", NOSES, "nose"]]:
		var o := OptionButton.new()
		o.name = row[0]
		o.clip_text = true
		for it: String in row[1]:
			o.add_item(it if it != "own" else "mouth: its own")
		var key: String = row[2]
		var items: Array = row[1]
		o.item_selected.connect(func(i: int) -> void: bio.say("%s %s" % [key, items[i]]))  # the eyes, mouth and nose verbs (BioOps)
		right.add_child(o)
	var el := Label.new()
	el.text = "Emotes"
	el.theme_type_variation = &"Muted"
	left.add_child(el)
	var strength := HSlider.new()
	strength.name = "Strength"
	strength.min_value = FolkFx.MIN_STRENGTH
	strength.max_value = FolkFx.MAX_STRENGTH
	strength.step = 0.05
	strength.value = 1.0
	strength.tooltip_text = "how strongly an emote plays: a trifle to a big deal (FolkReact)"
	left.add_child(strength)
	var row := HFlowContainer.new()
	row.name = "Emotes"
	left.add_child(row)
	for e: String in UvFolk.R().get("emotes", {}):
		var b := Button.new()
		b.name = e
		b.text = e.capitalize()
		b.theme_type_variation = &"SmallButton"
		b.pressed.connect(func() -> void: bio.say("emote %s %s" % [e, strength.value]))
		row.add_child(b)


# Plays emote (or effect) `name` over the pose at strength k: each step in turn at its pace, then the pose as it was. A looping one
# plays round twice.
static func play(bio: Node, name: String, k: float) -> Array:
	var e := UvFolk.effect(name)
	var steps := FolkFx.scaled(e.get("steps", []), k)
	if e.get("loop", false):
		steps = steps + steps
	var gap := 1.0 / (float(e.get("fps", 12)) * FolkRate.tempo_of(BioforgeRate.fig_of(bio), name))  # (the tempo, as FolkFx)
	var body: FolkBody = bio.body
	var was: Variant = bio.get_meta(&"emote") if bio.has_meta(&"emote") else null
	if was is Tween and (was as Tween).is_valid():
		(was as Tween).kill()
	body.fx = steps[0] if not steps.is_empty() else {}
	body._dirty()
	if not bio.is_inside_tree():
		return steps
	var tw: Tween = bio.create_tween()  # bound to Bioforge: gone with it
	bio.set_meta(&"emote", tw)
	for i in range(1, steps.size() + 1):
		var change: Dictionary = steps[i] if i < steps.size() else {}
		tw.tween_interval(gap)
		tw.tween_callback(func() -> void:
			body.fx = change
			body._dirty())
	return steps


# The pickers follow the frame shown.
static func sync(bio: Node) -> void:
	var right: Node = bio.find_child("Eyes", true, false)
	if right is OptionButton:
		(right as OptionButton).select(maxi(0, EYES.find(bio.body.eyes)))
	var m: Node = bio.find_child("Mouth", true, false)
	if m is OptionButton:
		(m as OptionButton).select(maxi(0, MOUTHS.find(bio.body.mouth)))
	var n: Node = bio.find_child("Nose", true, false)
	if n is OptionButton:
		(n as OptionButton).select(maxi(0, NOSES.find(bio.body.nose)))
