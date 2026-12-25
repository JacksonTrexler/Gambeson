extends Test

# Folk figures (docs/sprite-components.md section 14): Godot skins every pose of every style on every body pixel for pixel as Util/folk.py
# does (the baked strips), dresses figures the same (live effects included), and a unit's doll plays them: styles, lead-ins, live winces.

const DIR := "res://Assets/uv/folk/"


static func _raw(res_path: String) -> Image:
	var img := Image.load_from_file(ProjectSettings.globalize_path(res_path))
	img.convert(Image.FORMAT_RGBA8)
	return img


func test_skin_matches_python() -> void:
	var n := 0
	for f in DirAccess.get_files_at(DIR):
		if not f.ends_with("-ai.json"):
			continue
		var side := UvFigure.json(DIR + f)
		var want := _raw(DIR + f.get_basename() + ".png")
		var style := String(side["style"])
		var body := String(side["body"])
		var cell := int(side["cell"])
		var A := UvFolk.anims(style)
		var i := 0
		var diff := 0
		var bad_anchor := 0
		for name: String in A:
			for p: Dictionary in A[name]["frames"]:
				var sk := UvFolk.skin(body, UvFolk.full(style, p))
				var px: Dictionary = sk[0]
				for y in cell:
					for x in cell:
						var w := want.get_pixel(i * cell + x, y)
						var k := Vector2i(x, y)
						if px.has(k) != (w.a8 != 0):
							diff += 1
						elif px.has(k) and Vector3i(w.r8, w.g8, w.b8) != px[k]:
							diff += 1
				if _anchors(sk[1]) != _anchors(side["frames"][i]):
					bad_anchor += 1
				i += 1
		ok(diff == 0 and bad_anchor == 0, "%s: Godot skins it as Util/folk.py did (%d pixels, %d anchors differ)" % [f, diff, bad_anchor])
		n += 1
	ok(n >= 15, "baked strips found (%d: 3 styles x 5 bodies)" % n)


# The bake is machine-proof: every trig result nudged by +-1e-12 (more than the last-bit libm difference between macOS and glibc) skins
# every heavy and nimble frame the same (UvFolk.snap; Util/folk.py check holds the Python side).
func test_skin_ignores_trig_noise() -> void:
	var moved := 0
	var n := 0
	for style: String in ["heavy", "nimble"]:
		var A := UvFolk.anims(style)
		for name: String in A:
			for p: Dictionary in A[name]["frames"]:
				var want := UvFolk.skin("medium", UvFolk.full(style, p))
				for j: float in [1e-12, -1e-12]:
					UvFolk.jitter = j
					var got := UvFolk.skin("medium", UvFolk.full(style, p))
					UvFolk.jitter = 0.0
					if got[0] != want[0] or _anchors(got[1]) != _anchors(want[1]):
						moved += 1
					n += 1
	ok(n > 100 and moved == 0, "trig nudged by +-1e-12 moves no pixel or anchor (%d of %d nudged frames moved)" % [moved, n])


# Anchors as text with every number an integer (the sidecar's JSON reads back as floats).
static func _anchors(a: Dictionary) -> String:
	var keys := a.keys()
	keys.sort()
	var out := ""
	for k: String in keys:
		out += k + "=" + (",".join((a[k] as Array).map(func(x: Variant) -> String: return str(int(x)))) if a[k] is Array else str(a[k])) + ";"
	return out


