extends Test

# Folk material tags (docs/folk/materials.md): each look tag changes only its part's pixels, and a little; untagged figures draw as ever;
# drips run frame by frame; rigid, bouncy and flowing bend the hair's jostle; fabric trails behind the way the body moves; a doll keeps
# its tags through a save; a unit's wounds bleed and its wet boots dry. (folk_test checks d-materials-ai.json against Util/folk.py.)

const FIG := "res://Assets/uv/folk/figures/a-wanderer-ai.json"
const TABARD := "Assets/uv/pieces/folk/tabard-ai.png"


func _fig(tags := {}, more: Array = []) -> Dictionary:
	var f := UvFigure.json(FIG).duplicate(true)
	f["textures"] = (f["textures"] as Array) + more
	if not tags.is_empty():
		f["material_tags"] = tags
	return f


func _pose(anim: String, k: int) -> Dictionary:
	return UvFolk.full("steady", UvFolk.anims("steady")[anim]["frames"][k])


# [image, ctx] of a figure's frame.
func _draw(fig: Dictionary, anim: String, k: int, more := {}) -> Array:
	var ctx := UvFolk.prepare(fig)
	var pose := _pose(anim, k)
	pose.merge(more, true)
	return [UvFolk.frame(fig, ctx, pose, {"a": anim, "k": k}), ctx]


func _changed(a: Image, b: Image) -> Dictionary:
	var out := {}
	for y in a.get_height():
		for x in a.get_width():
			if a.get_pixel(x, y).to_rgba32() != b.get_pixel(x, y).to_rgba32():
				out[Vector2i(x, y)] = true
	return out


# The pixels the boots drew (their owner is the boots texture's index).
func _boots(ctx: Dictionary, fig: Dictionary) -> Dictionary:
	var bi: int = (fig["textures"] as Array).find("Assets/uv/pieces/folk/boots-low-ai.png")
	var out := {}
	var own: Dictionary = ctx.get("_own", {})
	for p: Vector2i in own:
		if (own[p] as Vector3i).x == bi:
			out[p] = true
	return out


func test_untagged_draws_as_ever() -> void:
	var plain: Image = _draw(_fig(), "walk", 1)[0]
	ok(FolkMaterials.owners(_fig(), UvFolk.prepare(_fig())) == null, "an untagged figure keeps no owners")
	var none: Image = _draw(_fig({"boots": []}), "walk", 1)[0]
	ok(_changed(plain, none).is_empty(), "empty tags draw as ever")
	var absent: Image = _draw(_fig({"helmet": ["soaked"]}), "walk", 1)[0]
	ok(_changed(plain, absent).is_empty(), "a tag on a part it doesn't wear changes nothing")


func test_look_tags_touch_only_their_part() -> void:
	var plain: Image = _draw(_fig(), "walk", 1)[0]
	for tag: String in ["drained", "dirty", "soaked", "damp", "metallic", "clean"]:
		var fig := _fig({"boots": [tag]})
		var got: Array = _draw(fig, "walk", 1)
		var boots := _boots(got[1], fig)
		var ch := _changed(plain, got[0])
		var inside := true
		var most := 0
		for p: Vector2i in ch:
			inside = inside and boots.has(p)
			var a := plain.get_pixelv(p)
			var b := (got[0] as Image).get_pixelv(p)
			most = maxi(most, maxi(absi(a.r8 - b.r8), maxi(absi(a.g8 - b.g8), absi(a.b8 - b.b8))))
		ok(not boots.is_empty() and inside, "%s changes only the boots' pixels (%d of %d)" % [tag, ch.size(), boots.size()])
		if tag != "clean":
			ok(not ch.is_empty(), "%s shows" % tag)
		if tag == "metallic":
			ok(ch.size() <= 2, "metallic: one glint and a softer one (%d)" % ch.size())
		elif tag in ["dirty", "damp"]:
			ok(ch.size() < boots.size(), "%s: only some of its texels (%d of %d)" % [tag, ch.size(), boots.size()])
		if tag != "metallic":
			ok(most <= 64, "%s is subtle (at most %d a channel)" % [tag, most])
	var wet: Image = _draw(_fig({"*": ["soaked", "-soaked"]}), "walk", 1)[0]
	ok(_changed(plain, wet).is_empty(), "a -tag takes the tag away")


