extends Test

# Folk animation at run time (docs/sprite-components.md section 15): a FolkBody poses from its joints (AnimationPlayer keys them), weapon
# sets carry each weapon their way, modifiers change poses by who the unit is, heads tilt and eyes look 16 ways, and Bioforge drags joints,
# saves frames and paints armour.

const WANDERER := "res://Assets/uv/folk/figures/a-wanderer-ai.json"


func _doll() -> UvDoll:
	var d := UvDoll.new()
	d.figure = WANDERER
	return d


func test_body_poses_live() -> void:
	var b := FolkBody.new()
	b.doll = _doll()
	var a := b.image().get_data()
	b.arm_r_upper = 120.0
	ok(b.image().get_data() != a, "a joint moved redraws the body")
	b.arm_r_upper = 18.0
	ok(b.image().get_data() == a, "back again: the same frame, kept")
	var J := b.joints()
	ok(J.has("elbow_l") and J.has("knee_r") and J.has("neck"), "its joints have screen places (Bioforge's handles)")
	var fig := b._fig()
	var anim := FolkBody.to_animation(fig, "walk")
	ok(anim.get_track_count() == FolkBody.JOINTS.size() and is_equal_approx(anim.length, 8 / 16.0), "a style's walk as a Godot Animation: a track per joint")
	var back := FolkBody.from_animation(anim)
	var want := UvFolk.full("steady", UvFolk.anims("steady")["walk"]["frames"][2])
	ok(back.size() == 8 and is_equal_approx(float(back[2]["al"][0]), float(want["al"][0])) and is_equal_approx(float(back[2]["lr"][1]), float(want["lr"][1])), "and back: the same poses")
	b.free()


func test_tilt_and_gaze() -> void:
	var fig := UvFigure.json(WANDERER)
	var ctx := UvFolk.prepare(fig)
	var p := UvFolk.full("steady", {})
	var plain := UvFolk.frame(fig, ctx, p).get_data()
	var seen := {}
	for d in 16:
		var q := p.duplicate()
		q["tilt"] = d
		seen[UvFolk.frame(fig, ctx, q).get_data()] = true
	# a tilt nudges the whole head 1 px (no squash, which broke heads apart): the 16 tilts fall on 8 nudges, none the plain head
	ok(seen.size() == 8 and not seen.has(plain), "16 head tilts give 8 whole-head nudges (%d)" % seen.size())
	seen.clear()
	for d in 16:
		var q := p.duplicate()
		q["gaze"] = d
		seen[UvFolk.frame(fig, ctx, q).get_data()] = true
	ok(seen.size() >= 14, "16 gazes, the eyes alone (%d distinct: bangs can hide an upward glance)" % seen.size())


