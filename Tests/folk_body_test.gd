extends Test

# Folk bodies and motion (docs/folk/body.md): a figure's build (limb thickness, lengths), its species apart from its style, animation
# idioms as frame tags with motion data, building animations from idioms, and the loose parts' response by weight.

const WANDERER := "res://Assets/uv/folk/figures/a-wanderer-ai.json"


static func _fig(over := {}) -> Dictionary:
	var f := UvFigure.json(WANDERER).duplicate(true)
	f.merge(over, true)
	return f


func test_build_thickness() -> void:
	var plain := _fig()
	ok(FolkBuild.body_of(plain) == UvFolk.R()["bodies"]["medium"], "no build: the body's own numbers")
	var pose := UvFolk.full("steady", UvFolk.anims("steady")["walk"]["frames"][0])
	var a: Dictionary = UvFolk.skin(FolkBuild.body_of(plain), pose)[0]
	var b: Dictionary = UvFolk.skin(FolkBuild.body_of(_fig({"build": {"arm_w": 1, "leg_w": 1}})), pose)[0]
	ok(a != b and b.size() > a.size() + 8, "thicker arms and legs cover more pixels (%d -> %d)" % [a.size(), b.size()])
	var B := FolkBuild.built(UvFolk.R()["bodies"]["medium"], {"leg_w": 1, "torso_len": 1.25, "arm_len": 0.7})
	ok(int(B["leg"][2]) == 4 and int(B["hips"][1]) == 9 and int(B["torso"][0]) == 10 and int(B["arm"][0]) == 2,
			"a build: legs a pixel wider (the hips as wide as them), a longer torso, shorter arms (%s)" % [B])
	ok(int(FolkBuild.built(UvFolk.R()["bodies"]["small"], {"arm_w": -5})["arm"][3]) == 1, "a limb is never thinner than a pixel")
	var img_a := UvFolk.frame(plain, UvFolk.prepare(plain), pose)
	var thin := _fig({"build": {"arm_w": -1}})
	ok(UvFolk.frame(thin, UvFolk.prepare(thin), pose).get_data() != img_a.get_data(), "a dressed figure shows its build")
	var fb := FolkBody.new()
	var d := UvDoll.new()
	d.figure = WANDERER
	fb.doll = d
	var was := fb.image().get_data()
	fb.leg_width = 1
	ok(fb.image().get_data() != was and int(fb.build()["leg_w"]) == 1, "a FolkBody's build changes it live")
	fb.free()


func test_overrides_save_and_load() -> void:
	var d := UvDoll.new()
	d.figure = WANDERER
	var sig0 := d.signature()
	d.species = &"dwarf"
	d.build = {"arm_w": 1, "torso_len": 1.1}
	ok(d.signature() != sig0, "species and build are part of the doll's signature")
	var spec := d.spec()
	ok(spec.get("species") == "dwarf" and int(spec["build"]["arm_w"]) == 1, "and of its spec")
	var back := UvDoll.from_dict(JSON.parse_string(JSON.stringify(d.to_dict())))
	ok(back.species == &"dwarf" and int(back.build["arm_w"]) == 1 and is_equal_approx(float(back.build["torso_len"]), 1.1),
			"species and build keep through a save (%s %s)" % [back.species, back.build])
	ok(back.signature() == d.signature(), "the same look after loading")
	var plain := UvDoll.new()
	plain.figure = WANDERER
	ok(not plain.signature().contains("|sp="), "a doll without them keeps its old signature")