func test_metallic_glint_moves_with_tilt() -> void:
	var fig := _fig({"boots": ["metallic"]})
	var plain: Image = _draw(_fig(), "idle", 0)[0]
	var marks := []
	for t: int in [4, 0, 8]:
		var got: Image = _draw(fig, "idle", 0, {"tilt": t})[0]
		var p2: Image = _draw(_fig(), "idle", 0, {"tilt": t})[0]
		var ch := _changed(p2, got).keys()
		ch.sort()
		marks.append(ch)
	ok(marks[1] != marks[2], "the glint slides along the part as the head tilts one way or the other (%s / %s)" % [marks[1], marks[2]])
	ok(not _changed(plain, _draw(_fig(), "idle", 0)[0]).size(), "the same frame draws the same")


func test_drips_run_frame_by_frame() -> void:
	var fig := _fig({"boots": ["dripping"]})
	var ctx := UvFolk.prepare(fig)
	var plainctx := UvFolk.prepare(_fig())
	var pose := _pose("idle", 0)
	var seen := {}
	var off := false
	for k in 8:
		var a := UvFolk.frame(fig, ctx, pose, {"a": "idle", "k": k})
		var b := UvFolk.frame(_fig(), plainctx, pose, {"a": "idle", "k": k})
		var ch := _changed(b, a)
		var boots := _boots(ctx, fig)
		var key := ch.keys()
		key.sort()
		seen[str(key)] = true
		ok(ch.size() <= 2 * int(FolkMaterials.conf()["drip"]["drops"]), "frame %d: a few drops (%d pixels)" % [k, ch.size()])
		for p: Vector2i in ch:
			if not boots.has(p):
				off = true
	ok(seen.size() >= 3, "the drops move from frame to frame (%d different)" % seen.size())
	var blood := _fig({"head": ["bleeding"]})
	var bctx := UvFolk.prepare(blood)
	var bimg := UvFolk.frame(blood, bctx, pose, {"a": "idle", "k": 0})
	var red := false
	var pimg := UvFolk.frame(_fig(), plainctx, pose, {"a": "idle", "k": 0})
	for p: Vector2i in _changed(pimg, bimg):
		var c := bimg.get_pixelv(p)
		red = red or (c.r8 > c.g8 + 20 and c.r8 > c.b8 + 20)
	ok(red, "a bleeding head's beads are red")
	# some drops fall off the bottom: over a whole cycle a drip pixel shows below the boots
	for k in range(8, 24):
		var a := UvFolk.frame(fig, ctx, pose, {"a": "idle", "k": k})
		var b := UvFolk.frame(_fig(), plainctx, pose, {"a": "idle", "k": k})
		for p: Vector2i in _changed(b, a):
			if not _boots(ctx, fig).has(p):
				off = true
	ok(off, "now and then a drop falls off the bottom")


