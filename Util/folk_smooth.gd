class_name FolkSmooth
extends RefCounted

# Motion smoothness on the live part tree (docs/folk/tree.md, "In-betweens at whole-pixel steps"; Jackson, 2026-12-27: "animations are
# somewhat jittery / moving briefly in directions they probably aren't meant to?"). A unit's tree is played exactly as in battle: a
# timing track (FolkRuntime.clock) on an AnimatedSprite2D, the tree following it (FolkTree.follow) and drawing every in-between its
# progress reaches at 24 fps. trace() records every drawing in order (the joints, each layer's place) and, for each move between two
# keys, the natural path of every joint: the keys' numbers eased (limb angles the short way round), sampled finely, as floats, worked
# out here on UvFolk.bones alone (not the tree's own walk), so a swing's arc is motion meant and a pixel's edge grazed is not.
# check() flags what the natural path doesn't explain:
#   reversal   a joint that turns back on an axis more often than its natural path does (an A -> B -> A blip)
#   excess     a joint travelling further than its natural path (it overshoots and comes back, or zigzags)
#   leap       a joint stepping more in one drawing than its path moves in that drawing's time (and more than a pixel)
#   drift      a joint that sits on the same pixel in both keys moving between them, its path never half a pixel past that pixel
#   against    a joint stepping opposite to its parent while its natural path goes the parent's way (a hand lagging back)
#   head       the head's layers (face, eyes, hair, helm) not moving with the head joint inside a move
#   seam       a loop's last drawing and its first key further apart than a step (the seam is checked as a move like the rest)
#   still      a held stretch (two equal keys) that changes
# Tests/folk_smooth_test.gd asserts them; Util/folk_smooth_probe.gd prints them over a spread of figures.

const FPS := 24.0
const JOINTS := ["pelvis", "torso", "neck", "head", "shoulder_l", "elbow_l", "wrist_l", "shoulder_r", "elbow_r", "wrist_r",
	"hip_l", "knee_l", "ankle_l", "hip_r", "knee_r", "ankle_r"]
const HEAD_LAYERS := ["face", "face_shade", "eyes", "hair_core", "hair_front", "hair", "hair_back", "helm", "beard"]
const KINDS := ["reversal", "excess", "leap", "drift", "against", "head", "seam", "still"]


# The animations a figure plays that differ (a unit state that plays the same frames as another is skipped), base names first.
static func anims_of(fig: Dictionary, held: StringName) -> Array:
	var T := UvFolk.tables(fig, held)
	var seen := {}
	var out: Array = []
	var names: Array = T.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return (a.count(".") + a.count("!")) < (b.count(".") + b.count("!")) or ((a.count(".") + a.count("!")) == (b.count(".") + b.count("!")) and a < b))
	for n: String in names:
		if n == "default":
			continue
		var a: Dictionary = T[n]
		var k := JSON.stringify([a["frames"], a["fps"], a["loop"]])
		if seen.has(k):
			continue
		seen[k] = true
		out.append(n)
	return out


static func held_of(fig: Dictionary) -> StringName:
	if not fig.get("weapon"):
		return &"unarmed"
	return StringName(UvFigure.part(fig["weapon"]).info().get("class", "blade"))


