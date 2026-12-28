class_name FolkJewelry
extends RefCounted

# Chain jewelry on folk heads (docs/folk/face.md "Jewelry"; Jackson, 2026-12-27: "accessories: dangly / chained jewelry for fine chain
# necklaces and earrings"). Hung on the face kit's anchors: earrings from the ear lobes the head shows, a necklace round the neck (its
# ends on the neck's sides at the collar, the pendant down the chest). A few pixels of fine chain (links alternating the metal's mid and
# light tones) with a drop or pendant (the metal, or a gem with a glint) that swings with the motion: the hair's push (its direction and
# degree) and the motion's intensity (FolkFacing.intensity, face_kit.jewelry.swing) move the drop, and the chain is redrawn from its
# anchor to the drop every frame, a pixel overlapping the anchor, so it never parts. Metals and gems: face_kit.metals, gems.
#
# A figure wears it in its "face": {"jewelry": {"earrings": {"metal", "gem", "length", "drop"}, "necklace": {"metal", "gem", "length",
# "pendant"}}} (true or {} takes the defaults; a missing key the default's).

static func conf() -> Dictionary:
	return FolkFaceKit.conf().get("jewelry", {})


# A piece's settings: the defaults with the figure's own over them ({} when it doesn't wear one).
static func piece(S: Dictionary, name: String) -> Dictionary:
	var J: Dictionary = S.get("jewelry", {}) if S.get("jewelry") is Dictionary else {}
	var own: Variant = J.get(name)
	if own == null or own is bool and not bool(own):
		return {}
	var d: Dictionary = (conf().get(name, {}) as Dictionary).duplicate()
	d.erase("title")
	if own is Dictionary:
		d.merge(own, true)
	return d


static func metal(name: String) -> Array:
	var M: Dictionary = (FolkFaceKit.conf().get("metals", {}) as Dictionary).get(name, {})
	var ts: Array = M.get("tones", ["#5a6068", "#9aa2ac", "#d4dae0", "#ffffff"])
	return ts.map(func(c: Variant) -> Color: return Color(String(c)))


static func gem(name: String) -> Color:
	return Color(String((FolkFaceKit.conf().get("gems", {}) as Dictionary).get(name, "#c02838")))


# How far a drop swings this pose: Vector2i (x by the hair's push and the intensity, y -1 when it is thrown up), whole pixels.
static func swing(fig: Dictionary, ctx: Dictionary, pose: Dictionary, reach: int) -> Vector2i:
	var j: Variant = FolkMaterials.hair_of(fig, ctx, pose, FolkMaterials.HAIR)
	var tb: Array = conf().get("swing", [0, 1, 1, 2])
	var n := FolkFacing.intensity(pose)
	var extra := int(tb[clampi(n, 0, tb.size() - 1)])
	var out := Vector2i.ZERO
	if j is Array and (j as Array).size() >= 2 and UvFolk.JOSTLE.has(String(j[0])) and int(j[1]) > 0:
		var d: Vector2i = UvFolk.JOSTLE[String(j[0])]
		var deg := int(j[1])
		if d.x != 0:
			out.x = d.x * mini(reach, (deg + extra + 1) / 2)
		if d.y < 0:
			out.y = -1
		elif d.y > 0:
			out.y = 0
	elif extra > 0 and pose.get("lean") != null and absf(float(pose["lean"])) >= 6.0:  # a hard lean: the drop trails behind it
		out.x = -signi(int(signf(float(pose["lean"])))) * mini(reach, extra)
	return out


# A fine chain from a to b (inclusive), one pixel per row or column, no doubled corners: links alternating mid and light.
static func chain(a: Vector2i, b: Vector2i, M: Array, into: Dictionary) -> void:
	var pts := line(a, b)
	for i in pts.size():
		into[pts[i]] = M[1] if i % 2 == 0 else FolkFaces.mix(M[1], M[2], 128)


