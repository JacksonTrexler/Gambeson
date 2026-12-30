extends Test

# addons/paperdoll's component figure (PrefabDoll, docs/sprite-components.md): a ramp swap keeps each pixel's tone, a held weapon's grip rides the
# arm's hand point through every pose and frame, a weapon's other orientations are flips of its rest drawing, a helmet that covers the face
# hides it, and an equipped part dresses a prefab unit (its weapon's class picks the attack).


func px_part(slot: StringName, pixels: Dictionary, side := {}) -> SpritePart:
	var size: Vector2i = Vector2i(24, 24) if slot == &"weapon" else PartData.slot(slot)["size"]
	var img := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	for k: Vector2i in pixels:
		img.set_pixelv(k, pixels[k])
	var p := SpritePart.new()
	p.slot = slot
	p.texture = ImageTexture.create_from_image(img)
	p.sidecar = {"slot": slot, "materials": {}}.merged(side)
	return p


func find(img: Image, c: Color) -> Vector2i:
	for y in img.get_height():
		for x in img.get_width():
			if img.get_pixel(x, y) == c:
				return Vector2i(x, y)
	return Vector2i(-1, -1)


# The index of the ramp's tone nearest c (within the sample's brush noise), or -1.
func tone_of(c: Color, ramp: Array[Color]) -> int:
	var best := -1
	var gap := 0.05
	for i in ramp.size():
		var d := maxf(maxf(absf(c.r - ramp[i].r), absf(c.g - ramp[i].g)), absf(c.b - ramp[i].b))
		if d < gap:
			gap = d
			best = i
	return best


func test_ramp_swap_keeps_tones() -> void:
	var doll: PrefabDoll = load("res://Dolls/prefab_journeyer.tres").duplicate()
	var tan := PartData.ramp("skin", "tan")
	var moss := PartData.ramp("cloth", "moss")
	var before := doll.frame_image({})
	doll.ramps = {"skin": "umber", "cloth": "wine"}
	var after := doll.frame_image({})
	var umber := PartData.ramp("skin", "umber")
	var wine := PartData.ramp("cloth", "wine")
	var seen := {}
	var bad := 0
	for y in before.get_height():
		for x in before.get_width():
			var a := before.get_pixel(x, y)
			var b := after.get_pixel(x, y)
			if a == b:
				continue
			var from := tone_of(a, tan) if tone_of(a, tan) >= 0 else tone_of(a, moss)
			var to: int = umber.find(b) if umber.has(b) else wine.find(b)
			if from < 0 or from != to or (seen.has(a) and seen[a] != b):
				bad += 1
			seen[a] = b
	ok(seen.size() >= 4 and bad == 0, "a ramp swap moves each skin and cloth pixel to the same tone index of the new ramp (%d recolored, %d off)" % [seen.size(), bad])
	var order := seen.keys().filter(func(c: Color) -> bool: return tone_of(c, tan) >= 0)
	order.sort_custom(func(a: Color, b: Color) -> bool: return a.v < b.v)
	var vs: Array = order.map(func(c: Color) -> float: return seen[c].v)
	var sorted := vs.duplicate()
	sorted.sort()
	ok(vs == sorted, "so the shading still runs dark to light")


func test_grip_follows_the_hand() -> void:
	var blue := Color.BLUE
	var green := Color.GREEN
	var doll := PrefabDoll.new()
	doll.torso = px_part(&"torso", {Vector2i(0, 0): Color.WHITE})
	doll.arm_r = px_part(&"arm_r", {Vector2i(0, 0): blue}, {"hands": {"down": [2, 5]}})
	doll.weapon = px_part(&"weapon", {PartData.grip(): green}, {"class": "blade"})
	var by_pose := {"down": Vector2i(2, 5), "up": Vector2i(2, -5), "out": Vector2i(5, 2), "fwd": Vector2i(2, 5)}  # (fwd stays down: no hand-drawn frame) the grip from the arm's shoulder pixel: the hand rides the arm
	var frames := 0
	var off: Array[String] = []
	for table in ["attack.blade", "cast", "celebrate"]:
		for f: Dictionary in PartData.animation(table)["frames"]:
			var img := doll.frame_image(f)
			var pose := String(f.get("arm_r", {}).get("pose", "down"))
			var shoulder := find(img, blue)
			var grip := find(img, green)
			frames += 1
			if grip != shoulder + by_pose[pose]:
				off.append("%s %s: grip %s, shoulder %s" % [table, pose, grip, shoulder])
	ok(frames == 12 and off.is_empty(), "the grip stays on the hand point in every pose of every frame: %s" % "; ".join(off))


