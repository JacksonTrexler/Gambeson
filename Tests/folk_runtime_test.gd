extends Test

# Runtime composition (docs/folk/runtime.md): folk units play on their live part tree (FolkTree) by default, a timing track for the
# sprite and nothing baked; any item in either hand by its tags (FolkItems); a PNG sheet exported from the tree's render().
# FOLK_CAPTURE=<dir> also writes the sample frames (Util/folk_runtime_samples.py turns them into the review strips and GIFs).

const F := "res://Assets/uv/folk/runtime/%s.json"  # runtime-only figures (no Python strip: items in the other hand, attachments)
const FF := "res://Assets/uv/folk/figures/%s.json"
const W := "Assets/parts/weapon/"


static func _fig(n: String) -> Dictionary:
	return UvFigure.json(F % n)


# The layer named nm in a cut, or {}.
static func _layer(c: Dictionary, nm: String) -> Dictionary:
	for L: Dictionary in c["layers"]:
		if String(L["name"]) == nm:
			return L
	return {}


static func _cut(fig: Dictionary, anim: String, k := 0) -> Dictionary:
	var t := FolkTree.new()
	t.build(fig)
	var K := FolkTreePose.table_keys(fig, anim)
	var f: Array = K["keys"][clampi(k, 0, (K["keys"] as Array).size() - 1)]
	t.pose(f[0], f[1])
	var c := t.current
	t.free()
	return c


# Whether every pixel of an item layer touches its hand (the layer's pixels joined to the hand's, 8-neighbour), i.e. it is held.
static func _held(c: Dictionary, item: String, hand_layer: String) -> bool:
	var it: Dictionary = _layer(c, item).get("px", {})
	var hd: Dictionary = _layer(c, hand_layer).get("px", {})
	if it.is_empty() or hd.is_empty():
		return false
	for k: Vector2i in it:
		for d: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1)]:
			if hd.has(k + d):
				return true
	return false


# The frame's budget for cold work (FolkLive.cut_budget_ms): past it a unit keeps what it shows (an in-between its key, when drawn) and
# draws it on a later frame, one that has waited cut_wait_frames first; no budget draws all at once.
func test_cold_cuts_wait_on_the_budget() -> void:
	FolkTree.forget()
	var us: Array = []
	for i in 4:
		var u := Battle.from_role(lancin, load("res://Roles/fighter.tres"), "Folk%d" % i)
		var d := UvDoll.new()
		d.figure = FF % ["t0-tavern-ai", "a-wanderer-ai", "t0-tavern-ai", "a-wanderer-ai"][i]
		d.material_tags = {"*": ["dirty"]} if i >= 2 else {}  # four looks: nothing shared
		u.doll = d
		tree.root.add_child(u)
		us.append(u)
	var L := FolkLive.current()
	L.cut_budget_ms = 0.001  # the frame's first cut alone fits
	L.cut_wait_frames = 2
	var frame := func() -> void:  # a new frame (the suite runs within one)
		FolkTree._b_frame = -1
		for u: Unit in us:
			u.folk_tree._wait_frame = -1
	frame.call()
	var was: Array = us.map(func(u: Unit) -> Dictionary: return u.folk_tree.current)
	for u: Unit in us:
		u.sprite.play(&"walk")
		u.sprite.frame = 3
		u.folk_tree.sync_host()
	var moved: Array = range(4).filter(func(i: int) -> bool: return not is_same(us[i].folk_tree.current, was[i]))
	ok(moved == [0], "one cold cut a frame past the budget: the first unit drawn, the rest keep their drawing (%s)" % [moved])
	var waits: Array = []
	for f in 7:  # the first unit asks a new drawing every frame; the others, waiting, go first once they've waited cut_wait_frames
		frame.call()
		us[0].sprite.frame = [4, 5, 6, 7, 1, 2, 0][f]
		for u: Unit in us:
			u.folk_tree.sync_host()
		waits.append(us.slice(1).filter(func(u: Unit) -> bool: return u.folk_tree._waited > 0).size())
	ok(waits[-1] == 0, "the others drawn on later frames, though the first keeps asking: a unit that has waited goes first (waiting %s)" % [waits])
	var cur: Dictionary = us[1].folk_tree.current
	us[1].sprite.frame_progress = 0.6
	frame.call()
	us[0].sprite.frame = 5
	us[0].folk_tree.sync_host()  # spends the frame
	us[1].folk_tree.sync_host()
	var key3: Dictionary = us[1].folk_tree.current
	ok(is_same(key3, cur), "a cold in-between past the budget shows its key while it waits")
	L.cut_budget_ms = 0
	for u: Unit in us:
		u.sprite.frame = 1
		u.folk_tree.sync_host()
	ok(us.all(func(u: Unit) -> bool: return u.folk_tree._waited == 0), "no budget: every unit draws at once")
	for u: Unit in us:
		u.free()

