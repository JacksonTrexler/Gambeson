extends Test

# The head's facing on the live part tree (docs/folk/facing.md, folk_facing.gd; Jackson, 2026-12-27: "eye anchor too loose", "unit
# faces aren't cohesive in rotation adjustments", "subtle ears", "head on neck: less translation", "hair can be more dangly", "emote:
# looking around calmly, ordinarily, and frantically", "curl segments would be thrown around more at higher intensities"): each facing's
# layout (both eyes centred at the front, one eye only at a profile), eyes anchored to the face across gaze, tilt and an animation's
# frames, ears per facing and firmly attached, hair and hats that change shape with the facing, the head soft-clamped on the neck, hair
# that dangles more down its chain, curls thrown by intensity, the look-around emotes, and the old head when the model is off.

const V := "res://Assets/uv/folk/runtime/u-faces-villager-ai.json"
const CURLY := "res://Assets/uv/folk/runtime/u-fighter-curly-ai.json"
const PAL := "res://Assets/uv/folk/runtime/u-paladin-ai.json"


static func _fig(path: String, extra := {}, drop: Array = []) -> Dictionary:
	var f := UvFigure.json(path)
	f.merge(extra, true)
	for k: String in drop:
		f.erase(k)
	return f


static func _cut(fig: Dictionary, change := {}, anim := "idle", key := 0) -> Dictionary:
	var t := FolkTree.new()
	t.build(fig)
	var K := FolkTreePose.table_keys(fig, anim)
	var f: Array = K["keys"][key]
	t.pose(UvFolk.pose_plus(f[0], change), f[1])
	var c := t.current
	t.free()
	return c


static func _px(c: Dictionary, nm: String) -> Dictionary:
	for L: Dictionary in c["layers"]:
		if String(L["name"]) == nm:
			return L["px"]
	return {}


# The eye pixels (dark: the villager's black eyes, a pupil paled by a glance among them) relative to the head joint.
static func _eyes(c: Dictionary) -> Array:
	var h: Vector2i = c["joints"]["head"]
	var out: Array = []
	var px := _px(c, "eyes")
	for k: Vector2i in px:
		var col: Color = px[k]
		if UvFolkFace.luma(col) < 64:
			out.append(k - h)
	out.sort()
	return out


static func _cols(eyes: Array) -> Array:
	var d := {}
	for k: Vector2i in eyes:
		d[k.x] = true
	var a: Array = d.keys()
	a.sort()
	return a


func test_layouts() -> void:
	var fig := _fig(V)
	var cols := {}
	for f in range(-4, 5):
		cols[f] = _cols(_eyes(_cut(fig, {"facing": f})))
	ok(cols[0].size() == 2 and int(cols[0][0]) == -int(cols[0][1]), "front: both eyes, centred on the head (%s)" % [cols[0]])
	for f in range(-3, 4):
		ok(cols[f].size() == 2, "facing %d shows both eyes (%s)" % [f, cols[f]])
	ok(cols[4].size() == 1 and cols[-4].size() == 1, "a profile shows one eye (%s, %s)" % [cols[4], cols[-4]])
	ok(int(cols[4][0]) > 0 and int(cols[-4][0]) < 0, "a profile's eye sits toward the face's front (%s, %s)" % [cols[4], cols[-4]])
	var near: Array = []
	for f in range(0, 5):
		near.append(int(cols[f][0]))
	var rising := true
	for i in near.size() - 1:
		rising = rising and near[i] <= near[i + 1]
	ok(rising and near[-1] > near[0], "turning toward its profile the near eye moves round toward the middle and on (%s)" % [near])
	var far3 := 0
	for k: Vector2i in _eyes(_cut(fig, {"facing": 3})):
		if k.x == int(cols[3][1]):
			far3 += 1
	ok(far3 == 1, "at 3/4+ the far eye narrows to a pixel behind the nose's bridge (%d)" % far3)
	for f in range(-4, 5):  # a negative facing is its positive one's mirror
		var a := _eyes(_cut(fig, {"facing": f}))
		var b := _eyes(_cut(fig, {"facing": -f}))
		var mb: Array = b.map(func(k: Vector2i) -> Vector2i: return Vector2i(-k.x, k.y))
		mb.sort()
		ok(a == mb, "facing %d mirrors %d" % [f, -f])
	ok(FolkFacing.of({}) == 2 and FolkFacing.of({"turn": 1}) == 3 and FolkFacing.of({"turn": -2}) == 0 and FolkFacing.of({"facing": -4, "turn": 2}) == -4,
			"the old turn reads as facing 2 + turn; a facing key wins")
	var old0 := _eyes(_cut(fig))
	ok(_cols(old0) == cols[2], "turn 0 is the drawn 3/4 view (facing 2), the eyes where they always were (%s)" % [_cols(old0)])