# The strips a pad is compared at: 0 is the committed strips (Util/folk.py bake and compose), UvDoll.PAD (what the game keeps either side
# of the cell: a thrust's or a lunge's blade reaches past it) is rendered by `Util/folk.py compose --pad` as the test runs.
func test_dressed_matches_python() -> void:
	var dir := DIR + "figures/"
	var tmp := ProjectSettings.globalize_path("user://zz_folk_pad_%d.png" % OS.get_process_id())
	for pad: int in [0, UvDoll.PAD]:
		var n := 0
		for f in DirAccess.get_files_at(dir):
			if not f.ends_with(".json"):
				continue
			var want: Image
			if pad == 0:
				want = _raw(dir + f.get_basename() + ".png")
			else:
				var said := []
				var code := OS.execute("python3", [ProjectSettings.globalize_path("res://Util/folk.py"), "compose", ProjectSettings.globalize_path(dir + f), "--out", tmp, "--pad", str(pad)], said, true)
				if code != 0:
					ok(code == -1 or code == 127, "folk.py compose --pad %d ran (%s)" % [pad, "".join(said).right(200)])
					break
				want = Image.load_from_file(tmp)
				want.convert(Image.FORMAT_RGBA8)
			var frames := UvFolk.compose(UvFigure.json(dir + f), pad)
			var diff := 0
			for i in frames.size():
				var img: Image = frames[i]
				for y in img.get_height():
					for x in img.get_width():
						var a := want.get_pixel(i * img.get_width() + x, y)
						var b := img.get_pixel(x, y)
						if (a.a8 != 0 or b.a8 != 0) and a.to_rgba32() != b.to_rgba32():
							diff += 1
			ok(frames.size() * (32 + 2 * pad) == want.get_width() and diff == 0, "%s at pad %d: dressed as Util/folk.py does, live effects too (%d pixels differ)" % [f, pad, diff])
			n += 1
		ok(n >= 2 or pad != 0, "folk figures found at pad %d (%d)" % [pad, n])
	DirAccess.remove_absolute(tmp)


func _doll() -> UvDoll:
	var d := UvDoll.new()
	d.figure = DIR + "figures/a-wanderer-ai.json"
	return d


func test_doll_plays_styles() -> void:
	var d := _doll()
	var f := d.frames()
	for n: String in ["idle", "walk", "walk_in", "walk_out", "run", "ready", "cast", "dodge", "flourish", "hurt", "attacking", "attacking!", "default"]:
		ok(f.has_animation(n), "a folk doll plays %s" % n)
	ok(f.get_frame_count("walk") == 8 and f.get_animation_loop("walk"), "its walk is 8 frames, looping")
	ok(d.held_class() == &"blade", "its sword is held: the blade's attacks play (%s)" % d.held_class())
	var still := f.get_frame_texture("idle", 0).get_image()
	d.style = &"heavy"
	var heavy := d.frames().get_frame_texture("walk", 0).get_image()
	d.style = &"steady"
	ok(heavy.get_data() != d.frames().get_frame_texture("walk", 0).get_image().get_data(), "another style walks another way")
	d.body = &"stout"
	ok(d.frames().get_frame_texture("idle", 0).get_image().get_data() != still.get_data(), "a stout body is another shape")
	var back := UvDoll.from_dict(d.to_dict())
	ok(back.style == &"steady" and back.body == &"stout", "its style and body keep through a save")


func test_live_effects() -> void:
	var d := _doll()
	var f := d.frames()
	var plain := f.get_frame_texture("walk", 1).get_image()
	var fx: Dictionary = UvFolk.effect("spike")["steps"][0]
	var winced := d.live_texture(&"walk", 1, fx)
	ok(winced != null and winced.get_image().get_data() != plain.get_data(), "a wince re-poses the walking frame")
	ok(d.live_texture(&"walk", 1, {}).get_image().get_data() == plain.get_data(), "no effect: the frame as the walk drew it")
	ok(d.live_texture(&"walk", 1, fx) == winced, "a live frame is made once and kept")
	for e: String in ["spike", "hit_left", "hit_right", "flinch"]:
		ok(not UvFolk.effect(e).get("steps", []).is_empty(), "the %s effect has steps" % e)


func test_lead_frames() -> void:
	var f := _doll().frames()
	ok(UvFolk.lead(f, &"idle", &"walk") == &"walk_in", "from standing a walk leads in")
	ok(UvFolk.lead(f, &"walk", &"idle") == &"walk_out", "a walk settles back to standing")
	ok(UvFolk.lead(f, &"walk", &"walk") == &"", "a walk going on needs no lead")
	ok(UvFolk.lead(f, &"idle", &"cast") == &"", "a cast starts at once")


