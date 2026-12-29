extends Test

# Staffs built from parts (docs/folk/weapons.md "Staff builder"; FolkStaff, Util/folk_staff.py; Jackson, 2026-12-29: "a wooden gnarled
# staff with a crescent at the end, and a ball of fire / casting element for current spell in the center of the crescent? / staff should be
# mostly straight up and down to the ground in resting / implement / expand such that it can be created by a player in forge"), and the
# fire wizard's hat + hair experiments (docs/folk/garb.md "Hat and hair").

const RT := "res://Assets/uv/folk/runtime/%s.json"
const FIRE := "res://Assets/uv/folk/figures/h-wizard-fire-ai.json"
const CRESCENT := "Assets/parts/weapon/staff-gnarled-crescent-nne-ai.png"


static func _layer(c: Dictionary, nm: String) -> Dictionary:
	for L: Dictionary in c["layers"]:
		if String(L["name"]) == nm:
			return L
	return {}


static func _origin() -> Vector2i:
	return Vector2i(int(UvFolk.R()["origin"][0]), int(UvFolk.R()["origin"][1]))


# Every drawing of an animation as a unit plays it: the tree's cut of each.
static func _cuts(fig: Dictionary, anim: String, rate := 24.0) -> Array:
	var t := FolkTree.new()
	t.build(fig)
	var out: Array = []
	var K := FolkTreePose.table_keys(fig, anim)
	for d: Dictionary in FolkTreePose.table_schedule(fig, K, rate):
		t.pose(d["pose"], d["sub"])
		out.append(t.current)
	t.free()
	return out


static func _fire(over := {}) -> Dictionary:
	var f := UvFigure.json(FIRE).duplicate(true)
	f["weapon"] = CRESCENT
	for k: String in over:
		f[k] = over[k]
	return f


static func _ramp(el: String) -> Array:
	var out: Array = []
	for h: Variant in (FolkCompose.rules()["elements"] as Dictionary)[el]:
		out.append(Color(String(h)).to_rgba32())
	return out


func test_every_shaft_and_head_builds() -> void:
	var bad: Array = []
	var n := 0
	for sh: String in FolkStaff.choices("shaft"):
		for hd: String in FolkStaff.choices("head"):
			var b := FolkStaff.build({"shaft": sh, "head": hd})
			for o: String in FolkStaff.ORIENTS:
				var px: Dictionary = b[0][o]
				var top := 99
				var low := -1
				for k: Vector2i in px:
					top = mini(top, k.y)
					low = maxi(low, k.y)
				if px.size() < 15 or low - top < 15:
					bad.append("%s %s %s: %d px, %d rows" % [sh, hd, o, px.size(), low - top + 1])
				var held := false  # the grip (12, 12) on the shaft, or a pixel from it
				for k: Vector2i in px:
					if absi(k.x - 12) <= 1 and absi(k.y - 12) <= 1:
						held = true
				if not held:
					bad.append("%s %s %s: nothing at the grip" % [sh, hd, o])
			n += 1
	ok(bad.is_empty() and n == 30, "every shaft x head (%d) builds three drawings with the grip on the shaft: %s" % [n, bad])
	# a path says its spec: built from it again, the same
	var s := {"shaft": "twisted", "head": "ring", "foot": "spike", "wood": "ebony", "metal": "iron", "gem": "amethyst", "core": "spell"}
	var p := FolkStaff.path_of(s)
	ok(FolkStaff.spec_of(p) == FolkStaff.norm(s) and UvFigure.part(p).info().get("class") == "staff", "a built staff's path names its spec (%s)" % p)
	ok(FolkItems.has(p, "staff") and FolkItems.has(p, "focus") and FolkItems.has(p, "reach") and FolkItems.has(p, "one_hand") and FolkItems.entry(p).get("slide", false),
		"its catalogue entry: staff, focus, reach, one_hand, slides (%s)" % [FolkItems.entry(p)])
	ok((UvFigure.weapon(p, 1, {})[0] as Dictionary).size() > 0 and (UvFigure.weapon(p, 2, {})[0] as Dictionary).size() > 0, "every turn draws (n is its own drawing)")