func test_eyes_anchored() -> void:
	var fig := _fig(V)
	for f in range(-4, 5):
		var rest := _cols(_eyes(_cut(fig, {"facing": f, "gaze": null})))
		var bad: Array = []
		var against := 0
		for g in 16:
			for tilt: int in [0, 4, 8, 12]:
				var c := _cut(fig, {"facing": f, "gaze": g, "tilt": tilt})
				for k: Vector2i in _eyes(c):
					var best := 99
					for x: int in rest:  # its socket: the nearest at rest (between two, the one it glanced from toward the facing)
						if absi(k.x - x) < absi(best) or (absi(k.x - x) == absi(best) and signi(k.x - x) == signi(f)):
							best = k.x - x
					if absi(best) > 1:
						bad.append([g, tilt, k])
					elif absi(f) >= 3 and best != 0 and signi(best) != signi(f):
						against += 1
		ok(bad.is_empty(), "facing %d: across 16 gazes and 4 tilts every eye pixel stays within a pixel of its socket (%s)" % [f, bad.slice(0, 4)])
		ok(against == 0, "facing %d: no glance against a strong facing (%d)" % [f, against])
	# across an animation's frames holding a facing: the eyes keep their place on the face
	for f: int in [0, 2, 4, -3]:
		var t := FolkTree.new()
		t.build(fig)
		t.hold({"facing": f, "gaze": null})
		var seen := {}
		for p: Dictionary in FolkTreePose.timeline(fig, "idle", 12) + FolkTreePose.timeline(fig, "walk", 12):
			t.pose(p)
			seen[JSON.stringify(_eyes(t.current))] = true
		t.free()
		ok(seen.size() == 1, "facing %d held through idle and walk: the eyes never move on the face (%d placements)" % [f, seen.size()])


func test_hair_covers_not_moves() -> void:
	var fig := _fig(CURLY)
	for f in range(-4, 5):
		var c := _cut(fig, {"facing": f})
		var bald := _cut(_fig(CURLY, {}, ["hair_spec"]), {"facing": f})
		var e := _px(c, "eyes").keys()
		var eb := _px(bald, "eyes").keys()
		var subset := true
		for k: Vector2i in e:
			subset = subset and eb.has(k)
		ok(subset, "facing %d: an eye under the curls is covered where it is, never moved (%d of %d shown)" % [f, e.size(), eb.size()])


static func _ear_px(c: Dictionary) -> Dictionary:
	var out := {}
	for nm: String in ["ears_back", "ears", "ear_tips"]:
		out.merge(_px(c, nm))
	return out


# Ear pixels that show in the drawing (no later layer over them), left and right of the head joint.
static func _shown_ears(c: Dictionary) -> Array:
	var img := FolkTreePose.render(c, {})
	var ear := _ear_px(c)
	var h: Vector2i = c["joints"]["head"]
	var l := 0
	var r := 0
	for k: Vector2i in ear:
		if k.x >= 0 and k.y >= 0 and k.x < img.get_width() and k.y < img.get_height() and img.get_pixelv(k).to_rgba32() == (ear[k] as Color).to_rgba32():
			if k.x < h.x:
				l += 1
			else:
				r += 1
	return [l, r]