func test_species_apart_from_style() -> void:
	var st := UvFolk.stand("steady")
	var human := _fig({"species": "human"})
	var dwarf := _fig({"species": "dwarf", "body": null})
	ok(FolkBuild.body_name(dwarf) == "stout" and FolkBuild.body_name(_fig({"species": "elf", "body": null})) == "tall",
			"a species brings its body unless the figure names one")
	var hs := FolkBuild.posed(human, st, st, "idle", 0)
	var ds := FolkBuild.posed(dwarf, st, st, "idle", 0)
	var spread := func(p: Dictionary) -> float: return float(p["lr"][0]) - float(p["ll"][0])
	ok(spread.call(ds) > spread.call(hs) + 4.0, "a dwarf stands wider than a human (%.1f vs %.1f)" % [spread.call(ds), spread.call(hs)])
	var dlean: Array = []
	for style: String in UvFolk.styles():
		var s2 := UvFolk.stand(style)
		dlean.append(float(FolkBuild.posed(_fig({"species": "orc", "style": style}), s2, s2, "idle", 0).get("lean", 0)) - float(s2.get("lean", 0)))
	ok(dlean.all(func(x: float) -> bool: return is_equal_approx(x, 3.0)), "an orc's posture is the same over every style (%s)" % [dlean])
	var a := UvFolk.pose_of(_fig({"species": "elf", "style": "steady"}), {"a": "walk", "k": 1})
	var b := UvFolk.pose_of(_fig({"species": "elf", "style": "heavy"}), {"a": "walk", "k": 1})
	var c := UvFolk.pose_of(_fig({"species": "dwarf", "style": "steady"}), {"a": "walk", "k": 1})
	ok(a != b and a != c, "style and species each change the walk on their own")
	ok(FolkBuild.posed(_fig(), st, st) == st, "a figure with neither species nor weight: the pose as it was")


# The build's posture (Bioforge slider): each step from 1 leans the trunk and moves the head 1 px, but leaning back never puts the head past
# 1 px behind the neck, where a frame already recoiling (hurt) would float it off the body (review-7).
func test_build_posture() -> void:
	var p := {"head": [-1, 0], "lean": -12.0}
	var fwd := FolkBuild.postured(_fig({"build": {"posture": 3}}), p)
	ok(is_equal_approx(float(fwd["hunch"]), 2 * FolkBuild.POSTURE_LEAN) and is_equal_approx(float(fwd["lean"]), -12.0) and int(fwd["head"][0]) == 1, "posture 3: the trunk two steps forward, the legs' lean as it was (%s)" % [fwd])
	var back := FolkBuild.postured(_fig({"build": {"posture": -1}}), p)
	ok(is_equal_approx(float(back["hunch"]), -2 * FolkBuild.POSTURE_LEAN) and is_equal_approx(float(back["lean"]), -12.0) and int(back["head"][0]) == -1, "posture -1: the trunk leans back, the head stays on the neck (%s)" % [back])
	ok(FolkBuild.postured(_fig(), p) == p, "posture 1 (the default): the pose as it was")


func test_idioms_build_animations() -> void:
	var st := UvFolk.stand("steady")
	var frs := FolkIdiom.build(st, ["crouch", "jump", "fall", "land", "recover:0.6", "mid_walk~"], st)
	ok(frs.size() == 6, "a hop from six idioms: six frames")
	var m := frs.map(func(f: Dictionary) -> Dictionary: return FolkIdiom.motion_of(f))
	ok(m.all(func(x: Dictionary) -> bool: return not (x["tags"] as Array).is_empty()), "every built frame carries its tags")
	ok(float(frs[1]["air"]) > float(frs[0]["air"]) and String(m[1]["gravity"]) == "rising", "the jump rises off the ground")
	ok(String(m[3]["gravity"]) == "landing" and "landing" in m[3]["flags"] and float(m[3]["inertia"][1]) > 0.5,
			"the landing says so: gravity, flag, a downward push (%s)" % [m[3]])
	ok("recovering" in m[4]["flags"] and is_equal_approx(float(frs[4]["tags"][0][1]), 0.6), "recover at 0.6 strength, tagged so")
	var walked: Dictionary = FolkIdiom.build(st, ["mid_walk"], st)[0]
	ok(float(frs[5]["ll"][0]) > float(walked["ll"][0]) and float(frs[5]["lr"][0]) < float(walked["lr"][0]), "a mirrored stride swaps the legs")
	var half := FolkIdiom.apply(st, "crouch", 0.5, st)
	var full_c := FolkIdiom.apply(st, "crouch", 1.0, st)
	ok(float(half["lean"]) > float(st.get("lean", 0)) and float(half["lean"]) < float(full_c["lean"]), "strength scales an idiom")
	var hurt := FolkIdiom.motion_of({}, "hurt", 0)
	ok("injured" in hurt["flags"] and float(hurt["inertia"][0]) < 0, "the hurt's frames are tagged: injured, pushed back")
	ok("dirty" in FolkIdiom.motion_of({}, "defeated", 3)["flags"], "a fall to the ground is dirty")
	var walk0 := FolkIdiom.motion_of({}, "walk", 0)
	ok(String(walk0["gravity"]) == "landing" and "mid_walk" in walk0["tags"], "a walk's contact frame is a footfall mid walk")


