extends Test

# Holds (docs/folk/magic.md "Palm-up holds", docs/folk/weapons.md "Grounded staffs"; FolkHold): an open palm under a held element or an
# orb, the energy just above it; a staff's foot on the ground row, planted and lifted on the walk without sliding, the weight leaned on it.

const FF := "res://Assets/uv/folk/figures/%s.json"
const RT := "res://Assets/uv/folk/runtime/%s.json"


static func _fig(path: String, over := {}) -> Dictionary:
	var f := UvFigure.json(path).duplicate(true)
	for k: String in over:
		if over[k] == null:
			f.erase(k)
		else:
			f[k] = over[k]
	return f


static func _layer(c: Dictionary, nm: String) -> Dictionary:
	for L: Dictionary in c["layers"]:
		if String(L["name"]) == nm:
			return L
	return {}


static func _origin() -> Vector2i:
	return Vector2i(int(UvFolk.R()["origin"][0]), int(UvFolk.R()["origin"][1]))


# Every drawing of an animation as the tree plays it at a rate: [[pose, sub]].
static func _drawings(fig: Dictionary, anim: String, rate := 24.0) -> Array:
	var K := FolkTreePose.table_keys(fig, anim)
	var out: Array = []
	for d: Dictionary in FolkTreePose.table_schedule(fig, K, rate):
		out.append([d["pose"], d["sub"]])
	return out


static func _cuts(fig: Dictionary, anim: String, rate := 24.0) -> Array:
	var t := FolkTree.new()
	t.build(fig)
	var out: Array = []
	for d: Array in _drawings(fig, anim, rate):
		t.pose(d[0], d[1])
		out.append(t.current)
	t.free()
	return out


static func _joined(a: Dictionary, b: Dictionary) -> bool:
	for k: Vector2i in a:
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				if b.has(k + Vector2i(dx, dy)):
					return true
	return false


# The palm's top row and columns in a cut, from the hand layer: [top, x0, x1] (or [] when the hand isn't a palm).
static func _palm(c: Dictionary, s: String, Bd: Dictionary) -> Array:
	var hp: Dictionary = _layer(c, "hand_" + s).get("px", {})
	if hp.is_empty():
		return []
	var ps := FolkHold.palm_size(Bd)
	var rows := {}
	for k: Vector2i in hp:
		rows[k.y] = (rows.get(k.y, []) as Array) + [k.x]
	var ys := rows.keys()
	ys.sort()
	if ys.size() != 3:
		return []
	var top := int(ys[1])
	var xs: Array = rows[top]
	xs.sort()
	var under: Array = rows[int(ys[2])]
	var tip: Array = rows[int(ys[0])]
	if xs.size() != ps.x or int(xs[-1]) - int(xs[0]) != ps.x - 1 or under.size() != ps.x - 1 or tip.size() != 1 or int(tip[0]) != int(xs[-1]):
		return []
	return [top, int(xs[0]), int(xs[-1])]


# Where a pose's energy e is stamped: [top-left, size] (as FolkCompose.energy places it).
static func _stamp_box(fig: Dictionary, c: Dictionary, e: Dictionary) -> Array:
	var Bd := FolkBuild.body_of(fig)
	var fr: Dictionary = FolkTreePose.bones(Bd, c["pose"])[1]
	var a := FolkCompose.anchor(fig, {}, fr, _origin(), String(e.get("at", "hand_l")), c["pose"])
	var s := FolkCompose.stamp(String(e.get("kind", "orb")), int(e.get("size", 1)), e.get("phase"))
	var h := s.size()
	var w := String(s[0]).length()
	return [Vector2i(a.x + int(e.get("dx", 0)) - w / 2, a.y + int(e.get("dy", 0)) - h / 2), Vector2i(w, h)]


