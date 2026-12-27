extends Test

# The live part tree (docs/folk/tree.md): a folk figure as separate parts on joints (FolkTree, FolkTreePose). Its parts merged are the
# baked skin, its layers composited are UvFolk.frame, in-betweens step whole pixels, and a tilt moves a part with what it carries.

const FIGS := ["a-wanderer-ai", "b-wince-ai", "c-dwarf-ai", "d-species-ai", "d-materials-ai", "e-robe-ai", "f-robe-short-ai", "t0-tavern-ai",
	"g-wizard-gray-ai", "h-wizard-fire-ai", "j-cleric-sun-ai", "j-cleric-battle-ai", "k-warlock-violet-ai", "k-warlock-horned-ai"]
const UPPER := ["torso_back", "torso_front", "neck", "face", "face_shade", "eyes", "hair", "hair_core", "hair_front", "hair_back",
	"helm", "chin_shadow", "belt"]


static func _fig(n: String) -> Dictionary:
	return UvFigure.json("res://Assets/uv/folk/figures/%s.json" % n)


# The layer that shows at each pixel (its name without :shade).
static func _owner(c: Dictionary) -> Dictionary:
	var out := {}
	for L: Dictionary in c["layers"]:
		for k: Vector2i in L["px"]:
			out[k] = String(L["name"]).get_slice(":", 0)
	return out


# [all differing pixels, those on the head and torso] between two cell images.
static func diff(a: Image, b: Image, owner: Dictionary) -> Array:
	var n := 0
	var up := 0
	for y in a.get_height():
		for x in a.get_width():
			if a.get_pixel(x, y).to_rgba32() != b.get_pixel(x, y).to_rgba32() and (a.get_pixel(x, y).a8 > 0 or b.get_pixel(x, y).a8 > 0):
				n += 1
				if String(owner.get(Vector2i(x, y), "")) in UPPER:
					up += 1
	return [n, up]


func test_parts_merge_to_the_baked_skin() -> void:
	var bad := 0
	var n := 0
	for style: String in UvFolk.styles():
		var A := UvFolk.anims(style)
		for an: String in ["idle", "walk", "run", "attack"]:
			for p: Dictionary in A[an]["frames"]:
				var pose := UvFolk.full(style, p)
				for body: String in ["medium", "stout", "tall"]:
					n += 1
					if FolkTreePose.merged(body, pose) != UvFolk.skin(body, pose)[0]:
						bad += 1
	ok(bad == 0, "every part skinned alone, merged, is UvFolk.skin (%d of %d poses differ)" % [bad, n])


func test_parity_with_baked_frames() -> void:
	var lines: Array = []
	var total_up := 0
	var steady_up := 0
	for fn: String in FIGS:
		var fig := _fig(fn)
		var ctx := UvFolk.prepare(fig)
		for an: String in ["idle", "walk", "run", "attack", "cast", "hurt", "defeated"]:
			var K := FolkTreePose.keys(fig, an)
			var all := 0
			var up := 0
			for k in (K["poses"] as Array).size():
				var sub := {"a": an, "k": k}
				var pose := UvFolk.pose_of(fig, sub)
				var c := FolkTreePose.cut(fig, ctx, pose, sub)
				var d := diff(FolkTreePose.render(c), UvFolk.frame(fig, ctx, pose, sub), _owner(c))
				all += int(d[0])
				up += int(d[1])
			total_up += up
			if UvFolk.style_of(fig) == "steady":
				steady_up += up
			lines.append("%s %s: %d px differ (%d on head/torso)" % [fn, an, all, up])
	print("  folk tree parity:\n    " + "\n    ".join(lines))
	ok(total_up == 0, "the head and torso match UvFolk.frame pixel for pixel (%d differ)" % total_up)


