@tool
class_name FolkRuntime
extends RefCounted

# Runtime composition of folk units (docs/folk/runtime.md; Jackson, 2026-12-27: "basically no baked frames at this point in time:
# composition unit animation system using tags and component parts ... manipulate sprites at runtime for now", and "dont toss baking
# system exports as png /spritesheet are a 'nice to have'"). A folk unit draws as its live part tree (FolkTree): every part a sprite on a
# joint, posed live, in-betweens at whole-pixel steps. Nothing is baked to play it:
#
# - clock(): the timing track a unit's AnimatedSprite2D plays: SpriteFrames with the animations, frame counts, rates and loops
#   UvFolk.tables gives, every frame one shared blank texture (no frame composed), so Unit.animate keeps every rule of when and what
#   (lead-ins, flourishes, fallbacks, animation_finished); the tree draws how, by the track's frame and progress (FolkTree.follow).
#   "default" carries the tree's own drawing of the first idle frame (portraits); a key frame's blank is given the tree's drawing the
#   first time it shows (FolkTree._fill_clock), for what reads the sprite's texture (a ghost of it as it falls, a stack's echo).
# - sheet() / save_sheet(): the export (a PNG strip or sheet of any composed unit, from the tree's render()); baking kept as a tool.
# - live(): the project setting gambeson/folk/live_tree, now on by default; off, units bake their SpriteFrames as before (fallback).

const SETTING := "gambeson/folk/live_tree"
static var _clocks := {}  # figure text + held -> SpriteFrames
const CLOCKS_MAX := 64


# Whether folk units draw on the live tree (the default) rather than baked frames.
static func live() -> bool:
	return bool(ProjectSettings.get_setting(SETTING, true))


static func forget() -> void:
	_clocks.clear()


# The timing track for a figure: UvFolk.tables's animations as SpriteFrames of blank frames (each marked folk_blank), "default" drawn.
static func clock(fig: Dictionary, held: StringName, pad := 8) -> SpriteFrames:
	var key := JSON.stringify(fig, "", true) + "|" + String(held) + "|%d|%s" % [pad, FolkRate.project_tempo()]  # (the tempo: FolkRate.timed)
	if _clocks.has(key):
		return _clocks[key]
	var cell := int(UvFolk.R()["cell"])
	var blank := ImageTexture.create_from_image(Image.create_empty(cell + 2 * pad, cell, false, Image.FORMAT_RGBA8))
	blank.set_meta(&"folk_blank", true)
	var f := SpriteFrames.new()
	var all := UvFolk.tables(fig, held)
	for n: String in all:
		var a: Dictionary = all[n]
		var T := FolkRate.timed(fig, n, a)  # the tempo and an attack's density, as the tree times it (FolkTreePose.table_keys)
		if n != "default":
			f.add_animation(n)
		f.set_animation_speed(n, float(T["fps"]))
		f.set_animation_loop(n, bool(a.get("loop", false)) and n != "default")
		var D: Array = T["durs"]
		for i in (a["frames"] as Array).size():
			f.add_frame(n, blank, float(D[i]))  # a key's own length (the attack phases: docs/folk/combat.md)
	if f.get_frame_count(&"default") > 0:
		f.set_frame(&"default", 0, ImageTexture.create_from_image(still(fig, pad)))
	f.set_meta(&"folk_clock", true)
	if _clocks.size() >= CLOCKS_MAX:
		_clocks.clear()
	_clocks[key] = f
	return f


static func is_clock(f: SpriteFrames) -> bool:
	return f != null and f.has_meta(&"folk_clock")


# The figure standing (its first idle frame) as the tree draws it, padded pad columns each side.
static func still(fig: Dictionary, pad := 8) -> Image:
	var t := FolkTree.new()
	t.build(fig)
	var img := _padded(t.render(), pad)
	t.free()
	return img


static func _padded(cell_img: Image, pad: int) -> Image:
	var cell := cell_img.get_height()
	var img := Image.create_empty(cell_img.get_width() + 2 * pad, cell, false, Image.FORMAT_RGBA8)
	img.blit_rect(cell_img, Rect2i(Vector2i.ZERO, cell_img.get_size()), Vector2i(pad, 0))
	return img


