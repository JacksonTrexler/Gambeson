extends Test

# The live tree's layering audit and the round-16 rules it checks (docs/folk/audit.md, docs/folk/tree.md "Draw order by depth"; Jackson,
# 2026-12-29: "identify weak points and address them proactively / systemically if possible / offhand should be in front of facial hair in
# certain positions / is obscured by beard when holding energy"): no figure's animation flags more of a kind than the baseline
# (Util/folk_audit_baseline.json) over a spread of figures and animations; the near hand with its energy in front of a long beard; a staff
# showing beside the body in every staff cast; palm energy and a palm orb off the face on small and medium bodies; a braid showing on
# either shoulder; the depth order's hysteresis; and the in-betweens still smooth.

const RT := "res://Assets/uv/folk/runtime/%s.json"
const FF := "res://Assets/uv/folk/figures/%s.json"
const BASELINE := "res://Util/folk_audit_baseline.json"
# The gate's spread: figures that hold the cases (beards, staffs, orbs, energy, braids, shields, two-handers) and the animations that show them.
const GATE_FIGS := ["u-wizard-classic-ai", "u-firewizard-curl-beard-ai", "u-firewizard-bare-ai", "u-firewizard-flop-braid-ai", "u-orc-tiara-ai",
	"u-halfling-staff-ai", "u-rogue-symbol-wand-ai", "u-fighter-curly-ai", "u-paladin-ai", "l-twohand-claymore-ai", "j-cleric-sun-ai"]
const GATE_ANIMS := ["idle", "walk", "cast", "attack", "hurt", "invoke_coalesce_held", "invoke_blast_held", "invoke_coalesce_void_held",
	"staff_barrier", "staff_chant", "guard"]
const CASTS := ["cast", "invoke_coalesce", "invoke_coalesce_held", "invoke_coalesce_charged", "invoke_blast", "invoke_blast_held",
	"invoke_raise", "invoke_raise_held", "staff_barrier", "staff_chant", "staff_imbue_self", "staff_imbue_other"]


static func _fig(path: String, extra := {}) -> Dictionary:
	var f := UvFigure.json(path).duplicate(true)
	for k: String in extra:
		if extra[k] is Dictionary and f.get(k) is Dictionary:
			var d: Dictionary = (f[k] as Dictionary).duplicate(true)
			d.merge(extra[k], true)
			f[k] = d
		else:
			f[k] = extra[k]
	return f


# Every drawing of an animation as the tree plays it: [cut] (each with its figure, for the audit's measures).
static func _cuts(fig: Dictionary, an: String) -> Array:
	var t := FolkTree.new()
	t.build(fig)
	var K := FolkTreePose.table_keys(fig, an)
	var out: Array = []
	for e: Dictionary in FolkTreePose.table_schedule(fig, K, t.draw_rate(an)):
		t.pose(e["pose"], e["sub"])
		var c: Dictionary = t.current.duplicate()
		c["fig"] = fig
		out.append(c)
	t.free()
	return out


static func _z(c: Dictionary, nm: String) -> int:
	var Ls: Array = c["layers"]
	for i in Ls.size():
		if String(Ls[i]["name"]) == nm:
			return i
	return -1


# The share of a layer's pixels on top (the audit's owners).
static func _shown(c: Dictionary, nm: String) -> Array:
	var top := FolkAudit.owners(c)
	var i := _z(c, nm)
	if i < 0:
		return [0, 0]
	var n := 0
	var s := 0
	for k: Vector2i in c["layers"][i]["px"]:
		n += 1
		if top.get(k, -1) == i:
			s += 1
	return [s, n]


func test_the_gate_no_new_flags() -> void:
	var f := FileAccess.open(BASELINE, FileAccess.READ)
	ok(f != null, "the audit's baseline is there (%s)" % BASELINE)
	if f == null:
		return
	var base: Dictionary = JSON.parse_string(f.get_as_text())["by"]
	var paths: Array = []
	for n: String in GATE_FIGS:
		paths.append(RT % n if FileAccess.file_exists(RT % n) else FF % n)
	var R := FolkAudit.run(paths, GATE_ANIMS, 0)
	var over := FolkAudit.over_baseline(R["by"], base)
	ok(int(R["drawings"]) > 500 and over.is_empty(), "no figure's animation flags more of a kind than the baseline (%d drawings, %s; %s)" % [R["drawings"], R["counts"], over.slice(0, 6)])


