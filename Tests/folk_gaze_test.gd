extends Test

# Glances by shading (docs/folk/facing.md "Glances"; folk_face_kit.gd glance, folk_facing.gd eyes; Jackson, 2026-12-29: "eye changes
# should be more subtle (use shading / light shadow / make existing eye pixels more transparent if not looking in a direction, distance
# between should stay the same while looking for slight right, center, slight left"): slight left, centre and slight right keep the
# eyes' anchor columns and spacing (the kit's heads and the drawn ones), every gaze at a fixed facing keeps every eye pixel where it is
# and shows the look by shading (different for each way), dot eyes glance by a half-tone socket pixel, looking down shades the lid,
# the larger turns still move the anchors (a profile shows one eye), and the look emotes lead their turns with a glance.

const V := "res://Assets/uv/folk/runtime/u-faces-villager-ai.json"
const DRAWN := "res://Assets/uv/folk/figures/i-martial-ai.json"


static func _fig(path: String, extra := {}) -> Dictionary:
	var f := UvFigure.json(path)
	f.merge(extra, true)
	f.erase("hair_spec")  # bald: nothing covers an eye
	f.erase("hair")
	f.erase("helmet")
	return f


static func _eyes(fig: Dictionary, change: Dictionary) -> Dictionary:
	var t := FolkTree.new()
	t.build(fig)
	var K := FolkTreePose.table_keys(fig, "idle")
	var k0: Array = K["keys"][0]
	t.pose(UvFolk.pose_plus(k0[0], change), k0[1])
	var c: Dictionary = t.current
	t.free()
	var h: Vector2i = c["joints"]["head"]
	for L: Dictionary in c["layers"]:
		if String(L["name"]) == "eyes":
			var out := {}
			for k: Vector2i in L["px"]:
				out[k - h] = L["px"][k]
			return out
	return {}


static func _keys(px: Dictionary) -> Array:
	var a: Array = px.keys()
	a.sort()
	return a


static func _screen_cols(Vw: Dictionary, f: int) -> Array:
	var K: Dictionary = Vw["kit"]
	var out: Array = []
	for nm: String in ["eye_near", "eye_far"]:
		if K[nm]["shown"]:
			for c: int in K[nm]["cols"]:
				out.append(-c if f < 0 else c)
	out.sort()
	return out


func test_small_turns_keep_the_eyes() -> void:
	for shape: String in FolkFaceKit.names("eyes"):
		var fig := _fig(V, {"face": {"eyes": shape}})
		var t := FolkTree.new()
		t.build(fig)
		var cols := {}
		for f: int in [-1, 0, 1]:
			cols[f] = _screen_cols(FolkFaceKit.view(t.fig, t.ctx, absi(f), f < 0), f)
		t.free()
		ok(cols[-1] == cols[0] and cols[1] == cols[0] and cols[0].size() >= 2, "%s eyes: slight left, centre and slight right keep the anchor columns (%s %s %s)" % [shape, cols[-1], cols[0], cols[1]])
		var rest := _keys(_eyes(fig, {"facing": 0, "gaze": null}))
		var lay := {}
		for f: int in [-1, 1]:
			var at := _eyes(fig, {"facing": f, "gaze": null})
			var keep := true
			for k: Vector2i in rest:
				keep = keep and at.has(k)
			ok(keep, "%s eyes, facing %d: every eye pixel of the front stays where it is (%s vs %s)" % [shape, f, _keys(at), rest])
			lay[f] = at
		ok(lay[-1] != lay[1], "%s eyes: slight left and slight right shade differently" % shape)
	# a drawn head (not the kit's) alike: its small turns draw the front's eyes, shaded toward the turn
	var dfig := _fig(DRAWN)
	var d0 := _keys(_eyes(dfig, {"facing": 0, "gaze": null}))
	ok(not d0.is_empty(), "the drawn head shows its eyes")
	for f: int in [-1, 1]:
		var at := _eyes(dfig, {"facing": f, "gaze": null})
		var keep := true
		for k: Vector2i in d0:
			keep = keep and at.has(k)
		var near := true
		for k: Vector2i in at:
			var best := 99
			for r: Vector2i in d0:
				best = mini(best, absi(k.x - r.x) + absi(k.y - r.y))
			near = near and best <= 1
		ok(keep and near, "drawn head, facing %d: the front's eye pixels, a half-tone beside them at most (%s vs %s)" % [f, _keys(at), d0])