# Every drawing of an animation as a unit shows it at fps drawings a second (24; below 0 the animation's own draw rate, FolkRate), key
# priority (each key and the in-betweens after it: sched), in order, once through (a loop's seam back to its first key included):
# {anim, loop, steps (the most a key gets), sched, keys, frames: [{key, step, joints, layers: {name: [Vector2i top-left, pixel count, shape hash]}}],
#  paths: {key: {joint: [[x, y] floats, ...]}} (the natural path of the move from that key to the next, SAMPLES + 1 samples)}.
static func trace(fig: Dictionary, anim: String, held := &"", fps := FPS) -> Dictionary:
	if held == &"":
		held = held_of(fig)
	var clk := FolkRuntime.clock(fig, held, 8)
	var s := AnimatedSprite2D.new()
	s.sprite_frames = clk
	var t := FolkTree.new()
	s.add_child(t)
	t.build(fig)
	t.inbetween_fps = fps
	var tables := UvFolk.tables(fig, held)
	t.follow(s, tables, 8)
	var a: Dictionary = tables[anim]
	var subs: Array = a["frames"]
	var n: int = subs.size()
	var loop: bool = a["loop"]
	s.play(StringName(anim))
	var S: Array = t.host_steps(anim)  # the drawings each key gets at this rate (key priority, FolkRate.steps)
	var steps := 1
	for x: int in S:
		steps = maxi(steps, x)
	var frames: Array = []
	var paths := {}
	var Bd := FolkBuild.body_of(fig)
	for i in n:
		if i < n - 1 or loop:
			var sa: Dictionary = subs[i]
			var sb: Dictionary = subs[(i + 1) % n]
			paths[i] = natural(Bd, UvFolk.pose_of(fig, sa), UvFolk.pose_of(fig, sb), sa, sb)
		var per: int = S[i] if i < S.size() else 1
		for st in per:
			if i == n - 1 and not loop and st > 0:
				break
			s.set_frame_and_progress(i, (float(st) + 0.5) / float(per))
			t.sync_host()
			frames.append(_record(t.current, i, st))
	if loop:
		s.set_frame_and_progress(0, 0.5 / float(S[0] if not S.is_empty() else 1))
		t.sync_host()
		frames.append(_record(t.current, n, 0))  # the loop's first key again: the seam
	s.free()
	var turns: Array = []  # each key's whole-drawing turn (pose mirror, spin: docs/folk/moves.md): no path runs between two that differ
	for i in n:
		var p := UvFolk.pose_of(fig, subs[i])
		turns.append("%s|%d" % [bool(p.get("mirror", false)), posmod(int(p.get("spin", 0)), 4)])
	return {"anim": anim, "loop": loop, "steps": steps, "sched": S, "keys": n, "frames": frames, "paths": paths, "subs": subs, "turns": turns}


# A live effect (an emote: doze, sleep, intimidate ...) played by FolkFx over a unit standing on its first idle key, as trace() records an
# animation: each of the effect's steps a key, the drawings toward the next step between (a loop back to its loop_from step included).
static func trace_fx(path: String, emote: String, fps := FPS) -> Dictionary:
	var d := UvDoll.new()
	d.figure = path
	var fig := d.spec()
	var held := held_of(fig)
	var clk := FolkRuntime.clock(fig, held, 8)
	var s := AnimatedSprite2D.new()
	s.sprite_frames = clk
	var t := FolkTree.new()
	t.name = &"FolkTree"
	s.add_child(t)
	t.build(fig)
	t.inbetween_fps = fps
	var tables := UvFolk.tables(fig, held)
	t.follow(s, tables, 8)
	s.animation = &"idle"
	s.frame = 0
	s.stop()
	var fx := FolkFx.play(s, d, emote)
	var steps: Array = fx.steps
	var n := steps.size()
	var sub0: Dictionary = tables["idle"]["frames"][0]
	var base := UvFolk.pose_of(fig, sub0)
	var Bd := FolkBuild.body_of(fig)
	var loop := fx.looping
	var lf := clampi(fx.loop_from, 0, n - 1)
	var per := maxi(1, roundi(fps / fx.fps))
	var frames: Array = []
	var paths := {}
	var total := n * per + (1 if loop else 0)
	for k in total:
		fx.t = (float(k) + 0.5) / float(per) / fx.fps
		var i := k / per
		if i >= n:  # the loop's seam: back at its loop_from step
			fx.t = (float(n) + 0.5 / float(per)) / fx.fps
			fx._drawn = ""
			fx._show()
			frames.append(_record(t.current, n, 0))
			paths[n - 1] = natural(Bd, UvFolk.pose_plus(base, steps[n - 1]), UvFolk.pose_plus(base, steps[lf]), sub0, sub0)
			break
		fx._show()
		frames.append(_record(t.current, i, k % per))
		if k % per == 0 and i + 1 < n:
			paths[i] = natural(Bd, UvFolk.pose_plus(base, steps[i]), UvFolk.pose_plus(base, steps[i + 1]), sub0, sub0)
	s.free()
	return {"anim": emote, "loop": loop, "steps": per, "keys": n if not loop else n, "frames": frames, "paths": paths, "seam_to": lf}


