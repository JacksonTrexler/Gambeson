extends Test

# Smooth motion on the live part tree (docs/folk/tree.md, "In-betweens at whole-pixel steps"; Jackson, 2026-12-27: "animations are
# somewhat jittery / moving briefly in directions they probably aren't meant to?"). FolkSmooth plays a spread of figures as a unit does
# (a timing track, the tree's in-betweens at 24 fps) and checks every joint against its natural path between two keys: no blips (a
# joint out a pixel and back), no joint that both keys hold drifting, no step bigger than its path moves, nothing against its parent,
# the head's layers with the head, held stretches still, loop seams clean; live effects (emotes) walk between their steps the same way.

const RT := "res://Assets/uv/folk/runtime/%s.json"
const FF := "res://Assets/uv/folk/figures/%s.json"
const RUNTIME := preload("res://Tests/folk_runtime_test.gd")


static func _sum(r: Dictionary) -> int:
	var n := 0
	for k: String in FolkSmooth.KINDS:
		n += int(r["counts"][k])
	return n


static func _say(r: Dictionary) -> String:
	var out: Array = []
	for k: String in FolkSmooth.KINDS:
		if int(r["counts"][k]) > 0:
			out.append("%s %d (%s)" % [k, r["counts"][k], "; ".join(PackedStringArray(r["some"][k]))])
	return ", ".join(PackedStringArray(out)) if not out.is_empty() else "clean"


# The spread: each kind of figure in the moves where jitter showed (a cast's arms the long way round, a two-hander's guard and swing,
# a walk's planted feet and hips, a float's bob, the energetic idle and its curls, the cleric's curse).
func test_no_jitter_across_the_spread() -> void:
	var plan := {"u-orc-tiara-ai": ["idle", "walk", "attack", "cast"], "u-orc-cleric-symbol-ai": ["attack", "cleric_curse", "cleric_turn", "walk"],
		"u-halfling-staff-ai": ["cast", "staff_imbue_other", "walk", "triumph"], "u-barbarian-greataxe-ai": ["agile", "attacking", "guard_high", "walk"],
		"u-fighter-curly-ai": ["idle", "cast", "rising_cut", "lunge_step"], "u-spirit-lightning-ai": ["idle", "walk", "cast", "dazed"],
		"u-wizard-classic-ai": ["cast", "invoke_blast", "idle"], "u-villager-tired-ai": ["idle", "cast", "walk"],
		"u-death-knight-ai": ["walk", "attack", "dazed"]}
	var drawings := 0
	for n: String in plan:
		var fig := UvFigure.json(RT % n)
		var T := UvFolk.tables(fig, FolkSmooth.held_of(fig))
		var names: Array = (plan[n] as Array).filter(func(a: String) -> bool: return T.has(a))
		var r := FolkSmooth.survey(fig, names, 2)
		drawings += int(r["drawings"])
		ok(_sum(r) == 0, "%s (%s): every joint on its path a pixel at a time: %s" % [n, ", ".join(PackedStringArray(names)), _say(r)])
	for n: String in ["t0-tavern-ai", "l-twohand-claymore-ai", "j-cleric-sun-ai"]:
		var fig := UvFigure.json(FF % n)
		var r := FolkSmooth.survey(fig, ["idle", "walk", "run", "attack", "cast"], 2)
		drawings += int(r["drawings"])
		ok(_sum(r) == 0, "%s: idle, walk, run, attack, cast clean: %s" % [n, _say(r)])
	print("  folk smooth: %d drawings checked" % drawings)


# Emotes on the tree walk between their steps (a doze at 4 steps a second draws 6 drawings a step, the head sinking a pixel at a time).
func test_emotes_walk_between_steps() -> void:
	var r := FolkSmooth.survey_fx(RT % "u-villager-tired-ai", ["doze", "sleep", "intimidate", "hit_back", "squint"], 2)
	ok(_sum(r) == 0, "the villager's emotes: %s" % _say(r))
	var tr := FolkSmooth.trace_fx(RT % "u-villager-tired-ai", "doze")
	var per: int = tr["steps"]
	var between := 0
	var F: Array = tr["frames"]
	for i in range(1, F.size()):
		if int(F[i]["step"]) != 0 and F[i]["joints"] != F[i - 1]["joints"]:
			between += 1
	ok(per >= 4 and between >= 4, "a doze's head and shoulders move between its steps (%d drawings a step, %d moves between steps)" % [per, between])


# Key frames are the keys exactly: the in-betweens change nothing on a key.
func test_keys_unchanged() -> void:
	for n: String in ["u-barbarian-greataxe-ai", "u-spirit-lightning-ai"]:
		var fig := UvFigure.json(RT % n)
		var ctx := UvFolk.prepare(fig)
		var held := FolkSmooth.held_of(fig)
		var same := true
		for an: String in ["walk", "attacking"]:
			var tr := FolkSmooth.trace(fig, an, held)
			var subs: Array = UvFolk.tables(fig, held)[an]["frames"]
			for f: Dictionary in tr["frames"]:
				if int(f["step"]) != 0 or int(f["key"]) >= subs.size():
					continue
				var sub: Dictionary = subs[f["key"]]
				var c := FolkTreePose.cut(fig, ctx, UvFolk.pose_of(fig, sub), sub)
				same = same and c["joints"] == f["joints"]
		ok(same, "%s: every key frame drawn at its key's own joints" % n)
	var fig := UvFigure.json(RT % "u-orc-tiara-ai")
	var K := FolkTreePose.table_keys(fig, "walk")
	var a: Array = K["keys"][1]
	var b: Array = K["keys"][2]
	ok(FolkTreePose.inbetween(fig, a[0], b[0], 0.0, a[1], b[1]) == a[0] and FolkTreePose.inbetween(fig, a[0], b[0], 1.0, a[1], b[1]) == b[0],
			"an in-between at either end is that key")