# Integer line a..b (rows first when it is taller than wide): each step one pixel, never two side by side on a diagonal.
static func line(a: Vector2i, b: Vector2i) -> Array:
	var out: Array = []
	var d := b - a
	var n := maxi(absi(d.x), absi(d.y))
	if n == 0:
		return [a]
	for i in n + 1:
		var x := a.x + int(floor(float(2 * d.x * i + n) / float(2 * n)))
		var y := a.y + int(floor(float(2 * d.y * i + n) / float(2 * n)))
		out.append(Vector2i(x, y))
	return out


# The earrings {cell place: colour} for the ear lobes shown (head places + at), swung by the pose.
static func earrings(fig: Dictionary, ctx: Dictionary, pose: Dictionary, S: Dictionary, lobes: Array, at: Vector2i, mirror: bool) -> Dictionary:
	var E := piece(S, "earrings")
	if E.is_empty() or lobes.is_empty():
		return {}
	var M := metal(String(E.get("metal", "gold")))
	var L := clampi(int(E.get("length", 1)), 0, 3)
	var sw := swing(fig, ctx, pose, 1 + L / 2)
	if mirror:
		sw.x = -sw.x  # (the head is drawn as its right facing and mirrored after)
	var out := {}
	for lb: Vector2i in lobes:
		var top := lb + at + Vector2i(0, 1)  # hung under the lobe, its first link touching it (the overlap that keeps it on)
		var drop := top + Vector2i(sw.x if L > 0 else 0, L + sw.y)
		if drop.y <= top.y:
			drop.y = top.y + (1 if L > 0 else 0)
		if drop.y > top.y:
			chain(top, drop - Vector2i(0, 1), M, out)
			out[top] = M[2]
		match String(E.get("drop", "gem")):
			"gem":
				var g := gem(String(E.get("gem", "ruby")))
				out[drop] = g
				if L >= 2:
					out[drop + Vector2i(0, 1)] = UvFolkFace.shaded(g, 2)
			"plain":
				out[drop] = M[3]
			_:
				out[drop] = M[1]
	return out


# The necklace {cell place: colour}: ends on the neck's sides at the collar row (neck: the body's neck joint, before the head's look
# moves it), the chain down to its pendant (length rows under the collar, a column toward the unit's front), swung by the pose.
static func necklace(fig: Dictionary, ctx: Dictionary, pose: Dictionary, S: Dictionary, neck: Vector2i, collar: Dictionary) -> Dictionary:
	var N := piece(S, "necklace")
	if N.is_empty():
		return {}
	var M := metal(String(N.get("metal", "silver")))
	var L := clampi(int(N.get("length", 3)), 1, 5)
	var row := neck.y + 1
	var x0 := neck.x - 2
	var x1 := neck.x + 2
	if not collar.is_empty():  # on the collar: its top row's ends, a pixel in
		var ty := 1 << 20
		for k: Vector2i in collar:
			ty = mini(ty, k.y)
		var lo := 1 << 20
		var hi := -(1 << 20)
		for k: Vector2i in collar:
			if k.y == ty:
				lo = mini(lo, k.x)
				hi = maxi(hi, k.x)
		if hi - lo >= 3:
			row = ty
			x0 = maxi(lo + 1, neck.x - 3)
			x1 = mini(hi - 1, neck.x + 3)
	var sw := swing(fig, ctx, pose, 1)
	var pend := Vector2i((x0 + x1 + 1) / 2 + sw.x, row + L + sw.y)
	if pend.y <= row:
		pend.y = row + 1
	var out := {}
	var tip := pend - Vector2i(0, 1)
	chain(Vector2i(x0, row), tip, M, out)
	chain(Vector2i(x1, row), tip, M, out)
	match String(N.get("pendant", "gem")):
		"gem":
			var g := gem(String(N.get("gem", "sapphire")))
			out[pend] = g
			out[tip] = M[3]  # the setting's glint
			out[pend + Vector2i(0, 1)] = UvFolkFace.shaded(g, 2)
		"plain":
			out[pend] = M[2]
			out[tip] = M[3]
		_:
			pass
	return out