# Each frame of an animation (any name a unit plays) as the tree draws it at a frame rate, in-betweens and all: cell images. A sheet has
# one frame rate, so its frames are even in time (FolkTree.play_frames), not the live tree's key-priority draw rate (docs/folk/runtime.md).
static func frames_of(fig: Dictionary, anim: String, rate := 12.0) -> Array[Image]:
	var t := FolkTree.new()
	t.build(fig)
	t.play_frames(anim, FolkTreePose.table_frames_at(FolkTreePose.table_keys(fig, anim), rate), rate)
	var out: Array[Image] = []
	for i in t.frame_count():
		t._i = i
		t._pose_frame(t._frames[i])
		out.append(t.render())
	t.free()
	return out


# The export: one row per animation, its frames left to right (cell + 2 pad wide each), from the tree's render(). Also returns the
# layout {anims: [[name, frames]], cell, pad, fps} as meta "layout" on the image.
static func sheet(fig: Dictionary, anims: Array, rate := 12.0, pad := 0) -> Image:
	var rows: Array = []
	var wide := 1
	for a: Variant in anims:
		var fr := frames_of(fig, String(a), rate)
		rows.append([String(a), fr])
		wide = maxi(wide, fr.size())
	var cell := int(UvFolk.R()["cell"])
	var cw := cell + 2 * pad
	var img := Image.create_empty(cw * wide, cell * maxi(1, rows.size()), false, Image.FORMAT_RGBA8)
	var layout: Array = []
	for r in rows.size():
		var fr: Array = rows[r][1]
		for i in fr.size():
			img.blit_rect(fr[i], Rect2i(0, 0, cell, cell), Vector2i(i * cw + pad, r * cell))
		layout.append([rows[r][0], fr.size()])
	img.set_meta(&"layout", {"anims": layout, "cell": cell, "pad": pad, "fps": rate})
	return img


# The export written: a PNG sheet at path (res:// or user:// or absolute) and its layout beside it (<path>.json). Returns the error.
static func save_sheet(fig: Dictionary, anims: Array, path: String, rate := 12.0, pad := 0) -> Error:
	return write_sheet(sheet(fig, anims, rate, pad), path)


static func write_sheet(img: Image, path: String) -> Error:
	var err := img.save_png(path)
	if err != OK:
		return err
	var f := FileAccess.open(path.get_basename() + ".json", FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(img.get_meta(&"layout"), " ", false))
	return OK


# ---- part tags and inheritance (docs/folk/runtime.md) ----
# A figure's "part_tags": {part: [tag]} names tags on the live tree's parts: a joint (pelvis, torso, neck, head, shoulder_l, elbow_l,
# wrist_l, hip_l, knee_l, ankle_l and _r), an item ("main", "off": children of the hand that holds them), or an alias (ALIAS: "unit" the
# whole, "arm_r" the shoulder, "hand_r" the wrist ...). A parent's tags apply to its children (an arm's to its forearm, hand and what the
# hand holds) unless marked parent_only: the tag written with a trailing "!" ("embers!") stays on that part alone. A child's "-tag" takes
# one away from it and its own children. Tags are material and effect tags (docs/folk/materials.md) and the runtime motion tags
# fast_motion (=0..3) and after_image (=count or count:fade).
const ALIAS := {"unit": "pelvis", "body": "pelvis", "arm_l": "shoulder_l", "arm_r": "shoulder_r", "forearm_l": "elbow_l", "forearm_r": "elbow_r",
	"hand_l": "wrist_l", "hand_r": "wrist_r", "leg_l": "hip_l", "leg_r": "hip_r", "shin_l": "knee_l", "shin_r": "knee_r", "foot_l": "ankle_l",
	"foot_r": "ankle_r", "weapon": "main", "offhand": "off"}


# The parent of a tag part: a joint's (FolkTreePose.PARENT), an item's the wrist of the hand that holds it.
static func tag_parent(fig: Dictionary, part: String) -> String:
	if part == "main":
		return "wrist_" + FolkItems.main_hand(fig).substr(5)
	if part == "off":
		return "wrist_l"
	return String(FolkTreePose.PARENT.get(part, ""))