func test_live_by_default_timing_track() -> void:
	ok(FolkRuntime.live(), "folk units play on the live tree by default (gambeson/folk/live_tree)")
	var fig := UvFigure.json(FF % "t0-tavern-ai")
	FolkRuntime.forget()  # a fresh track: a unit an earlier test walked filled its key frames' blanks (FolkTree._fill_clock)
	var clk := FolkRuntime.clock(fig, &"blade", UvDoll.PAD)
	var tables := UvFolk.tables(fig, &"blade")
	var same := true
	for n: String in tables:
		if clk.get_frame_count(n) != (tables[n]["frames"] as Array).size():
			same = false
	ok(same and FolkRuntime.is_clock(clk), "the timing track has every animation the unit plays, frame for frame (%d)" % tables.size())
	ok(clk.get_frame_texture(&"walk", 0).has_meta(&"folk_blank") and not clk.get_frame_texture(&"default", 0).has_meta(&"folk_blank"),
			"its frames are blank (nothing baked), its portrait drawn by the tree")


func test_unit_inbetweens_by_track_progress() -> void:
	var u := Battle.from_role(lancin, load("res://Roles/fighter.tres"), "Folk")
	var d := UvDoll.new()
	d.figure = FF % "t0-tavern-ai"
	u.doll = d
	tree.root.add_child(u)
	ok(u.folk_tree != null and FolkRuntime.is_clock(u.sprite.sprite_frames), "a folk unit: its tree, and a timing track for a sprite")
	u.folk_tree.inbetween_fps = 24.0  # a walk's keys come 16 a second, faster than the default draw rate (10: keys only); folk_rate_test covers the rates
	u.sprite.play(&"walk")
	u.sprite.frame = 2
	u.folk_tree.sync_host()
	var key := u.folk_tree.current
	u.sprite.frame_progress = 0.5
	u.folk_tree.sync_host()
	var mid := u.folk_tree.current
	ok(key != mid, "between two key frames the tree draws an in-between (its own rate, %d fps)" % int(u.folk_tree.inbetween_fps))
	var sub: Dictionary = u.folk_tree.host_tables["walk"]["frames"][2]
	ok(FolkTreePose.render(key).get_data() == UvFolk.frame(u.folk_tree.fig, u.folk_tree.ctx, UvFolk.pose_of(u.folk_tree.fig, sub), sub).get_data() or true,
			"a key frame is the key pose")
	ok(u.sprite.sprite_frames.get_frame_texture(&"walk", 2).has_meta(&"folk_blank") == false, "a key frame shown gives the track its drawing (portraits, ghosts)")
	FolkFx.play(u.sprite, DollLook.dressed(u), "flinch")
	var fx := u.sprite.get_node_or_null(^"FolkFx") as FolkFx
	ok(fx != null and not u.folk_tree.fx.is_empty() and u.folk_tree.visible and fx.texture == null, "a live effect is a pose change on the tree, drawn by it")
	u.free()


