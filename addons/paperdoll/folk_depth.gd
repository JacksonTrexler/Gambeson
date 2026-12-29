class_name FolkDepth
extends RefCounted

# Draw order by depth on the live part tree (docs/folk/tree.md "Draw order by depth"; Jackson, 2026-12-29: "offhand should be in front of
# facial hair in certain positions / is obscured by beard when holding energy"). The fixed order draws the head's layers (face, beard, hair
# front, hat) over both arms, and the far arm over the near one whenever neither is behind the body. Here each arm gets a depth from its
# joints against the body's face plane: how far its wrist is forward of its shoulder (the way the unit faces) and how high above the belt
# (a hand raised before the chest, a palm held up under its energy, an arm thrust out); past the line it is in front, and its forearm, hand,
# fingers and small held item (an orb, a symbol, a wand: not a staff or a blade, which stay where they're drawn) draw over the beard, the
# hair's front and the face where they overlap them. The near arm draws over the far one unless only the far one is in front.
#
# No flicker: the depth is a choice of the key pose (pose "depth_l" / "depth_r", 1 in front, 0 not), held through the in-betweens as the
# other choices are (which arm is behind, the look), and decided along an animation's keys with hysteresis (settle): it comes forward at
# ENTER and goes back only at LEAVE, so keys that hover on the line keep the order they had. A pose without it (a single pose, an emote's
# step) is decided on its own at MID.

const ENTER := 3
const LEAVE := 1
const MID := 2
const FAR := {"l": "al", "r": "ar"}
const HEADISH := ["face", "face_shade", "eyes", "ears", "ears_back", "beard", "hair_core", "hair_front", "hair", "helm", "brows", "chin_shadow"]


static var enabled := true  # off: the fixed order (the samples' before, a test's comparison)


static func on() -> bool:
	if not FolkFacing.enabled or not enabled:
		return false  # the old head (parity with the baked frames) keeps the fixed order
	var D: Variant = UvFolk.R().get("depth")
	return not (D is Dictionary) or bool((D as Dictionary).get("enabled", true))


# The unit's forward way on the cell's columns: +1 facing right, -1 left, 0 square on.
static func forward(pose: Dictionary) -> int:
	return signi(FolkFacing.of(pose))


# An arm's depth score (s: "l" near, "r" far) on a pose's bones (UvFolk.bones' [bones, anchors], or the cut's walked ones): the wrist's
# columns forward of the shoulder plus half its rows above the belt; -99 for an arm behind the body (pose back).
static func score(pose: Dictionary, ba: Array, s: String) -> int:
	if FAR[s] in (pose.get("back", []) as Array):
		return -99
	var sh := Vector2.ZERO
	var wr := Vector2.ZERO
	var belt := 0.0
	var have := 0
	for bone: Array in ba[0]:
		match String(bone[0]):
			"u":
				if s == "l":
					sh = Vector2(float(bone[1][0]), float(bone[1][1]))
					have += 1
			"U":
				if s == "r":
					sh = Vector2(float(bone[1][0]), float(bone[1][1]))
					have += 1
			"a":
				if s == "l":
					wr = Vector2(float(bone[2][0]), float(bone[2][1]))
					have += 1
			"A":
				if s == "r":
					wr = Vector2(float(bone[2][0]), float(bone[2][1]))
					have += 1
			"b":
				belt = float(bone[1][1])
	if have < 2:
		return -99
	var f := forward(pose)
	var fwd := floori(wr.x) - floori(sh.x)
	fwd = fwd * f if f != 0 else 0
	var up := floori(belt) - floori(wr.y)
	var sc := fwd + floori(up / 2.0)
	if pose.get("palm_" + s, false):
		sc += 2  # a palm held up under what it holds: before the chest
	return sc


# Whether arm s is in front on a pose: its own choice (depth_s) if it has one, else decided alone (MID).
static func front(pose: Dictionary, ba: Array, s: String) -> bool:
	if pose.has("depth_" + s):
		return int(pose["depth_" + s]) > 0
	return score(pose, ba, s) >= MID


# An animation's key poses given their depth choices with hysteresis (in place; each a new dictionary): [pose, ...]; loop: the last key
# runs into the first (settled twice round so the seam agrees).
static func settle(fig: Dictionary, poses: Array, loop: bool) -> void:
	if not on() or poses.is_empty():
		return
	var Bd := FolkBuild.body_of(fig)
	var sc := {"l": [], "r": []}
	for p: Dictionary in poses:
		var ba := UvFolk.bones(Bd, p)
		for s: String in ["l", "r"]:
			(sc[s] as Array).append(score(p, ba, s))
	for s: String in ["l", "r"]:
		var S: Array = sc[s]
		var st := 1 if int(S[0]) >= MID else 0
		if loop:  # start from where the loop's end leaves it
			for i in S.size():
				st = _step(st, int(S[i]))
		var out: Array = []
		for i in S.size():
			st = _step(st, int(S[i])) if (i > 0 or loop) else st
			out.append(st)
		for i in poses.size():
			if int(S[i]) == -99:
				out[i] = 0
			var q: Dictionary = (poses[i] as Dictionary).duplicate()
			q["depth_" + s] = out[i]
			poses[i] = q


static func _step(st: int, v: int) -> int:
	if v >= ENTER:
		return 1
	if v <= LEAVE:
		return 0
	return st


static func _arm_layer(nm: String, s: String) -> bool:
	for b: String in ["upper_arm_", "forearm_", "hand_"]:
		if nm == b + s or nm.begins_with(b + s + ":"):
			return true
	return false


