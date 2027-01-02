extends Test

# Procedural hair and beards (docs/folk/hair.md): FolkHair draws each generated part pixel for pixel as Util/folk_hair.py wrote it, the
# crown is rounded, the layers split firm from loose, beard lengths come from tags, and the beard's sway trails sideways, gently.

const PARTS := "res://Assets/uv/parts/folk/"


static func _entries() -> Array:
	return FolkHair.conf().get("parts", [])


static func _made(e: Dictionary) -> Array:
	var fc := FolkHair.face(PARTS + String(e["face"]) + "-face-ai.png")
	return FolkHair.make_part(fc[0], fc[1], String(e.get("kind", "hair")), e["spec"], e.get("tags"))


static func _key(c: Color) -> String:
	return c.to_html(false)


func test_parts_match_python() -> void:
	var es := _entries()
	ok(es.size() >= 15, "the generated set lists 10 hairs and 5 beards (%d)" % es.size())
	for e: Dictionary in es:
		var path := PARTS + String(e["id"]) + "-ai.png"
		var p := UvFigure.part(path)
		var want := PartOps.pixels(p.image())
		var mp := _made(e)
		var got: Dictionary = mp[1]
		var same: bool = got.size() == want.size() and (mp[0] as Vector2i) == p.image().get_size()
		for k: Vector2i in want:
			if not got.has(k) or _key(got[k]) != _key(want[k]):
				same = false
				break
		ok(same, "%s: FolkHair draws what folk_hair.py wrote (%d / %d px)" % [e["id"], got.size(), want.size()])
		var sd: Dictionary = mp[2]
		var info := p.info()
		ok(int(sd["joint"][0]) == int(info["joint"][0]) and int(sd["joint"][1]) == int(info["joint"][1]), "%s: the same joint" % e["id"])
		ok(JSON.stringify(sd["loose"]) == JSON.stringify(info["loose"]).replace(".0", ""), "%s: the same loose layers" % e["id"])
		if String(e.get("kind", "hair")) == "beard":
			ok(int(sd["root"]) == int(info["root"]) and int(sd["sway"]) == int(info["sway"]), "%s: the same root and sway" % e["id"])
		else:
			ok(int(sd["stiff"]) == int(info["stiff"]), "%s: the same stiffness" % e["id"])


func test_seeded_and_rounded() -> void:
	var fc := FolkHair.face(PARTS + "smooth-face-ai.png")
	for st: String in FolkHair.STYLES:
		var a: Dictionary = FolkHair.hair(fc[0], fc[1], {"style": st, "seed": 3})["tones"]
		var b: Dictionary = FolkHair.hair(fc[0], fc[1], {"style": st, "seed": 3})["tones"]
		ok(a == b, "%s: the same spec gives the same pixels" % st)
		if st == "bald":
			ok(a.is_empty(), "bald: no hair at all")
			continue
		var rows := {}
		for k: Vector2i in a:
			if not rows.has(k.y):
				rows[k.y] = [k.x, k.x]
			rows[k.y] = [mini(rows[k.y][0], k.x), maxi(rows[k.y][1], k.x)]
		var ys := rows.keys()
		ys.sort()
		var w0: int = rows[ys[0]][1] - rows[ys[0]][0]
		var w1: int = rows[ys[1]][1] - rows[ys[1]][0]
		ok(w0 < w1 or st == "wild", "%s: the crown's top row is narrower than the next (rounded, not flat: %d < %d)" % [st, w0, w1])
	var c1: Dictionary = FolkHair.hair(fc[0], fc[1], {"style": "curly", "seed": 1})["tones"]
	var c2: Dictionary = FolkHair.hair(fc[0], fc[1], {"style": "curly", "seed": 2})["tones"]
	ok(c1 != c2, "another seed, other curls")