func test_landing_tilts_head_in() -> void:
	var st := UvFolk.stand("steady")
	var land: Dictionary = FolkIdiom.build(st, ["crouch", "jump", "land"], st)[2]
	var still := _fig()
	var human := _fig({"species": "human"})
	var p0 := FolkBuild.posed(still, land, st)
	var p1 := FolkBuild.posed(human, land, st)
	ok(int(p1["head"][1]) == int(p0["head"][1]) + 1, "landing: the head dips in a pixel (%s -> %s)" % [p0["head"], p1["head"]])
	ok(p1.get("hair") is Array and String(p1["hair"][0]) == "up", "and the hair springs up")
	var run := UvFolk.full("steady", UvFolk.anims("steady")["run"]["frames"][0])
	var walk := UvFolk.full("steady", UvFolk.anims("steady")["walk"]["frames"][0])
	ok(int(FolkBuild.posed(human, run, st, "run", 0).get("head", [0, 0])[1]) == int(run.get("head", [0, 0])[1]) + 1,
			"a run's footfall dips the head")
	ok(FolkBuild.posed(human, walk, st, "walk", 0).get("head", [0, 0]) == walk.get("head", [0, 0]), "a walk's does not: subtle")
	var stop := FolkBuild.posed(_fig({"species": "dwarf"}), UvFolk.full("steady", UvFolk.anims("steady")["walk_out"]["frames"][0]), st, "walk_out", 0)
	var stop0 := UvFolk.full("steady", UvFolk.anims("steady")["walk_out"]["frames"][0])
	ok(float(stop["lean"]) > float(stop0.get("lean", 0)) + 2.0, "a heavy dwarf's torso carries on into a stop")


func test_routines_and_effort() -> void:
	var t := UvFolk.tables(_fig({"species": "human"}), &"blade")
	ok(t.has("hop") and t.has("stumble") and (t["hop"]["frames"] as Array).size() == 6, "routines built from idioms play as animations")
	var hop2 := UvFolk.pose_of(_fig(), {"a": "hop", "k": 1})
	ok(float(hop2.get("air", 0)) >= 2.0, "a hop's second frame is in the air")
	var light := UvFolk.tables(_fig({"species": "elf"}), &"blade")
	var heavy := UvFolk.tables(_fig({"species": "dwarf"}), &"blade")
	ok(float(heavy["walk_in"]["fps"]) < float(light["walk_in"]["fps"]) and is_equal_approx(float(heavy["walk"]["fps"]), float(light["walk"]["fps"])),
			"starting takes a heavy body longer; the walk itself keeps its pace")


func test_existing_figures_unchanged() -> void:
	var n := 0
	for f in DirAccess.get_files_at("res://Assets/uv/folk/figures/"):
		if not f.ends_with(".json"):
			continue
		var fig := UvFigure.json("res://Assets/uv/folk/figures/" + f)
		if fig.has("species") or fig.has("build") or fig.has("weight"):
			continue
		var style := UvFolk.style_of(fig)
		var st := UvFolk.stand(style)
		var A := UvFolk.anims(style)
		var same := true
		for an: String in A:
			var k := 0
			for p: Dictionary in A[an]["frames"]:
				var full := UvFolk.full(style, p)
				same = same and FolkBuild.posed(fig, full, st, an, k) == full
				k += 1
		ok(same and FolkBuild.body_of(fig) == UvFolk.R()["bodies"][String(fig.get("body", "medium"))], "%s: drawn as before" % f)
		n += 1
	ok(n >= 3, "figures without a species or build found (%d)" % n)


