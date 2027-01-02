class_name FolkAudit
extends RefCounted

# The layering and occlusion audit of the live part tree (docs/folk/audit.md; Jackson, 2026-12-29: "identify weak points and address them
# proactively / systemically if possible / offhand should be in front of facial hair in certain positions / is obscured by beard when
# holding energy"). Every runtime preset and figure (Assets/uv/folk/runtime/*.json, Assets/uv/folk/figures/*.json) is played through every
# animation of its style at the live tree's own drawings (FolkTreePose.table_schedule at each animation's draw rate, as FolkTree.play shows
# them), and each drawing's cut is measured:
#   face_cover   share of the face's anchor pixels (the eyes, and the nose and mouth patch under them) whose top pixel is a held item, its
#                energy, a hand or an arm, or hair beyond what the figure's rest drawing already shows there (the fringe the style intends;
#                a bow under the hair, pose veil, is meant)
#   held_hidden  share of a held item's pixels (weapon, off item) or of a hand in front (not the arm behind, pose back) hidden under the
#                body, beard, hair, head or robe (its own fingers, its energy and the item a hand holds don't count)
#   detached     the drawing in more than one 8-connected piece (energy, glints, material and part-tag overlays and a staff's element in its
#                socket aside), as the tests check
#   outside      pixels of the parts outside the unit's frame (the 32 x 32 cell and its PAD columns each side, UvDoll.PAD: what a sheet
#                or a baked frame keeps)
#   energy_face  energy stamp pixels (not their light) on the face or the eyes
#   hair_lost    a braid with fewer than two pixels showing, or the back hair gone from a side of the head where the rest drawing shows it
#   order_flip   two parts that overlap swapping which is on top and swapping back within two drawings (flicker)
# A drawing is flagged for a kind past its threshold (FLAG); the report ranks drawings by score (weights W). Util/folk_audit_run.gd runs it
# and writes the results; Util/folk_audit_report.py writes the report and the contact sheet; Util/folk_audit_baseline.json is the gate
# (Tests/folk_audit_test.gd: no figure's animation flags more of a kind than the baseline).

const KINDS := ["face_cover", "held_hidden", "detached", "outside", "energy_face", "hair_lost", "order_flip"]
const FLAG := {"face_cover": 0.2, "held_hidden": 0.6, "hand_hidden": 0.5, "energy_face": 1, "outside": 1}
const W := {"face_cover": 6.0, "held_hidden": 3.0, "detached": 4.0, "outside": 0.2, "energy_face": 0.6, "hair_lost": 2.0, "order_flip": 3.0}
const WATCH := ["hand_l", "hand_r", "forearm_l", "forearm_r", "weapon", "offhand", "beard", "hair_front", "face", "braid", "energy", "torso_back", "skirt"]
const OVERLAY := ["gleam", "chin_shadow"]
const PAD := 8  # the columns each side of the cell a unit's frame keeps (UvDoll.PAD)


static func figure_paths() -> Array:
	var out: Array = []
	for dir: String in ["res://Assets/uv/folk/runtime/", "res://Assets/uv/folk/figures/"]:
		var names: Array = Array(DirAccess.get_files_at(dir)).filter(func(f: String) -> bool: return f.ends_with(".json"))
		names.sort()
		for f: String in names:
			out.append(dir + f)
	return out


static func held_of(fig: Dictionary) -> StringName:
	return FolkSmooth.held_of(fig)


static func anims_of(fig: Dictionary) -> Array:
	return FolkSmooth.anims_of(fig, held_of(fig))


# ---- classes of layers ----
static func overlay(nm: String) -> bool:
	return nm.contains(":shade") or nm.begins_with("materials@") or nm.begins_with("ptags@") or nm.begins_with("shine@") \
		or nm.begins_with("aura@") or OVERLAY.has(nm)


static func cls(L: Dictionary) -> String:
	var nm := String(L["name"]).trim_suffix(":front").trim_suffix(":under")  # (a part in front lifted over the head, or its anchors' pixels under it: FolkDepth.order)
	if nm.begins_with("energy@"):
		return "energy"
	if nm in ["weapon", "offhand", "staff_core"]:
		return "item"
	if nm.begins_with("hand_") or nm.begins_with("palm"):
		return "hand"
	if nm.begins_with("forearm_") or nm.begins_with("upper_arm_"):
		return "arm"
	if nm == "beard":
		return "beard"
	if nm.begins_with("hair") or nm == "braid" or nm.begins_with("strand"):
		return "hair"
	if nm == "helm":
		return "helm"
	if String(L["node"]) == "head":
		return "head"
	return "body"