# Every tag part's tags after inheritance: {part: {name: arg}} for the joints and both items (parts with none left out).
static func part_tags(fig: Dictionary) -> Dictionary:
	var given: Dictionary = fig.get("part_tags", {}) if fig.get("part_tags") is Dictionary else {}
	if given.is_empty():
		return {}
	var own := {}
	for k: Variant in given:
		var n := String(ALIAS.get(String(k), String(k)))
		var l: Array = own.get(n, [])
		l.append_array(given[k] if given[k] is Array else [])
		own[n] = l
	var out := {}
	var parts: Array = FolkTreePose.PARENT.keys() + ["main", "off"]
	for part: String in parts:
		var chain: Array = []
		var q := part
		while q != "":
			chain.push_front(q)
			q = tag_parent(fig, q)
		var got := {}
		for c: String in chain:
			for t: Variant in own.get(c, []):
				var tx := String(t)
				var only := false
				var i := tx.find("=")
				var nm := tx if i < 0 else tx.substr(0, i)
				var arg := "" if i < 0 else tx.substr(i + 1)
				if nm.ends_with("!"):
					nm = nm.trim_suffix("!")
					only = true
				if only and c != part:
					continue  # parent_only: its own part, not its children
				if nm.begins_with("-"):
					got.erase(nm.substr(1))
				else:
					got[nm] = arg
		if not got.is_empty():
			out[part] = got
	return out


# The tag part a cut's layer belongs to: its item ("main", "off") or its joint.
static func layer_part(L: Dictionary) -> String:
	return String(L["item"]) if L.has("item") else String(L["node"])


# A tag with its argument as text for FolkMaterials ("embers=#40a0ff").
static func tag_text(nm: String, arg: String) -> String:
	return nm if arg == "" else "%s=%s" % [nm, arg]


# ---- the runtime motion tags (docs/folk/runtime.md) ----
const FAST_STEP := 3  # px a fast part's tip moves between two drawn frames (or FAST_TURN degrees it turns) for fast_motion to smear it
const FAST_TURN := 30.0
const SMEAR_BAND := [0.0, 0.85, 0.6, 0.35]  # fast_motion's degree -> the smear's inner edge, a share of the tip's reach from the pivot
const SMEAR_ALPHA := [0.0, 0.55, 0.45, 0.35]  # its opacity at the tip's edge (fainter inward, whole pixels)


# The pixels of a cut's layers that belong to the tag parts in `parts` ({part: true}), and where their pivot and tip are: [{px}, pivot,
# tip] (pivot: the joint above the part: an item's wrist, a hand's elbow, any other part's own joint).
static func _part_px(cut: Dictionary, parts: Dictionary) -> Dictionary:
	var px := {}
	for L: Dictionary in cut["layers"]:
		var nm := String(L["name"])
		if nm.begins_with("energy@") or nm == "gleam" or nm.begins_with("ptags@") or nm.begins_with("materials@") or nm.begins_with("shine@") or nm.begins_with("aura@"):
			continue
		if parts.has(layer_part(L)):
			for k: Vector2i in L["px"]:
				px[k] = L["px"][k]
	return px


static func _pivot(fig: Dictionary, cut: Dictionary, part: String) -> Vector2i:
	var J: Dictionary = cut["joints"]
	if part == "main" or part == "off":
		return J.get(tag_parent(fig, part), Vector2i.ZERO)
	return J.get(String(FolkTreePose.PARENT.get(part, part)), J.get(part, Vector2i.ZERO))


static func _tip(px: Dictionary, pivot: Vector2i) -> Vector2i:
	var best := -1
	var out := pivot
	var ks: Array = px.keys()
	ks.sort()
	for k: Vector2i in ks:
		var d := (k - pivot).length_squared()
		if d > best:
			best = d
			out = k
	return out