func test_weapon_sets_and_modifiers() -> void:
	var fig := UvFigure.json(WANDERER)
	fig["weapon_set"] = "greatsword"
	var walk := UvFolk.pose_of(fig, {"a": "walk", "k": 0})
	ok(float(walk["w"]) > 110.0, "a greatsword rests on the shoulder on the walk (%s)" % walk["w"])
	var run := UvFolk.pose_of(fig, {"a": "run", "k": 0})
	ok(is_equal_approx(float(run["w"]), 90.0) and run.get("over", false), "and is held straight up, close, on the run")
	fig["weapon_set"] = "bow"
	var A := UvFolk.armed(UvFolk.anims("steady"), "bow")
	var stages: Array = (A["attack"]["frames"] as Array).map(func(f: Dictionary) -> String: return String(f.get("stage", "")))
	ok(stages == ["raise", "raised", "draw", "drawing", "apex", "initial release", "full release", "return"], "a bow's attack: raise, draw, apex, release, back (%s)" % [stages])
	fig["weapon_set"] = "staff"
	ok(not UvFolk.pose_of(fig, {"a": "run", "k": 1}).get("back", ["al"]).has("al"), "a staff in both hands on the run")
	fig.erase("weapon_set")
	var base := UvFolk.pose_of(fig, {"a": "attack", "k": 3})
	fig["modifiers"] = ["untrained"]
	var raw := UvFolk.pose_of(fig, {"a": "attack", "k": 3})
	ok(float(raw["ll"][1]) < float(base["ll"][1]) - 30 and PartData.v2(raw.get("gaze_add")) == Vector2i(0, 1), "untrained: the back leg comes up and the eyes drop a pixel")
	fig["modifiers"] = ["expert"]
	ok(absf(float(UvFolk.pose_of(fig, {"a": "attack", "k": 3})["lean"])) < absf(float(base["lean"])), "expert: less lean, no balance lost")
	fig["modifiers"] = ["dazed"]
	ok(float(UvFolk.pose_of(fig, {"a": "walk", "k": 0})["w"]) < -60, "dazed: the weapon held as low as it goes")
	var d := _doll()
	var m: Array[StringName] = [&"stealthy"]
	d.modifiers = m
	var tall := _doll().frames().get_frame_texture("idle", 0).get_image().get_used_rect()
	var low := d.frames().get_frame_texture("idle", 0).get_image().get_used_rect()
	ok(low.position.y > tall.position.y, "stealthy: it hangs low (%d below)" % (low.position.y - tall.position.y))
	ok(UvDoll.from_dict(d.to_dict()).modifiers == m, "its modifiers keep through a save")