func test_palm_up_under_held_elements() -> void:
	var cases := [["fire staff", _fig(FF % "h-wizard-fire-ai"), "l"], ["storm staff", _fig(FF % "g-wizard-gray-ai", {"element": "storm"}), "l"],
		["frost bare", _fig(FF % "g-wizard-gray-ai", {"element": "frost", "weapon": null}), "r"],
		["void bare", _fig(FF % "g-wizard-gray-ai", {"element": "void", "weapon": null}), "r"]]
	for cs: Array in cases:
		var fig: Dictionary = cs[1]
		var s: String = cs[2]
		var Bd := FolkBuild.body_of(fig)
		var n := 0
		var bad: Array = []
		for an: String in ["invoke_blast_held", "invoke_raise_held", "invoke_coalesce_held"]:
			for c: Dictionary in _cuts(fig, an, 0.0):  # the keys
				var p: Dictionary = c["pose"]
				if not p.get("palm_" + s, false):
					bad.append("%s: no palm" % an)
					continue
				var pm := _palm(c, s, Bd)
				if pm.is_empty():
					bad.append("%s: the hand isn't drawn as a palm" % an)
					continue
				if not _joined(_layer(c, "hand_" + s)["px"], _layer(c, "forearm_" + s)["px"]):
					bad.append("%s: the palm is off the forearm" % an)
				for e: Variant in FolkCompose._energies(p.get("energy")):
					var b := _stamp_box(fig, c, e)
					var bottom := (b[0] as Vector2i).y + (b[1] as Vector2i).y - 1
					var mid := (b[0] as Vector2i).x + (b[1] as Vector2i).x / 2
					if bottom != int(pm[0]) - 1 or mid < int(pm[1]) or mid > int(pm[2]):
						bad.append("%s: the energy (bottom %d, middle %d) isn't just above the palm (top %d, %d..%d)" % [an, bottom, mid, pm[0], pm[1], pm[2]])
				n += 1
		ok(n >= 24 and bad.is_empty(), "%s: every held key has an open palm under the energy, attached (%d keys; %s)" % [cs[0], n, bad.slice(0, 3)])


func test_released_casts_drop_the_palm() -> void:
	var fig := _fig(FF % "h-wizard-fire-ai")
	var A := FolkTreePose.table_keys(fig, "invoke_blast")
	var palms: Array = []
	for f: Array in A["keys"]:
		palms.append(bool((f[0] as Dictionary).get("palm_l", false)))
	ok(palms == [false, true, true, true, false, false, false, false], "the blast: a palm from the gather to the peak, none at the release (%s)" % [palms])


func test_orb_rests_on_the_palm() -> void:
	var fig := _fig(RT % "u-orc-tiara-ai")
	var Bd := FolkBuild.body_of(fig)
	var n := 0
	var bad: Array = []
	for an: String in ["idle", "walk", "invoke_blast_held"]:
		for c: Dictionary in _cuts(fig, an):
			var pm := _palm(c, "l", Bd)
			var orb: Dictionary = _layer(c, "offhand").get("px", {})
			if pm.is_empty() or orb.is_empty():
				bad.append("%s: palm %s, orb %d px" % [an, pm, orb.size()])
				continue
			var low := -99
			for k: Vector2i in orb:
				low = maxi(low, k.y)
			var cols := 0
			for k: Vector2i in orb:
				if k.y == low and k.x >= int(pm[1]) and k.x <= int(pm[2]):
					cols += 1
			if low != int(pm[0]) or cols == 0 or _layer(c, "hand_l:fingers").is_empty():
				bad.append("%s: the orb's lowest row %d (palm top %d, %d over it), cup %s" % [an, low, pm[0], cols, not _layer(c, "hand_l:fingers").is_empty()])
			n += 1
	ok(n > 20 and bad.is_empty(), "the orb rests in the open palm, the palm's cup over its lowest row, in every drawing (%d; %s)" % [n, bad.slice(0, 3)])


static func _staff_low(c: Dictionary, nm := "weapon") -> Vector2i:
	return FolkHold.foot_of(_layer(c, nm).get("px", {}))


func test_staff_foot_on_the_ground() -> void:
	var gy := _origin().y + FolkHold.ground_row()
	var figs := [["wizard", _fig(FF % "g-wizard-gray-ai")], ["halfling", _fig(RT % "u-halfling-staff-ai")], ["sun cleric", _fig(FF % "j-cleric-sun-ai")],
		["drowsy wizard", _fig(FF % "g-wizard-gray-ai", {"modifiers": ["drowsy"]})]]
	for fp: Array in figs:
		var fig: Dictionary = fp[1]
		var bad: Array = []
		var planted := 0
		var total := 0
		for an: String in ["idle", "walk", "ready", "hurt", "staff_chant", "staff_barrier", "invoke_raise", "invoke_blast", "downed"]:
			if FolkTreePose.table_keys(fig, an).is_empty():
				continue
			var here := 0
			for c: Dictionary in _cuts(fig, an):
				total += 1
				if not (c["pose"] as Dictionary).has("staff_ground"):
					continue
				var f := _staff_low(c)
				var want := gy - int((c["pose"]["staff_ground"] as Dictionary).get("lift", 0))
				if f.y != want:
					bad.append("%s: foot row %d, not %d" % [an, f.y, want])
				planted += 1
				here += 1
			if an in ["idle", "walk", "hurt", "staff_chant"] and here == 0:
				bad.append("%s: never planted" % an)
		ok(planted * 2 > total and bad.is_empty(), "%s: the staff's foot stands on the ground row in every planted drawing (%d of %d; %s)" % [fp[0], planted, total, bad.slice(0, 4)])