func test_bioforge_body_panel() -> void:
	var b: Bioforge = load(Bioforge.SCENE).instantiate()
	b.travels = false
	tree.root.add_child(b)
	b.anim = "walk"
	b.load_anim()
	ok(b.body_ui.tag_label.text.begins_with("mid walk, footfall") or b.body_ui.tag_label.text.begins_with("mid_walk, footfall"),
			"a walk's first frame shows its tags (%s)" % b.body_ui.tag_label.text)
	ok(b.body_ui.motion_label.text.begins_with("landing"), "and the motion they give (%s)" % b.body_ui.motion_label.text)
	b.show_frame(2)
	b.body_ui.add_tag("land")
	ok("land" in b.poses[2]["tags"] and b.body_ui.motion_label.text.contains("landing"), "a tag added to a frame changes its motion")
	b.body_ui.set_tags(null)
	ok(not b.poses[2].has("tags"), "Default: back to folk.json frame_tags")
	var was := b.body.image().get_data()
	(b.body_ui.boxes["arm_w"] as SpinBox).value = 1
	ok(int(b.body.doll.build.get("arm_w", 0)) == 1 and b.body.image().get_data() != was, "the Build boxes thicken the arms live")
	var pick := b.body_ui.species_pick
	for i in pick.item_count:
		if String(pick.get_item_metadata(i)) == "dwarf":
			pick.select(i)
			pick.item_selected.emit(i)
	ok(b.body.doll.species == &"dwarf" and b.body.doll.body == &"stout", "a species picked brings its body")
	var frs := b.body_ui.build_from("crouch, jump, fall, land, recover", "hop_probe")
	ok(frs.size() == 5 and b.poses.size() == 5 and b.frame_row.get_child_count() == 5 and b.anim == "hop_probe", "Build from idioms: a new animation to step through")
	b.show_frame(3)
	ok(b.body_ui.motion_label.text.begins_with("landing") and b.stage_label.text.begins_with("land"), "its landing frame says so (%s)" % b.body_ui.motion_label.text)
	b.body_ui.save_anim()
	ok(b.status.text.begins_with("Saved hop_probe"), "Save animation (%s)" % b.status.text)
	b.free()


func test_tavern_species_and_build() -> void:
	var was := Game.roster.duplicate(true)
	Game.roster.assign([{"faction": lancin.resource_path, "role": "res://Roles/fighter.tres", "name": "Brann", "level": 1}])
	var t: Tavern = load(Tavern.SCENE).instantiate()
	t.travels = false
	tree.root.add_child(t)
	ok(t.species_pick != null and t.species_pick.get_parent().visible and t.build_boxes.has("arm_w") and t.build_boxes.has("leg_w"),
			"the Tavern has a species picker and arm and leg thickness")
	var lost: Array = []
	for i in t.species_pick.item_count:
		var title := String(FolkBuild.R()["species"].get(String(t.species_pick.get_item_metadata(i)), {}).get("title", ""))
		if title.ends_with(" ??") and not t.species_pick.get_item_text(i).ends_with(" ??"):
			lost.append(t.species_pick.get_item_text(i))
		if String(t.species_pick.get_item_metadata(i)) == "elf":
			t.species_pick.select(i)
			t.species_pick.item_selected.emit(i)
	ok(lost.is_empty(), "an AI-named species keeps its ?? in the picker (lost on %s)" % [lost])
	(t.build_boxes["leg_w"] as SpinBox).value = 1
	ok(t.doll.species == &"elf" and t.doll.body == &"tall" and int(t.doll.build["leg_w"]) == 1, "an elf, a little sturdier in the leg")
	t.save_look()
	var kept: Dictionary = Game.roster[0].get("figure", {})
	ok(kept.get("species") == "elf" and int(kept.get("build", {}).get("leg_w", 0)) == 1, "Save keeps them (%s)" % kept)
	t.use_preset(Tavern.PRESETS + "orc-brute-ai.json")
	ok(t.doll.species == &"" and t.doll.build.is_empty() and t.doll.spec().get("species") == "orc", "a preset brings its own species")
	t.free()
	Game.roster.assign(was)