func test_unit_leads_in_and_winces() -> void:
	var u: Unit = (load("res://Scenes/bellows.tscn") as PackedScene).instantiate()
	u.doll = _doll()
	tree.root.add_child(u)
	ok(u.sprite.sprite_frames.has_animation("walk_in"), "a unit with a folk doll has its lead-ins")
	u.animate(&"walk")
	ok(u.sprite.animation == &"walk_in", "from standing it steps into the walk first (%s)" % u.sprite.animation)
	u.sprite.stop()
	u.animate()  # the lead-in over (animation_finished calls this)
	ok(u.sprite.animation == &"walk", "then it walks (%s)" % u.sprite.animation)
	u.animate()
	ok(u.sprite.animation == &"walk_out", "and settles out of it (%s)" % u.sprite.animation)
	u.wince(&"spike")
	var fx := u.sprite.get_node_or_null(^"FolkFx") as FolkFx
	ok(fx != null and fx.texture != null and u.sprite.self_modulate.a == 0.0, "a wince draws over the playing frame")
	if fx:
		fx._process(1.0)
	ok(u.sprite.self_modulate.a == 1.0, "and hands back when it is over")
	u.free()


# A class's style (UvFolk.style_for, a style's `roles`): the most specific listed wins (further down its `like` chain), none is "".
# DollLook.dressed: the doll's own style first, then its unit's class's, then the figure's.
func test_class_style() -> void:
	var rig := {"styles": {
		"grunt": {"like": "general", "roles": ["fighter"]}, "brute": {"like": "grunt", "roles": ["fighter", "berserker"]},
		"general": {"roles": ["fighter", "paladin"]}, "twin": {"roles": ["paladin"]}, "odd": {"roles": ["bard"]}, "loop": {"like": "loop", "roles": ["spin"]}}}
	for c: Array in [["paladin", "general"], ["fighter", "brute"], ["berserker", "brute"], ["bard", "odd"], ["spin", "loop"], ["rogue", ""], ["", ""]]:
		ok(UvFolk.style_for(c[0], rig) == c[1], "%s plays %s (%s)" % [c[0], c[1], UvFolk.style_for(c[0], rig)])
	var st: Dictionary = UvFolk.R()["styles"]
	var was := {}  # every real style's roles, held aside so only heavy claims a class while this runs (class styles list fighter, bard...)
	for k: String in st:
		if (st[k] as Dictionary).has("roles"):
			was[k] = (st[k] as Dictionary)["roles"]
			(st[k] as Dictionary).erase("roles")
	(st["heavy"] as Dictionary)["roles"] = ["fighter"]
	UvFolk._roled.clear()
	var u: Unit = (load("res://Scenes/bellows.tscn") as PackedScene).instantiate()
	u.role = load("res://Roles/fighter.tres")
	u.doll = _doll()
	ok((DollLook.dressed(u) as UvDoll).style == &"heavy" and (u.doll as UvDoll).style == &"", "its class's style dresses it, the doll itself untouched")
	(u.doll as UvDoll).style = &"nimble"
	ok((DollLook.dressed(u) as UvDoll).style == &"nimble", "a style it was given wins over its class's")
	u.role = load("res://Roles/bard.tres")
	(u.doll as UvDoll).style = &""
	ok((DollLook.dressed(u) as UvDoll).style == &"", "a class with no style keeps the figure's")
	(st["heavy"] as Dictionary).erase("roles")
	for k: String in was:
		(st[k] as Dictionary)["roles"] = was[k]
	UvFolk._roled.clear()
	u.free()