static func side_of(nm: String) -> String:
	nm = nm.trim_suffix(":front").trim_suffix(":under")
	if nm.begins_with("hand_l") or nm.begins_with("forearm_l") or nm.begins_with("upper_arm_l") or nm == "offhand" or nm.begins_with("palm_l"):
		return "l"
	if nm.begins_with("hand_r") or nm.begins_with("forearm_r") or nm.begins_with("upper_arm_r") or nm.begins_with("palm_r"):
		return "r"
	return ""


# The top owner of every cell pixel: layer index (overlays own nothing; an energy layer owns only its stamp's pixels).
static func owners(c: Dictionary) -> Dictionary:
	var top := {}
	var Ls: Array = c["layers"]
	for i in Ls.size():
		var L: Dictionary = Ls[i]
		var nm := String(L["name"])
		if overlay(nm):
			continue
		if nm.begins_with("energy@"):
			for k: Vector2i in (L.get("stamp", {}) as Dictionary):
				top[k] = i
			continue
		for k: Vector2i in L["px"]:
			top[k] = i
	return top


static func px_of(c: Dictionary, nm: String) -> Dictionary:
	for L: Dictionary in c["layers"]:
		if String(L["name"]) == nm:
			return L["px"]
	return {}


# The face's anchor pixels: the eyes, and the nose and mouth patch (the face's pixels in the two rows under the eyes, across them).
static func anchors(c: Dictionary) -> Dictionary:
	var E := px_of(c, "eyes")
	var out := {}
	if E.is_empty():
		return out
	var lo := Vector2i(1 << 20, 1 << 20)
	var hi := -lo
	for k: Vector2i in E:
		out[k] = true
		lo = lo.min(k)
		hi = hi.max(k)
	var F := px_of(c, "face")
	for y in range(hi.y + 1, hi.y + 3):
		for x in range(lo.x, hi.x + 1):
			if F.has(Vector2i(x, y)):
				out[Vector2i(x, y)] = true
	return out