# The causes, one by one: a limb turning between two keys turns the short way round (a forearm from -157 to 155 degrees goes 48 degrees,
# not 312 through the other side); a hip both keys hold doesn't graze the row above as the legs' angles ease; the head walks with its look.
func test_the_causes() -> void:
	ok(is_equal_approx(FolkTreePose._turn(-157.0, 155.4, 0.5), -157.0 - 23.8), "the short way round: -157 to 155.4 passes -180, not 0")
	var cleric := UvFigure.json(RT % "u-orc-cleric-symbol-ai")
	var K := FolkTreePose.table_keys(cleric, "attack")
	var a: Array = K["keys"][2]  # (key 0: the attack's lead from the idle, docs/folk/combat.md "Attack phases")
	var b: Array = K["keys"][3]
	var mid := FolkTreePose.inbetween(cleric, a[0], b[0], 0.5, a[1], b[1])
	ok(absf(float(mid["ar"][1]) - 179.2) < 0.01 or absf(float(mid["ar"][1]) + 180.8) < 0.01, "the cleric's swing: its forearm halfway is at 179 degrees (%s)" % [mid["ar"]])
	var vil := UvFigure.json(RT % "u-villager-tired-ai")
	var V := FolkTreePose.table_keys(vil, "cast")
	var ctx := UvFolk.prepare(vil)
	var c0 := FolkTreePose.cut(vil, ctx, V["keys"][0][0], V["keys"][0][1])
	var c1 := FolkTreePose.cut(vil, ctx, V["keys"][1][0], V["keys"][1][1])
	var cm := FolkTreePose.cut(vil, ctx, FolkTreePose.inbetween(vil, V["keys"][0][0], V["keys"][1][0], 0.5, V["keys"][0][1], V["keys"][1][1]), V["keys"][0][1])
	ok(c0["joints"]["pelvis"] == c1["joints"]["pelvis"] and cm["joints"]["pelvis"] == c0["joints"]["pelvis"],
			"the villager's cast: the hips stay put between two keys that hold them (%s %s %s)" % [c0["joints"]["pelvis"], cm["joints"]["pelvis"], c1["joints"]["pelvis"]])
	ok(RUNTIME.pieces(cm) == 1, "an in-between is one connected drawing (the bones drawn between the walked joints)")
	var path := [[22.0], [22.4], [23.02], [22.97], [23.1], [24.3], [25.6]]
	var vals: Array = path.map(func(p: Array) -> float: return float(p[0]))
	var L := FolkTreePose._deblip(vals)
	var px: Array = L.map(func(e: Array) -> int: return int(e[0]))
	ok(px == [22, 23, 24, 25], "a float grazing a pixel's edge and back is no step back (%s)" % [px])
	var arc := FolkTreePose._deblip([10.5, 9.4, 8.2, 7.2, 8.3, 9.5, 10.6])
	ok(arc.map(func(e: Array) -> int: return int(e[0])) == [10, 9, 8, 7, 8, 9, 10], "an arc keeps its peak (%s)" % [arc])


# A unit in battle: a walk on the tree by its timing track, the figure's whole drawing never wobbling as one (the pelvis on its path).
func test_unit_walk_holds_its_hips() -> void:
	var fig := UvFigure.json(FF % "t0-tavern-ai")
	var tr := FolkSmooth.trace(fig, "walk", &"blade")
	var r := FolkSmooth.check(tr)
	ok(int(r["counts"]["drift"]) + int(r["counts"]["reversal"]) + int(r["counts"]["seam"]) == 0, "the tavern figure's walk: no drift, no blip, a clean seam (%s)" % [r["counts"]])
	var want := 1
	for x: int in tr["sched"]:
		want += x
	ok((tr["frames"] as Array).size() == want, "a loop's drawings: each key and its in-betweens, then the seam (%d)" % (tr["frames"] as Array).size())


# The draw rate (docs/folk/runtime.md, "Draw rate"): at any rate from 6 to 24 a second, and at each animation's own (FolkRate: 10, auto),
# the in-betweens it draws stay on their paths: no blips, every key drawn.
func test_clean_at_every_rate() -> void:
	var plan := {"u-orc-tiara-ai": ["idle", "walk", "attack", "cast"], "u-barbarian-greataxe-ai": ["attacking", "guard_high"],
		"u-starman-ai": ["idle", "cast", "dazed"], "u-villager-tired-ai": ["idle", "walk"]}
	var said: Array = []
	for fps: float in [6.0, 8.0, 10.0, 12.0, 16.0, 20.0, 24.0, -1.0]:
		var rev := 0
		var all := 0
		var keys := true
		for n: String in plan:
			var fig := UvFigure.json(RT % n)
			var r := FolkSmooth.survey(fig, plan[n], 1, fps)
			rev += int(r["counts"]["reversal"])
			all += _sum(r)
			if fps == 10.0 and all > 0:
				said.append("%s: %s" % [n, _say(r)])
		for an: String in ["attack", "idle"]:
			var tr := FolkSmooth.trace(UvFigure.json(RT % "u-orc-tiara-ai"), an, &"", fps)
			var seen := {}
			for f: Dictionary in tr["frames"]:
				if int(f["step"]) == 0:
					seen[int(f["key"])] = true
			keys = keys and seen.size() >= int(tr["keys"])
		ok(rev == 0 and all == 0 and keys, "drawn at %s a second: no reversals (%d), nothing else flagged (%d), every key drawn %s" % [fps if fps > 0.0 else "its own rate", rev, all, said])