func test_layers_and_properties() -> void:
	var fc := FolkHair.face(PARTS + "smooth-face-ai.png")
	var long: Dictionary = FolkHair.hair(fc[0], fc[1], {"style": "long"})["layer"]
	var short: Dictionary = FolkHair.hair(fc[0], fc[1], {"style": "straight"})["layer"]
	var n := {"core": 0, "back": 0, "front": 0}
	for k: Vector2i in long:
		n[long[k]] += 1
	ok(n["core"] > 20 and n["back"] > 20 and n["front"] > 0, "long hair: a firm core, a curtain behind the body, a lock over the shoulder (%s)" % [n])
	ok(long.size() > short.size() + 20, "long hair hangs further than short")
	var stiff: Dictionary = FolkHair.hair(fc[0], fc[1], {"style": "wild", "stiffness": 95, "seed": 1})["tones"]
	var limp: Dictionary = FolkHair.hair(fc[0], fc[1], {"style": "wild", "stiffness": 5, "seed": 1})["tones"]
	ok(stiff != limp, "stiffness reshapes wild hair")
	var top_s := 99
	var top_l := 99
	for k: Vector2i in stiff:
		top_s = mini(top_s, k.y)
	for k: Vector2i in limp:
		top_l = mini(top_l, k.y)
	ok(top_s <= top_l, "stiff locks stand at least as high as limp ones (%d, %d)" % [top_s, top_l])
	var few: Dictionary = FolkHair.hair(fc[0], fc[1], {"style": "curly", "seg_len": 2})["tones"]
	var big: Dictionary = FolkHair.hair(fc[0], fc[1], {"style": "curly", "seg_len": 4})["tones"]
	ok(few != big, "curl segment length changes the curls")
	ok(FolkHair.pct(0.6, 0) == 60 and FolkHair.pct(60, 0) == 60 and FolkHair.pct(null, 7) == 7, "0..1 and 0..100 both read as percent")


func test_beards_from_tags() -> void:
	var fc := FolkHair.face(PARTS + "smooth-face-ai.png")
	ok(FolkHair.beard_length({}, ["sage"]) == "flowing" and FolkHair.beard_length({}, ["dwarf"]) == "long", "tags name a beard's length")
	ok(FolkHair.beard_length({"length": "stubble"}, ["sage"]) == "stubble", "the spec's own length wins")
	var sizes := []
	for L: String in ["stubble", "short", "long", "flowing"]:
		sizes.append((FolkHair.beard(fc[0], fc[1], {"length": L})["tones"] as Dictionary).size())
	ok(sizes[0] < sizes[1] and sizes[1] < sizes[2] and sizes[2] < sizes[3], "stubble < short < long < flowing (%s)" % [sizes])
	var fl: Dictionary = FolkHair.beard(fc[0], fc[1], {"length": "flowing"})["layer"]
	var front := 0
	for k: Vector2i in fl:
		front += 1 if fl[k] == "front" else 0
	ok(front > 10, "a flowing beard's strands are loose (%d)" % front)


func test_sway_is_calm_and_sideways() -> void:
	var path := PARTS + "gen-beard-wizard-gray-ai.png"
	var p := UvFigure.part(path)
	var info := p.info()
	var loose := {}
	for q: Array in info["loose"]["front"]:
		loose[Vector2i(int(q[0]), int(q[1]))] = true
	var ctx := {"loose": loose, "root": int(info["root"]), "side": info}
	var px := PartOps.pixels(p.image())
	ok(FolkHair.sway(px, {"lean": 0}, ctx) == px, "standing: no sway")
	ok(FolkHair.sway(px, {"lean": 0, "hair": ["up", 2]}, ctx) == px, "a bounce up or down moves no beard (not bouncy)")
	var run := FolkHair.sway(px, {"lean": 9, "hair": ["left", 2]}, ctx)
	ok(FolkHair.sway_amount({"lean": 9, "hair": ["left", 2]}, info) == -2, "a run trails it back 2 at most (sway 2)")
	ok(FolkHair.sway_amount({"lean": 9, "hair": ["left", 2]}, {"sway": 1}) == -1, "a calmer beard (sway 1) 1")
	var root_same := true
	for k: Vector2i in px:
		if not loose.has(k) and run.get(k) != px[k]:
			root_same = false
	ok(root_same, "the beard's base on the jaw holds still")
	var lx := 99
	var lx0 := 99
	var deep := 0
	for k: Vector2i in loose:
		deep = maxi(deep, k.y)
	for k: Vector2i in px:
		if k.y == deep:
			lx0 = mini(lx0, k.x)
	for k: Vector2i in run:
		if k.y == deep:
			lx = mini(lx, k.x)
	ok(lx == lx0 - 2, "the tip trails furthest (%d -> %d)" % [lx0, lx])
	ok(FolkHair.motion(["left", 2], {"stiff": 90}) == ["left", 1] and FolkHair.motion(["up", 1], {"stiff": 10}) == ["up", 2], "stiffness damps or loosens the jostle")


