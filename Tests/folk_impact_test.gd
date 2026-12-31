extends Test

# The guard impact (docs/folk/impact.md; Jackson, 2026-12-30: "for guards want to see varying level of impact reaction / transitions:
# from standing, from movement / no impact, little impact, medium impact, large impact / small stagger, medium stagger, large stagger /
# ideally not unique animations but parametrized singular animation / animation component" and "use composition of what is being made,
# what parts can be reused later as components for other animations?"): one animation tuned by numbers (FolkImpact), made of pose layers
# any animation can use (FolkLayers).

const RT := "res://Assets/uv/folk/runtime/%s.json"
const FF := "res://Assets/uv/folk/figures/%s.json"


static func _figs() -> Array:
	return [["sword and shield", UvFigure.json(RT % "u-fighter-curly-ai")], ["bare hands", UvFigure.json(RT % "u-villager-tired-ai")],
		["claymore", UvFigure.json(FF % "l-twohand-claymore-ai")], ["sword and orb", UvFigure.json(RT % "u-orc-tiara-ai")],
		["staff", UvFigure.json(RT % "u-halfling-staff-ai")]]


static func _held(fig: Dictionary) -> Dictionary:
	fig["held"] = String(FolkSmooth.held_of(fig))
	return fig


static func _T(fig: Dictionary) -> Dictionary:
	return UvFolk.tables(fig, StringName(String(fig["held"])))


static func _lowest(fig: Dictionary, sub: Dictionary) -> int:
	var t := FolkTree.new()
	t.build(fig)
	t.pose(UvFolk.pose_of(fig, sub))
	var lo := FolkTreePose._lowest(t.current["layers"])
	t.free()
	return lo


func test_names_round_trip() -> void:
	var bad: Array = []
	for i in 4:
		for s in 4:
			for fr: String in ["stand", "move"]:
				var n := FolkImpact.name_of(i, s, fr, 3)
				var P := FolkImpact.parse(n)
				if int(P["impact"]) != i or int(P["stagger"]) != s or String(P["from"]) != fr or (fr == "move" and int(P["k"]) != 3):
					bad.append(n)
	var d := FolkImpact.parse("guard_hit")
	ok(bad.is_empty() and int(d["impact"]) == 2 and int(d["stagger"]) == 0 and d["from"] == "stand", "every name says its numbers back; guard_hit alone is a medium impact, no stagger, standing %s" % [bad])
	ok(FolkImpact.parse("guard_hit@3/2/move/5")["k"] == 5, "a slash works as the comma (a list of names split on commas)")


# One animation for any numbers: every figure, every impact and stagger, standing and moving, starts and ends where it should.
func test_every_number_every_figure() -> void:
	var bad: Array = []
	var n := 0
	for F: Array in _figs():
		var fig := _held(F[1])
		var T := _T(fig)
		var hold := FolkImpact.hold_of(T)
		for i in 4:
			for s in 4:
				for fr: String in ["stand", "move"]:
					var a := FolkImpact.table(fig, T, FolkImpact.name_of(i, s, fr, 2))
					var subs: Array = a["frames"]
					n += 1
					var first: Dictionary = subs[0]
					var last: Dictionary = subs[-1]
					var good: bool = not a["loop"] and subs.size() >= 4
					if fr == "stand":
						good = good and String(first["a"]) == String(hold["a"]) and int(first["k"]) == int(hold["k"]) and (first.get("lay", []) as Array).all(func(e: Array) -> bool: return String(e[0]) == "_staff_free")
						good = good and String(last["a"]) == String(hold["a"])
					else:
						good = good and String(first["a"]).begins_with("walk") and int(first["k"]) == 2 and String(last["a"]).begins_with("walk") and int(last["k"]) == 0
					if not good:
						bad.append("%s %d/%d/%s" % [F[0], i, s, fr])
	ok(bad.is_empty(), "%d tables: one-shots, standing from and back to the guard's hold, moving from the walk's drawing back into the walk %s" % [n, bad.slice(0, 4)])