func test_python_and_godot_draw_the_same_staffs() -> void:
	var diff: Array = []
	for name: String in (FolkStaff.T()["presets"] as Dictionary):
		var b := FolkStaff.build(FolkStaff.T()["presets"][name])
		for o: String in FolkStaff.ORIENTS:
			var img := Image.load_from_file(ProjectSettings.globalize_path("res://Assets/parts/weapon/staff-%s-%s-ai.png" % [name, o]))
			var want := {}
			for y in img.get_height():
				for x in img.get_width():
					var c := img.get_pixel(x, y)
					if c.a8 > 0:
						want[Vector2i(x, y)] = c.to_rgba32()
			var have := {}
			for k: Vector2i in b[0][o]:
				have[k] = (b[0][o][k] as Color).to_rgba32()
			if have != want:
				diff.append("%s %s" % [name, o])
	ok(diff.is_empty(), "FolkStaff builds what Util/folk_staff.py drew, pixel for pixel: %s" % [diff])


func test_staffs_plant_on_the_ground_row() -> void:
	var gy := _origin().y + FolkHold.ground_row()
	var bad: Array = []
	for sh: String in FolkStaff.choices("shaft"):
		for hd: String in FolkStaff.choices("head"):
			var fig := _fire({"weapon": FolkStaff.path_of({"shaft": sh, "head": hd})})
			var t := FolkTree.new()
			t.build(fig)
			t.play("idle")
			t._i = 0
			t._pose_frame(t._frames[0])
			var w: Dictionary = _layer(t.current, "weapon").get("px", {})
			t.free()
			var low := -1
			for k: Vector2i in w:
				low = maxi(low, k.y)
			if low != gy:
				bad.append("%s %s: foot on row %d" % [sh, hd, low])
	ok(bad.is_empty(), "every shaft x head stands its foot on the ground row (%d) in idle: %s" % [gy, bad])


func test_resting_staffs_stand_upright() -> void:
	var bad: Array = []
	var seen := 0
	for fig: Dictionary in [_fire(), _fire({"modifiers": ["drowsy"]}), UvFigure.json(RT % "u-firewizard-wide-long-ai")]:
		for an: String in ["idle", "ready", "staff_chant", "waiting", "walk"]:
			var T := UvFolk.tables(fig, FolkSmooth.held_of(fig))
			if not T.has(an) and an != "staff_chant":
				continue
			for c: Dictionary in _cuts(fig, an):
				var p: Dictionary = c["pose"]
				if not p.has("staff_ground"):
					continue
				var w: Dictionary = _layer(c, "weapon").get("px", {})
				var top := 99
				var low := -1
				for k: Vector2i in w:
					top = mini(top, k.y)
					low = maxi(low, k.y)
				var fx := FolkHold.foot_of(w).x
				var xs := {}  # the shaft's line under the head (its lower two thirds): each row's pixel nearest the foot's column (knots aside)
				var rows := {}
				for k: Vector2i in w:
					if k.y > top + (low - top) / 3 and (not rows.has(k.y) or absi(k.x - fx) < absi(int(rows[k.y]) - fx)):
						rows[k.y] = k.x
				for y: int in rows:
					xs[int(rows[y])] = true
				var span := int(xs.keys().max()) - int(xs.keys().min()) if not xs.is_empty() else 99
				seen += 1
				# the line a column off at most (a gnarled shaft's one-pixel bow) over at least 17 rows: within about 3.5 degrees of upright
				if span > 1 or low - top < 20:
					bad.append("%s %s: %d columns over %d rows" % [fig.get("title", "?"), an, span, low - top + 1])
	ok(seen > 20 and bad.is_empty(), "every planted resting drawing (%d) stands the staff straight up and down: %s" % [seen, bad.slice(0, 4)])