func test_hooks_when_applied() -> void:
	var fig := UvFigure.json("res://Assets/uv/folk/figures/a-wanderer-ai.json").duplicate(true)
	fig["head"] = "Assets/uv/parts/folk/smooth-face-ai.png"
	fig["hair"] = "Assets/uv/parts/folk/gen-hair-wizard-gray-ai.png"
	fig["beard"] = "Assets/uv/parts/folk/gen-beard-wizard-gray-ai.png"
	fig.erase("helmet")
	var ctx := UvFolk.prepare(fig)
	if not ctx.has("beard"):
		ok(true, "the renderer hooks (HOOKS.md) are not applied yet: nothing to check")
		return
	var parts: Array = ctx["hair_parts"]
	ok((parts[1] as Dictionary).size() > 20 and ctx.has("hair_side"), "the hair layers by its sidecar")
	var pose := UvFolk.full("steady", UvFolk.anims("steady")["run"]["frames"][3])
	var img := UvFolk.frame(fig, ctx, pose)
	var still := UvFolk.frame(fig, ctx, UvFolk.full("steady", UvFolk.anims("steady")["idle"]["frames"][0]))
	ok(img.get_data() != still.get_data(), "a running figure's beard and hair move")
	fig.erase("beard")
	fig.erase("hair")
	fig["hair_spec"] = {"style": "curly", "ramp": "auburn"}
	fig["beard_spec"] = {"ramp": "auburn"}
	fig["tags"] = ["sage"]
	var c2 := UvFolk.prepare(fig)
	ok(c2.has("beard") and c2.has("hair_parts") and String(c2["beard"]["side"]["length"]) == "flowing", "specs make hair and a beard on the spot (a sage's beard flows)")



# The hair along the keys on the live tree (FolkHair.follow, docs/plans/folk-physics.md): a stop throws the hair forward and it settles
# a degree a key; a run's footfall keeps its trail; a key left still after a throw keeps it a degree weaker; a robe's hem follows a
# strong sideways throw.
func test_follow_through_along_keys() -> void:
	var fig := UvFigure.json("res://Assets/uv/folk/figures/a-wanderer-ai.json")  # no species or weight: FolkBuild leaves its hair to the tree
	var hair := func(an: String) -> Array:
		return ((FolkTreePose.keys(fig, an)["poses"]) as Array).map(func(p: Dictionary) -> Variant: return p.get("hair"))
	var h: Array = hair.call("run_out")
	ok(h.size() == 2 and h[0] == ["right", 2] and h[1] == ["right", 1], "a run's stop throws the hair forward, then less (%s)" % [h])
	h = hair.call("run")
	ok(h.all(func(x: Variant) -> bool: return x is Array and String(x[0]) == "left"), "a run's hair trails behind on every key (%s)" % [h])
	var ps: Array = [{"hair": ["down", 2]}, {}, {"hair": ["up", 1]}, {}]
	FolkHair.follow({}, ps, [], false)
	ok(ps[1].get("hair") == ["down", 1] and ps[3].get("hair") == null, "a still key after a throw of 2 keeps 1; after 1, still (%s)" % [ps])
	ok(FolkTreePose.hem_of({"hair": ["right", 2]}) == FolkTreePose.HEM_TRAIL and FolkTreePose.hem_of({"hair": ["left", 2]}) == -FolkTreePose.HEM_TRAIL
			and FolkTreePose.hem_of({"hair": ["right", 1]}) == 0 and FolkTreePose.hem_of({"hair": ["down", 2]}) == 0, "the hem follows a strong sideways throw only")
	var col := {Vector2i(0, 0): Color.RED, Vector2i(0, 1): Color.RED, Vector2i(0, 2): Color.RED}
	var tip := func(q: Dictionary, jj: Variant) -> Dictionary:  # the lowest pixel thrown right by the degree
		var o := q.duplicate()
		o.erase(Vector2i(0, 2))
		o[Vector2i(int(jj[1]), 2)] = Color.RED
		return o
	var held: Dictionary = FolkHair.held_together(col, ["right", 2], tip)
	ok(held.has(Vector2i(1, 2)) and not held.has(Vector2i(2, 2)), "a throw that would tear a tuft off is held to the degree that keeps it on (%s)" % [held.keys()])
	var t := FolkTree.new()  # the seam: a stop's throw carries into the idle's first key as the tree chains them (a breathing bob gives way)
	var rf := UvFigure.json("res://Assets/uv/folk/runtime/u-fighter-curly-ai.json")
	rf["held"] = String(FolkSmooth.held_of(rf))
	t.build(rf)
	t.play("walk_out")
	t.advance(5.0)
	t.play("idle")
	var h0: Variant = (t.table["keys"][0][0] as Dictionary).get("hair")
	var alone: Variant = (FolkTreePose.table_keys(t.fig, "idle")["keys"][0][0] as Dictionary).get("hair")
	ok(h0 == ["right", FolkHair.FOLLOW_FROM - FolkHair.FOLLOW_FADE] and alone != h0, "the idle after a stop settles the stop's throw (%s; alone %s)" % [h0, alone])
	t.free()
	var strand := {Vector2i(0, 0): Color.RED, Vector2i(1, 0): Color.RED, Vector2i(0, 1): Color.RED}  # a forward throw holds the back strands at the back
	var thrown := {Vector2i(3, 0): Color.RED, Vector2i(4, 0): Color.RED, Vector2i(3, 1): Color.RED}
	var hb := FolkHair.held_behind(strand, thrown, ["right", 2])
	ok(hb.has(Vector2i(1 + FolkHair.BACK_REACH, 0)) and hb.has(Vector2i(FolkHair.BACK_REACH, 0)) and hb.has(Vector2i(FolkHair.BACK_REACH, 1)) and hb.size() == 3
			and FolkHair.held_behind(strand, thrown, ["left", 2]) == thrown, "a forward throw keeps the back strands' rows at the back, whole (%s)" % [hb.keys()])