# The measures of one drawing. rest: the figure's rest drawing's measures (the hair it shows on the face and at each side).
static func measure(c: Dictionary, rest := {}) -> Dictionary:
	var Ls: Array = c["layers"]
	var pose: Dictionary = c.get("pose", {})
	var top := owners(c)
	var m := {"face_cover": 0.0, "held_hidden": 0.0, "detached": 0, "outside": 0, "energy_face": 0, "hair_lost": 0, "marks": {}}
	var marks: Dictionary = m["marks"]  # cell pixel -> kind (the contact sheet's red)
	var A := anchors(c)
	var hair_face := 0
	if not A.is_empty():
		var cov := 0
		for k: Vector2i in A:
			if not top.has(k):
				continue
			var cl := cls(Ls[top[k]])
			if cl in ["item", "energy", "hand", "arm"]:
				cov += 1
				marks[k] = "face_cover"
			elif cl == "hair" and String(Ls[top[k]]["name"]) != "hair_back":
				hair_face += 1
		var veil := int(pose.get("veil", 0)) > 0
		var extra := 0
		if not veil and not rest.is_empty() and rest.has("hair_face_share"):
			extra = maxi(0, hair_face - roundi(float(rest["hair_face_share"]) * A.size()) - 1)  # a pixel's give (the anchors move a pixel)
		m["face_cover"] = float(cov + extra) / float(A.size())
		m["hair_face_share"] = float(hair_face) / float(A.size())
	# held items and hands in front: hidden under the body, beard, hair, head
	var back: Array = pose.get("back", [])
	var worst := 0.0
	var what := ""
	for i in Ls.size():
		var L: Dictionary = Ls[i]
		var nm := String(L["name"])
		var is_item := nm in ["weapon", "offhand"]
		var is_hand := nm in ["hand_l", "hand_r"]
		if not (is_item or is_hand):
			continue
		var s := side_of(nm)
		if nm == "weapon":
			s = "l" if FolkItems.main_hand(c.get("fig", {})) == "hand_l" else "r"
		if is_hand and ("a" + s) in back:
			continue  # the arm behind the body: hidden as it should be
		var n := 0
		var hid := 0
		for k: Vector2i in L["px"]:
			if k.x < 0 or k.y < 0 or k.x >= 32 or k.y >= 32:
				continue
			n += 1
			if not top.has(k) or top[k] == i:
				continue
			var O: Dictionary = Ls[top[k]]
			var oc := cls(O)
			var on := String(O["name"])
			if oc in ["energy", "item"] or (oc == "hand" and side_of(on) == s) or (is_item and side_of(on) == s):
				continue
			if is_hand and oc == "arm" and side_of(on) == s:
				continue
			hid += 1
			marks[k] = "held_hidden"
		if n < (6 if is_item else 3):
			continue
		var sh := float(hid) / float(n)
		if sh >= float(FLAG["held_hidden" if is_item else "hand_hidden"]) and sh > worst:
			worst = sh
			what = nm
	m["held_hidden"] = worst
	m["held_what"] = what
	m["detached"] = 1 if pieces(c) > 1 else 0
	var out := 0
	for L: Dictionary in Ls:
		if overlay(String(L["name"])) or String(L["name"]).begins_with("energy@"):
			continue
		for k: Vector2i in L["px"]:
			if k.x < -PAD or k.y < 0 or k.x >= 32 + PAD or k.y >= 32:
				out += 1
	m["outside"] = out
	var face := px_of(c, "face").duplicate()
	face.merge(px_of(c, "eyes"))
	var ef := 0
	for L: Dictionary in Ls:
		if String(L["name"]).begins_with("energy@"):
			for k: Vector2i in (L.get("stamp", {}) as Dictionary):
				if face.has(k):
					ef += 1
					marks[k] = "energy_face"
	m["energy_face"] = ef
	# hair: the braid shows; the back hair keeps both sides it shows at rest
	var B := px_of(c, "braid")
	var bshow := 0
	for k: Vector2i in B:
		if top.has(k) and String(Ls[top[k]]["name"]) == "braid":
			bshow += 1
	m["braid_shown"] = bshow
	var lost := 0
	if not B.is_empty() and bshow < 2:
		lost = 1
	if rest.get("braid", false) and B.is_empty() and not px_of(c, "face").is_empty():
		lost = 1
	var sides := hair_sides(c, top)
	m["hair_sides"] = sides
	var rs: Variant = rest.get("hair_sides")
	var whole_turn := bool(pose.get("mirror", false)) or posmod(int(pose.get("spin", 0)), 4) != 0  # (a drawing turned whole, a flip or a spin's far half: its sides aren't the rest's)
	if rs is Array and int(pose.get("turn", 0)) == int(rest.get("turn", 0)) and not whole_turn:
		for j in 2:
			if int(rs[j]) >= 3 and int(sides[j]) == 0:
				lost = 1
	m["hair_lost"] = lost
	return m


# The back hair's pixels showing each side of the face's middle column: [left, right].
static func hair_sides(c: Dictionary, top: Dictionary) -> Array:
	var F := px_of(c, "face")
	if F.is_empty():
		return [0, 0]
	var sx := 0
	for k: Vector2i in F:
		sx += k.x
	var mid := sx / F.size()
	var out := [0, 0]
	var Ls: Array = c["layers"]
	for k: Vector2i in top:
		var nm := String(Ls[top[k]]["name"])
		if nm == "hair_back" or nm == "braid":
			if k.x < mid - 1:
				out[0] += 1
			elif k.x > mid + 1:
				out[1] += 1
	return out


static func pieces(c: Dictionary) -> int:
	var on := {}
	for L: Dictionary in c["layers"]:
		var nm := String(L["name"])
		if nm.begins_with("energy@") or nm == "gleam" or nm.begins_with("materials@") or nm.begins_with("ptags@") or nm.begins_with("aura@") \
				or nm.begins_with("shine@") or nm == "staff_core":  # (a staff's element floats in its crescent's socket, as energy does)
			continue
		for k: Vector2i in L["px"]:
			on[k] = true
	var seen := {}
	var n := 0
	var ks: Array = on.keys()
	ks.sort()
	for k: Vector2i in ks:
		if seen.has(k):
			continue
		n += 1
		var stack: Array = [k]
		seen[k] = true
		while not stack.is_empty():
			var q: Vector2i = stack.pop_back()
			for dy in [-1, 0, 1]:
				for dx in [-1, 0, 1]:
					var r := q + Vector2i(dx, dy)
					if on.has(r) and not seen.has(r):
						seen[r] = true
						stack.append(r)
	return n


