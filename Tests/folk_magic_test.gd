extends Test

# Composed magic animations (docs/folk/magic.md): FolkCompose builds them from a base plus variants (charged, held, curse, buff) and
# weapon tweaks (staff, onehand, offhand), and draws their energy, as Util/folk_compose.py does (numbers from `python3
# Util/folk_compose.py sig`; rerun it and update PY when the rules in Assets/rigs/folk.d/50-magic.json change on purpose).

const FIG := "res://Assets/uv/folk/figures/e-robe-ai.json"
const PY := {"invoke_blast_charged": [441689, 4021846238], "invoke_coalesce": [38937, 1957717940], "staff_attack_charged": [404310, 4335506820], "staff_imbue_self_curse": [159402, 2428486282], "invoke_raise_held": [197208, 2283832844]}
# Effect tags and the dark orb (docs/folk/materials.md "Magic effects", magic.md "The dark orb"): `python3 Util/folk_compose.py fxsig`.
const FX_PY := {
	"sparking_0": 2475685712,
	"sparking_1": 2385373900,
	"embers_0": 2432321180,
	"embers_1": 2362822923,
	"lightning_0": 2480530874,
	"lightning_1": 2367546563,
	"frost_0": 2406193826,
	"frost_1": 2375963478,
	"radiant_0": 2439831608,
	"radiant_1": 2373121073,
	"shadow_0": 2426002196,
	"shadow_1": 2374846336,
	"arcane_0": 2403267684,
	"arcane_1": 2356776591,
	"venom_0": 2415664869,
	"venom_1": 2358223362,
	"orb_held_1": 2332510564,
	"orb_held_2": 2462208856,
	"orb_held_3": 2639021824,
	"invoke_blast_void": 2267460799,
	"invoke_blast_void_charged": 3626139207,
	"invoke_coalesce_void_held": 1750501327,
	"staff_raise_fire": 2383996100,
	"staff_raise_charged_storm": 3949981337,
	"staff_chant_holy": 2354200029,
	"invoke_blast_frost": 2313457528,
	"invoke_raise_nature": 2392520774,
	"staff_imbue_self_curse_arcane": 2428486282}
# The walk rows once HOOKS.md's skirt hook (whole skirt rows, torn hems) is in: the robe's skirt shows every cloth row. Either passes
# until it is merged; then fold these into FX_PY.
const FX_PY_HOOKED := {"sparking_1": 2381869366, "embers_1": 2359318389, "lightning_1": 2364042029, "frost_1": 2372458944,
	"radiant_1": 2369616539, "shadow_1": 2371341802, "arcane_1": 2353272057, "venom_1": 2354718828}
const FX_TAGS := ["sparking", "embers", "lightning", "frost", "radiant", "shadow", "arcane", "venom"]
const FX_CASTS := [["invoke_blast_void", false, ""], ["invoke_blast_void_charged", false, ""], ["invoke_coalesce_void_held", false, ""],
	["staff_raise", true, "fire"], ["staff_raise_charged", true, "storm"], ["staff_chant", true, "holy"], ["invoke_blast", false, "frost"],
	["invoke_raise", true, "nature"], ["staff_imbue_self_curse", true, "arcane"]]
const ARMED := {"invoke_blast_charged": true, "invoke_coalesce": false, "staff_attack_charged": true, "staff_imbue_self_curse": true,
	"invoke_raise_held": true}
const CASTS := ["invoke_raise", "invoke_blast", "invoke_coalesce", "staff_raise", "staff_imbue_self", "staff_imbue_other", "staff_attack",
	"staff_barrier"]


static func _anims(style := "steady") -> Dictionary:
	return FolkCompose.composed(style, UvFolk.anims(style))  # what UvFolk.anims returns once its hook is in