# fast_motion's smear for one part between two drawn frames ({} when it didn't move fast): the wedge its tip swept round its pivot, from
# the tip's reach in to SMEAR_BAND[degree] of it, in whole pixels, its brightest colour fading inward, only where nothing is drawn now.
static func smear(fig: Dictionary, prev: Dictionary, cut: Dictionary, part: String, degree: int) -> Dictionary:
	degree = clampi(degree, 0, 3)
	if degree == 0 or prev.is_empty():
		return {}
	var a := _part_px(prev, {part: true})
	var b := _part_px(cut, {part: true})
	if a.is_empty() or b.is_empty():
		return {}
	var pa := _pivot(fig, prev, part)
	var pb := _pivot(fig, cut, part)
	var ta := _tip(a, pa) - pa
	var tb := _tip(b, pb) - pb
	var turn := absf(rad_to_deg(Vector2(ta).angle_to(Vector2(tb))))
	if (tb + pb - ta - pa).length() < FAST_STEP and turn < FAST_TURN:
		return {}
	var bright := Color(0, 0, 0, 0)
	for k: Vector2i in b:
		var c: Color = b[k]
		if FolkMaterials.luma(c) > FolkMaterials.luma(bright) or bright.a8 == 0:
			bright = c
	var drawn := {}  # the smear lies only where nothing is drawn now: behind the figure, the way a hand-drawn swish does
	for L: Dictionary in cut["layers"]:
		for k: Vector2i in L["px"]:
			drawn[k] = true
	var r0 := Vector2(ta).length()
	var r1 := Vector2(tb).length()
	var a0 := Vector2(ta).angle()
	var da := Vector2(ta).angle_to(Vector2(tb))
	var steps := maxi(2, ceili(maxf(r0, r1) * absf(da)) + ceili((Vector2(tb + pb) - Vector2(ta + pa)).length()))
	var out := {}
	for i in steps + 1:
		var t := float(i) / float(steps)
		var piv := Vector2(pa).lerp(Vector2(pb), t)
		var r := lerpf(r0, r1, t)
		var ang := a0 + da * t
		var rr := r
		while rr >= r * float(SMEAR_BAND[degree]) - 0.01:
			var v := piv + Vector2.from_angle(ang) * rr  # snapped before rounding: a pixel edge an ulp away (libm) never flips (UvFolk.snap)
			var q := Vector2i(UvFolk.rnd(UvFolk.snap(v.x)), UvFolk.rnd(UvFolk.snap(v.y)))
			if not drawn.has(q):
				var k := (rr - r * float(SMEAR_BAND[degree])) / maxf(r * (1.0 - float(SMEAR_BAND[degree])), 0.01)  # 0 inner .. 1 tip
				var al8 := float(SMEAR_ALPHA[degree]) * (1.0 if k > 0.66 else (0.7 if k > 0.33 else 0.45))  # three whole steps, no gradient
				if not out.has(q) or (out[q] as Color).a < al8:
					out[q] = Color(bright.r, bright.g, bright.b, al8)
			rr -= 1.0
	return out


# The parts tagged with a motion tag (after inheritance): {part: arg}.
static func tagged(fig: Dictionary, tag: String) -> Dictionary:
	var out := {}
	var T := part_tags(fig)
	for part: String in T:
		if (T[part] as Dictionary).has(tag):
			out[part] = String(T[part][tag])
	return out


# after_image's count and fade from its argument "count:fade" (fade: each ghost's opacity, percent of the one before; default 3:50).
static func ghost_conf(arg: String) -> Vector2:
	var n := 3
	var f := 50
	if arg != "":
		var p := arg.split(":")
		n = clampi(int(p[0]), 1, 8)
		if p.size() > 1:
			f = clampi(int(p[1]), 10, 90)
	return Vector2(n, f)


# The pixels of the parts tagged after_image as one cell image (a ghost copy).
static func ghost_image(cut: Dictionary, parts: Dictionary) -> Image:
	var cell := int(UvFolk.R()["cell"])
	var img := Image.create_empty(cell, cell, false, Image.FORMAT_RGBA8)
	UvFigure.put(img, _part_px(cut, parts), Vector2i.ZERO)
	return img


# Whether a ghost trails the part now (it moved, not just breathed): the tree moved 2 px or more since, or the middle of the ghost's
# pixels lies 2 px or more from the middle of the part's now.
static func trails(ghost: Image, now: Image, moved: float) -> bool:
	if moved >= 2.0:
		return true
	var a := _middle(ghost)
	var b := _middle(now)
	return a.x > -999.0 and b.x > -999.0 and a.distance_to(b) >= 2.0


static func _middle(img: Image) -> Vector2:
	var s := Vector2.ZERO
	var n := 0
	for y in img.get_height():
		for x in img.get_width():
			if img.get_pixel(x, y).a8 > 0:
				s += Vector2(x, y)
				n += 1
	return s / n if n > 0 else Vector2(-9999, -9999)
