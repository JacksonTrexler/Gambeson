class_name BioforgeMoves
extends RefCounted

# Bioforge's move tools (docs/folk/moves.md), on its Animate tab: make a move every style plays, and the keys the moves use that the joint
# fields don't show (the head's roll, facing and veil, its offset, the whole drawing mirrored or turned), the frame's stage (its timing),
# a fast key's smear, the hands' grip on what they hold, and copying a frame. Every control says a BioOps line (move, stage, smear, grip,
# mirror, copy, angle), so a recipe replays what a person did here and the other way round.

const FIELDS := ["roll", "facing", "veil", "squint", "head_x", "head_y", "spin"]

var bio: Node
var stage_pick: OptionButton
var smear_pick: OptionButton
var smear_deg: SpinBox
var checks := {}  # grip flag or "mirror" -> CheckBox
var spins := {}  # FIELDS -> SpinBox


func _init(b: Node, left: Control, right: Control) -> void:
	bio = b
	var head := Label.new()
	head.text = "Moves"
	head.theme_type_variation = &"Muted"
	left.add_child(head)
	var row := HBoxContainer.new()
	left.add_child(row)
	var name_box := LineEdit.new()
	name_box.name = "MoveName"
	name_box.placeholder_text = "move name"
	name_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_box)
	var count := SpinBox.new()
	count.name = "MoveFrames"
	count.min_value = 1
	count.max_value = 32
	count.value = 8
	row.add_child(count)
	var make := Button.new()
	make.name = "NewMove"
	make.text = "New move"
	make.theme_type_variation = &"SmallButton"
	make.tooltip_text = "a move every style plays, of n stand frames (saved into the rig's moves)"
	make.pressed.connect(func() -> void:
		var n := name_box.text.strip_edges().to_snake_case()
		if n != "":
			bio.say("move %s %d" % [n, int(count.value)]))
	left.add_child(make)
	var sl := Label.new()
	sl.text = "move key"
	sl.theme_type_variation = &"Small"
	right.add_child(sl)
	stage_pick = OptionButton.new()
	stage_pick.name = "Stage"
	stage_pick.tooltip_text = "the frame's stage: its timing (slow in, quick or fast, slow out)"
	for w: String in BioOps.stage_words():
		stage_pick.add_item(w)
	stage_pick.item_selected.connect(func(i: int) -> void: bio.say("stage " + stage_pick.get_item_text(i)))
	right.add_child(stage_pick)
	var sm := HBoxContainer.new()
	right.add_child(sm)
	smear_pick = OptionButton.new()
	smear_pick.name = "SmearPart"
	smear_pick.clip_text = true
	smear_pick.custom_minimum_size = Vector2(48, 0)
	for p: String in BioOps.SMEAR_PARTS:
		smear_pick.add_item(p)
	sm.add_child(smear_pick)
	smear_deg = SpinBox.new()
	smear_deg.name = "SmearDegree"
	smear_deg.min_value = 0
	smear_deg.max_value = 3
	smear_deg.value = 2
	sm.add_child(smear_deg)
	var sb := Button.new()
	sb.name = "Smear"
	sb.text = "Smear"
	sb.theme_type_variation = &"SmallButton"
	sb.pressed.connect(func() -> void: bio.say("smear %s %d" % [smear_pick.get_item_text(smear_pick.selected), int(smear_deg.value)]))
	sm.add_child(sb)
	var flags := HFlowContainer.new()
	right.add_child(flags)
	for f: String in BioOps.FLAGS + ["mirror"]:
		var cb := CheckBox.new()
		cb.name = "Grip_" + f if f != "mirror" else "Mirror"
		cb.text = f.replace("_", " ")
		cb.theme_type_variation = &"Small"
		var fl := f
		cb.toggled.connect(func(on: bool) -> void:
			bio.say(("mirror %s" if fl == "mirror" else "grip " + fl + " %s") % ("on" if on else "off")))
		flags.add_child(cb)
		checks[f] = cb
	for j: String in FIELDS:
		var line := HBoxContainer.new()
		right.add_child(line)
		var l := Label.new()
		l.text = j.replace("_", " ")
		l.custom_minimum_size = Vector2(56, 0)
		l.theme_type_variation = &"Small"
		line.add_child(l)
		var r: Array = BioOps.WHOLE[j]
		var s := SpinBox.new()
		s.name = j
		s.min_value = r[0]
		s.max_value = r[1]
		s.step = 1
		var jj := j
		s.value_changed.connect(func(x: float) -> void:
			if int(x) != int(bio.doc.joint(bio.doc.frame_k, jj)):
				bio.say("angle %s %d" % [jj, int(x)]))
		line.add_child(s)
		spins[j] = s
	var cp := HBoxContainer.new()
	right.add_child(cp)
	var from := SpinBox.new()
	from.name = "CopyFrom"
	from.min_value = 1
	from.max_value = 32
	cp.add_child(from)
	var cb2 := Button.new()
	cb2.name = "Copy"
	cb2.text = "Copy frame"
	cb2.theme_type_variation = &"SmallButton"
	cb2.pressed.connect(func() -> void: bio.say("copy %d" % int(from.value)))
	cp.add_child(cb2)


# The controls as the frame shown has it.
func refresh() -> void:
	var d: BioDoc = bio.doc
	if d.poses.is_empty():
		return
	var k := d.frame_k
	var st := String(d.joint(k, "stage") if d.joint(k, "stage") != null else "")
	var at := BioOps.stage_words().find(st if st != "" else "none")
	if at >= 0:
		stage_pick.select(at)
	for f: String in checks:
		var key := "weapon_over" if f == "over" else f
		(checks[f] as CheckBox).set_pressed_no_signal(bool(d.joint(k, key)))
	for j: String in spins:
		var v: Variant = d.joint(k, j)
		(spins[j] as SpinBox).set_value_no_signal(float(v) if v != null else 0.0)