func test_inbetweens_step_whole_pixels() -> void:
	var fig := _fig("a-wanderer-ai")
	var K := FolkTreePose.keys(fig, "walk")
	var N: int = (K["poses"] as Array).size()
	var t8 := FolkTreePose.timeline(fig, "walk", N)
	var same := true
	for i in N:
		same = same and t8[i] == K["poses"][i]
	ok(same, "at the key count, the timeline is the key poses")
	var t24 := FolkTreePose.timeline(fig, "walk", N * 3)
	ok(t24.size() == N * 3 and t24[3] == K["poses"][1], "24 frames: every third is a key pose")
	var t12 := FolkTreePose.timeline(fig, "walk", 12)
	ok(t12.size() == 12 and t12[0] == K["poses"][0] and t12[3] == K["poses"][2] and t12[1] != K["poses"][0], "12 frames from 8 keys: keys where they fall, in-betweens between")
	var Bd := FolkBuild.body_of(fig)
	var worst := 0
	for i in t24.size():  # each joint moves at most a couple of pixels between neighbouring frames
		var a: Dictionary = FolkTreePose._chain_joints(Bd, t24[i])
		var b: Dictionary = FolkTreePose._chain_joints(Bd, t24[(i + 1) % t24.size()])
		for k: String in a:
			for j in 3:
				var d: Vector2i = FolkTreePose._fl(a[k][j]) - FolkTreePose._fl(b[k][j])
				worst = maxi(worst, maxi(absi(d.x), absi(d.y)))
	ok(worst <= 3, "at 24 frames no joint jumps more than 3 px a frame (worst %d)" % worst)
	ok(FolkTreePose.frames_at(fig, "walk", 24.0) == UvFolk.rnd(N * 24.0 / float(K["fps"])), "frames at a rate: the keys' own length of time")


# No in-between goes back the way it came (review-11, the user: "animations are somewhat jittery / moving briefly in directions they
# probably aren't meant to"): for each style and the demo's figures (two-handers, a float, the energetic idle), every animation at 24
# frames a second, each joint (hips, knees, ankles, shoulders, elbows, wrists, the head) moves one way along each axis from a key to the
# next. A limb whose keys turn it 90 degrees or more swings on an arc and may turn back on itself: the keys say so.
func test_inbetweens_never_turn_back() -> void:
	var figs: Array = []
	for st: String in ["steady", "nimble", "heavy"]:
		var f := _fig("a-wanderer-ai")
		f["style"] = st
		figs.append(f)
	for n: String in ["u-death-knight-ai", "u-starman-ai", "u-barbarian-greataxe-ai", "u-fighter-curly-ai", "u-rogue-hooded-ai", "u-wizard-classic-ai"]:
		figs.append(UvFigure.json("res://Assets/uv/folk/runtime/%s.json" % n))
	var bad: Array = []
	var segs := 0
	for fig: Dictionary in figs:
		var Bd := FolkBuild.body_of(fig)
		var A := UvFolk.played(UvFolk.style_of(fig), UvFolk.weapon_set(fig, StringName(String(fig.get("held", "")))))
		for an: String in A:
			var K := FolkTreePose.keys(fig, an)
			var P: Array = K["poses"]
			if P.size() < 2:
				continue
			var n := FolkTreePose.frames_at(fig, an, 24.0)
			var T := FolkTreePose.timeline(fig, an, n)
			var S := FolkTreePose.slots(P.size(), n, K["loop"])
			var J: Array = []
			for p: Dictionary in T:
				var c := FolkTreePose._chain_joints(Bd, p)
				var d := {"head": FolkTreePose._head_px(Bd, p)}
				for k: String in c:
					for j in 3:
						d["%s%d" % [k, j]] = FolkTreePose._fl(c[k][j])
				J.append(d)
			var i := 0
			while i < S.size():
				var e := i + 1
				while e < S.size() and float(S[e][2]) > 0.0:
					e += 1
				if e >= S.size() and not K["loop"]:
					break
				var ka: Dictionary = P[S[i][0]]
				var kb: Dictionary = P[S[e % S.size()][0]] if e < S.size() else P[0]
				if e - i >= 2:
					segs += 1
					for jn: String in J[i]:
						var limb := jn.substr(0, 2)
						if limb in UvFolk.LIMBS and _arc(ka, kb, limb):
							continue
						for ax in 2:
							var seq: Array = []
							for f in range(i, e + 1):
								seq.append((J[f % J.size()][jn] as Vector2i)[ax])
							var up := false
							var dn := false
							for f in range(1, seq.size()):
								up = up or seq[f] > seq[f - 1]
								dn = dn or seq[f] < seq[f - 1]
							if up and dn:
								bad.append("%s %s %s.%s %s" % [fig.get("style", fig.get("name", "")), an, jn, "xy"[ax], str(seq)])
				i = e
	if not bad.is_empty():
		print("  turned back:\n    " + "\n    ".join(bad.slice(0, 12)))
	ok(segs > 1000 and bad.size() <= 8, "in-betweens never turn back: %d of %d key-to-key spans (allowed 8: arms the solver cannot reach, docs/plans/review-11.md)" % [bad.size(), segs])


