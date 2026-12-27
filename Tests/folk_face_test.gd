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
	for k: Vector2i in face["ghost"]:  # the head's own eye pixels painted over, under the eye layer
		px.erase(k)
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
	ok(d.size() <= px.size(), "drawn on the dressed figure: those pixels and no more (%d)" % d.size())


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
	var fig := _split("brown-hair")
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
	var stats := ""  # FolkReact's fear and shake lists name Effect stats (its stat enum is the one list of them): none may be a typo
	for p: Dictionary in Effect.new().get_property_list():
		if p.name == "stat":
			stats = "," + String(p.hint_string) + ","
	for st: String in FolkReact.AFRAID + FolkReact.SHAKEN:
		ok(stats.contains("," + st + ","), "FolkReact names a real Effect stat: %s" % st)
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
	var shows := u.folk_tree.visible and u.folk_tree.fx.is_empty() if u.folk_tree else is_equal_approx(u.sprite.self_modulate.a, 1.0)  # on the live tree the tree draws it
	ok(shows, "and the unit shows again after it (alpha %.2f)" % u.sprite.self_modulate.a)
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


# ---- face accessories (folk.d/40-face.json), old eye pixels, eyes kept on the face, soft lids, tags from the parent ----

const FACES := "res://Assets/uv/parts/folk/"


func _split(id: String, extra := {}) -> Dictionary:
	var f := {"rig": "folk", "style": "steady", "body": "medium", "textures": ["Assets/uv/pieces/folk/body-bare-ai.png"], "eyes": "open",
		"head": FACES + id + "-face-ai.png", "hair": FACES + id + "-hair-ai.png"}
	f.merge(extra, true)
	return f


func _ids() -> Array:
	var out: Array = []
	for f in DirAccess.get_files_at(FACES):
		if f.ends_with("-face-ai.png"):
			out.append(f.trim_suffix("-face-ai.png"))
	out.sort()
	return out


func test_old_eye_pixels_covered() -> void:
	var n := 0
	for id: String in _ids():
		var ctx := UvFolk.prepare(_split(id))
		var f: Dictionary = ctx["face"]
		var px := UvFolkFace.pixels(ctx, {}, ctx["head"])
		var fine := true
		for k: Vector2i in f["ghost"]:
			var c: Variant = px.get(k)
			fine = fine and c != null and (c as Color).to_rgba32() == (f["px"][f["ghost"][k]] as Color).to_rgba32() and (f["mask"] as Dictionary).has(f["ghost"][k])
		ok(fine, "%s: its old eye pixels are painted with the skin beside them" % id)
		n += (f["ghost"] as Dictionary).size()
	ok(n >= 18, "the harvested faces' old eyes are found (%d pixels)" % n)


func test_eyes_stay_on_the_face() -> void:
	for id: String in _ids():
		var ctx := UvFolk.prepare(_split(id))
		var f: Dictionary = ctx["face"]
		var ea: Vector2i = ctx["eye_at"]
		var fine := true
		var low := true
		var seen := 0
		for g: int in [0, 2, 4, 6, 8, 10, 12, 14]:
			for t: int in [-2, -1, 0, 1, 2]:
				var e := UvFolkFace.eyes(ctx, "open", {"gaze": g}, t, ctx["head"])
				seen += 1 if not e.is_empty() else 0
				for q: Vector2i in e:
					fine = fine and (ctx["head"] as Dictionary).has(q + ea) and not (f["covered"] as Dictionary).has(q + ea)
					low = low and q.y <= 1 and q.y >= -1
		ok(fine and seen == 40, "%s: the eyes stay on the face, never under the hair's core (%d of 40 drawn)" % [id, seen])
		ok(low, "%s: and within a row of their own (looking down lowers the lids)" % id)


func test_lids_soften() -> void:
	for id: String in ["brown-hair", "smooth", "purple-hair", "dwarf-beard"]:
		var ctx := UvFolk.prepare(_split(id))
		var f: Dictionary = ctx["face"]
		var ea: Vector2i = ctx["eye_at"]
		for which: String in ["closed", "droopy", "squint", "half"]:
			var e := UvFolkFace.eyes(ctx, which, {}, 0, ctx["head"])
			var eye := 0
			var soft := true
			for q: Vector2i in e:
				var c: Color = e[q]
				if c.to_rgba32() == (UvFolk._eyes(ctx, "open").values()[0] as Color).to_rgba32():
					eye += 1
					continue
				var skin: Variant = UvFolkFace.skin_at(f, q + ea)
				soft = soft and skin != null and UvFolkFace.luma(c) <= UvFolkFace.luma(skin) and UvFolkFace.luma(c) * 100 >= UvFolkFace.luma(skin) * 70
			ok(soft, "%s, %s eyes: lids and creases are the skin a tone or two down, not hard dark pixels" % [id, which])
			ok(eye == (2 if which in ["squint", "half"] else 0), "%s, %s: the eye itself stays (%d)" % [id, which, eye])