# A look made anew at run time (a wound) composes only what plays now and the rest as it comes to play (DollLook.watch), each frame as
# a whole compose draws it: a wound shows at once, not after the figure's every frame.
func test_wound_composes_as_it_plays() -> void:
	var u: Unit = (load("res://Scenes/bellows.tscn") as PackedScene).instantiate()
	var d := _doll()
	d.dye = {"armor": "#5a3b2c"}  # a look no other test made
	u.doll = d
	tree.root.add_child(u)
	u.wound(&"skin", 6.0)
	var f := u.sprite.sprite_frames
	ok(f.has_meta(&"folk_later") and not (f.get_meta(&"folk_later")["keys_of"] as Dictionary).has(String(u.sprite.animation)), "only what plays is composed at once (%s)" % u.sprite.animation)
	u.sprite.play(&"cast")
	var want := (DollLook.dressed(u) as UvDoll).images_of("cast")
	var same := want.size() == f.get_frame_count(&"cast")
	for i in want.size():
		same = same and f.get_frame_texture(&"cast", i).get_image().get_data() == want[i].get_data()
	ok(same, "what it comes to play is composed before it shows, as a whole compose draws it")
	u.free()


# An off-hand prop (rig anchored.offhand) lands on the hand the weapon doesn't hold, its grip on that hand's anchor, and nowhere else: under
# the body when that arm is in the frame's back, over it (and the head) otherwise. A sword leaves it the near hand (l), a bow the far (r).
func test_offhand_at_its_hand() -> void:
	var shield := "Assets/parts/offhand/round_shield-nne-ai.png"
	var O := PartData.v2(UvFolk.R()["origin"])
	for weapon: String in ["Assets/parts-sample/duelist-sword-nne-ai.png", "Assets/parts/weapon/bow-n-ai.png"]:
		var bare := UvFigure.json(DIR + "figures/a-wanderer-ai.json").duplicate(true)
		bare["weapon"] = weapon
		var fig := bare.duplicate(true)
		fig["offhand"] = shield
		var ctx := UvFolk.prepare(fig)
		var ctx0 := UvFolk.prepare(bare)
		var hand := "r" if weapon.contains("bow") else "l"
		var arm := "a" + hand
		var A := UvFolk.anims("steady")
		var stray := 0
		var off := 0
		var n := [0, 0]
		var covered := 0
		var over_body := 0
		var k := 0
		for name: String in ["idle", "walk", "run", "ready", "attack", "hurt", "dodge", "flourish", "guard"]:  # no magic energy tinting over them
			for p: Dictionary in A.get(name, {}).get("frames", []):
				k += 1
				if k % 3 != 0:
					continue
				for behind: bool in [false, true]:
					var pose := UvFolk.full("steady", p).duplicate(true)
					pose.erase("over")
					var back: Array = (pose.get("back", []) as Array).duplicate()
					back.erase(arm)
					if behind:
						back.append(arm)
					pose["back"] = back
					var img := UvFolk.frame(fig, ctx, pose)
					var img0 := UvFolk.frame(bare, ctx0, pose)
					var at := O + PartData.v2(UvFolk.skinned(FolkBuild.body_of(fig), pose)[1]["hand_" + hand])
					var prop := UvFolk.prop_pixels(shield, 0, ctx["chosen"])
					var on := {}
					for q: Vector2i in prop:
						var x := q + at
						if x.x < 0 or x.y < 0 or x.x >= img.get_width() or x.y >= img.get_height():
							continue
						on[x] = true
						var got := img.get_pixelv(x).to_rgba32()
						var under := img0.get_pixelv(x)
						if got == (prop[q] as Color).to_rgba32():
							if under.a8 != 0 and got != under.to_rgba32():
								over_body += int(not behind)
						elif behind and got == under.to_rgba32() and under.a8 != 0:
							covered += 1
						else:
							off += 1
					for y in img.get_height():
						for x in img.get_width():
							if not on.has(Vector2i(x, y)) and img.get_pixel(x, y) != img0.get_pixel(x, y):
								stray += 1
					n[int(behind)] += 1
		ok(n[0] > 3 and n[1] > 3 and off == 0 and stray == 0, "a prop with a %s sits on hand_%s's anchor and nowhere else (%d front, %d behind frames; %d px off it, %d stray)" % [weapon.get_file(), hand, n[0], n[1], off, stray])
		ok(covered > 0 and over_body > 0, "with a %s it goes under the body with its arm in back (%d px covered), over it in front (%d px over the body)" % [weapon.get_file(), covered, over_body])