static func _arc(a: Dictionary, b: Dictionary, limb: String) -> bool:
	var va: Array = a.get(limb, [0, 0])
	var vb: Array = b.get(limb, [0, 0])
	for j in 2:
		if absf(wrapf(float(vb[j]) - float(va[j]), -180.0, 180.0)) >= 90.0:
			return true
	return false


func test_tilt_moves_a_part_and_what_it_carries() -> void:
	var fig := _fig("a-wanderer-ai")
	var ctx := UvFolk.prepare(fig)
	var c := FolkTreePose.cut(fig, ctx, UvFolk.pose_of(fig, {"a": "idle", "k": 0}))
	ok(FolkTreePose.nudge_of("wrist_l", {"shoulder_l": Vector2i(1, 0)}) == Vector2i(1, 0), "a shoulder nudge carries the hand")
	ok(FolkTreePose.nudge_of("head", {"torso": Vector2i(0, 1)}) == Vector2i(0, 1), "a torso nudge carries the head")
	var a := FolkTreePose.render(c)
	var b := FolkTreePose.render(c, {"head": Vector2i(1, 0)})
	ok(a.get_data() != b.get_data(), "a head nudge redraws the head a pixel over")
	var names := {}
	for L: Dictionary in c["layers"]:
		names[L["name"]] = L["node"]
	for want: String in ["torso_back", "torso_front", "neck", "face", "upper_arm_l", "forearm_l", "hand_l", "thigh_r", "shin_r", "foot_r", "hips", "belt"]:
		ok(names.has(want), "the tree has its %s" % want)
	ok(names.get("hand_l") == "wrist_l" and names.get("face") == "head" and names.get("shin_r") == "knee_r", "each part on its joint")


func test_head_turn_hides_the_far_eye() -> void:
	var fig := _fig("a-wanderer-ai")
	var ctx := UvFolk.prepare(fig)
	var base := UvFolk.pose_of(fig, {"a": "idle", "k": 0})
	var counts := []
	for t in [-2, 0, 2]:
		var p := base.duplicate()
		p["turn"] = t
		var c := FolkTreePose.cut(fig, ctx, p)
		var eyes := 0
		for L: Dictionary in c["layers"]:
			if L["name"] == "eyes":
				eyes = (L["px"] as Dictionary).size()
		counts.append(eyes)
	ok(int(counts[0]) < int(counts[1]) and int(counts[2]) < int(counts[1]), "turned all the way, one eye is round the head (%s)" % [counts])


func test_tree_node_builds() -> void:
	var t := FolkTree.new()
	t.build(_fig("a-wanderer-ai"))
	t.pose(UvFolk.pose_of(t.fig, {"a": "walk", "k": 2}))
	ok(t.joint("head") != null and t.joint("wrist_r").get_parent() == t.joint("elbow_r"), "joints nest: wrist under elbow")
	ok(t.joint("head").get_parent() == t.joint("neck") and t.joint("neck").get_parent() == t.joint("torso"), "head over neck over torso")
	ok(t.render().get_data() == FolkTreePose.render(t.current).get_data(), "the node tree shows its cut")
	var shown := 0
	for s: Node in t.find_children("*", "Sprite2D", true, false):
		var sp := s as Sprite2D
		ok(sp.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "nearest filtering")
		ok(sp.position == sp.position.round() and sp.offset == sp.offset.round(), "whole-pixel placement")
		if sp.visible:
			shown += 1
	ok(shown > 15, "the parts show (%d)" % shown)
	t.play("walk", 24.0)
	ok(t.frame_count() == FolkTreePose.frames_at(t.fig, "walk", 24.0), "playing at 24 fps")
	t.free()