# Harder impacts push harder: the contact key leans further back and tips the head further, the body never going out of the guard.
func test_impact_grows() -> void:
	var bad: Array = []
	for F: Array in _figs():
		var fig := _held(F[1])
		var T := _T(fig)
		var leans: Array = []
		var rolls: Array = []
		for i in 4:
			var subs: Array = FolkImpact.table(fig, T, FolkImpact.name_of(i, 0))["frames"]
			var c: Dictionary = subs.filter(func(x: Dictionary) -> bool: return String(x.get("istage", "")) == "contact")[0]
			var p := UvFolk.pose_of(fig, c)
			leans.append(float(p.get("lean", 0.0)))
			rolls.append(float(p.get("roll", 0.0)))
		for i in 3:
			if not (leans[i + 1] < leans[i] - 0.5):
				bad.append("%s lean %s" % [F[0], leans])
				break
		var none := UvFolk.pose_of(fig, (FolkImpact.table(fig, T, FolkImpact.name_of(0, 0))["frames"] as Array)[1])
		if int(none.get("squint", 0)) < 1:
			bad.append("%s: no squint on a clean block" % F[0])
	ok(bad.is_empty(), "the contact leans further back with each step of impact; a clean block (none) tenses, squinting %s" % [bad])


# Stagger: as many steps back as its size, the feet on the ground on every planted key, further back each size, then back into place.
func test_stagger_steps_and_returns() -> void:
	var bad: Array = []
	var SG: Dictionary = FolkImpact.C()["stagger"]
	for F: Array in _figs():
		var fig := _held(F[1])
		var T := _T(fig)
		var ground := FolkMoves.ground_row(fig)
		var reach: Array = []
		for s in 4:
			var subs: Array = FolkImpact.table(fig, T, FolkImpact.name_of(2, s))["frames"]
			var lifts := subs.filter(func(x: Dictionary) -> bool: return String(x.get("istage", "")) == "lift").size()
			if lifts != int(SG["steps"][s]):
				bad.append("%s stagger %d: %d steps" % [F[0], s, lifts])
			var far := 0.0
			for sub: Dictionary in subs:
				var p := UvFolk.pose_of(fig, sub)
				far = minf(far, float(p.get("x", 0.0)) - float(UvFolk.pose_of(fig, FolkImpact.hold_of(T)).get("x", 0.0)))
				if String(sub.get("istage", "")) in ["plant", "return_plant", "regain", "settle"] and _lowest(fig, sub) != ground:
					bad.append("%s stagger %d: a planted key off the ground (%s)" % [F[0], s, sub.get("istage")])
			reach.append(far)
			var endp := UvFolk.pose_of(fig, subs[-1])
			if absf(float(endp.get("x", 0.0)) - float(UvFolk.pose_of(fig, FolkImpact.hold_of(T)).get("x", 0.0))) > 0.01:
				bad.append("%s stagger %d: ends away from its place" % [F[0], s])
		for s in 3:
			if not (reach[s + 1] < reach[s] - 0.5):
				bad.append("%s reach %s" % [F[0], reach])
				break
	ok(bad.is_empty(), "each stagger takes its steps back (0, 1, 2, 3), further each size, feet on the ground when planted, ending back in place %s" % [bad.slice(0, 5)])