static func _record(c: Dictionary, key: int, step: int) -> Dictionary:
	var L := {}
	for l: Dictionary in c["layers"]:
		var px: Dictionary = l["px"]
		if px.is_empty():
			continue
		var lo := Vector2i(1 << 20, 1 << 20)
		for k: Vector2i in px:
			lo = lo.min(k)
		var shape := 0  # the drawing itself, wherever it sits
		for k: Vector2i in px:
			shape ^= hash([k - lo, px[k]])
		L[String(l["name"])] = [lo, px.size(), shape]
	return {"key": key, "step": step, "joints": (c["joints"] as Dictionary).duplicate(), "layers": L}


# ---- the natural path (independent of the tree's own in-betweens) ----
const SAMPLES := 48
const BONE_END := {"pelvis": ["s", 1], "torso": ["b", 1], "neck": ["n", 2], "shoulder_l": ["u", 1], "elbow_l": ["u", 2],
	"wrist_l": ["a", 2], "shoulder_r": ["U", 1], "elbow_r": ["U", 2], "wrist_r": ["A", 2], "hip_l": ["i", 1], "knee_l": ["i", 2],
	"ankle_l": ["k", 2], "hip_r": ["I", 1], "knee_r": ["I", 2], "ankle_r": ["K", 2]}