func test_ears() -> void:
	var bald := _fig(V, {}, ["hair_spec"])
	var s0 := _shown_ears(_cut(bald, {"facing": 0}))
	var s2 := _shown_ears(_cut(bald, {"facing": 2}))
	var s4 := _shown_ears(_cut(bald, {"facing": 4}))
	ok(s0[0] >= 2 and s0[1] >= 2, "front: both ears show (%s)" % [s0])
	ok(s2[0] >= 2 and s2[1] <= 2, "3/4: the near ear shows, the far one a squished pixel or two at most (%s)" % [s2])
	ok(s4[0] + s4[1] >= 3, "profile: the near ear whole (%s)" % [s4])
	var haired := _shown_ears(_cut(_fig(V), {"facing": 2}))
	ok(haired[1] <= s2[1], "with hair the far ear is hidden behind it as much or more (%s)" % [haired])
	var c4 := _cut(bald, {"facing": 4})
	ok(_px(c4, "ears_back").keys().filter(func(k: Vector2i) -> bool: return k.x > (c4["joints"]["head"] as Vector2i).x + 1).is_empty(),
			"profile: no far ear")
	# firmly attached: the ears and the face are one piece (8-connected)
	for f in range(-4, 5):
		for fig: Dictionary in [bald, _fig(V, {"ears": {"type": "long", "length": 4}}, ["hair_spec"]), _fig(V, {"ears": "large"}, ["hair_spec"])]:
			var c := _cut(fig, {"facing": f})
			var all := _ear_px(c)
			var face := _px(c, "face")
			all.merge(face)
			ok(_connected(all), "facing %d, %s ears: rooted in the head (one connected piece)" % [f, FolkFacing.ears_of(fig)[0]])
	# types and lengths
	var elf := _fig(V, {"species": "elf"}, ["hair_spec"])
	ok(FolkFacing.ears_of(elf) == ["pointy", 2] and FolkFacing.ears_of(_fig(V, {"species": "fairy"}))[0] == "long", "kin defaults: an elf's pointy, a fairy's long")
	var t2 := _px(_cut(_fig(V, {"ears": {"type": "pointy", "length": 2}}, ["hair_spec"]), {"facing": 0}), "ear_tips").size()
	var t4 := _px(_cut(_fig(V, {"ears": {"type": "pointy", "length": 4}}, ["hair_spec"]), {"facing": 0}), "ear_tips").size()
	ok(t2 > 0 and t4 > t2, "a pointy ear's tip runs as long as asked (%d, %d)" % [t2, t4])
	ok(_ear_px(_cut(_fig(V, {"ears": "none"}, ["hair_spec"]), {"facing": 0})).is_empty(), "ears none: no ears")
	var helmed := _fig(PAL, {"helmet": "Assets/uv/parts/humanoid/great-helm-ai.png"})
	ok(_ear_px(_cut(helmed, {"facing": 0})).is_empty(), "a full helm covers the ears")
	var skin: Array = (UvFigure.part(String(bald["head"])).materials().get("skin", []) as Array)
	ok(not skin.is_empty(), "the ears are shades of the face's own skin")


static func _connected(px: Dictionary) -> bool:
	if px.is_empty():
		return true
	var ks: Array = px.keys()
	ks.sort()
	var seen := {ks[0]: true}
	var q: Array = [ks[0]]
	while not q.is_empty():
		var k: Vector2i = q.pop_back()
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				var n := k + Vector2i(dx, dy)
				if px.has(n) and not seen.has(n):
					seen[n] = true
					q.append(n)
	return seen.size() == px.size()


static func _width(px: Dictionary) -> int:
	var lo := 1 << 20
	var hi := -(1 << 20)
	for k: Vector2i in px:
		lo = mini(lo, k.x)
		hi = maxi(hi, k.x)
	return hi - lo + 1 if hi >= lo else 0