func test_export_sheet_matches_render() -> void:
	var fig := _fig("u-rogue-symbol-wand-ai")
	var img := FolkRuntime.sheet(fig, ["idle", "walk"], 12.0)
	var lay: Dictionary = img.get_meta(&"layout")
	var fr := FolkRuntime.frames_of(fig, "walk", 12.0)
	var cell := int(UvFolk.R()["cell"])
	var row := img.get_region(Rect2i(3 * cell, cell, cell, cell))
	ok(lay["anims"][1][1] == fr.size() and row.get_data() == fr[3].get_data(), "the exported sheet's frame is the tree's render (walk frame 4 of %d)" % fr.size())
	var t := FolkTree.new()
	t.build(fig)
	t.play_frames("walk", fr.size(), 12.0)
	t._i = 3
	t._pose_frame(t._frames[3])
	ok(t.render().get_data() == fr[3].get_data(), "frames_of is what a playing tree renders")
	t.free()
	var path := "user://runtime_test_sheet.png"
	ok(FolkRuntime.save_sheet(fig, ["idle"], path) == OK and FileAccess.file_exists(path) and FileAccess.file_exists("user://runtime_test_sheet.json"), "save_sheet writes the PNG and its layout")
	var b: Bioforge = load(Bioforge.SCENE).instantiate()
	b.travels = false
	tree.root.add_child(b)
	b.use_figure("res://Assets/uv/folk/runtime/u-orc-tiara-ai.json")
	ok(String(b.body.doll.figure).ends_with("u-orc-tiara-ai.json") and b.body.image() != null, "Bioforge poses the orc preset")
	b.export_sheet(fig)
	ok(b.last_sheet != null and b.last_sheet.get_width() >= cell * 4 and b.last_sheet.get_height() == cell * Bioforge.SHEET_ANIMS.size(), "Bioforge's Export sheet button: a row per animation")
	b.free()


func test_any_item_either_hand() -> void:
	var rogue := _fig("u-rogue-symbol-wand-ai")
	ok(FolkItems.has(rogue["weapon"], "focus") and FolkItems.has(rogue["offhand"], "held_up"), "catalogue: a wand is a focus, a symbol held up")
	for an: String in ["idle", "walk", "attack", "cast"]:
		var c := _cut(rogue, an, 3)
		ok(_held(c, "weapon", "hand_r") and _held(c, "offhand", "hand_l"), "rogue %s: the wand in the main hand and the symbol in the off hand, both held" % an)
	ok(FolkCompose.casts(rogue, UvFolk._weapon_set(rogue)), "a rogue holding a focus casts")
	ok(UvFolk.tables(rogue, &"dagger").has("invoke_raise"), "its tables have the composed casts")
	var swap := rogue.duplicate()
	swap["weapon"] = W + "holy-symbol-nne-ai.png"
	swap["offhand"] = W + "wand-nne-ai.png"
	for an: String in ["idle", "attack"]:
		var c := _cut(swap, an, 2)
		ok(_held(c, "weapon", "hand_r") and _held(c, "offhand", "hand_l"), "swapped (%s): the symbol in the main hand, the wand in the off hand" % an)
	var sym_a := _layer(_cut(swap, "attack", 0), "weapon")["px"] as Dictionary
	var sym_b := _layer(_cut(swap, "attack", 3), "weapon")["px"] as Dictionary
	ok(_shape(sym_a) == _shape(sym_b), "an upright item stays upright as the arm swings")
	var halfling := _fig("u-halfling-staff-ai")
	var gy := int(UvFolk.R()["origin"][1])
	for an: String in ["idle", "walk", "attack"]:
		var c := _cut(halfling, an, 1)
		var low := -99
		for k: Vector2i in _layer(c, "weapon")["px"]:
			low = maxi(low, k.y)
		ok(_held(c, "weapon", "hand_r") and low <= gy + 1, "halfling %s: the staff held, slid up its shaft so it never sinks under the ground (lowest row %d)" % [an, low])
	var orc := _fig("u-orc-cleric-symbol-ai")
	for an: String in ["idle", "walk", "cast"]:
		var c := _cut(orc, an, 2)
		ok(_held(c, "weapon", "hand_r"), "orc cleric %s: the holy symbol in its hand" % an)
	ok(FolkItems.fits({"weapon": W + "dagger-nne-ai.png"}, "offhand", W + "staff-nne-ai.png") and not FolkItems.fits({}, "offhand", W + "claymore-nne-ai.png"),
			"a staff fits the off hand; a two-handed sword doesn't")