# Which watched part is on top where two overlap: {"a|b": 1 when a is over b, -1 under} for each pair that overlaps.
static func order_of(c: Dictionary) -> Dictionary:
	var g := {}  # watched group -> [z, pixels]
	var Ls: Array = c["layers"]
	for i in Ls.size():
		var L: Dictionary = Ls[i]
		var nm := String(L["name"])
		var key := "energy" if nm.begins_with("energy@") else nm
		if not WATCH.has(key):
			continue
		var px: Dictionary = L.get("stamp", {}) if key == "energy" else L["px"]
		if px.is_empty():
			continue
		if not g.has(key):
			g[key] = [i, {}]
		(g[key][1] as Dictionary).merge(px)
	var out := {}
	var ks: Array = g.keys()
	ks.sort()
	for a in ks.size():
		for b in range(a + 1, ks.size()):
			var pa: Dictionary = g[ks[a]][1]
			var pb: Dictionary = g[ks[b]][1]
			var small := pa if pa.size() <= pb.size() else pb
			var big := pb if pa.size() <= pb.size() else pa
			var hit := false
			for k: Vector2i in small:
				if big.has(k):
					hit = true
					break
			if hit:
				out[String(ks[a]) + "|" + String(ks[b])] = 1 if int(g[ks[a]][0]) > int(g[ks[b]][0]) else -1
	return out


# The flickers in a run of drawings (orders: order_of each, in play order; loop: the last runs into the first): for each drawing, the pairs
# whose order flipped there and flips back within two drawings.
static func flickers(orders: Array, loop: bool) -> Array:
	var n := orders.size()
	var out: Array = []
	for i in n:
		out.append([])
	for i in n:
		var a: Dictionary = orders[i]
		var j := i + 1
		if j >= n:
			if not loop:
				continue
			j -= n
		var b: Dictionary = orders[j]
		for pr: String in a:
			if not b.has(pr) or int(b[pr]) == int(a[pr]):
				continue
			for d: int in [2, 3]:
				var k2 := i + d
				if k2 >= n:
					if not loop:
						break
					k2 -= n
				var c2: Dictionary = orders[k2]
				if c2.has(pr) and int(c2[pr]) == int(a[pr]):
					(out[j] as Array).append(pr)
					break
	return out


# The figure's rest drawing's measures (idle's first key).
static func rest_of(fig: Dictionary, t: FolkTree) -> Dictionary:
	var K := FolkTreePose.table_keys(fig, "idle")
	var f: Array = K["keys"][0]
	t.pose(f[0], f[1])
	var c: Dictionary = t.current.duplicate()
	c["fig"] = fig
	var m := measure(c)
	var top := owners(c)
	return {"hair_face_share": m.get("hair_face_share", 0.0), "hair_sides": hair_sides(c, top), "braid": not px_of(c, "braid").is_empty(),
		"turn": int((c.get("pose", {}) as Dictionary).get("turn", 0))}


# Every drawing of one animation, measured: [{i, key, step, m (measure), flags (kinds), score}], and its images when keep_img.
static func audit_anim(fig: Dictionary, anim: String, t: FolkTree, rest: Dictionary, keep_img := false) -> Array:
	var K := FolkTreePose.table_keys(fig, anim)
	var S := FolkTreePose.table_schedule(fig, K, t.draw_rate(anim))
	var recs: Array = []
	var orders: Array = []
	var i := 0
	for e: Dictionary in S:
		t.pose(e["pose"], e["sub"])
		var c: Dictionary = t.current.duplicate()
		c["fig"] = fig
		var m := measure(c, rest)
		orders.append(order_of(c))
		var r := {"i": i, "key": e["key"], "step": e["step"], "m": m}
		if keep_img:
			r["img"] = t.render()
		recs.append(r)
		i += 1
	var fl := flickers(orders, bool(K["loop"]))
	for j in recs.size():
		var r: Dictionary = recs[j]
		var m: Dictionary = r["m"]
		m["order_flip"] = (fl[j] as Array).size()
		m["flip_pairs"] = fl[j]
		var flags: Array = []
		if float(m["face_cover"]) >= float(FLAG["face_cover"]):
			flags.append("face_cover")
		if float(m["held_hidden"]) > 0.0:
			flags.append("held_hidden")
		if int(m["detached"]) > 0:
			flags.append("detached")
		if int(m["outside"]) >= int(FLAG["outside"]):
			flags.append("outside")
		if int(m["energy_face"]) >= int(FLAG["energy_face"]):
			flags.append("energy_face")
		if int(m["hair_lost"]) > 0:
			flags.append("hair_lost")
		if int(m["order_flip"]) > 0:
			flags.append("order_flip")
		r["flags"] = flags
		var sc := 0.0
		sc += float(W["face_cover"]) * float(m["face_cover"])
		sc += float(W["held_hidden"]) * float(m["held_hidden"])
		sc += float(W["detached"]) * int(m["detached"])
		sc += float(W["outside"]) * mini(int(m["outside"]), 20)
		sc += float(W["energy_face"]) * mini(int(m["energy_face"]), 10)
		sc += float(W["hair_lost"]) * int(m["hair_lost"])
		sc += float(W["order_flip"]) * mini(int(m["order_flip"]), 2)
		r["score"] = sc
	return recs


