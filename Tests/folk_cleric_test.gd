extends Test

# The cleric (docs/folk/cleric.md; Jackson, 2026-12-26: "cleric animation styles, prayer, blessings, curses etc"): the cleric style
# (Assets/rigs/folk.d/60-cleric.json) and its composed signature casts (65-cleric-casts.json), both written by Util/folk_cleric.py.
# Every animation is 8 frames, the leads 2, each cast in from idle and out to it in 2; the three cleric figures (a staff, a two-handed
# hammer, a mace with a holy symbol) draw every new animation as Util/folk.py does, and so does the field cleric bare-handed; the look gate
# holds.

const DIR := "res://Assets/uv/folk/figures/"
const FIGS := ["j-cleric-sun-ai", "j-cleric-battle-ai", "r-cleric-field-ai"]
const STYLE := ["idle", "walk", "ready", "hurt", "triumph", "defeated", "attack", "thrust", "guard", "cast"]
const LEADS := ["walk_in", "walk_out", "ready_in", "ready_out"]
const CASTS := ["cleric_pray", "cleric_bless", "cleric_heal", "cleric_smite", "cleric_curse", "cleric_ward", "cleric_turn"]
const HELD := ["cleric_pray", "cleric_heal"]


static func _fig(name: String) -> Dictionary:
	return UvFigure.json(DIR + name + ".json")


static func _raw(path: String) -> Image:
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	img.convert(Image.FORMAT_RGBA8)
	return img


# The new animations' names: the style's own, its leads, every cast and its variants.
static func _new_names() -> Array:
	var out: Array = STYLE + LEADS
	for c: String in CASTS:
		out.append(c)
		out.append(c + "_charged")
	for c: String in HELD:
		out.append(c + "_held")
	return out


func test_frame_counts() -> void:
	var A := UvFolk.anims("cleric")
	for n: String in STYLE:
		ok(A.has(n) and (A[n]["frames"] as Array).size() == 8, "cleric %s: 8 frames" % n)
	for n: String in ["idle", "walk", "ready"]:
		ok(bool(A[n].get("loop", false)), "cleric %s loops" % n)
	for n: String in LEADS:
		ok(A.has(n) and (A[n]["frames"] as Array).size() == 2, "cleric %s: a 2-frame lead" % n)
	for c: String in CASTS:
		var st := PackedStringArray()
		for f: Dictionary in A[c]["frames"]:
			st.append(String(f.get("stage", "")))
		ok(st.size() == 8 and st[0] == "lift" and st[1] == "gather" and st[6] == "ease" and st[7] == "settle",
				"%s: 8 frames, in from idle in 2 and out in 2 (%s)" % [c, ",".join(st)])
		ok((A[c + "_charged"]["frames"] as Array).size() == 13, "%s_charged: 13 frames (a longer charge, a flash)" % c)
		var own := true
		for f: Dictionary in A[c]["frames"]:
			own = own and bool(f.get("own_hand", false))
		ok(own, "%s poses the near hand itself: a holy symbol stays in it" % c)
	for c: String in HELD:
		ok((A[c + "_held"]["frames"] as Array).size() == 8 and bool(A[c + "_held"].get("loop", false)), "%s_held: an 8-frame loop" % c)
	var other := UvFolk.anims("caster_general")
	ok(not other.has("cleric_pray") and other.has("staff_imbue_self"), "the cleric's casts are the cleric's alone; the shared casts stay")


func test_style_wired() -> void:
	ok(UvFolk.style_for("cleric") == "cleric", "a cleric plays the cleric style (%s)" % UvFolk.style_for("cleric"))
	ok(UvFolk.style_for("wizard") == "caster_general", "a wizard keeps the caster's (%s)" % UvFolk.style_for("wizard"))
	for f: String in FIGS:
		ok(UvFolk.style_of(_fig(f)) == "cleric", "%s moves as a cleric" % f)
	var field := _fig("r-cleric-field-ai")
	ok(FolkGrip.offhand_drawn(field), "the field cleric's holy symbol is drawn beside its mace")
	ok(FolkCompose.tweak_of(FolkCompose.plain_set(UvFolk.weapon_set(field))) == "onehand"
			and FolkCompose.tweak_of(FolkCompose.plain_set(UvFolk.weapon_set(_fig("j-cleric-sun-ai")))) == "staff",
			"the mace casts with the one-handed tweak, the staff with the staff's")
	# the near hand holds the symbol out in a blessing (onehand tweak), before the chest and clear of the head (review-8: raised over
	# the head, the hand and symbol were drawn on the hair), its pose as the frame writes it
	var A := UvFolk.armed(UvFolk.anims("cleric"), UvFolk.weapon_set(field))
	var p := FolkGrip.gripped(field, UvFolk.full("cleric", A["cleric_bless"]["frames"][3]))
	ok(int(p["al"][0]) >= 45 and int(p["al"][0]) <= 80 and int(p["ar"][0]) < 30,
			"the field cleric holds the symbol out and keeps the mace down (al %s, ar %s)" % [p["al"], p["ar"]])


