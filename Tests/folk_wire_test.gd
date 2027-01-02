extends Test

# Battle units on the live part tree (Unit.live_folk, the project setting gambeson/folk/live_tree; FolkTree.follow, isolated): a unit
# with the switch on draws its folk figure as live parts that follow its sprite frame for frame, and shows the same pixels as the baked
# SpriteFrames; its parts draw as one block (z 0, in child order), so two overlapping units never interleave; off, nothing changes.

const FIGS := ["t0-tavern-ai", "g-wizard-gray-ai", "h-wizard-fire-ai", "j-cleric-sun-ai", "k-warlock-violet-ai", "k-warlock-horned-ai"]


func _unit(fig: String, live := true) -> Unit:
	var u := Battle.from_role(lancin, load("res://Roles/fighter.tres"), "Folk")
	var d := UvDoll.new()
	d.figure = "res://Assets/uv/folk/figures/%s.json" % fig
	u.doll = d
	u.live_folk = live
	tree.root.add_child(u)
	return u


# What the unit's tree shows, put down as the GPU draws it (each visible part in child order, through its node transforms), in the
# sprite's frame image coordinates (48 x 32, centred on the sprite).
static func shown(u: Unit) -> Image:
	var tex := u.sprite.sprite_frames.get_frame_texture(u.sprite.animation, u.sprite.frame)
	var sz := Vector2i(tex.get_size())
	var img := Image.create_empty(sz.x, sz.y, false, Image.FORMAT_RGBA8)
	var origin := -Vector2(sz) / 2.0
	var to_sprite := u.sprite.get_global_transform().affine_inverse()
	for c: Node in u.folk_tree.get_children():
		var sp := c as Sprite2D
		if not sp or not sp.visible or not sp.texture:
			continue
		var x := to_sprite * sp.get_global_transform()
		var src := sp.texture.get_image()
		for ty in src.get_height():
			for tx in src.get_width():
				var col := src.get_pixel(tx, ty)
				if col.a8 == 0:
					continue
				var a := x * (sp.offset + Vector2(tx, ty))
				var b := x * (sp.offset + Vector2(tx + 1, ty + 1))
				var at := Vector2i((Vector2(minf(a.x, b.x), minf(a.y, b.y)) - origin).round())
				if at.x >= 0 and at.y >= 0 and at.x < sz.x and at.y < sz.y:
					img.set_pixelv(at, img.get_pixelv(at).blend(col))
	return img


static func _differ(a: Image, b: Image, skip := {}) -> int:
	var n := 0
	for y in a.get_height():
		for x in a.get_width():
			if a.get_pixel(x, y).to_rgba32() != b.get_pixel(x, y).to_rgba32() and not skip.has(Vector2i(x, y)):
				n += 1
	return n


# The pixels the baked frame leaves see-through under a tattered hem (UvFolk.frame: a skirt texel with no cloth there draws nothing, so
# the shin and staff behind it vanish; the tree draws them: HOOKS.md), with the shading beside them, in the frame image's coordinates.
static func torn_holes(u: Unit, flip: bool) -> Dictionary:
	var fig := u.folk_tree.fig
	var ctx := u.folk_tree.ctx
	if not ctx.has("skirt_img"):
		return {}
	var fr: Array = (u.folk_tree.host_tables[String(u.sprite.animation)] as Dictionary)["frames"]
	var sub: Dictionary = fr[u.sprite.frame]
	var pose := FolkTreePose.dressed_pose(ctx, UvFolk.pose_of(fig, sub))
	var cloth: Image = ctx["skirt_img"]
	var out := {}
	var w := int(UvFolk.R()["cell"]) + 2 * UvDoll.PAD
	for k: Vector2i in UvFolk.skinned(FolkBuild.body_of(fig), pose)[0]:
		var t3: Vector3i = UvFolk.skinned(FolkBuild.body_of(fig), pose)[0][k]
		if (t3.z & UvFolk.SKIRT) != 0 and (t3.x >= cloth.get_width() or t3.y >= cloth.get_height() or cloth.get_pixel(t3.x, t3.y).a8 == 0):
			var x := k.x + UvDoll.PAD
			var at := Vector2i(w - 1 - x if flip else x, k.y)
			for d: Vector2i in [Vector2i.ZERO, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN]:  # and the shading beside it, which reads it
				out[at + d] = true
	return out