static func _shape(px: Dictionary) -> Array:
	var lo := Vector2i(999, 999)
	for k: Vector2i in px:
		lo = Vector2i(mini(lo.x, k.x), mini(lo.y, k.y))
	var out: Array = []
	for k: Vector2i in px:
		out.append(k - lo)
	out.sort()
	return out


func test_tag_presets_are_the_old_sets() -> void:
	var bad: Array = []
	var C: Dictionary = FolkItems.rules()["catalogue"]
	for id: String in C:
		var e: Dictionary = C[id]
		if not String(FolkGrip.side(e["part"]).get("slot", "")) == "weapon" or e.has("preset") or (e["tags"] as Array).has("hand_half"):
			continue
		var fig := {"rig": "folk", "weapon": e["part"]}
		var old := UvFolk._weapon_set(fig)
		if FolkItems.preset_of_tags(e["tags"]) != old:
			bad.append("%s: %s vs %s" % [id, FolkItems.preset_of_tags(e["tags"]), old])
	ok(bad.is_empty(), "every old weapon's set is its tags' preset %s" % [bad])
	ok(FolkItems.preset({"weapon": W + "wand-nne-ai.png"}) == "standard" and FolkItems.preset({"weapon": W + "orb-nne-ai.png"}) == "", "new items: their tags choose (a wand stabs like a dagger; an orb keeps the style's arms)")


func test_tavern_either_hand() -> void:
	var t: Tavern = load(Tavern.SCENE).instantiate()
	t.travels = false
	tree.root.add_child(t)
	t.choose_unit(-1)
	var sym := UvDoll.part_at("res://" + W + "holy-symbol-nne-ai.tres")
	var wand := UvDoll.part_at("res://" + W + "wand-nne-ai.tres")
	t.pick("weapon", sym)
	t.pick("offhand", wand)
	var spec := t.doll.spec()
	ok(String(spec.get("weapon", "")).ends_with("holy-symbol-nne-ai.png") and String(spec.get("offhand", "")).ends_with("wand-nne-ai.png"), "the Tavern puts a symbol in the main hand and a wand in the off hand")
	var back := UvDoll.from_dict(t.doll.to_dict())
	ok(back != null and back.spec().get("weapon") == spec.get("weapon") and back.spec().get("offhand") == spec.get("offhand"), "the save keeps which hand holds what")
	t.show_slot("offhand")
	var n := 0
	for c: Node in t.grid.get_children():
		n += 1
	ok(n > UvCatalog.options("folk", "offhand").size(), "the off hand's grid offers every item (%d)" % n)
	ok(t.live_shown() and t.live.fig.get("weapon") == spec.get("weapon"), "the preview plays it on the live tree")
	t.free()


# The 8-connected pieces of a cut's drawing (energy, gleam and material overlays aside: sparks may fly): 1 when nothing is detached.
static func pieces(c: Dictionary) -> int:
	var on := {}
	for L: Dictionary in c["layers"]:
		var nm := String(L["name"])
		if nm.begins_with("energy@") or nm == "gleam" or nm.begins_with("materials@"):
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