func test_bioforge() -> void:
	var b: Bioforge = load(Bioforge.SCENE).instantiate()
	b.travels = false
	tree.root.add_child(b)
	b.anim = "walk"
	b.load_anim()
	ok(b.poses.size() == 8 and b.frame_row.get_child_count() == 8, "a walk: 8 frames to step")
	b.show_frame(2)
	var before := float(b.body.leg_l_shin)
	var J := b.body.joints()
	b.drag_to("ankle_l", J["knee_l"] + b.body.position + Vector2(20, 5))
	ok(not is_equal_approx(b.body.leg_l_shin, before) and float(b.poses[2]["ll"][1]) == b.body.leg_l_shin, "dragging the ankle turns the shin, kept in the frame")
	ok(b.stage_label.text.begins_with("passing: weight r"), "each frame says its stage, where the weight is and its high or low point (%s)" % b.stage_label.text)
	b.hair_pick.select(2)
	b.hair_pick.item_selected.emit(2)
	ok(b.poses[2].get("hair") is Array and String(b.poses[2]["hair"][0]) == "down", "the frame's hair jostle set from the panel")
	var base := FileAccess.get_file_as_string(Bioforge.RIG_PATH)
	b.overlay_path = "res://Assets/rigs/folk.d/zz-test-%d.json" % OS.get_process_id()
	b.travels = true
	b.save_frame()
	b.travels = false
	var text := FileAccess.get_file_as_string(b.overlay_path)
	var saved := UvFigure.json(b.overlay_path)
	var fr: Variant = saved.get("styles", {}).get("steady", {}).get("anims", {}).get("walk", {}).get("frames", [null, null, null])[2]
	ok(fr is Dictionary and fr.get("hair") is Array and String(fr["hair"][0]) == "down" and float(fr["ll"][1]) == b.body.leg_l_shin, "Save writes the frame into the overlay (%s)" % str(fr).left(120))
	ok(not saved.has("_about") and not saved.has("letters") and FileAccess.get_file_as_string(Bioforge.RIG_PATH) == base, "only the edit: folk.json and the other overlays untouched")
	ok(not RegEx.create_from_string("[0-9]\\.0[^0-9]").search(text), "whole numbers stay ints")
	ok(String(UvFolk.anims("steady")["walk"]["frames"][2].get("hair", [""])[0]) == "down", "and the rig reads it at once")
	var out := []
	var code := OS.execute("python3", ["-c", "import sys;sys.path.insert(0,sys.argv[1]);import folk;folk.strip_of('steady','medium');print(folk.R()['styles']['steady']['anims']['walk']['frames'][2]['hair'])", ProjectSettings.globalize_path("res://Util")], out, true)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(b.overlay_path))
	Bioforge.forget_rig()
	if code != -1 and code != 127:
		ok(code == 0 and "down" in "".join(out), "Util/folk.py bakes from it: %s" % "".join(out).right(300))
	ok(b.export_animation().ends_with("steady_walk.tres"), "Export names a Godot Animation")
	var was := b.body.image().get_data()
	b.paint_slot = "torso"
	b.paint_mat = "armor3"
	ok(b.paint(Vector2i(6, 3)), "a torso texel paints in the torso slot")
	for v in range(1, 8):
		for u in [7, 8, 10, 11]:
			b.paint(Vector2i(u, v))
	ok(not b.paint(Vector2i(5, 13)), "a thigh texel does not")
	ok(b.body.image().get_data() != was, "the painting shows on the body at once")
	ok(b.save_piece("probe").ends_with("probe-ai.png"), "Save piece names its file")
	b.travels = true
	var probe := Bioforge.PIECES + "probe-ai"
	b.save_piece("probe")
	b.travels = false
	var part_text := FileAccess.get_file_as_string(probe + ".tres")
	ok(part_text.contains('path="%s.png"' % probe) and part_text.contains('texture = ExtResource("2_tex")') and part_text.length() < 600, "Save piece links its PNG instead of embedding the image (%d bytes)" % part_text.length())
	ok(Image.load_from_file(ProjectSettings.globalize_path(probe + ".png")).get_used_rect().get_area() == b.paint_img.get_used_rect().get_area() and UvFigure.json(probe + ".json").get("slot") == "torso", "and writes the PNG and its sidecar")
	for ext: String in [".png", ".json", ".tres"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(probe + ext))
	# erase and undo; the keys and the pad paint with a cursor
	var n := b.paint_img.get_used_rect().get_area()
	b.begin_stroke()
	b.paint(Vector2i(6, 3), true)
	ok(b.paint_img.get_pixel(6, 3).a == 0, "a right-click (or the Erase toggle) clears a texel")
	ok(b.undo_paint() and b.paint_img.get_pixel(6, 3).a > 0 and b.paint_img.get_used_rect().get_area() == n, "Undo takes the stroke back, on the same image the body draws")
	b.paint_at = Vector2i(6, 3)
	var key := InputEventAction.new()
	key.action = &"ui_right"
	key.pressed = true
	b._paint_key(key)
	ok(b.paint_at == Vector2i(7, 3), "an arrow or the d-pad moves the cursor")
	key.action = &"ui_accept"
	b.paint_erase = true
	b._paint_key(key)
	ok(b.paint_img.get_pixel(7, 3).a == 0 and b.undo_paint(), "Enter or A paints (Erase on: clears), a stroke Undo takes back")
	b.free()