# Key pose a's numbers t of the way to b's: limb angles the short way round, lengths, lean, hunch, x, air (everything else a's).
static func eased(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	var out := a.duplicate(true)
	for k: String in ["lean", "hunch", "x", "air"]:
		if a.has(k) or b.has(k):
			out[k] = lerpf(float(a.get(k, 0)), float(b.get(k, 0)), t)
	for k: String in UvFolk.LIMBS:
		var va: Array = a.get(k, [0, 0])
		var vb: Array = b.get(k, [0, 0])
		var v: Array = []
		for i in maxi(va.size(), vb.size()):
			var x0 := float(va[i]) if i < va.size() else (1.0 if i >= 2 else 0.0)
			var x1 := float(vb[i]) if i < vb.size() else (1.0 if i >= 2 else 0.0)
			v.append(x0 + wrapf(x1 - x0, -180.0, 180.0) * t if i < 2 else lerpf(x0, x1, t))
		out[k] = v
	return out


static func _shift(pose: Dictionary, sub: Dictionary) -> Vector2i:
	var look := String(sub.get("look", "")) if sub.get("look", "") else String(pose.get("look", "") if pose.get("look", "") else "")
	var d := UvFigure.look(look) if look != "" else Vector2i.ZERO
	if pose.get("tilt") != null:
		d += UvFolk._tilt_offset(int(pose["tilt"]))
	if FolkFacing.enabled:  # the head soft-clamped on the neck (its "head", look and tilt together); a turn turns the face, not the head
		var hd: Array = pose.get("head", [0, 0]) if pose.get("head") is Array else [0, 0]
		var raw := Vector2i(int(hd[0]), int(hd[1]))
		return Vector2i(FolkFacing.soft(raw.x + d.x, "x"), FolkFacing.soft(raw.y + d.y, "y")) - raw
	d.x += signi(clampi(int(pose.get("turn", 0)), -2, 2))
	return d


# Each joint's float place along the move from key pose a to b (the cut's joints: the floor of these): {joint: [[x, y], ...]}.
static func natural(Bd: Dictionary, a: Dictionary, b: Dictionary, sa: Dictionary, sb: Dictionary) -> Dictionary:
	var out := {}
	var tuck := int(Bd["neck"][2]) if (Bd["neck"] as Array).size() > 2 else 0
	var ha: Array = a.get("head", [0, 0])
	var hb: Array = b.get("head", [0, 0])
	var ca := _shift(a, sa)
	var cb := _shift(b, sb)
	for i in SAMPLES + 1:
		var t := float(i) / float(SAMPLES)
		var p: Dictionary = a if i == 0 else (b if i == SAMPLES else eased(a, b, t))
		var by := {}
		for bone: Array in UvFolk.bones(Bd, p)[0]:
			if not (String(bone[0]) == "s" and (int(bone[5]) & UvFolk.SKIRT) != 0):
				by[String(bone[0])] = bone
		for j: String in BONE_END:
			var e: Array = BONE_END[j]
			if by.has(e[0]):
				if not out.has(j):
					out[j] = []
				out[j].append([float(by[e[0]][e[1]][0]), float(by[e[0]][e[1]][1])])
		if by.has("n"):
			if not out.has("head"):
				out["head"] = []
			var N: Array = by["n"][1]
			out["head"].append([floorf(float(N[0]) + 0.5) + lerpf(int(ha[0]) + ca.x, int(hb[0]) + cb.x, t),
				floorf(float(N[1]) + 0.5) + tuck + lerpf(int(ha[1]) + ca.y, int(hb[1]) + cb.y, t)])
	return out


# One axis of a natural path: [turns, travel] after a zigzag filter of BLIP (a turn counts once the path has come back half a pixel
# from its extreme; travel is the filtered path's length, in pixels).
const BLIP := 0.5
static func _zig(f: Array) -> Array:
	var turns := 0
	var travel := 0.0
	var dirn := 0
	var pivot: float = f[0]
	var ext: float = f[0]
	var hi: float = f[0]
	var lo: float = f[0]
	for i in range(1, f.size()):
		var v: float = f[i]
		if dirn == 0:
			hi = maxf(hi, v)
			lo = minf(lo, v)
			if hi - pivot >= BLIP:
				dirn = 1
				ext = hi
			elif pivot - lo >= BLIP:
				dirn = -1
				ext = lo
		elif (v - ext) * dirn > 0.0:
			ext = v
		elif (ext - v) * dirn >= BLIP:
			travel += absf(ext - pivot)
			pivot = ext
			ext = v
			dirn = -dirn
			turns += 1
	travel += absf(ext - pivot) if dirn != 0 else absf(float(f[-1]) - float(f[0]))
	return [turns, travel]


# The flags of one trace: {kind: [text]} (an empty list when clean) and the counts {kind: n}.
static func check(tr: Dictionary) -> Dictionary:
	var out := {}
	for k: String in KINDS:
		out[k] = []
	var F: Array = tr["frames"]
	var starts: Array = []
	for i in F.size():
		if int(F[i]["step"]) == 0:
			starts.append(i)
	for si in starts.size() - 1:
		var a: int = starts[si]
		var b: int = starts[si + 1]
		var seam: bool = tr["loop"] and b == F.size() - 1
		var ka: int = F[a]["key"]
		var tag := "%s k%d>%d" % [tr["anim"], ka, F[b]["key"] % int(tr["keys"])]
		var subs: Array = tr.get("subs", [])
		var tu: Array = tr.get("turns", [])
		var kb: int = int(F[b]["key"]) % int(tr["keys"])
		if ka < tu.size() and kb < tu.size() and tu[ka] != tu[kb]:
			continue  # the whole drawing turns (a flip's, a roll's quarter, a spin's mirrored half): held, then the next, no path between
		_move(F.slice(a, b + 1), (tr["paths"] as Dictionary).get(ka, {}), tag, out, seam, subs[ka] if ka < subs.size() else {})
	var counts := {}
	for k: String in KINDS:
		counts[k] = (out[k] as Array).size()
	return {"flags": out, "counts": counts}


# sub: the move's first key's sub-frame: its ease (FolkTreePose.ease_t: an attack's slow phases) says where on the path each drawing falls.
static func _move(M: Array, paths: Dictionary, tag: String, out: Dictionary, seam: bool, sub := {}) -> void:
	var first: Dictionary = M[0]
	var last: Dictionary = M[-1]
	var JA: Dictionary = first["joints"]
	var JB: Dictionary = last["joints"]
	if first["layers"] == last["layers"] and JA == JB:  # a held stretch: nothing between may change
		for f: Dictionary in M:
			if f["layers"] != first["layers"] or f["joints"] != JA:
				(out["still"] as Array).append("%s: a held pose changes at step %d" % [tag, f["step"]])
				break
		return
	var drawings := M.size() - 1
	for j: String in JOINTS:
		if not JA.has(j) or not JB.has(j):
			continue
		var D: Vector2i = (JB[j] as Vector2i) - (JA[j] as Vector2i)
		var pj := String(FolkTreePose.PARENT.get(j, ""))
		var path: Array = paths.get(j, [])
		for ax in 2:
			var f: Array = []
			for q: Array in path:
				f.append(float(q[ax]))
			var nat: Array = _zig(f) if not f.is_empty() else [0, absf(float(D[ax]))]
			var away := 0.0  # how far past the key pixel's edges the natural path goes
			for v: float in f:
				away = maxf(away, maxf(float(JA[j][ax]) - v, v - float(JA[j][ax] + 1)))
			var lim := maxi(1, ceili((float(nat[1]) - 1e-6) / float(drawings)))
			var travel := 0
			var sign := 0
			var turns := 0
			for i in range(1, M.size()):
				var d: int = ((M[i]["joints"][j] as Vector2i) - (M[i - 1]["joints"][j] as Vector2i))[ax]
				travel += absi(d)
				if d != 0:
					if sign != 0 and signi(d) != sign:
						turns += 1
					sign = signi(d)
				var step_lim := lim if drawings > 1 else maxi(lim, absi(D[ax]))  # two keys side by side: their own distance
				if not path.is_empty() and drawings > 1:  # the natural path's own move over this drawing's time (a swing is fast mid-arc)
					var n0 := float(path[roundi(FolkTreePose.ease_t(sub, float(i - 1) / float(drawings)) * SAMPLES)][ax])
					var n1 := float(path[roundi(FolkTreePose.ease_t(sub, float(i) / float(drawings)) * SAMPLES)][ax])
					step_lim = maxi(step_lim, ceili(absf(n1 - n0) - 1e-6) + 1)
				if absi(d) > step_lim:
					(out["leap"] as Array).append("%s: %s %s steps %d px (its path %.1f px over %d drawings)" % [tag, j, "xy"[ax], d, nat[1], drawings])
				if D[ax] == 0 and d != 0 and i < M.size() - 1 and away < BLIP:
					(out["drift"] as Array).append("%s: %s %s moves %d at step %d though both keys hold it" % [tag, j, "xy"[ax], d, M[i]["step"]])
				if pj != "" and M[i]["joints"].has(pj) and d != 0 and not path.is_empty():
					var pd: int = ((M[i]["joints"][pj] as Vector2i) - (M[i - 1]["joints"][pj] as Vector2i))[ax]
					var t0 := FolkTreePose.ease_t(sub, float(i - 1) / float(drawings))
					var t1 := FolkTreePose.ease_t(sub, float(i) / float(drawings))
					var nd := float(path[roundi(t1 * SAMPLES)][ax]) - float(path[roundi(t0 * SAMPLES)][ax])
					if pd != 0 and signi(pd) != signi(d) and nd * pd > 0.0:
						(out["against"] as Array).append("%s: %s %s steps %d against %s's %d" % [tag, j, "xy"[ax], d, pj, pd])
			if turns > int(nat[0]):
				(out["reversal"] as Array).append("%s: %s %s turns back %d times (its path %d)" % [tag, j, "xy"[ax], turns, nat[0]])
			if travel > ceili(float(nat[1]) - 1e-6) + 1:
				(out["excess"] as Array).append("%s: %s %s travels %d px (its path %.1f)" % [tag, j, "xy"[ax], travel, nat[1]])
			if seam and absi(((M[-1]["joints"][j] as Vector2i) - (M[-2]["joints"][j] as Vector2i))[ax]) > lim:
				(out["seam"] as Array).append("%s: %s %s jumps at the loop's seam" % [tag, j, "xy"[ax]])
	# the head's layers move with the head joint between the keys (their drawings may change only at a key)
	for i in range(1, M.size() - 1):
		var f: Dictionary = M[i]
		var g: Dictionary = M[i - 1]
		var dh: Vector2i = (f["joints"]["head"] as Vector2i) - (g["joints"]["head"] as Vector2i)
		for nm: String in HEAD_LAYERS:
			if not f["layers"].has(nm) or not g["layers"].has(nm):
				continue
			if int(f["layers"][nm][2]) != int(g["layers"][nm][2]):
				continue  # a new drawing (a blink, the curls swaying): its place is its own
			var dl: Vector2i = (f["layers"][nm][0] as Vector2i) - (g["layers"][nm][0] as Vector2i)
			if dl != dh:
				(out["head"] as Array).append("%s: %s moves %s while the head moves %s (step %d)" % [tag, nm, dl, dh, f["step"]])


# A spread of figures (the demo presets and the old figures that stand for each kind): [name, figure].
static func spread() -> Array:
	var out: Array = []
	for n: String in ["u-orc-tiara-ai", "u-orc-cleric-symbol-ai", "u-halfling-staff-ai", "u-barbarian-greataxe-ai", "u-fighter-curly-ai",
			"u-starman-ai", "u-wizard-classic-ai", "u-villager-tired-ai", "u-paladin-ai", "u-rogue-symbol-wand-ai", "u-death-knight-ai"]:
		out.append([n, UvFigure.json("res://Assets/uv/folk/runtime/%s.json" % n)])
	for n: String in ["t0-tavern-ai", "l-twohand-claymore-ai", "j-cleric-sun-ai"]:
		out.append([n, UvFigure.json("res://Assets/uv/folk/figures/%s.json" % n)])
	return out


# Every check over a figure's animations: {kind: n} summed, and the first few flags of each kind.
static func survey(fig: Dictionary, names: Array = [], show := 3, fps := FPS) -> Dictionary:
	var held := held_of(fig)
	if names.is_empty():
		names = anims_of(fig, held)
	var counts := {}
	var some := {}
	var drawings := 0
	for k: String in KINDS:
		counts[k] = 0
		some[k] = []
	for n: String in names:
		var tr := trace(fig, n, held, fps)
		drawings += (tr["frames"] as Array).size()
		var r := check(tr)
		tr.clear()
		for k: String in KINDS:
			counts[k] += int(r["counts"][k])
			for x: String in r["flags"][k]:
				if (some[k] as Array).size() < show:
					some[k].append(x)
	FolkTree.forget()  # its drawings (each a texture) let go
	return {"counts": counts, "some": some, "anims": names.size(), "drawings": drawings}


const EMOTES := ["doze", "sleep", "sleep_back", "intimidate", "squint", "exhausted", "hit_back", "hit_front", "sleepy", "cheer", "flinch",
	"spooked", "relief"]


# Every check over a figure's emotes (trace_fx), as survey() over its animations.
static func survey_fx(path: String, emotes: Array = EMOTES, show := 3) -> Dictionary:
	var counts := {}
	var some := {}
	var drawings := 0
	for k: String in KINDS:
		counts[k] = 0
		some[k] = []
	for e: String in emotes:
		if UvFolk.effect(e).is_empty():
			continue
		var tr := trace_fx(path, e)
		drawings += (tr["frames"] as Array).size()
		var r := check(tr)
		for k: String in KINDS:
			counts[k] += int(r["counts"][k])
			for x: String in r["flags"][k]:
				if (some[k] as Array).size() < show:
					some[k].append(x)
	FolkTree.forget()
	return {"counts": counts, "some": some, "anims": emotes.size(), "drawings": drawings}