# A staff the guard holds up stays up in every key (not grounded key by key: no flicker), and every drawing stays whole and in its cell.
func test_drawn_whole_and_steady() -> void:
	var bad: Array = []
	for F: Array in _figs():
		var fig := _held(F[1])
		var t := FolkTree.new()
		t.build(fig)
		for nm: String in [FolkImpact.name_of(3, 3), FolkImpact.name_of(2, 2, "move", 4)]:
			t.play(nm)
			var grounded := {}
			for i in t.frame_count():
				t._i = i
				t._pose_frame(t._frames[i])
				var pz: Dictionary = t._frames[i][0]
				grounded[pz.has("staff_ground")] = true
				for L: Dictionary in t.current["layers"]:
					for k: Vector2i in L["px"]:
						if k.y < -24 or k.x < -24 or k.x > 56:
							bad.append("%s %s: a pixel far out of its cell" % [F[0], nm])
							break
			if F[0] == "staff" and grounded.size() > 1 and not nm.contains("move"):
				bad.append("staff %s: grounded on some keys and not others" % nm)
		t.free()
	ok(bad.is_empty(), "every drawing stays near its cell; the staff stays as the guard holds it through the reaction %s" % [bad.slice(0, 4)])


func test_layers_compose() -> void:
	var p := {"lean": 2.0, "al": [45, 85], "ar": [-10, 80], "ll": [-18, -10], "lr": [22, 4]}
	ok(FolkLayers.applied(p, [["jolt", 0.0]]) == p, "a layer at strength 0 changes nothing")
	var j := FolkLayers.applied(p, [["jolt", 1.0]])
	var J: Dictionary = FolkLayers.L()["jolt"]["add"]
	ok(is_equal_approx(float(j["lean"]), 2.0 + float(J["lean"])) and is_equal_approx(float(j["al"][1]), 85.0 + float(J["al"][1])), "jolt adds its lean and arm turns at full strength")
	var h := FolkLayers.applied(p, [["jolt", 0.5]])
	ok(is_equal_approx(float(h["lean"]), 2.0 + float(J["lean"]) * 0.5), "at half strength, half")
	var sw := FolkLayers.applied(p, [["plant", 1.0]])
	ok(sw["ll"] == p["lr"] and sw["lr"] == p["ll"], "plant swaps the legs (the stance turned over)")
	var st := FolkLayers.applied(p, [["step_back", 1.0]])
	ok(float(st["lr"][0]) < float(p["lr"][0]) and st["ll"] == p["ll"], "step_back lifts the front leg back, leaving the other")
	ok(FolkLayers.applied(p, [["no_such_layer", 1.0]]) == p, "an unknown layer changes nothing")
	ok(p == {"lean": 2.0, "al": [45, 85], "ar": [-10, 80], "ll": [-18, -10], "lr": [22, 4]}, "the pose given is left as it was")
	ok(FolkLayers.names().size() >= 9, "the layers are data (combat.layers), listed: %s" % [FolkLayers.names()])


func test_levels_from_the_blow() -> void:
	ok(FolkImpact.levels(0.02, 0) == Vector2i(0, 0), "a light blow the guard takes all of: no impact, no stagger")
	ok(FolkImpact.levels(0.08, 1).x == 1, "a light blow that gets through: a little impact")
	ok(FolkImpact.levels(0.2, 3) == Vector2i(2, 1), "a fifth of its HP: medium impact, small stagger")
	ok(FolkImpact.levels(0.5, 6) == Vector2i(3, 3), "half its HP: large impact, large stagger")
	ok(FolkImpact.levels(0.2, 3, 2).y == 2 and FolkImpact.levels(0.2, 3, -2).y == 0, "a bigger attacker staggers it a step more, a smaller one a step less")


func test_a_track_gains_a_number_once() -> void:
	var fig := _held(UvFigure.json(RT % "u-fighter-curly-ai"))
	var f := SpriteFrames.new()
	f.add_animation(&"idle")
	f.add_frame(&"idle", ImageTexture.create_from_image(Image.create_empty(4, 4, false, Image.FORMAT_RGBA8)))
	var T := _T(fig).duplicate()
	var n := FolkImpact.name_of(3, 2, "move", 1)
	FolkImpact.ensure(f, T, fig, n)
	var c := f.get_frame_count(n)
	FolkImpact.ensure(f, T, fig, n)
	ok(f.has_animation(n) and c == (T[n]["frames"] as Array).size() and f.get_frame_count(n) == c and not f.get_animation_loop(n), "the timing track gains the animation once, a frame a key, and the tables it (the tree plays it)")
	ok(_T(fig).has("guard_hit"), "every figure that guards plays guard_hit at its everyday numbers")