# Bioforge on verbs (BioOps, docs/plans/review-12.md): each control and its line make the same frames, overlay and pixels; Undo takes the
# line back and Redo gives it again; a drag is one event, said as its last angle; a recipe of the session replays to the same overlay; a
# word that names nothing changes nothing and offers the nearest.
func test_controls_and_lines_are_one() -> void:
	var said: Bioforge = load(Bioforge.SCENE).instantiate()
	var used: Bioforge = load(Bioforge.SCENE).instantiate()
	for b: Bioforge in [said, used]:
		b.travels = false
		tree.root.add_child(b)
		b.paint_slot = "torso"
		b.paint_mat = "armor3"
	var pick := func(o: OptionButton, v: String) -> void:
		for i in o.item_count:
			if str(o.get_item_metadata(i)) == v or o.get_item_text(i) == v:
				o.select(i)
				o.item_selected.emit(i)
				return
	var state := func(b: Bioforge) -> Array:
		return [b.doc.view, b.doc.edits(), b.doc.paint.get_data(), b.doc.modifiers, b.doc.material_tags, b.doc.wind, b.body.pose(), b.doc.species,
				b.doc.build, b.body._fig().get("species", ""), b.body._fig().get("build", {}), b.body.image().get_data()]
	var sp: String = FolkBuild.species_names()[1]
	var mod: String = UvFolk.R()["modifiers"].keys()[0]
	var rows := [
		["anim run", func(b: Bioforge) -> void: pick.call(b.anim_pick, "run")],
		["frame 3", func(b: Bioforge) -> void: (b.frame_row.get_child(2) as Button).pressed.emit()],
		["angle leg_l_shin 30", func(b: Bioforge) -> void: (b.fields["leg_l_shin"] as SpinBox).value = 30],
		["eyes wide", func(b: Bioforge) -> void: pick.call(b.find_child("Eyes", true, false), "wide")],
		["hair down", func(b: Bioforge) -> void: pick.call(b.hair_pick, "down")],
		["wind left", func(b: Bioforge) -> void: pick.call(b.wind_pick, "wind left")],
		["modifier %s on" % mod, func(b: Bioforge) -> void: (b.find_child(mod, true, false) as CheckBox).button_pressed = true],
		["material boots soaked on", func(b: Bioforge) -> void: (b.mat_row.get_node("soaked") as CheckBox).button_pressed = true],
		["tags land", func(b: Bioforge) -> void: b.body_ui.set_tags(["land"])],
		["paint torso armor3 base 6,3", func(b: Bioforge) -> void: b.paint(Vector2i(6, 3))],
		["erase torso 6,3", func(b: Bioforge) -> void: b.paint(Vector2i(6, 3), true)],
		["weapon none", func(b: Bioforge) -> void: pick.call(b.set_pick, "")],
		["species %s" % sp, func(b: Bioforge) -> void: pick.call(b.body_ui.species_pick, sp)],
		["body arm_w 1", func(b: Bioforge) -> void: (b.body_ui.boxes["arm_w"] as SpinBox).value = 1],
		["body leg_len 1.2", func(b: Bioforge) -> void: (b.body_ui.boxes["leg_len"] as SpinBox).value = 1.2],
		["style %s" % UvFolk.styles()[1], func(b: Bioforge) -> void: pick.call(b.style_pick, UvFolk.styles()[1])],
	]
	var bad := []
	for row: Array in rows:
		var before: Array = state.call(said)
		var n := said.ops.log.cursor
		var r := said.say(row[0])
		(row[1] as Callable).call(used)
		var same := ForgeLog.same(state.call(said), state.call(used))
		var changed := not ForgeLog.same(state.call(said), before)
		var one := said.ops.log.cursor == n + 1 and used.ops.log.cursor == said.ops.log.cursor
		said.undo()
		var back := ForgeLog.same(state.call(said), before)
		said.redo()
		var again := ForgeLog.same(state.call(said), state.call(used))
		if not (r.ok and same and (changed or row[0] == "weapon none") and one and back and again):
			bad.append("%s: ok %s, same %s, changed %s, one event %s, undo %s, redo %s" % [row[0], r.ok, same, changed, one, back, again])
	ok(bad.is_empty(), "each control says its line: the same frames, overlay and pixels, one undo step each (%s)" % "; ".join(bad))
	# a drag: its moves live, one event, said as its last angle
	used.say("anim walk")
	var J := used.body.joints()
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = J["ankle_l"] + used.body.position
	var n0 := used.ops.log.cursor
	used._stage_input(press)
	for k in 5:
		var m := InputEventMouseMotion.new()
		m.position = J["knee_l"] + used.body.position + Vector2(4 * k + 3, 6)
		used._stage_input(m)
	var live: Variant = used.doc.joint(0, "leg_l_shin")
	var up := press.duplicate() as InputEventMouseButton
	up.pressed = false
	used._stage_input(up)
	var e: Dictionary = used.ops.log.events[used.ops.log.cursor - 1]
	ok(used.ops.log.cursor == n0 + 1 and ForgeLog.line_of(e) == "angle leg_l_shin %s" % live and ForgeLog.same(used.doc.joint(0, "leg_l_shin"), live),
			"a drag of five moves is one event, said as its last angle (%s)" % ForgeLog.line_of(e))
	var stroke_n := used.ops.log.cursor
	used.begin_stroke()
	for u in [7, 8, 10]:
		used.paint(Vector2i(u, 3))
	used.paint(Vector2i(5, 13))  # a thigh texel: not the torso's
	used._end_live()
	ok(used.ops.log.cursor == stroke_n + 1 and ForgeLog.line_of(used.ops.log.events[stroke_n]).ends_with("7,3 8,3 10,3"), "a stroke is one event, its texels in one line")
	# the session's recipe replays to the same overlay and painting, headless
	var doc := BioDoc.new()
	ok(ForgeLog.apply_recipe(doc, used.ops.log.recipe_text("bioforge"), BioOps.new(doc, ForgeLog.new())) and ForgeLog.same(doc.edits(), used.doc.edits())
			and doc.paint.get_data() == used.doc.paint.get_data() and not doc.edits().is_empty(), "the recipe replays to the overlay Save writes, and the painting")
	# a word that names nothing
	var n := used.ops.log.cursor
	var was: Array = state.call(used)
	var r1 := used.ops.say("anim wlk")
	var r2 := used.ops.say("bnd knee_l 5")
	var r3 := used.ops.say("bend kne_l 5")
	ok(not r1.ok and "walk" in r1.near and not r2.ok and "bend" in r2.near and not r3.ok and "knee_l" in r3.near and used.ops.log.cursor == n
			and ForgeLog.same(state.call(used), was), "a word that names nothing changes nothing and offers the nearest (%s; %s; %s)" % [r1.near, r2.near, r3.near])
	var a0 := float(used.doc.joint(used.frame_k, "lean"))
	ok(used.say("alert relaxed").ok and used.ops.log.cursor == n + 1 and is_equal_approx(float(used.doc.joint(used.frame_k, "lean")), a0 + BioOps.MOODS.alert.lean + BioOps.MOODS.relaxed.lean),
			"adjectives are one nudge, their offsets added")
	said.free()
	used.free()