func test_gaze_shades_never_moves() -> void:
	for path: String in [V, DRAWN]:
		for shape: String in (FolkFaceKit.names("eyes") if path == V else PackedStringArray(["drawn"])):
			var fig := _fig(path, {"face": {"eyes": shape}} if path == V else {})
			for f: int in [0, 2]:
				var rest := _eyes(fig, {"facing": f, "gaze": null})
				var bad: Array = []
				var looks := {}
				for g in 16:
					var at := _eyes(fig, {"facing": f, "gaze": g})
					for k: Vector2i in rest:
						if not at.has(k):
							bad.append([g, k])
					for k: Vector2i in at:
						if rest.has(k):
							continue
						var best := 99
						for r: Vector2i in rest:
							best = mini(best, maxi(absi(k.x - r.x), absi(k.y - r.y)))
						if best > 1:
							bad.append([g, k])
					looks[g] = at
				ok(bad.is_empty(), "%s, facing %d: across 16 gazes no eye pixel moves (only shading on and beside it) (%s)" % [shape, f, bad.slice(0, 3)])
				var ways := {}
				for g: int in [0, 4, 8, 12]:
					ways[JSON.stringify(_keys(looks[g]).map(func(k: Vector2i) -> String: return "%s%s" % [k, (looks[g][k] as Color).to_html()]))] = true
				var want := 4 if f == 0 else 3  # a 3/4 head's narrowed far eye doesn't glance; the near one alone may read forward and up alike
				ok(ways.size() >= want - (1 if shape == "drawn" else 0), "%s, facing %d: right, up, left and down shade differently (%d ways)" % [shape, f, ways.size()])
	# looking down shades the lid above the eye; up fades the eye's bottom row
	var fig := _fig(V)
	var rest := _eyes(fig, {"facing": 0, "gaze": null})
	var top := 99
	var bottom := -99
	for k: Vector2i in rest:
		top = mini(top, k.y)
		bottom = maxi(bottom, k.y)
	var down := _eyes(fig, {"facing": 0, "gaze": 12})
	var lidded := 0
	for k: Vector2i in down:
		if k.y < top:
			lidded += 1
	ok(lidded >= 2, "looking down shades the lids above the eyes (%d)" % lidded)
	var up := _eyes(fig, {"facing": 0, "gaze": 4})
	var faded := 0
	var kept := 0
	for k: Vector2i in rest:
		if k.y == bottom and up[k] != rest[k]:
			faded += 1
		if k.y == top and up[k] == rest[k]:
			kept += 1
	ok(faded >= 2 and kept >= 2, "looking up fades the eyes' bottom row and keeps the top (%d, %d)" % [faded, kept])
	# a dot eye glances by a half-tone socket pixel on the side away from the look
	var dot := _fig(V, {"face": {"eyes": "dot"}})
	var d0 := _eyes(dot, {"facing": 0, "gaze": null})
	var dr := _eyes(dot, {"facing": 0, "gaze": 0})
	var extra: Array = []
	for k: Vector2i in dr:
		if not d0.has(k):
			extra.append(k)
	var left_of := true
	for k: Vector2i in extra:
		left_of = left_of and d0.has(k + Vector2i(1, 0))
	ok(not extra.is_empty() and left_of, "dot eyes looking right: a half-tone pixel on each eye's left (%s)" % [extra])


func test_large_turns_still_move() -> void:
	ok(FolkFaceKit.eye_facing(1) == 0 and FolkFaceKit.eye_facing(2) == 2 and FolkFaceKit.eye_facing(3) == 3 and FolkFaceKit.eye_facing(4) == 4, "only the slight turn keeps the front's eyes")
	var fig := _fig(V)
	var t := FolkTree.new()
	t.build(fig)
	var c0 := _screen_cols(FolkFaceKit.view(t.fig, t.ctx, 0, false), 0)
	var c2 := _screen_cols(FolkFaceKit.view(t.fig, t.ctx, 2, false), 2)
	var c4 := _screen_cols(FolkFaceKit.view(t.fig, t.ctx, 4, false), 4)
	var c4m := _screen_cols(FolkFaceKit.view(t.fig, t.ctx, 4, true), -4)
	t.free()
	ok(c2 != c0 and c4 != c2, "3/4 and the profile move the anchors (%s %s %s)" % [c0, c2, c4])
	ok(c4.size() == 1 and c4m.size() == 1 and int(c4[0]) > 0 and int(c4m[0]) < 0, "a profile: one eye toward the face's front (%s %s)" % [c4, c4m])
	# no glance against a strong facing: the 3/4+ head's eyes the same looking back as at rest
	var a := _eyes(fig, {"facing": 3, "gaze": null})
	var b := _eyes(fig, {"facing": 3, "gaze": 8})
	ok(a == b, "facing 3: no glance back against the facing")


func test_emotes_lead_with_the_eyes() -> void:
	for n: String in ["look_calm", "look_ordinary"]:
		var steps: Array = UvFolk.effect(n)["steps"]
		var leads := 0
		for i in steps.size():
			var a: Dictionary = steps[i]
			var b: Dictionary = steps[(i + 1) % steps.size()]
			var df := int(b.get("facing", 2)) - int(a.get("facing", 2))
			if df != 0 and a.get("gaze") != null:
				var gx := (UvFolk._gaze({"gaze": a["gaze"]})[0] as Vector2i).x
				if signi(gx) == signi(df):
					leads += 1
		ok(leads >= 2, "%s: the eyes glance the way the head then turns (%d leads)" % [n, leads])