func test_raised_staff_moments_stay_raised() -> void:
	var fig := _fig(FF % "g-wizard-gray-ai")
	var grounded := 0
	for an: String in ["staff_raise", "staff_attack", "run", "attack"]:
		for f: Array in FolkTreePose.table_keys(fig, an)["keys"]:
			if String((f[1] as Dictionary).get("a", "")) == "idle":
				continue  # an attack's lead and last settle key are the end pose, the idle's first key, where the staff rests (docs/folk/combat.md "Attack phases")
			if (f[0] as Dictionary).has("staff_ground"):
				grounded += 1
	ok(grounded == 0, "the raise, the spiral, the run and the swing keep the staff off the ground (%d grounded keys)" % grounded)


func test_walking_staff_planted_without_sliding() -> void:
	var O := _origin()
	for fp: Array in [["wizard", _fig(FF % "g-wizard-gray-ai")], ["halfling", _fig(RT % "u-halfling-staff-ai")]]:
		var fig: Dictionary = fp[1]
		var Bd := FolkBuild.body_of(fig)
		var offs := {}
		var lifted := 0
		var planted := 0
		var held := true
		for c: Dictionary in _cuts(fig, "walk"):
			var p: Dictionary = c["pose"]
			var sg: Dictionary = p.get("staff_ground", {})
			var f := _staff_low(c)
			var fr: Dictionary = FolkTreePose.bones(Bd, p)[1]
			var hand := O + Vector2i(int(fr["hand_r"][0]), int(fr["hand_r"][1]))
			if not FolkHold.holds(_layer(c, "weapon")["px"], Vector2i.ZERO, hand):
				held = false
			if sg.has("ankle"):
				offs[f.x - (O.x + int(fr["foot_r"][0]))] = true
				planted += 1
			elif int(sg.get("lift", 0)) > 0:
				lifted += 1
		ok(planted >= 4 and lifted >= 2 and offs.size() == 1 and held,
				"%s: the walking staff is planted (%d drawings) as the far foot is, never sliding from it (offsets %s), lifted (%d) and held throughout (%s)" % [fp[0], planted, offs.keys(), lifted, held])


func test_weight_on_the_staff() -> void:
	var fig := _fig(FF % "g-wizard-gray-ai")
	var Bd := FolkBuild.body_of(fig)
	var own := FolkHold._own(fig, "idle", 0)
	var p := UvFolk.pose_of(fig, {"a": "idle", "k": 0})
	var foot := FolkHold.rest(fig, "hand_r")
	var h0: Array = UvFolk.bones(Bd, own)[1]["hand_r"]
	var h1: Array = UvFolk.bones(Bd, p)[1]["hand_r"]
	ok(float(p.get("lean", 0)) > float(own.get("lean", 0)) and int(h1[1]) < int(h0[1]) and int((p["staff_ground"] as Dictionary).get("x", -99)) == int(foot["x"]),
			"idle: the body leans toward the staff (%s > %s), the hand higher on the shaft (row %d < %d), the foot where it rests" % [p.get("lean", 0), own.get("lean", 0), h1[1], h0[1]])
	var tired := _fig(FF % "g-wizard-gray-ai", {"modifiers": ["drowsy"]})
	var pt := UvFolk.pose_of(tired, {"a": "idle", "k": 0})
	var pr := UvFolk.pose_of(tired, {"a": "ready", "k": 0})
	var pr0 := UvFolk.pose_of(fig, {"a": "ready", "k": 0})
	ok(float(pt.get("lean", 0)) > float(p.get("lean", 0)) and float(pr.get("lean", 0)) > float(pr0.get("lean", 0)),
			"drowsy: leaning harder (%s > %s), and in the ready stance too (%s > %s)" % [pt.get("lean", 0), p.get("lean", 0), pr.get("lean", 0), pr0.get("lean", 0)])