# Every new animation of the three figures as the game draws it (UvFolk.compose's path) against the strip Util/folk.py composed.
func test_figures_match_python() -> void:
	var names := _new_names()
	for f: String in FIGS:
		var fig := _fig(f)
		var want := _raw(DIR + f + ".png")
		var style := UvFolk.style_of(fig)
		var A := UvFolk.armed(UvFolk.anims(style), UvFolk.weapon_set(fig))
		var ctx := UvFolk.prepare(fig)
		var st := UvFolk.stand(style)
		var i := 0
		var diff := 0
		var n := 0
		var seen := 0
		for name: String in A:
			var k := 0
			for p: Dictionary in A[name]["frames"]:
				if name in names:
					var pose := FolkGrip.gripped(fig, FolkBuild.posed(fig, UvFolk.full(style, p), st, name, k))
					var img := UvFolk.frame(fig, ctx, pose, {"a": name, "k": k}, 0)
					for y in 32:
						for x in 32:
							var a := want.get_pixel(i * 32 + x, y)
							var b := img.get_pixel(x, y)
							if (a.a8 != 0 or b.a8 != 0) and a.to_rgba32() != b.to_rgba32():
								diff += 1
					n += 1
				k += 1
				i += 1
			if name in names:
				seen += 1
		ok(seen == names.size() and diff == 0 and i * 32 == want.get_width(),
				"%s: %d new animations (%d frames) drawn as Util/folk.py drew them (%d pixels differ)" % [f, seen, n, diff])


# Bare hands: the field cleric with nothing held, composed by Util/folk.py as the test runs, against UvFolk.compose.
func test_bare_hands_match_python() -> void:
	var fig := _fig("r-cleric-field-ai").duplicate(true)
	fig.erase("weapon")
	fig.erase("offhand")
	var spec := ProjectSettings.globalize_path("user://zz_cleric_bare_%d.json" % OS.get_process_id())
	var png := ProjectSettings.globalize_path("user://zz_cleric_bare_%d.png" % OS.get_process_id())
	var fh := FileAccess.open(spec, FileAccess.WRITE)
	fh.store_string(JSON.stringify(fig))
	fh.close()
	var said := []
	var code := OS.execute("python3", [ProjectSettings.globalize_path("res://Util/folk.py"), "compose", spec, "--out", png], said, true)
	if code != 0:
		ok(code == -1 or code == 127, "folk.py compose ran (%s)" % "".join(said).right(200))
		return
	var want := _raw(png)
	var frames := UvFolk.compose(fig, 0)
	var diff := 0
	for i in frames.size():
		var img: Image = frames[i]
		for y in 32:
			for x in 32:
				var a := want.get_pixel(i * 32 + x, y)
				var b := img.get_pixel(x, y)
				if (a.a8 != 0 or b.a8 != 0) and a.to_rgba32() != b.to_rgba32():
					diff += 1
	var A := UvFolk.armed(UvFolk.anims("cleric"), UvFolk.weapon_set(fig))
	ok(A.has("cleric_bless") and frames.size() * 32 == want.get_width() and diff == 0,
			"the bare-handed field cleric: %d frames drawn as Util/folk.py drew them (%d pixels differ)" % [frames.size(), diff])
	DirAccess.remove_absolute(spec)
	DirAccess.remove_absolute(png)


# The look gate (docs/sprite-qa.md) over the cleric figures: no error above the baseline.
func test_look_gate() -> void:
	var said := []
	var code := OS.execute("python3", [ProjectSettings.globalize_path("res://Util/folk_qa.py"), "check", "--gate", "--only", "cleric"], said, true)
	if code == -1 or code == 127:
		ok(true, "python3 not here: the gate is checked by hand")
		return
	var out := "".join(said)
	var at := out.find("folk_qa check --gate:")
	ok(code == 0, "folk_qa --gate --only cleric passes (%s)" % (out.substr(at).left(160) if at >= 0 else out.right(300)))