# Save and the exports are lines too (BioOps save, export): a button says its line, nothing is recorded (no edit), and the CLI's lines
# write the same files under --to's dir (Bioforge.write_outs), nothing in the game's folders.
func test_file_lines() -> void:
	var b: Bioforge = load(Bioforge.SCENE).instantiate()
	b.travels = false
	tree.root.add_child(b)
	var n := b.ops.log.cursor
	var an: String = b.ops.words_for(&"export", 1)[0]
	var r := b.say("export anim " + an)
	var shown := b.status.text
	var r2 := b.say("export anm")
	ok(r.ok and b.ops.log.cursor == n and shown.contains("_%s.tres" % an) and not r2.ok and "anim" in r2.near,
			"export anim <name>: that animation's file, no event; a word that names nothing offers the nearest (%s; %s)" % [shown, r2.near])
	var btn: Button = b.find_children("*", "Button", true, false).filter(func(x: Button) -> bool: return x.text == "Export animation")[0]
	btn.pressed.emit()
	ok(b.status.text.contains("_%s.tres" % b.anim) and b.ops.log.cursor == n, "the button says the same line (%s)" % b.status.text)
	b.free()
	var doc := BioDoc.new()
	var ops := BioOps.new(doc, ForgeLog.new())
	for line in ["anim run", "species %s" % FolkBuild.species_names()[1], "body arm_w 1", "export anim " + an, "export sheet", "save anim"]:
		ops.say(line)
	ok(ops.refused.is_empty() and doc.outs.size() == 3 and doc.fig().get("species", "") == FolkBuild.species_names()[1], "the CLI's lines: three file actions, the species on the figure exported")
	var dir := "user://bioforge_out_test"
	var paths := Bioforge.write_outs(doc, dir + "/", true)
	var there := Array(paths).filter(func(p: String) -> bool: return p.begins_with(dir) and FileAccess.file_exists(p))
	ok(there.size() == 3 and doc.outs.is_empty(), "written under --to's dir, the animation, the sheet and the overlay (%s)" % [paths])
	OS.move_to_trash(ProjectSettings.globalize_path(dir))
	Bioforge.forget_rig()