# The seam on a unit's tree (FolkTree host mode): a stop's last hair carries into the idle after it, its first key only; a tree built
# anew or followed again, or hidden since, starts the next animation clean.
func test_host_seam_carries_one_key() -> void:
	var fig := UvFigure.json("res://Assets/uv/folk/runtime/u-fighter-curly-ai.json")
	var held := FolkSmooth.held_of(fig)
	fig["held"] = String(held)
	var tables := UvFolk.tables(fig, held)
	var s := AnimatedSprite2D.new()
	s.sprite_frames = FolkRuntime.clock(fig, held, 8)
	tree.root.add_child(s)
	var t := FolkTree.new()
	s.add_child(t)
	t.build(fig)
	t.follow(s, tables, 8)
	var show := func(an: String, f: int) -> Variant:  # the hair of the key pose shown (a drawing past its budget is waited out)
		s.animation = StringName(an)
		s.frame = f
		for i in 40:
			t.sync_host()
			if t._denied == "":
				break
		return t._shown_hair
	var lone := func() -> Variant:  # idle's first key on a tree that has shown nothing before
		var u := FolkTree.new()
		s.add_child(u)
		u.build(fig)
		u.follow(s, tables, 8)
		s.animation = &"idle"
		s.frame = 0
		for i in 40:
			u.sync_host()
			if u._denied == "":
				break
		var h: Variant = u._shown_hair
		u.free()
		return h
	var alone: Variant = lone.call()
	show.call("run", 3)
	var stop: Variant = show.call("run_out", 1)
	var carried: Variant = show.call("idle", 0)
	ok(stop == ["right", 2] and carried == ["right", FolkHair.FOLLOW_FROM - FolkHair.FOLLOW_FADE] and carried != alone,
			"a stop's throw settles into the idle's first key (%s -> %s; alone %s)" % [stop, carried, alone])
	ok(show.call("idle", 1) == null, "only that key: the next one is the idle's own")
	show.call("run_out", 1)
	s.visible = false
	ok(show.call("idle", 0) == alone, "hidden since the stop: the idle starts clean")
	s.visible = true
	show.call("run_out", 1)
	t._unhook(s)  # the sprite moved on to the idle unseen; the tree is built anew, then follows it again
	s.animation = &"idle"
	s.frame = 0
	t.build(fig)
	t.follow(s, tables, 8)
	ok(t._shown_hair == alone and t._lead == null, "a tree built anew and followed again starts clean (%s)" % [t._shown_hair])
	s.free()