func test_face_kinds() -> void:
	ok(UvFolkFace.noses().size() >= 6 and UvFolkFace.mouth_kinds().size() >= 5, "noses and mouths are data, several kinds each (%d, %d)" % [UvFolkFace.noses().size(), UvFolkFace.mouth_kinds().size()])
	for id: String in ["brown-hair", "smooth", "messy"]:
		var seen := {}
		for m: String in UvFolkFace.mouth_kinds():
			var ctx := UvFolk.prepare(_split(id, {"mouth": m}))
			var all := {}
			for st: String in UvFolkFace.mouths():
				var px := UvFolkFace.pixels(ctx, {"mouth": st}, ctx["head"])
				for k: Vector2i in ctx["face"]["ghost"]:
					px.erase(k)
				ok(px.size() <= 5, "%s %s %s: subtle (%d px)" % [id, m, st, px.size()])
				for k: Vector2i in px:
					all[k] = true
				seen[m + st] = JSON.stringify(px)
			for k: Vector2i in all:
				var head: Dictionary = ctx["head"]
				ok(head.has(k + Vector2i.LEFT) and head.has(k + Vector2i.RIGHT), "%s %s: off the cheek's outline at %s" % [id, m, k])
		var kinds := {}
		for m: String in UvFolkFace.mouth_kinds():
			var row := ""
			for st: String in UvFolkFace.mouths():
				row += seen[m + st]
			kinds[row] = true
		ok(kinds.size() == UvFolkFace.mouth_kinds().size(), "%s: each mouth kind looks apart (%d)" % [id, kinds.size()])
		var noses := {}
		for n: String in UvFolkFace.noses():
			var ctx := UvFolk.prepare(_split(id, {"nose": n}))
			noses[JSON.stringify(UvFolkFace.pixels(ctx, {}, ctx["head"])) + JSON.stringify(UvFolkFace.pixels(ctx, {"nose": "wrinkle"}, ctx["head"]))] = true
		ok(noses.size() == UvFolkFace.noses().size(), "%s: each nose kind looks apart (%d)" % [id, noses.size()])


func test_face_anchored() -> void:
	var ctx := UvFolk.prepare(_split("smooth", {"nose": "witch"}))
	var a := UvFolkFace.pixels(ctx, {}, ctx["head"])
	var b := UvFolkFace.pixels(ctx, {"turn": 1}, ctx["head"])
	var f: Dictionary = ctx["face"]
	var moved := true
	for k: Vector2i in a:
		if not (f["ghost"] as Dictionary).has(k) and (f["mask"] as Dictionary).has(k + Vector2i.RIGHT) and not (f["ghost"] as Dictionary).has(k + Vector2i.RIGHT):
			moved = moved and b.has(k + Vector2i.RIGHT)
	ok(moved, "turned, the nose and mouth go 1 px that way with the eyes")
	var fig := _split("smooth")
	var p := _pose()
	var p2 := p.duplicate()
	p2["look"] = "e"
	var i1 := UvFolk.frame(fig, ctx, p)
	var i2 := UvFolk.frame(fig, ctx, p2)
	ok(i1.get_used_rect().position.x <= i2.get_used_rect().position.x, "the face rides the head")


func test_tags_from_parent() -> void:
	var fig := _fig({"material_tags": {"head": ["soaked"], "skin": ["drained"]}})
	var ctx := UvFolk.prepare(fig)
	var st := FolkMaterials.state(fig, ctx)
	ok(FolkMaterials.tags_of(st, FolkMaterials.EYES, "").has("soaked"), "the eyes take the head's tags")
	ok(FolkMaterials.root(st, FolkMaterials.EYES) == FolkMaterials.HEAD, "and join its family")
	var face := UvFolkFace.pixels(ctx, {"mouth": "open"}, ctx["head"])
	var skin := 0
	var under := 0
	for k: Vector2i in face:
		var was: Variant = UvFolkFace.skin_at(ctx["face"], k)
		if String(st["mat"].get((was as Color).to_rgba32() | 0xff, "")) == "skin":
			under += 1
			if String(st["mat"].get((face[k] as Color).to_rgba32() | 0xff, "")) == "skin":
				skin += 1
	ok(under > 0 and skin == under, "the face's shading of the skin is skin: it wears the skin's tags (%d of %d)" % [skin, under])
	FolkMaterials.register(st, FolkMaterials.COMPONENT, ["trim"], FolkMaterials.HEAD, ["metallic"])
	var t := FolkMaterials.tags_of(st, FolkMaterials.COMPONENT, "")
	ok(t.has("soaked") and t.has("metallic"), "a component takes its parent's tags and keeps its own")
	FolkMaterials.register(st, FolkMaterials.COMPONENT + 1, ["trim2"], FolkMaterials.COMPONENT, ["-soaked"])
	t = FolkMaterials.tags_of(st, FolkMaterials.COMPONENT + 1, "")
	ok(t.has("metallic") and not t.has("soaked"), "through its parent's parent, and its own -x takes one away")
	var fig2 := _fig({"material_tags": {"trim": ["radiating"]}})
	var st2 := FolkMaterials.state(fig2, UvFolk.prepare(fig2))
	FolkMaterials.register(st2, FolkMaterials.COMPONENT, ["trim"], FolkMaterials.HEAD)
	ok(FolkMaterials.tags_of(st2, FolkMaterials.COMPONENT, "").has("radiating") and not FolkMaterials.tags_of(st2, FolkMaterials.HEAD, "").has("radiating"),
		"a figure tags a component by its own key, its parent untouched")