func test_hair_motion_tags() -> void:
	var cases := [[["rigid"], ["up", 2], 1], [["bouncy"], ["up", 2], 3], [["flowing"], ["left", 1], 2], [["flowing"], ["down", 1], 0],
		[["rigid"], ["up", 1], 0]]
	for c: Array in cases:
		var fig := _fig({"hair": c[0]})
		var j: Variant = FolkMaterials.hair_of(fig, UvFolk.prepare(fig), {"hair": c[1]}, FolkMaterials.HAIR)
		ok(j is Array and int(j[1]) == int(c[2]) and String(j[0]) == String(c[1][0]), "%s hair: %s jostles %s (%s)" % [c[0], c[1], c[2], j])
	var b := _fig({"hair": ["bouncy"]})
	var lifted: Variant = FolkMaterials.hair_of(b, UvFolk.prepare(b), {"gravity": "low"}, FolkMaterials.HAIR)
	ok(lifted is Array and String(lifted[0]) == "up" and int(lifted[1]) == 1, "bouncy hair lifts on a landing frame that says nothing (%s)" % [lifted])
	ok(FolkMaterials.hair_of(_fig(), UvFolk.prepare(_fig()), {"hair": ["up", 2]}, FolkMaterials.HAIR)[1] == 2, "untagged hair as the frame says")
	var plain: Image = _draw(_fig(), "walk", 1)[0]
	ok(not _changed(plain, _draw(_fig({"hair": ["bouncy"]}), "walk", 1)[0]).is_empty(), "bouncy hair draws further out")
	ok(not _changed(plain, _draw(_fig({"hair": ["rigid"]}), "walk", 1)[0]).is_empty(), "rigid hair draws less far")


func test_fabric_trails_behind() -> void:
	var fig := _fig({"over": ["fabric"]}, [TABARD])
	var ti := (fig["textures"] as Array).size() - 1
	var still: Array = _draw(fig, "run", 3, {"vel": 0.0})  # the same frame, not moving: the tabard as drawn
	var plain: Image = still[0]
	var rows := {}  # row -> [leftmost, rightmost] tabard pixel
	var own: Dictionary = still[1]["_own"]
	for p: Vector2i in own:
		if (own[p] as Vector3i).x == ti:
			rows[p.y] = [mini(p.x, rows[p.y][0]), maxi(p.x, rows[p.y][1])] if rows.has(p.y) else [p.x, p.x]
	ok(not rows.is_empty(), "the tabard is drawn")
	var got: Image = _draw(fig, "run", 3)[0]
	var ch := _changed(plain, got)
	ok(not ch.is_empty(), "a running figure's tabard trails (%d pixels)" % ch.size())
	var behind := true
	for p: Vector2i in ch:
		behind = behind and rows.has(p.y) and p.x < rows[p.y][0]
	ok(behind, "it trails behind its own rows (to the left) as it runs right")
	var top: int = rows.keys().min()
	ok(not ch.has(Vector2i(rows[top][0] - 1, top)), "its top row stays put")
	var ahead := true
	var n := 0
	for p: Vector2i in _changed(plain, _draw(fig, "run", 3, {"vel": -2.5})[0]):
		ahead = ahead and rows.has(p.y) and p.x > rows[p.y][1]
		n += 1
	ok(n > 0 and ahead, "moving left, it trails to the right (%d)" % n)
	ok(_changed(_draw(_fig({}, [TABARD]), "idle", 0)[0], _draw(fig, "idle", 0)[0]).is_empty(), "standing still it hangs as drawn")
	var lot := _changed(plain, _draw(_fig({"over": ["fabric", "flowing"]}, [TABARD]), "run", 3)[0]).size()
	var few := _changed(plain, _draw(_fig({"over": ["fabric", "rigid"]}, [TABARD]), "run", 3)[0]).size()
	ok(lot > ch.size() and few < ch.size(), "flowing trails further, rigid less (%d, %d, %d)" % [lot, ch.size(), few])