# The guard break, parried, the forced kneel and the get-up (Jackson, 2026-12-31: "guard break / parried / > forced kneel ala downed /
# > get up animation to idle"): each one of the unit's own keys with layers, ending where the next one starts.
func test_break_parry_kneel_get_up() -> void:
	var bad: Array = []
	for F: Array in _figs():
		var fig := _held(F[1])
		var T := _T(fig)
		var kneel := FolkBreak.kneel_of(T)
		for n: String in ["guard_break", "guard_break@move,3", "parried"]:
			var subs: Array = FolkBreak.table(fig, T, n)["frames"]
			var last: Dictionary = subs[-1]
			if String(last["a"]) != String(kneel["a"]) or int(last["k"]) != int(kneel["k"]) or FolkBreak.table(fig, T, n)["loop"]:
				bad.append("%s %s: doesn't end on the kneel" % [F[0], n])
			if _lowest(fig, last) != _lowest(fig, kneel):
				bad.append("%s %s: the kneel not where the downed kneel is" % [F[0], n])
		var hold := FolkImpact.hold_of(T)
		var gb: Array = FolkBreak.table(fig, T, "guard_break")["frames"]
		if String(gb[0]["a"]) != String(hold["a"]) or int(gb[0]["k"]) != int(hold["k"]):
			bad.append("%s: the guard break doesn't start on the guard's hold" % F[0])
		var pa: Array = FolkBreak.table(fig, T, "parried")["frames"]
		var st := FolkBreak.strike_of(T, fig)
		if String(pa[0]["a"]) != String(st["a"]):
			bad.append("%s: parried doesn't start on the attack's strike" % F[0])
		var kn := FolkBreak.table(fig, T, "knelt")
		if not kn["loop"] or (kn["frames"] as Array).any(func(x: Dictionary) -> bool: return String(x["a"]) != String(kneel["a"])):
			bad.append("%s: the kneel isn't a held loop" % F[0])
		var gu: Array = FolkBreak.table(fig, T, "get_up")["frames"]
		if String(gu[0]["a"]) != String(kneel["a"]) or String(gu[-1]["a"]) != "idle" or int(gu[-1]["k"]) != 0:
			bad.append("%s: get_up doesn't go from the kneel to the idle" % F[0])
		var head_down := UvFolk.pose_of(fig, gu[1])
		if float(head_down.get("lean", 0.0)) <= float(UvFolk.pose_of(fig, gu[0]).get("lean", 0.0)):
			bad.append("%s: get_up doesn't lean in to push off" % F[0])
	ok(bad.is_empty(), "guard break (standing and from a walk) and parried end on the downed kneel; the kneel holds; get_up rises to the idle %s" % [bad.slice(0, 5)])


func test_break_layers_and_names() -> void:
	for nm: String in ["knock", "thrown", "buckle", "push_up", "breathe"]:
		ok(FolkLayers.L().has(nm), "the %s layer is data any animation can use" % nm)
	ok(FolkImpact.is_name("guard_break@move,2") and FolkImpact.is_name("get_up") and not FolkImpact.is_name("guard"), "the timing track and the tree know the break's names")
	var fig := _held(UvFigure.json(RT % "u-fighter-curly-ai"))
	var f := SpriteFrames.new()
	f.add_animation(&"idle")
	f.add_frame(&"idle", ImageTexture.create_from_image(Image.create_empty(4, 4, false, Image.FORMAT_RGBA8)))
	var T := _T(fig).duplicate()
	FolkImpact.ensure(f, T, fig, "knelt")
	ok(f.has_animation("knelt") and f.get_animation_loop("knelt"), "the kneel goes into a timing track as a loop")