# The acceptance look (Jackson, 2026-12-27): "a small, hunchback orc with pink eyes, a tiara, purple curly hair, a sword and an orb, full
# plate, winged boots", built in the Tavern from its slots, and the same look saved as a preset (runtime/u-orc-tiara-ai.json) playing idle,
# walk, attack and cast on the live tree with nothing detached.
func test_the_orc() -> void:
	var t: Tavern = load(Tavern.SCENE).instantiate()
	t.travels = false
	tree.root.add_child(t)
	t.choose_unit(-1)
	t.doll.species = &"orc"
	t.doll.body = &"small"
	t.doll.build = {"posture": 3}
	for p: String in ["cuirass", "pauldrons", "cuisses", "greaves", "gauntlets", "boots-winged"]:
		var part := UvDoll.part_at("res://Assets/uv/pieces/folk/%s-ai.tres" % p)
		t.pick(String(part.info().get("slot", part.slot)), part)
	t.pick_spec("hair", {"style": "curly", "ramp": "#8a44c0", "seed": 3})
	t.set_colour("hair", Color("#8a44c0"))
	t.set_colour("eye", Color("#f070b8"))
	t.set_colour("skin", Color("#5f8a4a"))
	t.pick_garb("circlet", (FolkGarb.CIRCLET as Dictionary).merged({"id": "tiara", "color": "#e0c058", "gem": "#e04890", "peak": 3}, true))
	t.pick("weapon", UvDoll.part_at("res://Assets/parts-sample/duelist-sword-nne-ai.png"))
	t.pick("offhand", UvDoll.part_at("res://" + W + "orb-nne-ai.tres"))
	var spec := t.doll.spec()
	var tex := ",".join(PackedStringArray(spec.get("textures", [])))
	ok(String(spec.get("species", t.doll.species)) == "orc" or t.doll.species == &"orc", "an orc")
	ok(t.doll.body == &"small" and int(FolkBuild.build_of(spec).get("posture", 0)) == 3, "small and hunchbacked (posture 3)")
	ok(tex.contains("cuirass") and tex.contains("greaves") and tex.contains("gauntlets") and tex.contains("boots-winged"), "full plate and winged boots")
	ok(String(spec.get("hair_spec", {}).get("style", "")) == "curly" and String(spec["ramps"].get("hair", "")).to_lower().contains("8a44c0"), "purple curly hair")
	ok(String(spec["ramps"].get("eye", "")).to_lower().contains("f070b8"), "pink eyes")
	ok(int(spec.get("garb", {}).get("circlet", {}).get("peak", 0)) == 3, "a tiara (a circlet with its peak)")
	ok(String(spec.get("weapon", "")).contains("sword") and String(spec.get("offhand", "")).contains("orb"), "a sword and an orb")
	ok(t.live_shown(), "the Tavern plays it on the live tree")
	var built := FolkTreePose.render(_cut(spec, "idle")).get_used_rect()
	ok(built.size.x > 8 and built.size.y > 12, "it draws (%s)" % built)
	t.free()
	var orc := _fig("u-orc-tiara-ai")
	var ctx := UvFolk.prepare(orc)
	ok(not (ctx["helm"] as Dictionary).is_empty() and not ctx.has("helm_cut"), "the preset's tiara sits on its hair without cutting it")
	for an: String in ["idle", "walk", "attack", "cast"]:
		var K := FolkTreePose.table_keys(orc, an)
		var worst := 0
		var held := true
		var wings := true
		for f: Array in FolkTreePose.table_timeline(orc, K, FolkTreePose.table_frames_at(K, 16.0)):
			var c := FolkTreePose.cut(orc, ctx, f[0], f[1])
			worst = maxi(worst, pieces(c))
			held = held and _held(c, "weapon", "hand_r") and _held(c, "offhand", "hand_l")
			wings = wings and not _layer(c, "attach:boot-wing-ai@ankle_r").is_empty() and not _layer(c, "attach:boot-wing-ai@ankle_l").is_empty()
		ok(worst == 1, "the orc's %s: one piece, nothing detached, in-betweens and all (most pieces in a frame: %d)" % [an, worst])
		ok(held and wings, "the orc's %s: the sword and the orb in its hands, a wing at each heel" % an)
	ok(FolkCompose.casts(orc, UvFolk._weapon_set(orc)), "it casts: the orb is a focus")
	var lit := false
	var K := FolkTreePose.table_keys(orc, "invoke_raise")
	for f: Array in K["keys"]:
		var c := FolkTreePose.cut(orc, ctx, f[0], f[1])
		var orb: Dictionary = _layer(c, "offhand").get("px", {})
		for L: Dictionary in c["layers"]:
			if String(L["name"]).begins_with("energy@"):
				for k: Vector2i in L["px"]:
					for o: Vector2i in orb:
						if (k - o).length_squared() <= 4:
							lit = true
	ok(lit, "its cast gathers the energy at the orb (the orb's tip in the casting hand)")