# A layer's shape relative to the head joint, as rows of columns.
static func _shape(c: Dictionary, nm: String) -> Array:
	var h: Vector2i = c["joints"]["head"]
	var a: Array = _px(c, nm).keys().map(func(k: Vector2i) -> Vector2i: return k - h)
	a.sort()
	return a


func test_hair_and_hats_change_shape() -> void:
	var fig := _fig(CURLY)
	var w := {}
	var shapes := {}
	for f: int in [0, 2, 4]:
		var c := _cut(fig, {"facing": f})
		w[f] = _width(_px(c, "hair_core"))
		shapes[f] = _shape(c, "hair_core")
	ok(int(w[4]) > int(w[2]), "the hair's core is wider at a profile (the skull's back) than at 3/4 (%s)" % [w])
	var translated := false
	for dx in range(-3, 4):
		var moved: Array = (shapes[2] as Array).map(func(k: Vector2i) -> Vector2i: return k + Vector2i(dx, 0))
		moved.sort()
		translated = translated or moved == shapes[0]
	ok(shapes[0] != shapes[2] and not translated, "front's hair is redrawn, not the 3/4 hair slid")
	var knight := _fig(PAL, {"helmet": "Assets/uv/parts/humanoid/kettle-helm-ai.png"})
	var hw := {}
	var hs := {}
	for f: int in [0, 2, 4]:
		var c := _cut(knight, {"facing": f})
		hw[f] = _width(_px(c, "helm"))
		hs[f] = _shape(c, "helm")
	ok(hs[0] != hs[4] and hs[4] != hs[2] and int(hw[4]) != int(hw[2]), "a helmet changes with the facing (widths %s)" % [hw])
	ok(_connected(_px(_cut(knight, {"facing": 4}), "helm")) and _connected(_px(_cut(fig, {"facing": 0}), "hair_core")), "remapped, still one piece")


func test_head_soft_on_neck() -> void:
	var prev := 0
	var mono := true
	for v in 8:
		var s := FolkFacing.soft(v, "y")
		mono = mono and s >= prev and s <= v
		prev = s
	ok(mono and FolkFacing.soft(7, "y") < 7 and FolkFacing.soft(-7, "x") == -FolkFacing.soft(7, "x"), "soft: never more than asked, rising, easing to its limit")
	var fig := _fig(V)
	var base := _cut(fig)
	var off := func(change: Dictionary) -> Vector2i: return (_cut(fig, change)["joints"]["head"] as Vector2i) - (base["joints"]["head"] as Vector2i)
	var d2: Vector2i = off.call({"head": [0, 2]})
	var d4: Vector2i = off.call({"head": [0, 4]})
	var x3: Vector2i = off.call({"head": [3, 0]})
	ok(d4.y <= 2 and d4.y >= d2.y and x3.x < 3, "a head pushed 4 down moves %d, pushed 3 forward moves %d: less toward the limit" % [d4.y, x3.x])
	var t1: Vector2i = off.call({"turn": 1})
	ok(t1 == Vector2i.ZERO, "a turn turns the face, it no longer slides the head (%s)" % [t1])