# The screen's own manners: a Back (and Esc or B) to the Crucible, and the Crucible has the tile that opens it.
func test_bioforge_ui() -> void:
	var b: Bioforge = load(Bioforge.SCENE).instantiate()
	b.travels = false
	tree.root.add_child(b)
	var key := InputEventAction.new()
	key.action = &"ui_cancel"
	key.pressed = true
	b._unhandled_input(key)
	ok(b.has_node("Back") and b.went == Crucible.SCENE, "Esc leaves for the Crucible, and a Back button is there")
	ok(b.paint_preview.texture != null, "the Paint preview shows the body before the first stroke")
	var bar: TabBar = (b.get_node("Tabs") as TabContainer).get_tab_bar()
	var scrolls := b.find_children("*", "ScrollContainer", true, false).filter(func(c: Node) -> bool: return "Popup" not in str(c.get_path()))  # not a dropdown's own
	ok(scrolls.size() == 4 and scrolls.all(func(c: ScrollContainer) -> bool: return c.follow_focus), "a pad walking down a column scrolls to what it focuses (Animate's two, Cut's two)")
	ok(Pad.first_focus(b) == b.style_pick and bar.get_node(bar.focus_neighbor_bottom) == b.style_pick, "a pad starts in the Style picker, and Down from the tabs goes there")
	(b.get_node("Tabs") as TabContainer).current_tab = 1
	ok(bar.get_node(bar.focus_neighbor_bottom) == b.paint_first and Pad.first_focus(b) == b.paint_first, "on the Paint tab, to its Slot picker")
	b.went = ""
	(b.get_node("Back") as Button).pressed.emit()
	ok(b.went == Crucible.SCENE, "Back too")
	b.free()
	var way := false
	for f in Crucible.FORGES:
		way = way or (f.scene == Bioforge.SCENE and f.id == &"bioforge")
	ok(way, "the Crucible has a Bioforge tile")


func test_eight_stages() -> void:
	var A := UvFolk.anims("steady")
	var walk: Array = (A["walk"]["frames"] as Array).map(func(f: Dictionary) -> String: return "%s:%s:%s" % [f["stage"], f["weight"], f["gravity"]])
	ok(walk == ["contact:both:mid", "down:r:low", "passing:r:mid", "up:r:high", "contact:both:mid", "down:l:low", "passing:l:mid", "up:l:high"],
			"a walk is 8 stages, saying where the weight is and the high and low moments (%s)" % [walk])
	var run: Array = (A["run"]["frames"] as Array).map(func(f: Dictionary) -> String: return String(f["stage"]))
	ok(run.count("flight") == 2 and A["run"]["frames"][3]["weight"] == "none", "a run leaves the ground at its flight")
	for n: String in ["idle", "attack", "cast", "dodge", "hurt", "flourish", "ready", "guard", "triumph", "debuffed", "defeated"]:
		ok((A[n]["frames"] as Array).size() == 8 and (A[n]["frames"] as Array).all(func(f: Dictionary) -> bool: return f.has("stage")), "%s: 8 named stages" % n)
	var hw: Array = A["walk"]["frames"][0]["hair"]
	var hr: Array = A["run"]["frames"][0]["hair"]
	ok(hw[0] == "up" and int(hw[1]) == 1 and hr[0] == "up" and int(hr[1]) == 2, "a foot touching down jostles the hair up")
	var fig := UvFigure.json(WANDERER)
	var ctx := UvFolk.prepare(fig)
	var low := UvFolk.frame(fig, ctx, UvFolk.full("steady", A["walk"]["frames"][1])).get_used_rect()
	var high := UvFolk.frame(fig, ctx, UvFolk.full("steady", A["walk"]["frames"][3])).get_used_rect()
	ok(low.position.y > high.position.y, "the down is lower than the up (%d px)" % (low.position.y - high.position.y))