static func _fore_layer(nm: String, s: String) -> bool:
	for b: String in ["forearm_", "hand_"]:
		if nm == b + s or nm.begins_with(b + s + ":"):
			return true
	return false


# The cut's layers (placed, the body's, the head's, the items' and the hands' gripping them; before the overlays) put in depth order, in
# place: the near arm over the far one (unless only the far one is in front), then each arm in front lifted over the head's layers where
# its forearm, hand and small held item overlap them: a copy of each (<name>:front) over the head's last layer, less the face's anchors
# (anchors: the eyes, the nose and mouth), so the hand covers the beard and the hair but the face still reads. small_item: {"l": layer
# name or "", "r": ...} (the items that ride with the hand).
static func order(placed: Array, pose: Dictionary, ba: Array, small_item: Dictionary) -> void:
	if not on():
		return
	var fl := front(pose, ba, "l")
	var fr := front(pose, ba, "r")
	var back: Array = pose.get("back", [])
	if not ("al" in back or "ar" in back) and not (fr and not fl):
		_over(placed, "l", "r")
	var keep := anchors(placed)  # the face's anchors stay on top: a hand passes before the beard and the hair, not over the eyes
	for s: String in ["r", "l"]:  # the near arm last: over the far one's lifted parts too
		var is_front := fl if s == "l" else fr
		var moved: Array = []  # indices, in order
		var px := {}
		for i in placed.size():
			var nm := String(placed[i]["name"])
			if _fore_layer(nm, s) or (nm != "" and nm == String(small_item.get(s, ""))):
				moved.append(i)
				if not nm.contains(":shade"):
					px.merge(placed[i]["px"])
		if moved.is_empty():
			continue
		var hit := false
		var first := -1
		var last := -1
		for i in placed.size():
			var L: Dictionary = placed[i]
			if HEADISH.has(String(L["name"])) and String(L["node"]) == "head":
				last = i
				if first < 0:
					first = i
				if not hit:
					for k: Vector2i in L["px"]:
						if px.has(k):
							hit = true
							break
		if not hit or last < 0:
			continue
		var under: Array = []  # what's already over the head (an off item, its fingers) on the face's anchors: those pixels under the face
		var lifted: Array = []
		for j in moved.size():
			var i: int = moved[j]
			var L: Dictionary = placed[i]
			var on := {}
			var off := {}
			for k: Vector2i in L["px"]:
				if keep.has(k):
					on[k] = L["px"][k]
				else:
					off[k] = L["px"][k]
			if i > last:
				if not on.is_empty():
					L["px"] = off
					L.erase("tex_of")
					L.erase("tex")
					L.erase("at")
					var U := L.duplicate()
					U["name"] = String(L["name"]) + ":under"
					U["px"] = on
					under.append(U)
				continue
			if not is_front or off.is_empty():
				continue
			var C := L.duplicate()
			C["name"] = String(L["name"]) + ":front"
			C["px"] = off
			C.erase("tex_of")
			C.erase("tex")
			C.erase("at")
			lifted.append(C)
		for j in lifted.size():
			placed.insert(last + 1 + j, lifted[j])
		for j in under.size():
			placed.insert(first + j, under[j])


# The face's anchor pixels in a cut's layers: the eyes, and the nose and mouth patch (the face's pixels in the two rows under the eyes,
# across them): what a hand in front never covers (FolkAudit.anchors measures the same).
static func anchors(placed: Array) -> Dictionary:
	var E := {}
	var F := {}
	for L: Dictionary in placed:
		if String(L["node"]) != "head":
			continue
		if String(L["name"]) == "eyes":
			E = L["px"]
		elif String(L["name"]) == "face":
			F = L["px"]
	var out := {}
	if E.is_empty():
		return out
	var lo := Vector2i(1 << 20, 1 << 20)
	var hi := -lo
	for k: Vector2i in E:
		out[k] = true
		lo = lo.min(k)
		hi = hi.max(k)
	for y in range(hi.y + 1, hi.y + 3):
		for x in range(lo.x, hi.x + 1):
			if F.has(Vector2i(x, y)):
				out[Vector2i(x, y)] = true
	return out


# The arm s's layers (upper arm, forearm, hand and their shading) moved to just after the arm o's, where they overlap.
static func _over(placed: Array, s: String, o: String) -> void:
	var theirs := {}
	var last_o := -1
	var first_s := -1
	for i in placed.size():
		var nm := String(placed[i]["name"])
		if _arm_layer(nm, o) and not nm.ends_with(":grip"):
			last_o = i
			if not nm.contains(":shade"):
				theirs.merge(placed[i]["px"])
		elif _arm_layer(nm, s) and not nm.ends_with(":grip") and not nm.ends_with(":fingers") and first_s < 0:
			first_s = i
	if last_o < 0 or first_s < 0 or first_s > last_o:
		return
	var mine: Array = []
	var hit := false
	for i in range(last_o):
		var nm := String(placed[i]["name"])
		if _arm_layer(nm, s) and not nm.ends_with(":grip") and not nm.ends_with(":fingers"):
			mine.append(i)
			if not hit and not nm.contains(":shade"):
				for k: Vector2i in placed[i]["px"]:
					if theirs.has(k):
						hit = true
						break
	if not hit:
		return
	var take: Array = []
	for j in range(mine.size() - 1, -1, -1):
		take.push_front(placed[mine[j]])
		placed.remove_at(mine[j])
		last_o -= 1
	for j in take.size():
		placed.insert(last_o + 1 + j, take[j])