func test_the_crescent_holds_the_spell() -> void:
	for el: Array in [["fire", "fire"], ["storm", "storm"], ["frost", "frost"]]:
		var fig := _fire({"element": el[0]})
		var lit := 0
		var rest := 0
		var off: Array = []
		var anchored := true
		for an: String in ["idle", "invoke_coalesce"]:
			for c: Dictionary in _cuts(fig, an, 12.0):
				var core: Dictionary = _layer(c, "staff_core").get("px", {})
				var w: Dictionary = _layer(c, "weapon").get("px", {})
				if core.is_empty():
					continue
				if FolkStaff.lit(c["pose"], {"a": an}):
					lit += 1
				else:
					rest += 1
				for k: Vector2i in core:
					if not _ramp(el[1]).has((core[k] as Color).to_rgba32()):
						off.append(k)
				# anchored in the crescent: its centre (the socket at this turn, as moved) has the crescent's horns either side
				var cen := Vector2i.ZERO
				var best := 1 << 30
				for k: Vector2i in core:
					var s := 0
					for q: Vector2i in core:
						s += absi(q.x - k.x) + absi(q.y - k.y)
					if s < best:
						best = s
						cen = k
				var left := false
				var right := false
				var under := false
				for k: Vector2i in w:
					if absi(k.y - cen.y) <= 1 and k.x < cen.x and cen.x - k.x <= 3:
						left = true
					if absi(k.y - cen.y) <= 1 and k.x > cen.x and k.x - cen.x <= 3:
						right = true
					if k.y > cen.y and k.y - cen.y <= 4 and absi(k.x - cen.x) <= 2:
						under = true
				if not (left and right and under):
					anchored = false
		ok(lit > 0 and rest > 0, "%s: the core burns while casting (%d drawings) and rests as an ember (%d)" % [el[0], lit, rest])
		ok(off.is_empty(), "%s: drawn only in its element's tones (%s)" % [el[0], off.slice(0, 3)])
		ok(anchored, "%s: anchored in the crescent (its horns either side, its bowl under it) in every drawing" % el[0])
	# the cast's own tint switches it, and a staff whose core is a gem or nothing draws none
	var f2 := _fire()
	var tinted := FolkStaff.core_of(f2, {"energy": {"kind": "orb", "tint": "frost"}})
	ok(tinted == ["frost", "frost"] and FolkStaff.core_of(f2, {}) == ["embers", "fire"], "the cast's tint switches the core (%s), else the figure's element" % [tinted])
	var g := _fire({"weapon": FolkStaff.path_of({"head": "crescent", "core": "gem"})})
	var c0: Dictionary = _cuts(g, "idle")[0]
	ok(_layer(c0, "staff_core").is_empty() and not FolkStaff.core_is_spell(g["weapon"]), "a gem in the crescent: no live core")
	# the cast's energy gathers at the socket: FolkCompose's tip of a crescent staff is its socket
	var fr := {"hand_r": [10, 0, 1], "hand_l": [0, 0, 0], "neck": [0, -8]}
	var ctx2 := {"weapon": {"hand": "hand_r", 1: UvFigure.weapon(CRESCENT, 1, {})[0]}}
	ok(FolkCompose.tip_of(_fire(), ctx2, fr, Vector2i.ZERO) == Vector2i(10, 0) + (FolkStaff.socket(CRESCENT, 1) as Vector2i), "the cast's energy gathers in the crescent")


func test_hat_and_hair_never_through_the_brim() -> void:
	var bad: Array = []
	var n := 0
	for v: String in ["cone-wild", "wide-long", "tall-curls", "flop-braid", "curl-beard"]:
		var fig := UvFigure.json(RT % ("u-firewizard-%s-ai" % v))
		for an: String in ["idle", "walk", "invoke_coalesce"]:
			for c: Dictionary in _cuts(fig, an, 12.0):
				var helm: Dictionary = _layer(c, "helm").get("px", {})
				if helm.is_empty():
					continue
				var rows := {}
				for k: Vector2i in helm:
					rows[k.y] = (rows.get(k.y, []) as Array) + [k.x]
				var brim := -1
				for y: int in rows:
					if brim < 0 or (rows[y] as Array).size() > (rows[brim] as Array).size() or ((rows[y] as Array).size() == (rows[brim] as Array).size() and y > brim):
						brim = y
				var x0 := int((rows[brim] as Array).min())
				var x1 := int((rows[brim] as Array).max())
				n += 1
				for nm: String in ["hair", "hair_core", "hair_front", "hair_back", "braid"]:
					for k: Vector2i in _layer(c, nm).get("px", {}):
						if k.y < brim - 1 or (k.y <= brim and (k.x < x0 or k.x > x1)):
							bad.append("%s %s: %s at %s (brim row %d, %d-%d)" % [v, an, nm, k, brim, x0, x1])
	ok(n > 40 and bad.is_empty(), "no hair over or through the hat's brim in %d drawings of the hat + hair combos: %s" % [n, bad.slice(0, 4)])
	# the hair the hat presses down shows under the brim at the back, never on the face
	var px := {Vector2i(10, 8): Color.RED, Vector2i(11, 9): Color.RED, Vector2i(16, 9): Color.RED, Vector2i(10, 12): Color.RED}
	var u := FolkHair.under_hat(px, 11, 14, 3)
	ok(not u.has(Vector2i(10, 8)) and u.has(Vector2i(10, 13)) and u.has(Vector2i(11, 12)) and not u.has(Vector2i(16, 12)) and u.has(Vector2i(10, 12)),
		"under_hat: over the brim cut, folded under it at the back only (%s)" % [u.keys()])
	var b := UvFigure.json(RT % "u-firewizard-flop-braid-ai")
	ok(not _layer(_cuts(b, "idle")[0], "braid").is_empty(), "the braid shows")


