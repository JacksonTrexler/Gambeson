extends Test

# Folk faces and reactions (docs/folk/face.md): a nose and a mouth shaded subtly on the head's skin (UvFolkFace; Util/folk_face.py the
# same, pixel for pixel: folk_test's dressed figures), mouths and noses that change a pixel, eye shading for expressions, emotes that a
# strength scales (FolkFx.scaled), and a unit's reactions weighed by what they mean to it (FolkReact): a red flash deeper for a harder
# hit, a cheer for a buff, relief when debuffs are cleansed.

const FIG := "res://Assets/uv/folk/figures/a-wanderer-ai.json"


func _fig(extra := {}) -> Dictionary:
	var f := UvFigure.json(FIG)
	f.merge(extra, true)
	return f


func _pose() -> Dictionary:
	return UvFolk.full("steady", UvFolk.anims("steady")["idle"]["frames"][0])


static func _diff(a: Image, b: Image) -> Array:
	var out: Array = []
	for y in a.get_height():
		for x in a.get_width():
			if a.get_pixel(x, y).to_rgba32() != b.get_pixel(x, y).to_rgba32():
				out.append(Vector2i(x, y))
	return out


func test_face_is_subtle() -> void:
	var fig := _fig()
	var ctx := UvFolk.prepare(fig)
	var face: Dictionary = ctx["face"]
	ok(not face.is_empty(), "a head with skin has a face")
	var px := UvFolkFace.pixels(ctx, {}, ctx["head"])
	ok(px.size() >= 1 and px.size() <= 3, "a nose and a closed mouth: a pixel or so each (%d)" % px.size())
	var all_skin := true
	var darker := true
	for k: Vector2i in px:
		var was: Color = (ctx["head"] as Dictionary)[k]
		var now: Color = px[k]
		all_skin = all_skin and (face["mask"] as Dictionary).has(k)
		darker = darker and now.r8 < was.r8 and now.g8 <= was.g8 and now.b8 <= was.b8 and now.r8 > was.r8 * 0.6
	ok(all_skin, "only on the skin")
	ok(darker, "each a shade down from the skin under it, not a dark mark")
	var plain := ctx.duplicate()
	plain["face"] = {}
	var d := _diff(UvFolk.frame(fig, ctx, _pose()), UvFolk.frame(fig, plain, _pose()))
	ok(d.size() == px.size(), "drawn on the dressed figure: those pixels and no more (%d)" % d.size())


func test_mouth_and_nose_change() -> void:
	var ctx := UvFolk.prepare(_fig())
	var rest := UvFolkFace.pixels(ctx, {}, ctx["head"])
	var seen := {}
	for m in UvFolkFace.mouths():
		seen[JSON.stringify(UvFolkFace.pixels(ctx, {"mouth": m}, ctx["head"]))] = true
	ok(seen.size() >= 7, "the mouths look apart (%d of %d)" % [seen.size(), UvFolkFace.mouths().size()])
	ok(UvFolkFace.pixels(ctx, {"mouth": "open"}, ctx["head"]) != rest, "an open mouth differs from a closed one")
	var opened := UvFolkFace.pixels(ctx, {"mouth": "open"}, ctx["head"])
	var diff := 0
	for k: Vector2i in opened:
		if not rest.has(k) or (rest[k] as Color) != (opened[k] as Color):
			diff += 1
	ok(diff <= 2, "by a pixel or two (%d)" % diff)
	var bh := UvFolk.prepare(_fig({"head": "Assets/uv/parts/folk/brown-hair-head-ai.png", "hair": ""}))
	ok(UvFolkFace.pixels(bh, {"nose": "wrinkle"}, bh["head"]).size() > UvFolkFace.pixels(bh, {}, bh["head"]).size(), "a wrinkled nose adds a crease")
	var witch := UvFolk.prepare(_fig({"nose": "witch"}))
	var wp := UvFolkFace.pixels(witch, {}, witch["head"])
	ok(wp.size() > rest.size(), "a witch's nose is longer (%d against %d)" % [wp.size(), rest.size()])
	ok(UvFolkFace.pixels(witch, {"mouth": "grin"}, witch["head"]) != UvFolkFace.pixels(witch, {"mouth": "smile"}, witch["head"]), "and lively: it wrinkles with a grin")
	var helmed := UvFolk.prepare(_fig({"helmet": "Assets/uv/parts/humanoid/great-helm-ai.png"}))
	ok((helmed["face"] as Dictionary).is_empty(), "a full helm hides the head, and the face with it")