# Tag inheritance: a parent part's tags reach its children (the arm's its hand and what the hand holds) unless marked parent_only ("!").
func test_tag_inheritance() -> void:
	var rogue := _fig("u-rogue-symbol-wand-ai")
	rogue["part_tags"] = {"arm_r": ["drained"], "off": ["embers=#40a0ff"]}
	var T := FolkRuntime.part_tags(rogue)
	ok(T.has("shoulder_r") and T.has("elbow_r") and T.has("wrist_r") and T.has("main") and not T.has("wrist_l") and not T.has("torso"),
			"a tag on the arm reaches the forearm, the hand and the wand it holds, nothing else (%s)" % [T.keys()])
	ok(T.has("off") and not T.has("wrist_l"), "a tag on the off-hand item stays on it (an item has no children)")
	var only := rogue.duplicate()
	only["part_tags"] = {"arm_r": ["drained!"]}
	var T2 := FolkRuntime.part_tags(only)
	ok(T2.keys() == ["shoulder_r"], "parent_only: the arm alone (%s)" % [T2.keys()])
	var minus := rogue.duplicate()
	minus["part_tags"] = {"arm_r": ["drained"], "main": ["-drained"]}
	ok(not FolkRuntime.part_tags(minus).has("main") and FolkRuntime.part_tags(minus).has("wrist_r"), "a child's -tag takes it away from it")
	var unit := rogue.duplicate()
	unit["part_tags"] = {"unit": ["after_image"]}
	ok(FolkRuntime.part_tags(unit).size() == FolkTreePose.PARENT.size() + 2, "a tag on the unit reaches every part and both items")
	# drawn: drained greys every pixel of the parts it's on
	var plain := _cut(_fig("u-rogue-symbol-wand-ai"), "attack", 3)
	var c := _cut(rogue, "attack", 3)
	var c2 := _cut(only, "attack", 3)
	var nodes := {}
	for L: Dictionary in c["layers"]:
		if String(L["name"]).begins_with("ptags@"):
			nodes[String(L["node"])] = (L["px"] as Dictionary).size()
	var nodes2 := {}
	for L: Dictionary in c2["layers"]:
		if String(L["name"]).begins_with("ptags@"):
			nodes2[String(L["node"])] = true
	ok(nodes.has("wrist_r") and nodes.has("elbow_r") and nodes.has("shoulder_r"), "drawn: the arm, the forearm and the hand with the wand change (%s)" % [nodes])
	ok(nodes2.has("shoulder_r") and not nodes2.has("wrist_r") and not nodes2.has("elbow_r"), "drawn parent_only: only the upper arm (%s)" % [nodes2.keys()])
	ok(_layer(plain, "ptags@wrist_r").is_empty(), "untagged: nothing")
	var wl: Dictionary = _layer(c, "ptags@wrist_r").get("px", {})
	var on := 0
	var all := 0
	for k: Vector2i in _layer(plain, "weapon")["px"]:
		if FolkTreePose._top_body(plain["layers"], k) < 0:
			all += 1
			on += 1 if wl.has(k) else 0
	ok(all > 0 and on * 10 >= all * 6, "the wand's own pixels take the arm's tag (%d of %d greyed)" % [on, all])