func test_orientations_are_flips_of_the_rest_drawing() -> void:
	var sword: SpritePart = load("res://Assets/parts-sample/duelist-sword-nne-ai.tres")
	var rest := PartOps.pixels(sword.image())
	var ops := PartOps.orient_ops("nne")
	ok(ops.size() == 8 and PartOps.orient_ops("n").size() == 4, "a sword has eight orientations, an upright bow four")
	var wrong: Array[String] = []
	for o: String in ops:
		var img := Image.load_from_file("res://Assets/parts-sample/duelist-sword-%s-ai.png" % o)
		var made := PartOps.turns(rest, ops[o], PartData.grip())
		var drawn := PartOps.pixels(img)
		var same := made.size() == drawn.size() and made.keys().all(func(k: Vector2i) -> bool: return drawn.has(k) and drawn[k] == made[k])
		if not same and ops[o].size() > 0:
			# the sample PNGs lose pixels that left their 24x24 canvas: the rest of the canvas must agree
			same = drawn.keys().all(func(k: Vector2i) -> bool: return made.has(k) and made[k] == drawn[k])
		if not same:
			wrong.append(o)
	ok(wrong.is_empty(), "each derived orientation is the user's sample file: %s" % ", ".join(wrong))
	# a class's drawn diagonal (weapons.json drawn: blade ne) is its own drawing, and its flips make the other three
	var both := ["nne", "ne"]
	ok(PartOps.orient_source(both, "ne") == ["ne", []] and PartOps.orient_source(both, "se") == ["ne", ["v"]] and PartOps.orient_source(both, "nnw")[0] == "nne", "a drawn diagonal makes ne, nw, se and sw; the rest still comes from the rest drawing")
	ok(PartOps.orient_source(["nne"], "ne") == ["nne", []], "a blade with no diagonal drawn swings at the nearest orientation it has")


# The tuned frame tables keep the whole figure, swing and all, on its 32 px tile (no pixel drawn past the cell).
func test_frames_stay_in_the_cell() -> void:
	var doll: PrefabDoll = load("res://Dolls/prefab_duelist.tres")
	var spilled: Array[String] = []
	var cache := {}
	for n: String in doll.shown_animations():
		var stats := {}
		for f: Dictionary in PartData.animation(n).get("frames", []):
			doll.frame_image(f, cache, stats)
		if stats.get("spill", 0):
			spilled.append("%s (%d px)" % [n, stats["spill"]])
	ok(spilled.is_empty(), "no frame of the duelist leaves its cell: %s" % ", ".join(spilled))


func test_helmet_covers_the_face() -> void:
	var skin := Color.RED
	var hair := Color.GREEN
	var doll := PrefabDoll.new()
	doll.head = px_part(&"head", {Vector2i(2, 2): skin})
	doll.hair = px_part(&"hair", {Vector2i(2, 2): hair})
	var helmet := px_part(&"helmet", {Vector2i(5, 5): Color.BLACK}, {"covers": "none"})
	doll.helmet = helmet
	var img := doll.frame_image({})
	ok(find(img, skin).x >= 0 and find(img, hair).x >= 0 and find(img, Color.BLACK).x >= 0, "a circlet leaves the head and hair showing")
	helmet.sidecar["covers"] = "hair"
	img = doll.frame_image({})
	ok(find(img, skin).x >= 0 and find(img, hair).x < 0, "a helmet over the hair hides it")
	helmet.sidecar["covers"] = "full"
	img = doll.frame_image({})
	ok(find(img, skin).x < 0 and find(img, hair).x < 0 and find(img, Color.BLACK).x >= 0, "a full helm hides the head and hair too")