func test_eye_shading() -> void:
	var fig := _fig()
	var ctx := UvFolk.prepare(fig)
	var seen := {}
	for e: String in ["open", "half", "closed", "wide", "squint", "droopy"]:
		var p := _pose()
		p["eyes"] = e
		seen[UvFolk.frame(fig, ctx, p).get_data()] = e
	ok(seen.size() == 6, "wide, squint and droopy eyes each look apart from open, half and closed (%d)" % seen.size())
	var p0 := _pose()
	p0["eyes"] = "open"
	var p1 := _pose()
	p1["eyes"] = "wide"
	ok(_diff(UvFolk.frame(fig, ctx, p0), UvFolk.frame(fig, ctx, p1)).size() <= 2, "subtly: a pixel or two")


func test_emotes_scale() -> void:
	for e: String in ["spooked", "sleepy", "relief", "cheer", "headache", "fear", "reeling", "gratitude", "scorch"]:
		ok(not UvFolk.effect(e).get("steps", []).is_empty(), "the %s emote has steps" % e)
	ok(UvFolk.effect("sleepy").get("loop", false), "sleepy plays on until stopped")
	var spooked: Array = UvFolk.effect("spooked")["steps"]
	ok(spooked[0].get("eyes") == "wide" and spooked[0].get("mouth") == "gasp" and spooked[0]["hair"][0] == "up" and float(spooked[0]["lean"]) < 0.0,
		"spooked: eyes wide, mouth open, hair up, a flinch back")
	var cheer: Array = UvFolk.effect("cheer")["steps"]
	var small := FolkFx.scaled(cheer, 0.5)
	var big := FolkFx.scaled(cheer, 1.8)
	ok(float(big[1]["ar"][0]) > float(small[1]["ar"][0]) * 3.0, "a big cheer raises the arm higher than a small one")
	ok(big.size() > small.size() and small.size() == cheer.size(), "and holds its peak longer (%d against %d steps)" % [big.size(), small.size()])
	ok(not small[0].has("peak") and small[1]["mouth"] == "grin", "the faces stay as written, the peak mark is spent")


func _unit() -> Unit:
	var u: Unit = (load("res://Scenes/bellows.tscn") as PackedScene).instantiate()
	var d := UvDoll.new()
	d.figure = FIG
	u.doll = d
	tree.root.add_child(u)
	return u


func _flash(u: Unit) -> float:
	var v: Variant = (u.sprite.material as ShaderMaterial).get_shader_parameter(&"flash")
	return float(v) if v != null else 0.0


func test_hit_flash_and_wince_scale() -> void:
	ok(FolkReact.flash_depth(FolkReact.impact(1, 20)) < FolkReact.flash_depth(FolkReact.impact(6, 20)), "a harder hit flashes deeper")
	ok(FolkReact.flash_depth(FolkReact.impact(20, 20)) <= 1.0 and FolkReact.flash_depth(FolkReact.impact(0.5, 20)) > 0.0, "every hit shows, none past full red")
	var u := _unit()
	u.max_hp = 20
	u.hp = 20
	var nil := func(_v: Unit, blow: Dictionary) -> void: blow.damage = 0.0
	u.taking_hit.connect(nil)  # a passive (a ward, Molothrus) takes the whole blow
	u.hit(8.0, [] as Array[StringName])
	u.taking_hit.disconnect(nil)
	ok(_flash(u) == 0.0 and u.sprite.get_node_or_null(^"FolkFx") == null and u.live_tags().is_empty(), "a blow cut to nothing neither flashes, winces nor bleeds")
	u.took_hit.emit(u, {"damage": 1.0, "tags": [&"trap"] as Array[StringName]})
	var light := _flash(u)
	var light_s := (u.sprite.get_node(^"FolkFx") as FolkFx).strength
	u.took_hit.emit(u, {"damage": 7.0, "tags": [&"trap"] as Array[StringName]})
	var hard := _flash(u)
	var fx := u.sprite.get_node(^"FolkFx") as FolkFx
	ok(light > 0.0 and hard > light, "the unit flashes red, deeper for the harder blow (%.2f, %.2f)" % [light, hard])
	ok(fx.strength > light_s and fx.use_parent_material, "and winces harder (%.2f against %.2f), the flash showing over the wince" % [fx.strength, light_s])
	u.took_hit.emit(u, {"damage": 3.0, "tags": [&"fire"] as Array[StringName]})
	ok(fx.playing == "scorch", "a burn scorches (%s)" % fx.playing)
	u.free()