func test_doll_keeps_tags() -> void:
	var d := UvDoll.new()
	d.figure = FIG
	var plain := d.signature()
	var still := d.still()
	d.material_tags = {"boots": ["soaked"], "*": ["drained"]}
	ok(d.signature() != plain, "tags are part of the doll's signature")
	ok((d.spec()["material_tags"] as Dictionary).has("boots"), "the doll's tags reach its spec")
	ok(d.still().get_data() != still.get_data(), "its frames show them")
	var back := UvDoll.from_dict(d.to_dict())
	ok(back.material_tags.has("*") and String(back.material_tags["boots"][0]) == "soaked", "they keep through a save")
	var made := UvDoll._made.duplicate()
	UvDoll._made.clear()
	for i in UvDoll.MADE_MAX + 5:
		UvDoll._keep("probe%d" % i, SpriteFrames.new())
	ok(UvDoll._made.size() == UvDoll.MADE_MAX and not UvDoll._made.has("probe0") and UvDoll._made.has("probe%d" % (UvDoll.MADE_MAX + 4)), "composed looks are bounded: the oldest go")
	UvDoll._made = made
	var t := d.tagged({"skin": ["bleeding"]})
	ok(t != d and t.material_tags.has("skin") and not d.material_tags.has("skin"), "tagged() is a copy with more tags")
	d.species = &"dwarf"
	d.build = {"arm_w": 1}
	var ts := d.tagged({"skin": ["bleeding"]}).spec()
	ok(String(ts.get("species", "")) == "dwarf" and int(ts.get("build", {}).get("arm_w", 0)) == 1, "a wounded dwarf stays a dwarf, its build kept (%s %s)" % [ts.get("species"), ts.get("build")])


# What the unit shows: its live tree's drawing (the default), else its baked idle frame (review-9: the test read the sprite's frames,
# a blank timing track on the live tree, and passed only when an earlier test had left a baked unit's state behind).
static func _shown(u: Unit) -> Image:
	if u.folk_tree:
		return u.folk_tree.render()
	return u.sprite.sprite_frames.get_frame_texture("idle", 0).get_image()


func test_unit_wounds_and_wet_boots() -> void:
	var u: Unit = (load("res://Scenes/bellows.tscn") as PackedScene).instantiate()
	var d := UvDoll.new()
	d.figure = FIG
	u.doll = d
	tree.root.add_child(u)
	var dry := _shown(u)
	var dressed := [0]
	u.sprite.sprite_frames_changed.connect(func() -> void: dressed[0] += 1)
	u.wet(&"boots", 10.0)
	ok(dressed[0] == 1, "dressed anew once for soaked and damp (%d)" % dressed[0])
	var lt := u.live_tags()
	ok(lt.has("boots") and "soaked" in lt["boots"] and "damp" in lt["boots"], "stepping in a puddle soaks the boots (%s)" % lt)
	ok(_shown(u).get_data() != dry.get_data(), "the boots show it")
	u.age_materials(7.0)
	lt = u.live_tags()
	ok(lt.has("boots") and not "soaked" in lt["boots"] and "damp" in lt["boots"], "then they're damp as they dry (%s)" % lt)
	u.age_materials(4.0)
	ok(u.live_tags().is_empty(), "then dry")
	ok(_shown(u).get_data() == dry.get_data(), "and look as before")
	u.wound(&"head", 3.0)
	ok(u.live_tags().get("head", []) == ["bleeding"], "a wound bleeds")
	ok(u.get_node_or_null(^"MaterialClock") is Timer, "a clock wears its tags off")
	u.age_materials(3.0)
	ok(u.live_tags().is_empty(), "the bleeding stops")
	u.queue_free()


func test_bioforge_materials() -> void:
	var b: Bioforge = load(Bioforge.SCENE).instantiate()
	b.travels = false
	tree.root.add_child(b)
	b.anim = "walk"
	b.load_anim()
	b.show_frame(1)
	var was := b.body.image().get_data()
	ok(b.mat_row.get_child_count() == FolkMaterials.names().size(), "a box for each material tag")
	(b.mat_row.get_node("soaked") as CheckBox).button_pressed = true
	ok(b.body.doll.material_tags.get("boots", []) == ["soaked"], "ticking soaked tags the boots (%s)" % b.body.doll.material_tags)
	ok(b.body.image().get_data() != was, "the body shows it at once")
	var i := -1
	for k in b.mat_pick.item_count:
		if String(b.mat_pick.get_item_metadata(k)) == "hair":
			i = k
	b.mat_pick.select(i)
	b.mat_pick.item_selected.emit(i)
	ok(not (b.mat_row.get_node("soaked") as CheckBox).button_pressed, "another key shows its own tags")
	b.tag_material("boots", "soaked", false)
	ok(b.body.doll.material_tags.is_empty() and b.body.image().get_data() == was, "untagged again: as before")
	b.free()


