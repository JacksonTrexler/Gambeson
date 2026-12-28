class_name BioforgeBody
extends RefCounted

# Bioforge's body panel (docs/folk/body.md): the figure's species and build (left), and per frame its idiom tags and the motion data
# they give (right), with "Build from idioms": a new animation from the frame showing and a list of idioms (crouch, jump, land, recover),
# shown frame by frame, saved into folk.json as an animation of the style.

var b: Bioforge
var species_pick: OptionButton
var ears_pick: OptionButton
var face_kit: Array = []  # the face's pickers (FolkFaceUi.picker: [box, panel, sync])
var ear_len: SpinBox
var boxes := {}
var tag_label: Label
var motion_label: Label
var tag_pick: OptionButton
var steps_edit: LineEdit
var name_edit: LineEdit


func _init(owner: Bioforge, left: Control, right: Control) -> void:
	b = owner
	var hl := Label.new()
	hl.text = "Body"
	hl.theme_type_variation = &"Muted"
	left.add_child(hl)
	var doll_of := func() -> UvDoll: return b.body.doll
	species_pick = FolkBuildUi.species_picker(doll_of, refresh)
	left.add_child(species_pick)
	var er := FolkBuildUi.ears_picker(doll_of, refresh)  # the ears (docs/folk/facing.md)
	left.add_child(er[0])
	ears_pick = er[1]
	ear_len = er[2]
	face_kit = FolkFaceUi.picker(doll_of, refresh)  # the face kit (docs/folk/face.md)
	left.add_child(face_kit[0])
	var grid := GridContainer.new()
	grid.name = "Build"
	grid.columns = 2
	left.add_child(grid)
	boxes = FolkBuildUi.build_boxes(grid, doll_of, refresh, 11)
	var tl := Label.new()
	tl.text = "Tags (idioms)"
	tl.theme_type_variation = &"Muted"
	right.add_child(tl)
	tag_label = Label.new()
	tag_label.name = "FrameTags"
	tag_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tag_label.theme_type_variation = &"Small"
	right.add_child(tag_label)
	tag_pick = OptionButton.new()
	tag_pick.name = "AddTag"
	tag_pick.add_item("+ tag")
	for n in FolkIdiom.names():
		tag_pick.add_item(n.replace("_", " "))
		tag_pick.set_item_metadata(tag_pick.item_count - 1, n)
		tag_pick.set_item_tooltip(tag_pick.item_count - 1, String(FolkIdiom.idioms()[n].get("title", n)))
	tag_pick.item_selected.connect(func(i: int) -> void:
		if i > 0:
			add_tag(String(tag_pick.get_item_metadata(i)))
		tag_pick.select(0))
	right.add_child(tag_pick)
	var row := HBoxContainer.new()
	right.add_child(row)
	for pair: Array in [["Clear", func() -> void: set_tags([])], ["Default", func() -> void: set_tags(null)]]:
		var btn := Button.new()
		btn.text = pair[0]
		btn.theme_type_variation = &"SmallButton"
		btn.pressed.connect(pair[1])
		row.add_child(btn)
	motion_label = Label.new()
	motion_label.name = "Motion"
	motion_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	motion_label.theme_type_variation = &"Small"
	right.add_child(motion_label)
	steps_edit = LineEdit.new()
	steps_edit.name = "Steps"
	steps_edit.placeholder_text = "crouch, jump, fall, land, recover:0.6"
	steps_edit.tooltip_text = "idioms, one per frame: name, name:strength, a+b (both in one frame), name~ (left and right swapped)"
	right.add_child(steps_edit)
	name_edit = LineEdit.new()
	name_edit.name = "NewName"
	name_edit.placeholder_text = "new animation name"
	right.add_child(name_edit)
	for pair: Array in [["Build from idioms", func() -> void: build_from(steps_edit.text, name_edit.text)], ["Save animation", save_anim]]:
		var btn := Button.new()
		btn.text = pair[0]
		btn.pressed.connect(pair[1])
		right.add_child(btn)