# A head pose or face is the head's own drawing of it (back, back-mouth_open); a head that lacks one keeps its rest drawing, moved by
# the pose's offset (anims.json head_poses), so any head plays a roar.
func test_head_poses_fall_back_to_the_rest_drawing() -> void:
	var rest := Color.RED
	var drawn := Color.BLUE
	var doll := PrefabDoll.new()
	var head := px_part(&"head", {Vector2i(3, 3): rest})
	doll.head = head
	var back := {"head": {"pose": "back"}}
	var roar := {"head": {"pose": "back", "face": "mouth_open"}}
	var at := find(doll.frame_image({}), rest)
	ok(find(doll.frame_image(back), rest) == at + PartData.head_pose_d("back") and PartData.head_pose_d("back") != Vector2i.ZERO, "a head with no back drawn tips back by its offset")
	var img := Image.create_empty(8, 8, false, Image.FORMAT_RGBA8)
	img.set_pixel(3, 2, drawn)
	head.poses = {&"back-mouth_open": ImageTexture.create_from_image(img)}
	ok(find(doll.frame_image(roar), drawn) == at + Vector2i(0, -1) and find(doll.frame_image(roar), rest).x < 0, "a drawn back-mouth_open shows as drawn, unmoved")
	ok(find(doll.frame_image(back), rest) == at + PartData.head_pose_d("back"), "and a pose it lacks still falls back")


func test_unit_wears_equipped_parts() -> void:
	villagers_only()
	var u := v(1)
	u.doll = load("res://Dolls/prefab_journeyer.tres")
	u._show_look()
	ok(u.sprite.sprite_frames.has_animation(&"attacking") and u.sprite.animation == &"waiting" and u.sprite.sprite_frames.get_frame_count(&"waiting") == 2, "a prefab unit plays the animations Unit does")
	var bare := u.sprite.sprite_frames.get_frame_texture(&"attacking", 1).get_image()
	var axe := px_part(&"weapon", {PartData.grip(): Color.GREEN, PartData.grip() - Vector2i(0, 5): Color.GREEN}, {"class": "heavy"})
	var it := Item.new()
	it.slot = "weapon"
	it.parts = [axe]
	u.equip(it)
	var armed := u.sprite.sprite_frames.get_frame_texture(&"attacking", 1).get_image()
	ok(find(armed, Color.GREEN).x >= 0 and find(bare, Color.GREEN).x < 0, "an equipped weapon part shows in its hand")
	ok((u.doll as PrefabDoll).wearing([axe]).attack_set() == "heavy" and (u.doll as PrefabDoll).attack_set() == "unarmed", "and its class picks the attack animation: heavy, where bare hands punch")


# Every body type is the same figure reshaped at its seams (never scaled), and it stands on the ground row: the feet's last row is O's row
# (row 30 of a 32 cell, 46 of the large 48), in every frame whatever the body's leg length.
func test_every_body_stands_on_the_ground() -> void:
	var bodies := PartData.bodies()
	ok(bodies.size() == 5, "small, stout, medium, lanky and large")
	for b in bodies:
		var doll: PrefabDoll = load("res://Dolls/prefab_duelist.tres").duplicate()
		doll.body = StringName(b)
		var cell := PartData.cell(doll.body)
		var feet := -1
		for img in doll.animation_images("idle"):
			for y in range(img.get_height() - 1, -1, -1):
				var row := false
				for x in img.get_width():
					row = row or img.get_pixel(x, y).a > 0.5
				if row:
					feet = maxi(feet, y)
					break
		ok(feet == cell - 2, "%s: feet on row %d (cell %d)" % [b, feet, cell])


# A used skill's tags pick the action a figure plays (anims.json actions, DollLook.action): an attack strikes, a berserker's buff roars, a
# hop starts up, anything unmatched casts; a figure without that action's frames strikes as every unit did.
func test_skill_tags_pick_the_action() -> void:
	villagers_only()
	var u := v(1)
	var strike: Skill = load("res://Skills/strike.tres")
	var wind: Skill = load("res://Skills/second_wind.tres")
	ok(DollLook.action(u, strike) == &"attacking" and DollLook.action(u, load("res://Skills/hop.tres")) == &"jump" and DollLook.action(u, wind) == &"cast", "strike attacks, a jump jumps (a figure without it plays alert: fallbacks), a self-buff with no rule casts (the fallback)")
	var was := u.role
	u.role = load("res://Roles/berserker.tres")
	ok(DollLook.action(u, wind) == &"roar" and DollLook.action(u, strike) == &"attacking", "a berserker's buff roars; its strike still strikes")
	ok(not u.sprite.sprite_frames.has_animation(&"roar") and u.animate(&"roar") == u.animate(&"attacking"), "a unit whose frames have no roar plays what a strike does, as before")
	u.doll = load("res://Dolls/prefab_duelist.tres")
	u._show_look()
	ok(u.animate(&"roar") == &"roar" and u.sprite.sprite_frames.get_frame_count(&"roar") == 4, "a dressed figure roars")
	u.role = was