# ---- magic effect tags (docs/folk/materials.md "Magic effects") ----
const ROBE := "res://Assets/uv/folk/figures/e-robe-ai.json"
const FX_TAGS := ["sparking", "embers", "lightning", "frost", "radiant", "shadow", "arcane", "venom"]


func _robe(tags := {}) -> Dictionary:
	var f := UvFigure.json(ROBE).duplicate(true)
	if not tags.is_empty():
		f["material_tags"] = tags
	return f


func _near(p: Vector2i, set: Dictionary, r: int) -> bool:
	for q: Vector2i in set:
		if maxi(absi(p.x - q.x), absi(p.y - q.y)) <= r:
			return true
	return false


func test_effect_tags_stay_by_their_part_and_move() -> void:
	ok(FolkMaterials.names().has("embers") and String(FolkMaterials.names()["embers"]["title"]).ends_with("??"), "the effect tags are named (55-effects.json)")
	var plain: Array[Image] = []
	for k in 8:
		plain.append(_draw(_robe(), "idle", k)[0])
	for tag: String in FX_TAGS:
		var fig := _robe({"weapon_head": [tag]})
		var head := {}
		var frames: Array[Image] = []
		var outside := 0
		var most := 0
		var total := 0
		for k in 8:
			var got: Array = _draw(fig, "idle", k)
			var ctx: Dictionary = got[1]
			frames.append(got[0])
			head = {}
			var own: Dictionary = ctx.get("_own", {})
			var extra := FolkMaterials.extra_keys(FolkMaterials.state(fig, ctx), got[0], own)
			for p: Vector2i in extra:
				head[p] = true
			var ch := _changed(plain[k], got[0])
			total += ch.size()
			most = maxi(most, ch.size())
			for p: Vector2i in ch:
				if not _near(p, head, 4):
					outside += 1
		ok(not head.is_empty() and head.size() <= 9, "%s: the staff's head picked (%d px)" % [tag, head.size()])
		ok(outside == 0, "%s: changes only on and beside the staff's head (%d outside)" % [tag, outside])
		ok(total > 0 and most <= 24, "%s: shows, a few pixels at a time (most %d in a frame)" % [tag, most])
		var moving := false
		for k in range(1, 8):
			moving = moving or not _changed(frames[0], frames[k]).is_empty()
		ok(moving, "%s: moves over the frames" % tag)
		ok(_changed(frames[3], _draw(fig, "idle", 3)[0]).is_empty(), "%s: the same frame draws the same" % tag)


func test_effect_tags_take_a_colour_and_find_hands() -> void:
	var a: Image = _draw(_fig({"hands": ["embers"]}), "idle", 1)[0]
	var b: Image = _draw(_fig({"hands": ["embers=#40a0ff"]}), "idle", 1)[0]
	ok(not _changed(a, b).is_empty(), "embers=#hex draws in that colour")
	var fig := _fig({"hands": ["arcane"]})
	var plain: Image = _draw(_fig(), "idle", 0)[0]
	var got: Array = _draw(fig, "idle", 0)
	var hands := FolkMaterials.extra_keys(FolkMaterials.state(fig, got[1]), got[0], (got[1] as Dictionary)["_own"])
	ok(hands.size() >= 2, "hands: the hand texels picked (%d)" % hands.size())
	var off := 0
	for p: Vector2i in _changed(plain, got[0]):
		off += int(not _near(p, hands, 1))
	ok(off == 0, "arcane runes blink on the hands and their light stays beside them (%d off)" % off)
	var both: Image = _draw(_fig({"hands": ["arcane", "-arcane"]}), "idle", 0)[0]
	ok(_changed(plain, both).is_empty(), "-arcane takes it away")