func test_offhand_energy_in_front_of_a_long_beard() -> void:
	for nm: String in ["u-wizard-classic-ai", "u-firewizard-curl-beard-ai"]:
		var fig := _fig(RT % nm)
		var n := 0
		var bad: Array = []
		for an: String in ["invoke_coalesce_held", "invoke_blast_held"]:
			for c: Dictionary in _cuts(fig, an):
				var p: Dictionary = c["pose"]
				if not p.get("palm_l", false):
					continue
				var H := FolkAudit.px_of(c, "hand_l")
				var B := FolkAudit.px_of(c, "beard")
				var over := false
				for k: Vector2i in H:
					if B.has(k):
						over = true
						break
				if not over:
					continue
				n += 1
				var top := FolkAudit.owners(c)
				var under := 0  # the hand's pixels the beard covers
				for k: Vector2i in H:
					if top.has(k) and String(c["layers"][top[k]]["name"]) == "beard":
						under += 1
				if _z(c, "hand_l:front") < _z(c, "beard") or under > 0:
					bad.append("%s: the hand's front z %d, beard z %d, %d of its %d pixels under the beard" % [an, _z(c, "hand_l:front"), _z(c, "beard"), under, H.size()])
		ok(n >= 4 and bad.is_empty(), "%s: the near hand holding energy draws over the beard where they meet (%d drawings; %s)" % [nm, n, bad.slice(0, 3)])
	FolkDepth.enabled = false
	var c0: Array = _cuts(_fig(RT % "u-wizard-classic-ai"), "invoke_coalesce_held")
	FolkDepth.enabled = true
	var hid := 0
	for c: Dictionary in c0:
		if (c["pose"] as Dictionary).get("palm_l", false) and _z(c, "hand_l") < _z(c, "beard"):
			hid += 1
	ok(hid >= 4, "(the fixed order put it under the beard: %d drawings)" % hid)


func test_staff_visible_in_every_staff_cast() -> void:
	for nm: String in ["u-firewizard-bare-ai", "u-firewizard-curl-beard-ai", "u-wizard-classic-ai", "u-halfling-staff-ai"]:
		var fig := _fig(RT % nm)
		var tabs := UvFolk.tables(fig, FolkAudit.held_of(fig))
		var n := 0
		var bad: Array = []
		for an: String in CASTS:
			if not tabs.has(an):
				continue
			var i := 0
			for c: Dictionary in _cuts(fig, an):
				var sh := _shown(c, "weapon")
				n += 1
				if sh[1] > 0 and (sh[0] < 8 or sh[0] * 10 < sh[1] * 4):
					bad.append("%s#%d: %d of %d" % [an, i, sh[0], sh[1]])
				i += 1
		ok(n > 30 and bad.is_empty(), "%s: the staff shows (8 pixels and 40 %% or more) in every drawing of its casts (%d; %s)" % [nm, n, bad.slice(0, 4)])


func test_palm_energy_off_the_face_small_and_medium() -> void:
	var cases := [["orc (small) orb", _fig(RT % "u-orc-tiara-ai")], ["fire wizard (medium)", _fig(RT % "u-firewizard-bare-ai")],
		["fire wizard (small)", _fig(RT % "u-firewizard-bare-ai", {"body": "small"})],
		["bearded wizard (medium)", _fig(RT % "u-wizard-classic-ai")]]
	for cs: Array in cases:
		var fig: Dictionary = cs[1]
		var n := 0
		var bad: Array = []
		for an: String in ["invoke_coalesce_held", "invoke_blast_held", "invoke_coalesce_void_held", "cast", "idle"]:
			var i := 0
			for c: Dictionary in _cuts(fig, an):
				var p: Dictionary = c["pose"]
				if p.get("palm_l", false) or p.get("palm_r", false):
					n += 1
					var m := FolkAudit.measure(c)
					if float(m["face_cover"]) > 0.0 or int(m["energy_face"]) > 0:
						bad.append("%s#%d: face %.2f, energy on face %d" % [an, i, m["face_cover"], m["energy_face"]])
				i += 1
		ok(n >= 6 and bad.is_empty(), "%s: palm-up holds (the palm, its orb, its energy) cover none of the face (%d drawings; %s)" % [cs[0], n, bad.slice(0, 3)])