func test_words_make_the_tavern_staff() -> void:
	Expanded.debug = true
	var u := Unit.new()
	var ops := SoulOps.new(u, ForgeLog.new())
	ops.say("figure folk")
	var r := ops.say("staff main knotted fork yew bronze spell")
	ok(r.ok, "SoulOps: staff main knotted fork yew bronze spell (%s)" % [r.get("why")])
	var d := u.doll as UvDoll
	var held := ""
	for p: SpritePart in d.pieces:
		if p and UvDoll.slot_of(p) == "weapon":
			held = UvDoll.part_path(p)
	var t := UvDoll.new()
	t.figure = d.figure
	var want := FolkStaff.norm({"shaft": "knotted", "head": "fork", "wood": "yew", "metal": "bronze", "core": "spell"})
	var tp := Tavern._put_staff(t, "weapon", want)
	ok(held != "" and held == UvDoll.part_path(tp) and FolkStaff.spec_of(held) == want, "the words and the Tavern's picks make the same staff (%s)" % held)
	ok(ops.say("staff main head=crescent").ok and FolkStaff.spec_of(_held(u)).get("head") == "crescent" and FolkStaff.spec_of(_held(u)).get("shaft") == "knotted",
		"a later word changes one part, the rest kept")
	ok(not ops.say("staff main zzz").ok, "a word it doesn't know is refused")
	ok(ops.words_for(&"staff", 1).has("gnarled") and ops.words_for(&"staff", 1).has("crescent"), "its words list the parts")
	var back := UvDoll.from_dict(u.doll.to_dict())
	ok(back != null and FolkStaff.spec_of(String(back.spec().get("weapon", ""))) == FolkStaff.spec_of(_held(u)), "the built staff comes back from a save")
	var opts := FolkItems.options(UvFolk.RIG).map(func(p: SpritePart) -> String: return UvDoll.part_path(p))
	ok(opts.has(_held(u)) and opts.any(func(s: String) -> bool: return s.contains("staff-gnarled-crescent")),
		"the built staff and the named ones are in the item catalogue for any unit")
	u.free()


static func _held(u: Unit) -> String:
	for p: SpritePart in (u.doll as UvDoll).pieces:
		if p and UvDoll.slot_of(p) == "weapon":
			return UvDoll.part_path(p)
	return ""


func test_tavern_builder() -> void:
	var t: Tavern = load(Tavern.SCENE).instantiate()
	t.travels = false
	tree.root.add_child(t)
	var path := ""
	for p: String in Tavern.presets():
		if p.contains("u-firewizard-cone-wild"):
			path = p
	ok(path != "", "the fire wizard experiments are Tavern presets")
	if path != "":
		t.use_preset(path)
		t.show_slot("weapon")
		t._fill_colours()
		ok(t.find_child("Staff_weapon", true, false) != null, "the weapon slot shows the staff builder")
		t.set_staff("weapon", "head", "ring")
		ok(t.staff_spec("weapon").get("head") == "ring" and t.staff_spec("weapon").get("shaft") == "gnarled", "a pick changes the head, the rest kept (%s)" % [t.staff_spec("weapon")])
	t.free()


func test_smooth_clean() -> void:
	var bad: Array = []
	for n: String in ["u-firewizard-cone-wild-ai", "u-firewizard-flop-braid-ai"]:
		var fig := UvFigure.json(RT % n)
		var T := UvFolk.tables(fig, FolkSmooth.held_of(fig))
		var names: Array = ["idle", "walk", "cast", "invoke_coalesce", "hurt"].filter(func(a: String) -> bool: return T.has(a))
		var r := FolkSmooth.survey(fig, names, 2)
		var s := 0
		for k: String in FolkSmooth.KINDS:
			s += int(r["counts"][k])
		if s > 0:
			bad.append("%s: %s" % [n, r["some"]])
	ok(bad.is_empty(), "the fire wizards with the crescent staff move smoothly: %s" % [bad])