func test_hair_jostles() -> void:
	var fig := UvFigure.json(WANDERER)
	var ctx := UvFolk.prepare(fig)
	ok(not (ctx.get("hair_mask", {}) as Dictionary).is_empty(), "the harvested head knows its hair pixels")
	var p := UvFolk.full("steady", {})
	var seen := {UvFolk.frame(fig, ctx, p).get_data(): true}
	for d: String in ["up", "down", "left", "right"]:
		for g in [1, 2]:
			var q := p.duplicate()
			q["hair"] = [d, g]
			seen[UvFolk.frame(fig, ctx, q).get_data()] = true
	ok(seen.size() == 9, "4 directions x 2 degrees of jostle, each its own drawing (%d)" % seen.size())
	var px := {Vector2i(0, 0): Color.RED, Vector2i(0, 1): Color.RED, Vector2i(0, 2): Color.RED, Vector2i(0, 3): Color.BLUE}
	var j := UvFolk.jostle(px, null, ["down", 2], 1)
	ok(j.has(Vector2i(0, 5)) and j.has(Vector2i(0, 0)) and j.has(Vector2i(0, 2)), "jostled down the hanging ends move furthest, no gap left inside (%s)" % [j.keys()])
	var u := UvFolk.jostle(px, null, ["up", 2], 1)
	ok(not u.has(Vector2i(0, 3)) and u.has(Vector2i(0, 0)), "jostled up the hanging ends lift, the scalp stays")
	var tuft := UvFolk.jostle({Vector2i(0, 0): Color.RED, Vector2i(0, 1): Color.RED, Vector2i(0, 2): Color.TAN}, {Vector2i(0, 0): true, Vector2i(0, 1): true}, ["up", 1], 4)
	ok(tuft.get(Vector2i(0, -1)) == Color.RED and tuft.get(Vector2i(0, 1)) == Color.RED and tuft.get(Vector2i(0, 2)) == Color.TAN, "short hair bounces at its top, the brow under it kept (%s)" % [tuft])
	fig["wind"] = "left"
	var w0 := UvFolk.pose_of(fig, {"a": "idle", "k": 0})
	var w1 := UvFolk.pose_of(fig, {"a": "idle", "k": 1})
	ok(w0["hair"] == ["left", 2] and w1["hair"] == ["left", 0], "a wind from the right: left 2, then 0, frame by frame (rustling)")
	fig.erase("wind")
	fig["modifiers"] = ["stealthy"]
	ok(int(UvFolk.pose_of(fig, {"a": "run", "k": 0})["hair"][1]) == 1, "a modifier scales the jostle (stealthy: half)")
	var b := FolkBody.new()
	b.doll = _doll()
	var calm := b.image().get_data()
	b.wind = "left"
	ok(b.image().get_data() != calm, "a FolkBody's wind blows its hair at once")
	b.wind = "none"
	b.hair_dir = "up"
	b.hair_degree = 2
	ok(b.pose()["hair"] == ["up", 2] and b.image().get_data() != calm, "its hair keys like any joint")
	b.free()