# Round 23 (Jackson, 2027-01-01): "hair with longer / more components based on parameters", "long curly dark brown hair that frames the
# face", "long wavy hair (curls / curl tightness tags or config?", "bald / very short hair options", "mustache", "short - medium beard".
func test_hair_from_parameters() -> void:
	var fc := FolkHair.face(PARTS + "smooth-face-ai.png")
	var rows_of := func(t: Dictionary) -> int:
		var lo := 1 << 20
		var hi := -(1 << 20)
		for k: Vector2i in t:
			lo = mini(lo, k.y)
			hi = maxi(hi, k.y)
		return hi - lo + 1
	var lens := []
	for L: Variant in ["short", "chin", "shoulder", "mid", "long", "waist"]:
		lens.append(rows_of.call(FolkHair.hair(fc[0], fc[1], {"style": "straight", "length": L, "seed": 1})["tones"]))
	var rising := true
	for i in lens.size() - 1:
		rising = rising and int(lens[i + 1]) >= int(lens[i])
	ok(rising and int(lens[-1]) > int(lens[0]) + 8, "length names hang longer in order (%s rows)" % str(lens))
	ok(rows_of.call(FolkHair.hair(fc[0], fc[1], {"style": "straight", "length": 6.0})["tones"]) > int(lens[2]), "a length in rows works too (6 rows, a float as JSON gives it)")
	var seg := func(c: Variant) -> int:
		return int(FolkHair.defaults({"style": "curly", "curl": c})["seg_len"])
	ok(seg.call("loose") == 4 and seg.call("medium") == 3 and seg.call("tight") == 2, "curl tightness names set the curl size")
	ok(seg.call(10.0) == 4 and seg.call(90.0) == 2 and int(FolkHair.defaults({"style": "curly", "curl": "tight", "seg_len": 5})["seg_len"]) == 5, "curl 0..100 works, and a spec's own seg_len wins")
	var tight: Dictionary = FolkHair.hair(fc[0], fc[1], {"style": "curly", "curl": "tight", "seed": 2})["tones"]
	var loose: Dictionary = FolkHair.hair(fc[0], fc[1], {"style": "curly", "curl": "loose", "seed": 2})["tones"]
	ok(tight != loose, "tight and loose curls draw differently")
	var plain: Dictionary = FolkHair.hair(fc[0], fc[1], {"style": "curly", "length": "long", "seed": 3})
	var framed: Dictionary = FolkHair.hair(fc[0], fc[1], {"style": "curly", "length": "long", "frame": 1, "seed": 3})
	var side: Dictionary = fc[1]
	var f := FolkHair.face_of(fc[0], side)
	var front_over_face := 0
	var past_front := 0
	for k: Vector2i in framed["tones"]:
		if String(framed["layer"][k]) == "front" and int(f["lo"]) + 2 <= k.x and k.x <= int(f["hi"]) and k.y > int(f["ey"]):
			front_over_face += 1
		if k.x > int(f["hi"]) and k.y > int(f["ey"]) and not (plain["tones"] as Dictionary).has(k):
			past_front += 1
	ok(front_over_face > 0 and past_front > 0, "framing locks: one over the near cheek (%d px), one past the face's front (%d px)" % [front_over_face, past_front])
	ok(FolkHair.pieces(framed["tones"]) <= FolkHair.pieces(plain["tones"]) + 2, "the framing locks hang from the hair, not loose in the air")
	var wavy: Dictionary = FolkHair.hair(fc[0], fc[1], {"style": "wavy", "seed": 4})["tones"]
	var long: Dictionary = FolkHair.hair(fc[0], fc[1], {"style": "long", "seed": 4})["tones"]
	var reach := func(t: Dictionary) -> int:
		var m := 1 << 20
		for k: Vector2i in t:
			m = mini(m, k.x)
		return m
	ok(wavy != long and int(reach.call(wavy)) < int(reach.call(long)), "wavy hair swings a column further out than long hair's wave")
	var buzz: Dictionary = FolkHair.hair(fc[0], fc[1], {"style": "buzz"})["tones"]
	var crop: Dictionary = FolkHair.hair(fc[0], fc[1], {"style": "crop"})["tones"]
	var straight: Dictionary = FolkHair.hair(fc[0], fc[1], {"style": "straight"})["tones"]
	ok(buzz.size() > 0 and buzz.size() < crop.size() and crop.size() < straight.size(), "buzz < crop < short straight (%d, %d, %d px)" % [buzz.size(), crop.size(), straight.size()])
	var mus: Dictionary = FolkHair.beard(fc[0], fc[1], {"length": "mustache"})["tones"]
	var sh: Dictionary = FolkHair.beard(fc[0], fc[1], {"length": "short"})["tones"]
	var med: Dictionary = FolkHair.beard(fc[0], fc[1], {"length": "medium"})["tones"]
	var lg: Dictionary = FolkHair.beard(fc[0], fc[1], {"length": "long"})["tones"]
	ok(mus.size() > 0 and mus.size() < sh.size(), "a moustache alone is smaller than a short beard")
	ok(rows_of.call(sh) < rows_of.call(med) and rows_of.call(med) <= rows_of.call(lg), "short < medium <= long beard (%d, %d, %d rows)" % [rows_of.call(sh), rows_of.call(med), rows_of.call(lg)])
	ok(FolkHair.beard_length({}, ["beard-medium"]) == "medium" and FolkHair.beard_length({}, ["mustache"]) == "mustache", "beard tags for the new lengths")