func test_live_tree_matches_baked_frames() -> void:
	FolkFacing.enabled = false  # the baked frames draw the old head: the facing model (folk_facing.gd) is the live tree's own
	FolkTree.forget()
	var lines: Array = []
	var total := 0
	var frames := 0
	var torn := 0
	for fn: String in FIGS:
		var u := _unit(fn)
		ok(u.folk_tree != null and u.folk_tree.isolated and u.sprite.self_modulate.a == 0.0, "%s: on the live tree, its baked frame hidden" % fn)
		for flip in [false, true]:
			u.sprite.flip_h = flip
			for an: String in ["idle", "walk"]:
				var n := DollLook.resolve(u.sprite.sprite_frames, StringName(an))
				UvFolk.ensure(u.sprite.sprite_frames, n)
				u.sprite.play(n)
				var bad := 0
				for i in u.sprite.sprite_frames.get_frame_count(n):
					u.sprite.frame = i
					u.folk_tree.sync_host()
					var sub: Dictionary = (u.folk_tree.host_tables[String(n)] as Dictionary)["frames"][i]  # the sprite plays a timing track now
					var baked := UvFolk.sub_image(u.folk_tree.fig, UvFolk.prepare(u.folk_tree.fig), sub, UvDoll.PAD)  # (FolkRuntime.clock): bake it here
					baked.convert(Image.FORMAT_RGBA8)
					if flip:
						baked.flip_x()  # the sprite flips it as it draws
					var holes := torn_holes(u, flip)
					bad += _differ(shown(u), baked, holes)
					torn += _differ(shown(u), baked) - _differ(shown(u), baked, holes)
					frames += 1
				total += bad
				lines.append("%s %s%s: %d px differ" % [fn, an, " flipped" if flip else "", bad])
		u.free()
	FolkFacing.enabled = true
	FolkTree.forget()
	print("  live tree vs baked:\n    " + "\n    ".join(lines) + "\n    (and %d px where the baked frame is see-through under a tattered hem, which the tree fills)" % torn)
	ok(total == 0 and frames > 40, "the live tree shows the baked frames' pixels, idle and walk, both ways (%d px differ over %d frames)" % [total, frames])


func test_parts_draw_as_one_block() -> void:
	var a := _unit("g-wizard-gray-ai")
	var b := _unit("j-cleric-sun-ai")
	b.position = a.position + Vector2(6, 0)  # overlapping
	for u: Unit in [a, b]:
		var parts := u.folk_tree.find_children("*", "Sprite2D", true, false)
		ok(parts.size() > 15 and parts.all(func(s: Sprite2D) -> bool: return s.z_index == 0 and s.z_as_relative and s.get_parent() == u.folk_tree),
				"every part a child of its own tree at z 0: drawn in child order, one unit after the other (%d parts)" % parts.size())
		ok(parts.all(func(s: Sprite2D) -> bool: return s.use_parent_material) and u.folk_tree.use_parent_material, "its parts take the unit's shader (saturation, hit flash)")
	var order: Array = a.folk_tree.get_children().filter(func(c: Node) -> bool: return c is Sprite2D and (c as Sprite2D).visible).map(func(c: Node) -> String: return String(c.name))
	var want: Array = a.folk_tree.current["layers"].filter(func(L: Dictionary) -> bool: return L.has("tex")).map(func(L: Dictionary) -> String: return String(L["name"]).replace(":", "_"))
	ok(order == want, "child order is the pose's draw order")
	a.free()
	b.free()


func test_switch_off_and_on() -> void:
	ProjectSettings.set_setting(Unit.LIVE_SETTING, false)  # the live tree is the default now (docs/folk/runtime.md): off is the fallback
	var u := _unit("t0-tavern-ai", false)
	ok(u.folk_tree == null and u.sprite.self_modulate.a == 1.0 and not FolkRuntime.is_clock(u.sprite.sprite_frames), "off: the baked frames as before")
	u.live_folk = true
	u._live_tree()
	ok(u.folk_tree != null, "on at run time")
	var sig := u._tree_sig
	u.wound(&"torso")
	ok(u._tree_sig != sig, "a wound dresses the tree anew")
	u.live_folk = false
	u._live_tree()
	ok(u.folk_tree == null and u.sprite.self_modulate.a == 1.0 and not FolkRuntime.is_clock(u.sprite.sprite_frames), "off again: the tree gone, the baked frame shown")
	ProjectSettings.set_setting(Unit.LIVE_SETTING, null)
	var v := _unit("t0-tavern-ai", false)
	ok(v.folk_tree != null and FolkRuntime.is_clock(v.sprite.sprite_frames), "by default every folk unit is on the tree, its sprite a timing track")
	u.free()
	v.free()