func test_feet_robes_and_the_sampler() -> void:
	for b: String in UvFolk.R()["bodies"]:
		var foot: Array = UvFolk.R()["bodies"][b]["foot"]
		ok(foot.size() > 2 and int(foot[1]) == 2, "%s: a shaped foot, two rows at the heel, one at the toe" % b)
	var long := UvFigure.json("res://Assets/uv/folk/figures/e-robe-ai.json")
	var bare := long.duplicate()
	bare["textures"] = (long["textures"] as Array).filter(func(t: String) -> bool: return not t.contains("robe"))
	var p := UvFolk.full("steady", {})
	var with_robe := UvFolk.frame(long, UvFolk.prepare(long), p).get_used_rect()
	ok(UvFolk.prepare(long)["skirt"] == "long", "a long robe hangs a skirt")
	var shorty := UvFigure.json("res://Assets/uv/folk/figures/f-robe-short-ai.json")
	ok(UvFolk.prepare(shorty)["skirt"] == "short", "a short robe hangs one past the knees")
	ok(with_robe.size.x >= UvFolk.frame(bare, UvFolk.prepare(bare), p).get_used_rect().size.x, "the skirt flares over the legs")
	var s: FolkSampler = load(FolkSampler.SCENE).instantiate()
	tree.root.add_child(s)
	ok(s.units.size() == s.columns * s.rows, "the sampler builds its grid (%d)" % s.units.size())
	var kinds := {}
	for u: Dictionary in s.units:
		kinds[u["fig"]["_torso"]] = true
		var t := u["sprite"] as FolkTree  # on the live tree now (docs/folk/runtime.md): its walk's 8 key poses, in-betweens between them
		ok(t != null and (FolkTreePose.table_keys(t.fig, "walk")["keys"] as Array).size() == 8 and t.frame_count() >= 2, "each sample plays the composed 8-frame walk")
	ok(kinds.size() == 4, "robe, plate, chain and gambeson all show")
	s.free()


func test_firm_heads_shading_and_head_turns() -> void:
	var dwarf := UvFigure.json("res://Assets/uv/folk/presets/dwarf-warrior-ai.json")
	var ctx := UvFolk.prepare(dwarf)
	ok(ctx.get("hair_split", false) and not (ctx.get("hair_still", {}) as Dictionary).is_empty(), "a dwarf's beard under its face holds still")
	var p := UvFolk.full("steady", {})
	var q := p.duplicate()
	q["hair"] = ["down", 2]
	var a := UvFolk.frame(dwarf, ctx, p)
	var b := UvFolk.frame(dwarf, ctx, q)
	var moved := 0
	for y in a.get_height():
		for x in a.get_width():
			if a.get_pixel(x, y) != b.get_pixel(x, y):
				moved += 1
	ok(moved < 12, "a jostle moves only loose strands (%d pixels)" % moved)
	var idle: Array = UvFolk.anims("steady")["idle"]["frames"]
	ok(idle.any(func(f: Dictionary) -> bool: return f.has("tilt")) and idle.any(func(f: Dictionary) -> bool: return f.has("gaze")), "idle glances: the eyes, then the head")
	var run: Array = UvFolk.anims("steady")["run"]["frames"]
	ok(run.all(func(f: Dictionary) -> bool: return f.has("tilt")), "a run carries its head forward")
	ok(UvFolk.dim(Color8(200, 100, 40)) == Color8(150, 75, 30), "a layer's shadow darkens the part beneath by a quarter")