func test_dangle_and_curls() -> void:
	var strand := {}
	for y in range(0, 9):
		strand[Vector2i(0, y)] = Color.RED
	var lin := FolkFacing.dangle(strand, ["left", 1], 1, 0)
	var dang := FolkFacing.dangle(strand, ["left", 1], 1, 60)
	var tip := func(px: Dictionary) -> int:
		var m := 0
		for k: Vector2i in px:
			if k.y == 8:
				m = mini(m, k.x)
		return m
	ok(int(tip.call(dang)) < int(tip.call(lin)), "the far end dangles further than a stiff strand (%d vs %d)" % [tip.call(dang), tip.call(lin)])
	var root_held := dang.has(Vector2i(0, 0))
	ok(root_held, "the root above the eyes holds")
	var rows := {}
	for k: Vector2i in dang:
		rows[k.y] = true
	ok(rows.size() == 9, "every row of the strand still drawn (attached)")
	var curls := {}
	for y in range(0, 12):
		curls[Vector2i(0, y)] = Color.RED
		curls[Vector2i(1, y)] = Color.RED
	var side := {"sway": 1, "seg": 3}
	var calm := FolkFacing.sway_curls(curls, {"lean": 7, "intensity": 0}, side, 60)
	var wild := FolkFacing.sway_curls(curls, {"lean": 7, "intensity": 3}, side, 60)
	ok(int(tip.call(_rows_at(wild, 11))) < int(tip.call(_rows_at(calm, 11))), "curls are thrown further at a higher intensity")
	ok(FolkFacing.intensity({"lean": 8, "hair": ["left", 2], "air": 1}) == 3 and FolkFacing.intensity({}) == 0, "intensity from lean, the hair's push and air")


# Round 22 (Jackson, 2027-01-01): "hair parts need more redundancy / less movement at outer extremes for high movement".
func test_hard_throw_holds_tips_and_fills() -> void:
	var strand := {}
	for y in range(0, 9):
		strand[Vector2i(0, y)] = Color.RED
	var old_way := -roundi(2.0 * (1.0 + 0.6))  # the tip before: the push and 60% more
	var hard := FolkFacing.dangle(strand, ["left", 2], 1, 60)
	var hard3 := FolkFacing.dangle(strand, ["left", 3], 1, 60)
	var tip_x := func(px: Dictionary) -> int:
		var m := 0
		for k: Vector2i in px:
			if k.y == 8:
				m = mini(m, k.x)
		return m
	ok(int(tip_x.call(hard)) > old_way and int(tip_x.call(hard)) >= -2, "thrown hard, the tip travels less than it did (%d px, was %d)" % [tip_x.call(hard), old_way])
	ok(int(tip_x.call(hard3)) >= -3 and int(tip_x.call(hard3)) > -roundi(3.0 * 1.6), "thrown harder still, the tip no further than the push (%d)" % tip_x.call(hard3))
	var mid_row := func(px: Dictionary, y: int) -> int:
		var m := 0
		for k: Vector2i in px:
			if k.y == y:
				m = mini(m, k.x)
		return m
	ok(int(mid_row.call(hard, 6)) <= int(tip_x.call(hard)), "the outer end is held back, not thrown past the strand above it")
	var gaps := 0
	for y in range(0, 9):
		var xs: Array = []
		for k: Vector2i in hard:
			if k.y == y:
				xs.append(k.x)
		xs.sort()
		if xs.is_empty():
			gaps += 1
		for i in xs.size() - 1:
			if int(xs[i + 1]) - int(xs[i]) > 1:
				gaps += 1
	ok(gaps == 0, "every row of the thrown strand is filled from where it hung to where it swung (redundancy)")
	ok(FolkHair.pieces(hard) == 1 and FolkHair.pieces(hard3) == 1, "the thrown strand stays one piece")
	var light := FolkFacing.dangle(strand, ["left", 1], 1, 60)
	ok(int(tip_x.call(light)) <= -1, "a light push still dangles (%d)" % tip_x.call(light))


static func _rows_at(px: Dictionary, y: int) -> Dictionary:
	var out := {}
	for k: Vector2i in px:
		if k.y == y:
			out[Vector2i(k.x, 8)] = px[k]
	return out