func test_reactions() -> void:
	var u := _unit()
	var stunned: Effect = load("res://Effects/stunned.tres")
	u.afflict(stunned, 3, 2)
	var fx := u.sprite.get_node_or_null(^"FolkFx") as FolkFx
	ok(fx != null and fx.playing == "reeling", "stunned, it reels (%s)" % (fx.playing if fx else "nothing"))
	ok(b.cleanse(u, 2) > 0 and not stunned in u.timed, "cleansed")
	ok(fx.playing == "relief", "cleansing its debuffs plays relief (%s)" % fx.playing)
	var buff := Effect.new()
	buff.stat = "defense"
	buff.amount = 1.0
	u.afflict(buff, 3)
	var weak := fx.strength
	ok(fx.playing == "cheer", "a buff cheers (%s)" % fx.playing)
	var big := Effect.new()
	big.stat = "defense"
	big.amount = 20.0
	u.afflict(big, 3)
	ok(fx.strength > weak, "a bigger buff, a bigger cheer (%.2f against %.2f)" % [fx.strength, weak])
	u.recovered.emit(u, &"hp", 1)
	ok(fx.playing == "relief" or fx.playing == "gratitude", "a heal brings relief (%s)" % fx.playing)
	u.emote(&"sleepy")
	fx._process(5.0)
	ok(is_instance_valid(fx) and fx.playing == "sleepy" and not fx.is_queued_for_deletion(), "sleepy plays on")
	FolkFx.stop(u.sprite)
	ok(fx.is_queued_for_deletion(), "until stopped")
	u.wince(&"flinch", 1.0)  # the same frame (woken by a blow): a fresh effect, never the one on its way out
	var fx2 := u.sprite.get_node_or_null(^"FolkFx") as FolkFx
	ok(fx2 != null and fx2 != fx and not fx2.is_queued_for_deletion(), "a wince right after waking plays on a fresh effect")
	if fx2:
		fx2._process(5.0)
	ok(is_equal_approx(u.sprite.self_modulate.a, 1.0), "and the unit shows again after it (alpha %.2f)" % u.sprite.self_modulate.a)
	u.free()


func test_bioforge_face() -> void:
	var b: Bioforge = load(Bioforge.SCENE).instantiate()
	b.travels = false
	tree.root.add_child(b)
	b.anim = "idle"
	b.load_anim()
	b.show_frame(0)
	var plain := b.body.image().get_data()
	var mouth := b.find_child("Mouth", true, false) as OptionButton
	ok(mouth != null and b.find_child("Eyes", true, false) is OptionButton and b.find_child("Nose", true, false) is OptionButton, "the Animate tab picks eyes, mouth and nose")
	mouth.select(BioforgeFace.MOUTHS.find("gasp"))
	mouth.item_selected.emit(BioforgeFace.MOUTHS.find("gasp"))
	ok(b.poses[0].get("mouth") == "gasp" and b.body.image().get_data() != plain, "a mouth picked shows, kept in the frame")
	mouth.item_selected.emit(0)
	ok(not b.poses[0].has("mouth"), "its own mouth again: no key")
	var eyes := b.find_child("Eyes", true, false) as OptionButton
	eyes.item_selected.emit(BioforgeFace.EYES.find("droopy"))
	ok(b.poses[0].get("eyes") == "droopy", "eyes droopy")
	var row := b.find_child("Emotes", true, false)
	ok(row != null and row.get_child_count() >= 9, "an emote to play for each (%d)" % (row.get_child_count() if row else 0))
	var steps := BioforgeFace.play(b, "spooked", 1.5)
	ok(steps.size() > UvFolk.effect("spooked")["steps"].size() and b.body.fx.get("eyes") == "wide", "an emote plays over the pose at its strength")
	b.free()
