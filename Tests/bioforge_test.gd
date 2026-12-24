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
	ok(anim.get_track_count() == FolkBody.JOINTS.size() and is_equal_approx(anim.length, 4 / 8.0), "a style's walk as a Godot Animation: a track per joint")
	var back := FolkBody.from_animation(anim)
	var want := UvFolk.full("steady", UvFolk.anims("steady")["walk"]["frames"][2])
	ok(back.size() == 4 and is_equal_approx(float(back[2]["al"][0]), float(want["al"][0])) and is_equal_approx(float(back[2]["lr"][1]), float(want["lr"][1])), "and back: the same poses")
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
	ok(seen.size() == 16 and not seen.has(plain), "16 head tilts, each its own drawing (%d)" % seen.size())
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
	ok((A["attack"]["frames"] as Array).size() == 5, "a bow's attack: raise, draw, apex, release, back")
	fig["weapon_set"] = "staff"
	ok(not UvFolk.pose_of(fig, {"a": "run", "k": 1}).get("back", ["al"]).has("al"), "a staff in both hands on the run")
	fig.erase("weapon_set")
	var base := UvFolk.pose_of(fig, {"a": "attack", "k": 1})
	fig["modifiers"] = ["untrained"]
	var raw := UvFolk.pose_of(fig, {"a": "attack", "k": 1})
	ok(float(raw["ll"][1]) < float(base["ll"][1]) - 30 and PartData.v2(raw.get("gaze_add")) == Vector2i(0, 1), "untrained: the back leg comes up and the eyes drop a pixel")
	fig["modifiers"] = ["expert"]
	ok(absf(float(UvFolk.pose_of(fig, {"a": "attack", "k": 1})["lean"])) < absf(float(base["lean"])), "expert: less lean, no balance lost")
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
	ok(b.poses.size() == 4 and b.frame_row.get_child_count() == 4, "a walk: 4 frames to step")
	b.show_frame(2)
	var before := float(b.body.leg_l_shin)
	var J := b.body.joints()
	b.drag_to("ankle_l", J["knee_l"] + b.body.position + Vector2(20, 5))
	ok(not is_equal_approx(b.body.leg_l_shin, before) and float(b.poses[2]["ll"][1]) == b.body.leg_l_shin, "dragging the ankle turns the shin, kept in the frame")
	b.save_frame()
	ok(b.status.text.begins_with("Saved walk frame 3"), "Save writes the frame (%s)" % b.status.text)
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
	b.free()