func test_look_emotes() -> void:
	var fps := []
	for n: String in ["look_calm", "look_ordinary", "look_frantic"]:
		var E := UvFolk.effect(n)
		ok(not E.is_empty(), "%s is an emote" % n)
		fps.append(float(E.get("fps", 0)))
		var facings := {}
		var left := false
		var right := false
		for st: Dictionary in E["steps"]:
			if st.has("facing"):
				facings[int(st["facing"])] = true
				left = left or int(st["facing"]) < 0
				right = right or int(st["facing"]) > 2
		ok(facings.size() >= 4 and left and right, "%s looks both ways (%s)" % [n, facings.keys()])
	ok(fps[0] < fps[1] and fps[1] < fps[2], "calm is slowest, frantic fastest (%s)" % [fps])
	var fr := UvFolk.effect("look_frantic")
	var wide := 0
	var jerks := 0
	for st: Dictionary in fr["steps"]:
		if String(st.get("eyes", "")) == "wide":
			wide += 1
		if st.has("head"):
			jerks += 1
	ok(wide == (fr["steps"] as Array).size() and jerks >= 3, "frantic: wide-eyed all through, small head jerks (%d)" % jerks)
	var calm := UvFolk.effect("look_calm")
	var holds := 0
	var st0: Array = calm["steps"]
	for i in range(1, st0.size()):
		if int((st0[i] as Dictionary).get("facing", 2)) == int((st0[i - 1] as Dictionary).get("facing", 2)):
			holds += 1
	ok(holds >= 4, "calm pauses on a facing (%d holds)" % holds)
	# on the tree: each step draws its facing
	var fig := _fig(V)
	var t := FolkTree.new()
	t.build(fig)
	var K := FolkTreePose.table_keys(fig, "idle")
	var f: Array = K["keys"][0]
	var seen := {}
	for st: Dictionary in fr["steps"]:
		t.pose(UvFolk.pose_plus(f[0], st), f[1])
		seen[_cols(_eyes(t.current)).size()] = true
	t.free()
	ok(seen.has(1) and seen.has(2), "frantic on the tree: profiles (one eye) and both eyes")
	var r := FolkSmooth.survey_fx(V, ["look_calm", "look_ordinary", "look_frantic"], 2)
	var n := 0
	for k: String in FolkSmooth.KINDS:
		n += int(r["counts"][k])
	ok(n == 0, "the look-around emotes walk clean (FolkSmooth: %s)" % [r["counts"]])


func test_model_off_is_the_old_head() -> void:
	var fig := _fig(V)
	FolkFacing.enabled = false
	FolkTree.forget()
	var c := _cut(fig, {"turn": 1})
	var b := _cut(fig)
	FolkFacing.enabled = true
	FolkTree.forget()
	ok(_ear_px(c).is_empty() and (c["joints"]["head"] as Vector2i).x == (b["joints"]["head"] as Vector2i).x + 1,
			"off (the parity tests): no ears, a turned head slides a pixel as it did")


func test_ear_pickers() -> void:
	var d := UvDoll.new()
	d.figure = "res://Assets/uv/folk/runtime/u-faces-villager-ai.json"
	var er := FolkBuildUi.ears_picker(func() -> UvDoll: return d, func() -> void: pass)
	var o: OptionButton = er[1]
	var n: SpinBox = er[2]
	var at := -1
	for i in o.item_count:
		if String(o.get_item_metadata(i)) == "pointy":
			at = i
	ok(at > 0, "the Ears picker lists the types (%d items)" % o.item_count)
	o.select(at)
	o.item_selected.emit(at)
	ok(d.ears.get("type") == "pointy" and int(d.ears.get("length", 0)) == 2, "picking pointy sets the doll's ears with its own length (%s)" % [d.ears])
	n.value = 4
	n.value_changed.emit(4.0)
	ok(int(d.ears["length"]) == 4 and FolkFacing.ears_of(d.spec()) == ["pointy", 4], "the length box sets the tip (%s, %s, box %s)" % [FolkFacing.ears_of(d.spec()), d.ears, n.value])
	o.select(0)
	o.item_selected.emit(0)
	ok(d.ears.is_empty() and not d.spec().has("ears"), "its kin's: the doll's own ears off")
	(er[0] as Node).free()
	var t: Tavern = load(Tavern.SCENE).instantiate()
	tree.root.add_child(t)
	ok(t.find_child("EarsRow", true, false) != null and t.ears_pick != null, "the Tavern shows the Ears row")
	t.free()