static func _stages(a: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	for f: Dictionary in a["frames"]:
		out.append(String(f.get("stage", "")))
	return out


static func _sig_anim(a: Dictionary) -> int:
	var t := 0.0
	var i := 0
	for f: Dictionary in a["frames"]:
		var v := 0.0
		var j := 0
		for k: String in FolkCompose.LIMBS:
			var p: Array = f.get(k, [0, 0])
			v += (j * 2 + 1) * float(p[0]) + (j * 2 + 2) * float(p[1])
			j += 1
		v += 17 * float(f.get("lean", 0)) + 19 * float(f.get("w", 0))
		for e: Dictionary in FolkCompose._energies(f.get("energy")):
			v += 23 * int(e.get("size", 1)) + 29 * int(e.get("dx", 0)) + 31 * int(e.get("dy", 0)) + 37 * String(e.get("at", "")).length() \
					+ 41 * String(e.get("kind", "")).length()
		t += (i + 1) * v
		i += 1
	return floori(t * 2 + 0.5)


static func _sig_pixels(img: Image) -> int:
	var t := 0
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a8 != 0:
				t += (x + 1) * (y + 3) * (c.r8 + 3 * c.g8 + 7 * c.b8 + 11 * c.a8)
	return t


static func _fig(armed: bool) -> Dictionary:
	var f := UvFigure.json(FIG).duplicate(true)
	if not armed:
		f.erase("weapon")
	return f


static func _rendered(fig: Dictionary, name: String, armed: bool) -> Array[Image]:
	var style := UvFolk.style_of(fig)
	var A := _anims(style)
	if armed:
		A = FolkCompose.tweaked(A, FolkCompose.plain_set(UvFolk.weapon_set(fig)))
	var ctx := UvFolk.prepare(fig)
	var st := UvFolk.stand(style)
	var O := Vector2i(int(UvFolk.R()["origin"][0]), int(UvFolk.R()["origin"][1]))
	var out: Array[Image] = []
	var k := 0
	for p: Dictionary in A[name]["frames"]:
		var pose := FolkBuild.posed(fig, UvFolk.full(style, p), st, name, k)
		var bare := pose.duplicate()
		bare.erase("energy")  # drawn here, whether UvFolk.frame's hook is in or not
		var img := UvFolk.frame(fig, ctx, bare, {"a": name, "k": k})
		var fr: Dictionary = UvFolk.skin(FolkBuild.body_of(fig), pose)[1]
		FolkCompose.energy(img, fig, ctx, fr, O, pose)
		out.append(img)
		k += 1
	return out


func test_casts_are_composed() -> void:
	ok(FolkCompose.has_rules(), "the rig has compose rules (folk.d/50-magic.json)")
	var A := _anims()
	for n: String in CASTS:
		ok(A.has(n) and (A[n]["frames"] as Array).size() == 8, "%s: 8 frames" % n)
		ok(_stages(A[n]).slice(0, 4) == PackedStringArray(["lift", "gather", "charge", "peak"]) and _stages(A[n])[7] == "settle",
				"%s: in from idle in 2 frames, charge, peak ... settle (%s)" % [n, _stages(A[n])])
	ok(A.has("staff_chant") and A["staff_chant"]["loop"] and (A["staff_chant"]["frames"] as Array).size() == 8, "the chant: an 8-frame loop")
	ok(A.has("idle") and A.keys().find("idle") < A.keys().find("invoke_raise"), "the style's own animations come first")


func test_charged_extends_and_interjects() -> void:
	var A := _anims()
	for n: String in ["invoke_raise", "invoke_blast", "invoke_coalesce", "staff_attack", "staff_barrier", "staff_raise"]:
		var c: Dictionary = A[n + "_charged"]
		var s := _stages(c)
		ok(s.size() == 13 and s.count("charge") == 5, "%s_charged: the charge 4 frames longer, a flash put in (%s)" % [n, s])
		ok(s.find("flash") == s.find("release") - 1, "%s_charged: the flash just before the release" % n)
		var e0: Variant = (A[n]["frames"] as Array)[_stages(A[n]).find("release")].get("energy")
		var e1: Variant = (c["frames"] as Array)[s.find("release")].get("energy")
		var z0 := int((FolkCompose._energies(e0)[0] as Dictionary)["size"])
		var z1 := int((FolkCompose._energies(e1)[0] as Dictionary)["size"])
		ok(z1 == z0 + 1, "%s_charged: a stronger release (%d -> %d)" % [n, z0, z1])
	var held: Dictionary = A["invoke_blast_held"]
	ok(held["loop"] and (held["frames"] as Array).size() == 8 and _stages(held).count("charge") == 8, "held: an 8-frame loop of the charge")


func test_curse_and_buff() -> void:
	var A := _anims()
	for n: String in ["staff_imbue_self", "staff_imbue_other"]:
		for v: String in ["curse", "buff"]:
			var a: Dictionary = A["%s_%s" % [n, v]]
			var tints := {}
			for f: Dictionary in a["frames"]:
				for e: Dictionary in FolkCompose._energies(f.get("energy")):
					tints[String(e.get("tint", ""))] = true
			ok(tints.keys() == [v], "%s_%s: every energy takes the %s tint (%s)" % [n, v, v, tints.keys()])
		var cc := FolkCompose.make("steady", n, ["curse", "charged"])
		ok((cc["frames"] as Array).size() == 13 and String(cc["frames"][4]["energy"].get("tint", "")) == "curse",
				"%s: curse and charged compose at run time" % n)
	var c: Dictionary = A["staff_imbue_self_curse"]
	var b: Dictionary = A["staff_imbue_self"]
	ok(float(c["frames"][4]["lean"]) == float(b["frames"][4]["lean"]) + 1.0, "a curse hunches forward")


func test_weapon_tweaks() -> void:
	var A := _anims()
	ok(FolkCompose.tweak_of("staff") == "staff" and FolkCompose.tweak_of("standard") == "onehand", "weapon sets pick their tweak")
	var S := FolkCompose.tweaked(A, "staff")
	var f0: Dictionary = A["invoke_blast"]["frames"][4]
	var f1: Dictionary = S["invoke_blast"]["frames"][4]
	ok(f1["ar"] == [22.0, 8.0] and float(f1["w"]) == 92.0, "with a staff its hand stays at its side (%s)" % [f1["ar"]])
	ok(float(f1["al"][0]) == float(f0["ar"][0]) - 24.0, "and the near hand casts, lower (%s from %s)" % [f1["al"], f0["ar"]])
	ok(String(f1["energy"]["at"]) == "hand_l", "the energy moves to the casting hand")
	ok(S["staff_attack"] == A["staff_attack"], "a staff animation is not tweaked")
	ok(S["idle"] == A["idle"], "nor a style's own")
	var O := FolkCompose.tweaked(A, "offhand")
	ok(O["invoke_blast"]["frames"][4]["ar"] == f0["ar"] and O["invoke_blast"]["frames"][4]["al"] == [-16.0, -16.0],
			"something in the near hand: the far hand casts as written, the near one stays low")
	var C: Dictionary = S["invoke_coalesce"]["frames"][2]
	ok(String(C["energy"]["at"]) == "hand_l" and int(C["energy"]["size"]) == 1, "a frame's own tw: one hand gathers beside the staff")
	ok((S["invoke_blast_charged"]["frames"] as Array).size() == 13, "a charged variant takes the tweak too")


func test_matches_python() -> void:
	for n: String in PY:
		var fig := _fig(ARMED[n])
		var A := _anims()
		if ARMED[n]:
			A = FolkCompose.tweaked(A, FolkCompose.plain_set(UvFolk.weapon_set(fig)))
		ok(_sig_anim(A[n]) == int(PY[n][0]), "%s: frames as Python composes them (%d, py %d)" % [n, _sig_anim(A[n]), PY[n][0]])
		var t := 0
		for img: Image in _rendered(fig, n, ARMED[n]):
			t += _sig_pixels(img)
		ok(t == int(PY[n][1]), "%s: pixels and energy as Python draws them (%d, py %d)" % [n, t, PY[n][1]])


func test_energy_draws_and_lights() -> void:
	var fig := _fig(false)
	var A := _anims()
	var pose := UvFolk.full("steady", A["invoke_blast"]["frames"][4])
	var ctx := UvFolk.prepare(fig)
	var bare := pose.duplicate()
	bare.erase("energy")
	var img := UvFolk.frame(fig, ctx, bare)
	var before := img.duplicate() as Image
	var fr: Dictionary = UvFolk.skin(FolkBuild.body_of(fig), pose)[1]
	var O := Vector2i(int(UvFolk.R()["origin"][0]), int(UvFolk.R()["origin"][1]))
	FolkCompose.energy(img, fig, ctx, fr, O, pose)
	var hand := O + Vector2i(int(fr["hand_r"][0]), int(fr["hand_r"][1]))
	var core := Color.html(String(FolkCompose.rules()["elements"]["arcane"][0]))
	ok(img.get_pixel(hand.x + 5, hand.y).to_html(false) == core.to_html(false), "the burst's core sits 5 px past the hand")
	var lit := 0
	for y in img.get_height():
		for x in img.get_width():
			var a := before.get_pixel(x, y)
			var b := img.get_pixel(x, y)
			if a.a8 != 0 and b != a and b.r8 + b.g8 + b.b8 > a.r8 + a.g8 + a.b8:
				lit += 1
	ok(lit > 4, "the body beside it catches the light (%d pixels)" % lit)
	var fire := _fig(false)
	fire["element"] = "fire"
	var img2 := UvFolk.frame(fire, UvFolk.prepare(fire), bare)
	FolkCompose.energy(img2, fire, ctx, fr, O, pose)
	ok(img2.get_pixel(hand.x + 5, hand.y).to_html(false) == Color.html(String(FolkCompose.rules()["elements"]["fire"][0])).to_html(false),
			"a figure's element colours it")


func test_every_energy_has_its_stamp() -> void:
	var S: Dictionary = FolkCompose.rules()["stamps"]
	var missing: Array = []
	for t: String in ["", "staff", "standard", "offhand"]:
		var A := FolkCompose.tweaked(_anims(), t)
		for n: String in A:
			for f: Dictionary in A[n]["frames"]:
				for e: Dictionary in FolkCompose._energies(f.get("energy")):
					var b := "%s%d" % [e["kind"], int(e["size"])]
					if not S.has(b) and not S.has(b + "_0"):
						missing.append("%s %s %s" % [t, n, b])
	ok(missing.is_empty(), "every energy, charged and tweaked too, has a stamp of its own size (%s)" % [missing])


# n frames of an animation (round its frames), armed, each with its sub-frame and energy drawn; held: an energy on every frame.
static func _looped(fig: Dictionary, name: String, n: int, held: Variant = null) -> Array[Image]:
	var style := UvFolk.style_of(fig)
	var A := FolkCompose.tweaked(_anims(style), FolkCompose.plain_set(UvFolk.weapon_set(fig)))
	var ctx := UvFolk.prepare(fig)
	var st := UvFolk.stand(style)
	var O := Vector2i(int(UvFolk.R()["origin"][0]), int(UvFolk.R()["origin"][1]))
	var fs: Array = A[name]["frames"]
	if n == 0:
		n = fs.size()
	var out: Array[Image] = []
	for k in n:
		var p: Dictionary = (fs[k % fs.size()] as Dictionary).duplicate()
		if held != null:
			p["energy"] = (held as Dictionary).duplicate()
		var pose := FolkBuild.posed(fig, UvFolk.full(style, p), st, name, k)
		var bare := pose.duplicate()
		bare.erase("energy")
		var sub := {"a": name, "k": k}
		var img := UvFolk.frame(fig, ctx, bare, sub)
		var fr: Dictionary = UvFolk.skin(FolkBuild.body_of(fig), pose)[1]
		FolkCompose.energy(img, fig, ctx, fr, O, pose, sub)
		out.append(img)
	return out


# [[key, fig, anim, frames, held energy]] as Util/folk_compose.py fx_figs().
static func _fx_figs() -> Array:
	var base := UvFigure.json(FIG).duplicate(true)
	var out: Array = []
	for t: String in FX_TAGS:
		var a := base.duplicate(true)
		a["material_tags"] = {"weapon_head": [t], "hands": [t]}
		out.append(["%s_0" % t, a, "idle", 8, null])
		var b := base.duplicate(true)
		b["material_tags"] = {"boots": [t + "=#40e0a0"], "eyes": [t]}
		out.append(["%s_1" % t, b, "walk", 8, null])
	var bare := base.duplicate(true)
	bare.erase("weapon")
	for z in [1, 2, 3]:
		out.append(["orb_held_%d" % z, bare, "idle", 8, {"kind": "dark_orb", "size": z, "at": "hand_r", "dx": 2, "dy": -2, "tint": "void"}])
	for c: Array in FX_CASTS:
		var f := (base if c[1] else bare).duplicate(true)
		if c[2] != "":
			f["element"] = c[2]
		out.append([String(c[0]) + ("_" + String(c[2]) if c[2] != "" else ""), f, c[0], 0, null])
	return out


func test_effects_match_python() -> void:
	for row: Array in _fx_figs():
		var t := 0
		for img: Image in _looped(row[1], row[2], row[3], row[4]):
			t += _sig_pixels(img)
		ok(t == int(FX_PY[row[0]]) or t == int(FX_PY_HOOKED.get(row[0], -1)), "%s: effect pixels as Python draws them (%d, py %d)" % [row[0], t, FX_PY[row[0]]])


func test_dark_orb_pulses() -> void:
	var bare := _fig(false)
	var held := {"kind": "dark_orb", "size": 1, "at": "hand_r", "dx": 2, "dy": -2, "tint": "void"}
	var frs := _looped(bare, "idle", 8, held)
	var plain := _looped(bare, "idle", 8)
	var core := Color.html(String(FolkCompose.rules()["elements"]["void"][0])).to_rgba32()
	var beat := Color.html(String(FolkCompose.rules()["elements"]["void"][1])).to_rgba32()
	var cores: Array = []
	var beats: Array = []
	var darker: Array = []
	for k in 8:
		var nc := 0
		var nb := 0
		var nd := 0
		var a: Image = frs[k]
		var b: Image = plain[k]
		for y in a.get_height():
			for x in a.get_width():
				var c := a.get_pixel(x, y)
				nc += int(c.to_rgba32() == core)
				nb += int(c.to_rgba32() == beat)
				var o := b.get_pixel(x, y)
				if o.a8 != 0 and c.a8 != 0 and c != o and c.r8 + c.g8 + c.b8 < o.r8 + o.g8 + o.b8 and c.to_rgba32() != core:
					nd += 1
		cores.append(nc)
		beats.append(nb)
		darker.append(nd)
	ok(cores[0] < cores[2] and cores[2] < cores[3] + 1 and cores[3] > cores[6], "it grows and shrinks over the loop (core pixels %s)" % [cores])
	ok(beats[3] == 1 and beats.count(0) == 7, "a bright rim pixel on the beat only (%s)" % [beats])
	ok(darker[3] > darker[0] and darker[3] > 0, "a pulse of darkness on what's beside it, strongest on the beat (%s)" % [darker])
	var A := _anims()
	for n: String in ["invoke_raise", "invoke_blast", "invoke_coalesce"]:
		var v: Dictionary = A[n + "_void"]
		var kinds := {}
		for f: Dictionary in v["frames"]:
			for e: Dictionary in FolkCompose._energies(f.get("energy")):
				kinds["%s/%s" % [e["kind"], e["tint"]]] = true
		ok(kinds.keys() == ["dark_orb/void"], "%s_void: every energy a dark orb (%s)" % [n, kinds.keys()])
		ok(A.has(n + "_void_charged") and A.has(n + "_void_held"), "%s_void: charged and held too" % n)


func test_casts_lay_their_tags() -> void:
	var F: Dictionary = FolkCompose.rules()["fx"]
	for el: String in FolkCompose.rules()["elements"]:
		if not el.begins_with("_"):
			ok((F["elements"] as Dictionary).has(el), "element %s maps to effect tags" % el)
	var fig := _fig(false)
	fig["element"] = "fire"
	var pose: Dictionary = _anims()["invoke_blast"]["frames"][2]
	ok(FolkCompose.fx_jobs(fig, pose, FolkCompose._energies(pose["energy"])) == [["embers", "", "hand_r", 201]], "a fire charge: embers on the casting hand")
	var rel: Dictionary = _anims()["invoke_blast"]["frames"][4]
	ok(FolkCompose.fx_jobs(fig, rel, FolkCompose._energies(rel["energy"])).is_empty(), "not at the release")
	fig["element"] = "storm"
	var peak: Dictionary = _anims()["invoke_blast"]["frames"][3]
	ok(FolkCompose.fx_jobs(fig, peak, FolkCompose._energies(peak["energy"])).size() == 2, "a storm's peak: lightning and sparks")
	var own := {"stage": "lift", "fx": [{"at": "hand_l", "tags": ["venom=#ff00ff"]}]}
	ok(FolkCompose.fx_jobs(fig, own, []) == [["venom", "#ff00ff", "hand_l", 300]], "a pose's own fx, with a colour")
	var S := FolkCompose.tweaked(_anims(), "staff")
	ok(int(S["invoke_blast_charged"]["frames"][12]["beat"]) == 12, "composed frames carry their beat")


func test_coalesce_tags_the_spot_between_the_hands() -> void:
	var fig := _fig(false)
	fig["element"] = "fire"
	var A := _anims()
	var pose: Dictionary = A["invoke_coalesce"]["frames"][2]
	ok(FolkCompose.fx_jobs(fig, pose, FolkCompose._energies(pose["energy"])) == [["embers", "", "between", 203]],
			"the coalesce's charge: embers on the energy between the hands")
	var with := _rendered(fig, "invoke_coalesce", false)
	var F: Dictionary = FolkCompose.rules()["fx"]
	var keep: Array = F["at"]
	F["at"] = ["hand_l", "hand_r", "tip"]
	var without := _rendered(fig, "invoke_coalesce", false)
	F["at"] = keep
	var changed := 0
	for k in [1, 2, 3]:
		for y in 32:
			for x in 32:
				if with[k].get_pixel(x, y) != without[k].get_pixel(x, y):
					changed += 1
	ok(changed > 0, "the spot between the hands shows its element's effect (%d pixels)" % changed)


func test_only_casters_get_the_casts() -> void:
	var A := _anims()
	var n_all := 0
	var n_cast := 0
	for n: String in A:
		n_all += (A[n]["frames"] as Array).size()
		if (A[n] as Dictionary).get("composed", false):
			n_cast += (A[n]["frames"] as Array).size()
	var sword := {"weapon": "res://Assets/parts-sample/duelist-sword-nne-ai.png"}
	var wset := FolkCompose.plain_set(UvFolk.weapon_set(sword))
	ok(not FolkCompose.casts(sword, wset) and FolkCompose.casting_set(sword, wset) == wset + "/plain", "a swordsman doesn't cast: its set is marked")
	var plain := FolkCompose.tweaked(A, FolkCompose.casting_set(sword, wset))
	var n_plain := 0
	for n: String in plain:
		n_plain += (plain[n]["frames"] as Array).size()
		ok(not (plain[n] as Dictionary).get("composed", false), "%s: no composed cast in the plain set" % n)
	ok(n_plain == n_all - n_cast and n_plain > 0, "the plain set keeps the style's own (%d of %d frames)" % [n_plain, n_all])
	ok(FolkCompose.plain_set(wset + "/plain") == wset, "the mark comes off for the weapon's own animations")
	var staff := _fig(true)
	ok(FolkCompose.casts(staff, UvFolk.weapon_set(staff)), "a staff casts")
	for f: Dictionary in [{"tags": ["cleric"]}, {"tags": ["warlock"]}, {"element": "fire"}, {"casts": true}]:
		ok(FolkCompose.casts(f, "") and FolkCompose.casting_set(f, "") == "", "%s casts" % [f])
	ok(not FolkCompose.casts({"casts": false, "tags": ["mage"]}, "staff"), "its own casts key has the last word")
	for path: String in ["g-wizard-gray-ai", "h-wizard-fire-ai", "j-cleric-sun-ai", "j-cleric-battle-ai", "k-warlock-violet-ai", "k-warlock-horned-ai"]:
		var fig := UvFigure.json("res://Assets/uv/folk/figures/%s.json" % path)
		ok(FolkCompose.casts(fig, UvFolk.weapon_set(fig)), "%s casts" % path)
