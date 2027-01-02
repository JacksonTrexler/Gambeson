class_name FolkBuildUi
extends RefCounted

# Controls for a folk figure's species and build (docs/folk/body.md), shared by the Tavern (compact: species, arms, legs) and Bioforge
# (every build key). They read and write the species and build of the UvDoll doll_of returns (the current one); on_change runs after
# each change. Given say (Bioforge: its verbs), a control says its line instead ("species dwarf", "body arm_w 1"): the line's verb sets it.

const KEYS := [["arm_w", "Arms", -1, 2, 1.0], ["leg_w", "Legs", -1, 2, 1.0], ["torso_w", "Torso", -2, 2, 1.0],
		["arm_len", "Arm len", 0.6, 1.5, 0.05], ["leg_len", "Leg len", 0.6, 1.5, 0.05], ["torso_len", "Torso len", 0.6, 1.5, 0.05], ["broad", "Shoulders round", -1, 2, 1.0], ["hand", "Hands", -1, 2, 1.0], ["foot", "Feet", -1, 2, 1.0], ["posture", "Posture", -1, 3, 1.0], ["knee", "Knees", 0, 3, 1.0]]


# A species picker: "(its own)" and each folk.json species. Picking one also takes its body.
static func species_picker(doll_of: Callable, on_change: Callable, say := Callable()) -> OptionButton:
	var o := OptionButton.new()
	o.name = "Species"
	o.clip_text = true
	o.tooltip_text = "Who it is built as (its body and how it carries it), apart from how it moves"
	o.add_item("(its own)")
	o.set_item_metadata(0, "")
	for n in FolkBuild.species_names():
		var title := String((FolkBuild.R()["species"][n] as Dictionary).get("title", n))
		o.add_item(title.trim_suffix(" ??").capitalize() + (" ??" if title.ends_with(" ??") else ""))  # an AI-made name keeps its ?? until reviewed
		o.set_item_metadata(o.item_count - 1, n)
	o.item_selected.connect(func(i: int) -> void:
		if say.is_valid():
			say.call("species " + (String(o.get_item_metadata(i)) if String(o.get_item_metadata(i)) != "" else "own"))
			return
		var doll: UvDoll = doll_of.call()
		if not doll:
			return
		var n := String(o.get_item_metadata(i))
		doll.species = StringName(n)
		if n != "":
			doll.body = StringName(String(FolkBuild.R()["species"][n].get("body", doll.body)))
		on_change.call())
	sync_species(o, doll_of.call())
	return o


static func sync_species(o: OptionButton, doll: UvDoll) -> void:
	if not doll:
		return
	var cur := String(doll.species) if doll.species != &"" else String(doll.spec().get("species", "")) if doll.figure != "" else ""
	for i in o.item_count:
		if String(o.get_item_metadata(i)) == cur:
			o.select(i)


# The ears (docs/folk/facing.md): a type (its kin's, or round, small, large, pointy, long, none) and, for pointed ones, a length, setting
# the doll's ears. [row, type picker, length box].
static func ears_picker(doll_of: Callable, on_change: Callable) -> Array:
	var row := HBoxContainer.new()
	row.name = "EarsRow"
	var l := Label.new()
	l.text = "Ears"
	l.theme_type_variation = &"Muted"
	row.add_child(l)
	var o := OptionButton.new()
	o.name = "Ears"
	o.tooltip_text = "Its ears: its kin's, or a type (pointy for elves, long for fairies)"
	o.add_item("(its kin's)")
	o.set_item_metadata(0, "")
	for t: String in FolkFacing.ear_types():
		o.add_item(t.capitalize())
		o.set_item_metadata(o.item_count - 1, t)
	row.add_child(o)
	var n := SpinBox.new()
	n.name = "EarLength"
	n.min_value = 0
	n.max_value = int((FolkFacing.conf().get("ears", {}) as Dictionary).get("max_length", 5))
	n.step = 1
	n.tooltip_text = "How long a pointy or long ear's tip runs"
	row.add_child(n)
	var apply := func() -> void:
		var doll: UvDoll = doll_of.call()
		if not doll:
			return
		var t := String(o.get_item_metadata(o.selected)) if o.selected >= 0 else ""
		doll.ears = {} if t == "" else {"type": t, "length": int(n.value)}
		on_change.call()
	o.item_selected.connect(func(i: int) -> void:
		var t := String(o.get_item_metadata(i))
		if t != "":
			var T: Dictionary = ((FolkFacing.conf().get("ears", {}) as Dictionary).get("types", {}) as Dictionary).get(t, {})
			n.set_value_no_signal(int(T.get("length", 0)))
		apply.call())
	n.value_changed.connect(func(_v: float) -> void: apply.call())
	sync_ears(o, n, doll_of.call())
	return [row, o, n]


static func sync_ears(o: OptionButton, n: SpinBox, doll: UvDoll) -> void:
	if not doll:
		return
	var fig := doll.spec() if doll.figure != "" else {}
	if doll.species != &"":
		fig["species"] = String(doll.species)
	if not doll.ears.is_empty():
		fig["ears"] = doll.ears
	var e := FolkFacing.ears_of(fig)
	var cur := String(doll.ears.get("type", "")) if not doll.ears.is_empty() else ""
	for i in o.item_count:
		if String(o.get_item_metadata(i)) == cur:
			o.select(i)
	n.set_value_no_signal(int(e[1]))


# Spin boxes for build keys (the first `count` of KEYS: the Tavern shows arms and legs), each setting the doll's build.
static func build_boxes(parent: Control, doll_of: Callable, on_change: Callable, count := 6, say := Callable()) -> Dictionary:
	var out := {}
	for i in mini(count, KEYS.size()):
		var spec: Array = KEYS[i]
		var key: String = spec[0]
		var l := Label.new()
		l.text = spec[1]
		l.theme_type_variation = &"Small"
		parent.add_child(l)
		var sb := SpinBox.new()
		sb.name = key
		sb.min_value = spec[2]
		sb.max_value = spec[3]
		sb.step = spec[4]
		sb.custom_minimum_size = Vector2(44, 0)
		sb.tooltip_text = "how round its shoulders are (-1: its body's)" if key == "broad" else ("-1 a little back, 0 upright, 1 the usual 1 px hunch, 2 and 3 more (knees bend with it)" if key == "posture" else ("how bent its knees are: 0 straight, 1 to 3 more" if key == "knee" else ("pixels added to its width" if key.ends_with("_w") else ("pixels added to its length" if key in ["hand", "foot"] else "its bones' length times this"))))
		sb.value = float(FolkBuild.BUILD[key])
		sb.value_changed.connect(func(x: float) -> void:
			if say.is_valid():
				say.call("body %s %s" % [key, x])
				return
			var doll: UvDoll = doll_of.call()
			if not doll:
				return
			var b := doll.build.duplicate()
			var dflt: Variant = FolkBuild.BUILD[key]
			var v: Variant = int(x) if dflt is int else snappedf(x, 0.05)
			if is_equal_approx(float(v), float(dflt)):
				b.erase(key)
			else:
				b[key] = v
			doll.build = b
			on_change.call())
		parent.add_child(sb)
		out[key] = sb
	sync_boxes(out, doll_of.call())
	return out


static func sync_boxes(boxes: Dictionary, doll: UvDoll) -> void:
	if not doll:
		return
	for k: String in boxes:
		(boxes[k] as SpinBox).set_value_no_signal(float(doll.build.get(k, FolkBuild.BUILD[k])))