func test_heads_one_to_one() -> void:
	var dir := "res://Assets/uv/parts/folk/"
	var n := 0
	for f in DirAccess.get_files_at(dir):
		if not f.ends_with("-head-ai.png"):
			continue
		var id := f.trim_suffix("-head-ai.png")
		var base := {"rig": "folk", "style": "steady", "body": "medium", "textures": [], "eyes": "open"}
		var split := base.duplicate()
		split["head"] = dir + id + "-face-ai.png"
		split["hair"] = dir + id + "-hair-ai.png"
		# the files: hair laid over face is the head, pixel for pixel (in a frame, split hair is layered: loose strands behind
		# the body and in front of the eyes, so a split head is drawn deeper than the whole one on purpose)
		var hd := Image.load_from_file(ProjectSettings.globalize_path(dir + f))
		var fc := Image.load_from_file(ProjectSettings.globalize_path(split["head"]))
		var hr := Image.load_from_file(ProjectSettings.globalize_path(split["hair"]))
		for im: Image in [hd, fc, hr]:
			im.convert(Image.FORMAT_RGBA8)
		var same := hd.get_size() == fc.get_size() and hd.get_size() == hr.get_size()
		for y in hd.get_height() if same else 0:
			for x in hd.get_width():
				var c := hr.get_pixel(x, y) if hr.get_pixel(x, y).a8 > 0 else fc.get_pixel(x, y)
				var w := hd.get_pixel(x, y)
				if (c.a8 > 0) != (w.a8 > 0) or (w.a8 > 0 and c.to_rgba32() >> 8 != w.to_rgba32() >> 8):
					same = false
		ok(same, "%s: its face and its hair put back together are the unit's head, pixel for pixel" % id)
		var p := UvFolk.full("steady", {})
		ok(UvFolk.frame(split, UvFolk.prepare(split), p).get_used_rect().size.y > 0, "%s: split, it still draws" % id)
		n += 1
	ok(n >= 10, "every harvested head splits (%d)" % n)
	var swap := {"rig": "folk", "style": "steady", "body": "medium", "textures": [], "head": dir + "smooth-face-ai.png", "hair": dir + "purple-hair-hair-ai.png"}
	var ctx := UvFolk.prepare(swap)
	ok(ctx["hair_at"] == -PartData.v2(UvFigure.part(swap["hair"]).info()["joint"]), "another unit's hair sits by its own head's joint")


func test_unit_holds_a_pose_at_run_time() -> void:
	var u: Unit = (load("res://Scenes/bellows.tscn") as PackedScene).instantiate()
	u.doll = _doll()
	tree.root.add_child(u)
	u.animate(&"idle")
	u.look_toward(u.global_position + Vector2(0, -40), true)
	var fx := u.sprite.get_node_or_null(^"FolkFx") as FolkFx
	ok(fx != null and int(fx.held.get("gaze", -1)) == 4 and int(fx.held.get("tilt", -1)) == 4, "it looks up, head and eyes, at run time")
	var live := u.folk_tree != null  # on the live tree (the default, docs/folk/runtime.md) the tree poses the held look itself
	ok(fx != null and (fx.texture != null if not live else int(u.folk_tree.fx.get("gaze", -1)) == 4) and u.sprite.self_modulate.a == 0.0, "drawn over what it plays")
	if fx and not live:
		fx.texture = null
		fx._process(0.0)
		var idle := fx.texture == null
		u.sprite.frame = (u.sprite.frame + 1) % u.sprite.sprite_frames.get_frame_count(u.sprite.animation)
		fx._process(0.0)
		ok(idle and fx.texture != null, "a held pose redraws only when its frame moves on")
	elif fx:
		var was: Dictionary = u.folk_tree.current
		u.sprite.frame = (u.sprite.frame + 1) % u.sprite.sprite_frames.get_frame_count(u.sprite.animation)
		u.folk_tree.sync_host()
		ok(u.folk_tree.current != was and int(u.folk_tree.current["pose"].get("gaze", -1)) == 4, "the tree keeps the held look as its frame moves on")
	u.wince(&"flinch")
	if fx:
		fx._process(1.0)
	ok(is_instance_valid(fx) and fx.held.has("gaze") and u.sprite.self_modulate.a == 0.0, "a wince plays over it and the held look stays")
	u.release_pose()
	ok(u.sprite.self_modulate.a == (0.0 if live else 1.0) and (not live or u.folk_tree.fx.is_empty()), "let go: back to its frames")
	u.free()