# The audit of a set of figures: {drawings, counts {kind: n}, by {"fig|anim|kind": n}, worst: [{fig, anim, i, key, step, score, flags,
# img, marks}] (the most scored, at most keep)}. only_anims: limit each figure to these animations (that it plays).
static func run(paths: Array, only_anims: Array = [], keep := 24, log := false) -> Dictionary:
	var counts := {}
	for k: String in KINDS:
		counts[k] = 0
	var by := {}
	var worst: Array = []
	var drawings := 0
	var per_fig := {}
	for p: String in paths:
		var fig := UvFigure.json(p)
		var name := p.get_file().get_basename()
		var t := FolkTree.new()
		t.build(fig)
		var rest := rest_of(fig, t)
		var names := anims_of(fig)
		if not only_anims.is_empty():
			names = names.filter(func(n: String) -> bool: return only_anims.has(n))
		var fc := {}
		for an: String in names:
			var recs := audit_anim(fig, an, t, rest, keep > 0)
			drawings += recs.size()
			for r: Dictionary in recs:
				for k: String in r["flags"]:
					counts[k] += 1
					var bk := "%s|%s|%s" % [name, an, k]
					by[bk] = int(by.get(bk, 0)) + 1
					fc[k] = int(fc.get(k, 0)) + 1
				if keep > 0 and float(r["score"]) > 0.0:
					var w := {"fig": name, "anim": an, "i": r["i"], "key": r["key"], "step": r["step"], "score": r["score"], "flags": r["flags"],
						"img": r["img"], "marks": (r["m"] as Dictionary)["marks"], "held_what": (r["m"] as Dictionary).get("held_what", ""),
						"face_cover": (r["m"] as Dictionary)["face_cover"], "held_hidden": (r["m"] as Dictionary)["held_hidden"],
						"flip_pairs": (r["m"] as Dictionary)["flip_pairs"]}
					_keep_worst(worst, w, keep)
			recs.clear()
		per_fig[name] = fc
		if log:
			print("%-36s %3d anims %s" % [name, names.size(), fc])
		t.free()
		FolkTree.forget()
	return {"drawings": drawings, "counts": counts, "by": by, "worst": worst, "figures": per_fig}


# The worst list kept to n, most scored first; at most two drawings of one figure's animation (the sheet shows a spread).
static func _keep_worst(worst: Array, w: Dictionary, n: int) -> void:
	var same := worst.filter(func(x: Dictionary) -> bool: return x["fig"] == w["fig"] and x["anim"] == w["anim"])
	if same.size() >= 2:
		var lo: Dictionary = same[0] if float(same[0]["score"]) <= float(same[1]["score"]) else same[1]
		if float(w["score"]) <= float(lo["score"]):
			return
		worst.erase(lo)
	worst.append(w)
	worst.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["score"]) > float(b["score"]))
	while worst.size() > n:
		worst.pop_back()


# The flags past a baseline ({"fig|anim|kind": n}): ["fig|anim|kind: n > base"].
static func over_baseline(by: Dictionary, base: Dictionary) -> Array:
	var out: Array = []
	var ks: Array = by.keys()
	ks.sort()
	for k: String in ks:
		if int(by[k]) > int(base.get(k, 0)):
			out.append("%s: %d > %d" % [k, by[k], base.get(k, 0)])
	return out