func test_braid_on_either_shoulder() -> void:
	for side: String in ["near", "far"]:
		var fig := _fig(RT % "u-firewizard-flop-braid-ai", {"hair_spec": {"braid_side": side}})
		var n := 0
		var bad: Array = []
		var xs := {}
		for an: String in ["idle", "walk", "cast", "hurt"]:
			var i := 0
			for c: Dictionary in _cuts(fig, an):
				var m := FolkAudit.measure(c)
				n += 1
				if int(m["braid_shown"]) < 2:
					bad.append("%s#%d: %d shown" % [an, i, m["braid_shown"]])
				var B := FolkAudit.px_of(c, "braid")
				var sx := 0
				for k: Vector2i in B:
					sx += k.x
				xs[side] = float(sx) / maxf(1.0, float(B.size()))
				i += 1
		ok(n > 20 and bad.is_empty(), "a %s braid shows (2 pixels or more) in every drawing (%d; %s)" % [side, n, bad.slice(0, 3)])
	var near := _cuts(_fig(RT % "u-firewizard-flop-braid-ai"), "idle")[0] as Dictionary
	var far := _cuts(_fig(RT % "u-firewizard-flop-braid-ai", {"hair_spec": {"braid_side": "far"}}), "idle")[0] as Dictionary
	var mx := func(px: Dictionary) -> float:
		var s := 0
		for k: Vector2i in px:
			s += k.x
		return float(s) / maxf(1.0, float(px.size()))
	var face: float = mx.call(FolkAudit.px_of(near, "face"))
	ok(float(mx.call(FolkAudit.px_of(near, "braid"))) < face and float(mx.call(FolkAudit.px_of(far, "braid"))) > face - 1.0,
		"the near braid hangs on the screen-left shoulder, the far one past the face's middle on the right")
	ok(_z(far, "braid") < _z(far, "torso_back") and _z(near, "braid") > _z(near, "torso_back"),
		"the far braid draws behind the body, the near one over it")


func test_depth_hysteresis() -> void:
	ok(FolkDepth._step(0, FolkDepth.MID) == 0 and FolkDepth._step(1, FolkDepth.MID) == 1, "between the lines a key keeps the order it had")
	ok(FolkDepth._step(0, FolkDepth.ENTER) == 1 and FolkDepth._step(1, FolkDepth.LEAVE) == 0, "it comes forward at ENTER, goes back at LEAVE")
	var flips := 0
	var n := 0
	for nm: String in ["u-wizard-classic-ai", "u-orc-tiara-ai", "u-fighter-curly-ai"]:
		var fig := _fig(RT % nm)
		for an: String in ["idle", "walk", "attack", "invoke_coalesce_held", "cast"]:
			var cs := _cuts(fig, an)
			var orders: Array = []
			for c: Dictionary in cs:
				orders.append(FolkAudit.order_of(c))
			for f: Array in FolkAudit.flickers(orders, true):
				flips += f.size()
			n += cs.size()
	ok(flips == 0, "no part flips its order and back within two drawings (%d drawings, %d flickers)" % [n, flips])


func test_still_smooth() -> void:
	var total := 0
	var seen: Array = []
	for nm: String in ["u-wizard-classic-ai", "u-firewizard-bare-ai", "u-orc-tiara-ai"]:
		var fig := _fig(RT % nm)
		var r := FolkSmooth.survey(fig, ["invoke_coalesce_held", "invoke_blast_held", "staff_barrier", "cast"].filter(
			func(a: String) -> bool: return UvFolk.tables(fig, FolkSmooth.held_of(fig)).has(a)))
		for k: String in FolkSmooth.KINDS:
			total += int(r["counts"][k])
			for x: String in r["some"][k]:
				if seen.size() < 4:
					seen.append(x)
	ok(total == 0, "the moved holds and staffs keep the in-betweens smooth (no reversal, drift or other flag; %s)" % [seen])