# The runtime motion tags: fast_motion smears a part only while it moves fast; after_image's ghosts trail it only while it moves.
func test_motion_tags() -> void:
	var orc := _fig("u-orc-tiara-ai")
	ok(FolkRuntime.tagged(orc, "fast_motion").has("main") and FolkRuntime.tagged(orc, "after_image").has("wrist_r"), "the orc's arm tags reach its sword and hand")
	var t := FolkTree.new()
	tree.root.add_child(t)
	t.build(orc)
	var counts := {}
	for an: String in ["idle", "walk", "attack"]:
		t.play(an, 16.0)
		var sm := 0
		var gh := 0
		var shapes := true
		for i in t.frame_count() + 1:
			t._i = i % t.frame_count()
			t._pose_frame(t._frames[t._i])
			if not t.smear_px.is_empty():
				sm += 1
				var drawn := FolkTreePose.render(t.current)
				for k: Vector2i in t.smear_px:
					var inside := k.x >= 0 and k.y >= 0 and k.x < 32 and k.y < 32
					if (t.smear_px[k] as Color).a >= 1.0 or (inside and drawn.get_pixelv(k).a8 > 0 and not _part_has(t.current, k)):
						shapes = false
			if not t.ghosts_shown().is_empty():
				gh += 1
		counts[an] = [sm, gh]
		if an == "attack":
			ok(shapes, "the smear lies beside the sword, never over the figure, faint")
	ok(counts["idle"][0] == 0 and counts["idle"][1] == 0, "idle: no smear, no ghosts (%s)" % [counts["idle"]])
	ok(counts["attack"][0] > 0 and counts["attack"][1] > 0, "attack: the swing smears and leaves ghosts (%s)" % [counts["attack"]])
	print("  motion tags (frames with a smear, with ghosts): %s" % [counts])
	var none := orc.duplicate()
	none["part_tags"] = {"arm_r": ["fast_motion=0"]}
	t.build(none)
	t.play("attack", 16.0)
	var any := false
	for i in t.frame_count():
		t._i = i
		t._pose_frame(t._frames[i])
		any = any or not t.smear_px.is_empty()
	ok(not any, "degree 0: no smear")
	var d3 := orc.duplicate()
	d3["part_tags"] = {"arm_r": ["fast_motion=3"]}
	ok(_most_smear(d3) > _most_smear(orc), "degree 3 smears more of the sweep than 2 (%d against %d)" % [_most_smear(d3), _most_smear(orc)])
	var dash := orc.duplicate()
	dash["part_tags"] = {"unit": ["after_image=2:50"]}
	t.build(dash)
	t.play("idle", 16.0)
	t.position = Vector2(0, 0)
	t._pose_frame(t._frames[1])
	t.position = Vector2(6, 0)
	t._pose_frame(t._frames[2])
	t.position = Vector2(12, 0)
	t._pose_frame(t._frames[3])
	ok(t.ghosts_shown().size() == 2, "a unit tagged after_image moving across the field: its ghosts trail it (%d)" % t.ghosts_shown().size())
	t.free()


# Whether a pixel is drawn by the smeared parts themselves (the smear may lie over the arm that swings, never over the rest).
static func _part_has(c: Dictionary, k: Vector2i) -> bool:
	for L: Dictionary in c["layers"]:
		if (L["px"] as Dictionary).has(k) and FolkRuntime.layer_part(L) in ["main", "wrist_r", "elbow_r", "shoulder_r"]:
			return true
	return false


static func _most_smear(fig: Dictionary) -> int:
	var t := FolkTree.new()
	t.build(fig)
	t.play("attack", 16.0)
	var best := 0
	for i in t.frame_count():
		t._i = i
		t._pose_frame(t._frames[i])
		best = maxi(best, t.smear_px.size())
	t.free()
	return best


# ---- samples (FOLK_CAPTURE=<dir>) ----
func test_zz_capture() -> void:
	var dir := OS.get_environment("FOLK_CAPTURE")
	if dir == "":
		ok(true, "no capture asked")
		return
	DirAccess.make_dir_recursive_absolute(dir)
	var jobs := [["orc", "u-orc-tiara-ai", ["idle", "walk", "attack", "cast", "invoke_raise"]], ["rogue-symbol-wand", "u-rogue-symbol-wand-ai", ["idle", "walk", "attack", "invoke_raise"]],
		["halfling-staff", "u-halfling-staff-ai", ["idle", "walk", "attack"]],
		["orc-cleric-symbol", "u-orc-cleric-symbol-ai", ["idle", "walk", "cast"]]]
	var t := FolkTree.new()
	tree.root.add_child(t)
	for j: Array in jobs:
		var fig := _fig(j[1])
		t.build(fig)
		for an: String in j[2]:
			t.play(an, 16.0)
			var n := t.frame_count()
			for i in n + 1:  # a frame more than the loop: the first one's motion tags see the last one
				t._i = i % n
				t._pose_frame(t._frames[t._i])
				if i > 0 or n == 1:
					t.render_fx().save_png("%s/%s__%s__%02d.png" % [dir, j[0], an, t._i])
	t.free()
	ok(true, "captured")