# The doll changed (species, build): the body redraws from it.
func refresh() -> void:
	b.body.doll = b.body.doll
	FolkBuildUi.sync_species(species_pick, b.body.doll)
	FolkBuildUi.sync_ears(ears_pick, ear_len, b.body.doll)
	(face_kit[2] as Callable).call()
	FolkBuildUi.sync_boxes(boxes, b.body.doll)
	b.overlay.queue_redraw()


# The frame's tags and motion, shown (Bioforge._sync_fields calls it).
func sync() -> void:
	if b.frame_k >= b.poses.size():
		return
	var p: Dictionary = b.poses[b.frame_k]
	var own := p.get("tags") != null
	var tags := FolkIdiom.tags_of(p, b.anim, b.frame_k)
	var words := tags.map(func(t: Variant) -> String:
		var ts := FolkIdiom.tag(t)
		return String(ts[0]) if float(ts[1]) == 1.0 else "%s %.2g" % [ts[0], ts[1]])
	tag_label.text = (", ".join(PackedStringArray(words)) if not words.is_empty() else "(none)") + ("" if own else " (frame_tags)")
	var m := FolkIdiom.motion_of(p, b.anim, b.frame_k)
	motion_label.text = "%s, speed %.1f, push %+.1f %+.1f%s" % [m["gravity"], float(m["velocity"]), float(m["inertia"][0]),
			float(m["inertia"][1]), (": " + ", ".join(PackedStringArray(m["flags"]))) if not (m["flags"] as Array).is_empty() else ""]


func add_tag(n: String) -> void:
	var p: Dictionary = b.poses[b.frame_k]
	var tags := FolkIdiom.tags_of(p, b.anim, b.frame_k).duplicate()
	if not tags.any(func(t: Variant) -> bool: return FolkIdiom.tag(t)[0] == n):
		tags.append(n)
	set_tags(tags)


# The frame's own tags (null: folk.json frame_tags again).
func set_tags(tags: Variant) -> void:
	if b.frame_k >= b.poses.size():
		return
	var p: Dictionary = b.poses[b.frame_k]
	if tags == null:
		p.erase("tags")
	else:
		p["tags"] = tags
	b.body.tags = tags
	b.body._dirty()
	sync()


# A new animation from the frame showing and idiom steps (comma separated), stepped through in the editor as any other.
func build_from(text: String, name: String) -> Array:
	var steps: Array = Array(text.split(",", false)).map(func(s: String) -> String: return s.strip_edges()).filter(func(s: String) -> bool: return s != "")
	if steps.is_empty() or b.poses.is_empty():
		b.status.text = "Name idioms to build from: " + ", ".join(FolkIdiom.names())
		return []
	var st := UvFolk.stand(b.style)
	var frames := FolkIdiom.build(b.poses[b.frame_k], steps, st).map(func(f: Dictionary) -> Dictionary: return UvFolk.full(b.style, f))
	b.anim = name.strip_edges() if name.strip_edges() != "" else "built"
	b.poses = frames
	b.body.anim = b.anim
	Bioforge._clear(b.frame_row)
	for i in frames.size():
		var btn := Button.new()
		btn.text = str(i + 1)
		btn.toggle_mode = true
		btn.theme_type_variation = &"SmallButton"
		btn.pressed.connect(b.show_frame.bind(i))
		b.frame_row.add_child(btn)
	b.show_frame(0)
	b.status.text = "Built %s: %d frames from idioms (Save animation keeps it)" % [b.anim, frames.size()]
	return frames


# The frames being edited as an animation of the style, saved in the Bioforge overlay over folk.json (then python3 Util/folk.py bake: a new animation is in every strip).
func save_anim() -> void:
	var frs: Array = b.poses.map(func(p: Dictionary) -> Dictionary: return p.duplicate(true))
	if b.travels:
		Bioforge.save_rig_edit({"styles": {b.style: {"anims": {b.anim: {"fps": 12, "loop": false, "frames": frs}}}}}, b.overlay_path)
	b.status.text = "Saved %s (%d frames) into %s. Run python3 Util/folk.py bake." % [b.anim, frs.size(), b.style]
