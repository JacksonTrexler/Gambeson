@tool
class_name FolkBody
extends Node2D

# A folk figure posed live (docs/sprite-components.md section 15): every joint is a property, so Godot's AnimationPlayer keys it, the
# Inspector edits it and Bioforge drags it, and the body is skinned and dressed on the spot (UvFolk.frame) whenever a joint moves. No
# sprite sheet: a frame is made from its pose when it is first shown and kept (_cache). Angles are degrees from straight down, positive
# toward screen right (folk.json _poses). Modifiers and a live effect lay over whatever the joints say.

signal posed  # a joint changed (Bioforge redraws its handles)

@export var doll: UvDoll:  # what it wears (a folk figure)
	set(v):
		doll = v
		_ctx.clear()
		_cache.clear()
		_dirty()
@export var scale_px := 1  # drawn this many screen pixels per figure pixel

@export_group("Torso")
@export_range(-45, 45, 0.5) var lean := 0.0:
	set(v):
		lean = v
		_dirty()
@export_range(-1, 1) var turn := 0:
	set(v):
		turn = v
		_dirty()
@export_range(-8, 8) var shift_x := 0.0:
	set(v):
		shift_x = v
		_dirty()
@export_range(0, 8) var air := 0.0:
	set(v):
		air = v
		_dirty()

@export_group("Arms (upper arm, forearm)")
@export_range(-200, 200, 0.5) var arm_l_upper := -20.0:
	set(v):
		arm_l_upper = v
		_dirty()
@export_range(-200, 200, 0.5) var arm_l_fore := -22.0:
	set(v):
		arm_l_fore = v
		_dirty()
@export_range(-200, 200, 0.5) var arm_r_upper := 18.0:
	set(v):
		arm_r_upper = v
		_dirty()
@export_range(-200, 200, 0.5) var arm_r_fore := 30.0:
	set(v):
		arm_r_fore = v
		_dirty()
@export var arm_l_behind := false:  # drawn behind the torso, a tone darker
	set(v):
		arm_l_behind = v
		_dirty()
@export var arm_r_behind := true:  # the sword arm, the far one
	set(v):
		arm_r_behind = v
		_dirty()

@export_group("Legs (thigh, shin)")
@export_range(-120, 120, 0.5) var leg_l_thigh := -12.0:
	set(v):
		leg_l_thigh = v
		_dirty()
@export_range(-120, 120, 0.5) var leg_l_shin := -8.0:
	set(v):
		leg_l_shin = v
		_dirty()
@export_range(-120, 120, 0.5) var leg_r_thigh := 12.0:
	set(v):
		leg_r_thigh = v
		_dirty()
@export_range(-120, 120, 0.5) var leg_r_shin := 8.0:
	set(v):
		leg_r_shin = v
		_dirty()

@export_group("Head and eyes")
@export_range(-1, 15) var tilt := -1:  # -1 none; 0 to 15: 22.5 degrees each from screen right, counterclockwise
	set(v):
		tilt = v
		_dirty()
@export_range(-1, 15) var gaze := -1:  # the eyes alone, 16 ways (-1 ahead)
	set(v):
		gaze = v
		_dirty()
@export_enum("open", "half", "closed", "wide", "squint", "droopy") var eyes := "open":
	set(v):
		eyes = v
		_dirty()
@export_enum("own", "closed", "open", "gasp", "smile", "grin", "frown", "exhale", "grimace", "scream", "none") var mouth := "own":  # own: the head's own (docs/folk/face.md)
	set(v):
		mouth = v
		_dirty()
@export_enum("rest", "wrinkle") var nose := "rest":
	set(v):
		nose = v
		_dirty()
@export var head_offset := Vector2i.ZERO:
	set(v):
		head_offset = v
		_dirty()

@export_group("Hair")
@export_enum("none", "up", "down", "left", "right") var hair_dir := "none":  # the way its loose ends jostle this frame
	set(v):
		hair_dir = v
		_dirty()
@export_range(0, 2) var hair_degree := 0:  # 1: the ends a pixel; 2: the ends two, the middle one
	set(v):
		hair_degree = v
		_dirty()
@export_enum("none", "up", "down", "left", "right") var wind := "none":  # blows the hair its way, strong then still, frame by frame (over hair_dir)
	set(v):
		wind = v
		_dirty()

@export_group("Weapon")
@export_range(-180, 360, 0.5) var weapon_angle := 72.0:  # degrees counterclockwise from screen right
	set(v):
		weapon_angle = v
		_dirty()
@export var weapon_over := false:
	set(v):
		weapon_over = v
		_dirty()

@export_group("Build (over the doll's: FolkBuild)")
@export_range(-2, 3) var arm_width := 0:  # pixels added to the arms' width
	set(v):
		arm_width = v
		_rebuilt()
@export_range(-2, 3) var leg_width := 0:
	set(v):
		leg_width = v
		_rebuilt()
@export_range(-3, 3) var torso_width := 0:
	set(v):
		torso_width = v
		_rebuilt()
@export_range(0.5, 1.6, 0.05) var arm_length := 1.0:  # the arm's bones times this
	set(v):
		arm_length = v
		_rebuilt()
@export_range(0.5, 1.6, 0.05) var leg_length := 1.0:
	set(v):
		leg_length = v
		_rebuilt()
@export_range(0.5, 1.6, 0.05) var torso_length := 1.0:
	set(v):
		torso_length = v
		_rebuilt()

var fx := {}  # a live effect over the pose (UvFolk.pose_plus), set by code
var tags: Variant = null  # the frame's idiom tags (FolkIdiom); null: folk.json frame_tags for anim and frame_k
var modifiers: Array = []  # folk.json modifiers laid over the pose; the doll's own come too
var anim := "idle"  # what the modifiers' rules read as the animation, and the frame
var frame_k := 0

var _ctx := {}
var _cache := {}
var _tex: Texture2D

const JOINTS := ["lean", "turn", "shift_x", "air", "arm_l_upper", "arm_l_fore", "arm_r_upper", "arm_r_fore", "arm_l_behind", "arm_r_behind",
		"leg_l_thigh", "leg_l_shin", "leg_r_thigh", "leg_r_shin", "tilt", "gaze", "eyes", "mouth", "nose", "head_offset", "hair_dir", "hair_degree", "weapon_angle", "weapon_over"]


# Its own build overrides (FolkBuild keys), those not at their defaults.
func build() -> Dictionary:
	var out := {}
	for pair: Array in [["arm_w", arm_width, 0], ["leg_w", leg_width, 0], ["torso_w", torso_width, 0], ["arm_len", arm_length, 1.0],
			["leg_len", leg_length, 1.0], ["torso_len", torso_length, 1.0]]:
		if pair[1] != pair[2]:
			out[pair[0]] = pair[1]
	return out


func _rebuilt() -> void:
	_ctx.erase("fig")
	_cache.clear()
	_dirty()


func _dirty() -> void:
	_tex = null
	queue_redraw()
	posed.emit()


# The pose its joints make, in folk.json's words (UvFolk.full fills nothing: every joint is here).
func pose() -> Dictionary:
	var back: Array = []
	if arm_l_behind:
		back.append("al")
	if arm_r_behind:
		back.append("ar")
	var p := {"lean": lean, "turn": turn, "x": shift_x, "air": air, "al": [arm_l_upper, arm_l_fore], "ar": [arm_r_upper, arm_r_fore],
		"ll": [leg_l_thigh, leg_l_shin], "lr": [leg_r_thigh, leg_r_shin], "back": back, "shade": ["ll"], "eyes": eyes,
		"head": [head_offset.x, head_offset.y], "w": weapon_angle, "over": weapon_over}
	if tilt >= 0:
		p["tilt"] = tilt
	if gaze >= 0:
		p["gaze"] = gaze
	if hair_dir != "none" and hair_degree > 0:
		p["hair"] = [hair_dir, hair_degree]
	if tags != null:
		p["tags"] = tags
	if mouth != "own":
		p["mouth"] = mouth
	if nose != "rest":
		p["nose"] = nose
	return p


# Its joints set from a folk pose (a frame of a style, or one Bioforge made); what the pose leaves out keeps its value.
func set_pose(p: Dictionary) -> void:
	var limb := func(k: String, i: int, dflt: float) -> float:
		return float((p[k] as Array)[i]) if p.has(k) and (p[k] as Array).size() > i else dflt
	lean = float(p.get("lean", lean))
	turn = int(p.get("turn", turn))
	shift_x = float(p.get("x", shift_x))
	air = float(p.get("air", air))
	arm_l_upper = limb.call("al", 0, arm_l_upper)
	arm_l_fore = limb.call("al", 1, arm_l_fore)
	arm_r_upper = limb.call("ar", 0, arm_r_upper)
	arm_r_fore = limb.call("ar", 1, arm_r_fore)
	leg_l_thigh = limb.call("ll", 0, leg_l_thigh)
	leg_l_shin = limb.call("ll", 1, leg_l_shin)
	leg_r_thigh = limb.call("lr", 0, leg_r_thigh)
	leg_r_shin = limb.call("lr", 1, leg_r_shin)
	if p.has("back"):
		arm_l_behind = "al" in (p["back"] as Array)
		arm_r_behind = "ar" in (p["back"] as Array)
	tilt = int(p.get("tilt", -1))
	gaze = int(p.get("gaze", -1))
	eyes = String(p.get("eyes", "open"))
	mouth = String(p.get("mouth", "own"))
	nose = String(p.get("nose", "rest"))
	head_offset = PartData.v2(p.get("head", [0, 0]))
	var h: Variant = p.get("hair")
	hair_dir = String(h[0]) if h is Array and (h as Array).size() > 1 else "none"
	hair_degree = int(h[1]) if h is Array and (h as Array).size() > 1 else 0
	weapon_angle = float(p.get("w", weapon_angle))
	weapon_over = bool(p.get("over", false))
	tags = p.get("tags")


# The pose as it is drawn: the joints, then the modifiers (the doll's and its own), then a live effect.
func shown_pose() -> Dictionary:
	var fig := _fig()
	var mods: Array = (fig.get("modifiers", []) as Array) + modifiers
	var st := UvFolk.style_of(fig) if not fig.is_empty() else "steady"
	var w: Variant = wind if wind != "none" else fig.get("wind")
	var raw := FolkBuild.posed(fig, pose(), UvFolk.stand(st), anim, frame_k) if not fig.is_empty() else pose()  # species, response
	var p := UvFolk.modified(UvFolk.winded(raw, w, frame_k), mods, anim, frame_k, UvFolk.stand(st))
	return UvFolk.pose_plus(p, fx) if not fx.is_empty() else p


func _fig() -> Dictionary:
	if not doll or doll.figure == "":
		return {}
	if not _ctx.has("fig"):
		var f := doll.spec()
		var b := build()
		if not b.is_empty():
			var fb: Dictionary = (f.get("build", {}) as Dictionary).duplicate()
			fb.merge(b, true)
			f["build"] = fb
		_ctx["fig"] = f
	return _ctx["fig"]


# The frame as an image (cell + 2 pads wide, as a UvDoll's frames are): made once per pose.
func image() -> Image:
	var fig := _fig()
	if fig.is_empty() or not UvFolk.is_folk(fig):
		return null
	if not _ctx.has("dressed"):
		_ctx["dressed"] = UvFolk.prepare(fig)
	var p := shown_pose()
	var key := "%s|%s|%d" % [JSON.stringify(p, "", true), anim, frame_k]
	if not _cache.has(key):
		if _cache.size() > 512:
			_cache.clear()
		var sub := {"a": anim, "k": frame_k}  # a, k: material tags' motion (drips, fabric)
		if FolkRuntime.live():  # drawn as the live part tree draws it (its render(): the parts composited), items in both hands and all
			_cache[key] = FolkRuntime._padded(FolkTreePose.render(FolkTreePose.cut(fig, _ctx["dressed"], p, sub)), UvDoll.PAD)
		else:
			_cache[key] = UvFolk.frame(fig, _ctx["dressed"], p, sub, UvDoll.PAD)
	return _cache[key]


func texture() -> Texture2D:
	if not _tex:
		var img := image()
		_tex = ImageTexture.create_from_image(img) if img else null
	return _tex


# Where a joint sits on screen (Bioforge's handles), local to this node: shoulder, elbow, wrist, hip, knee, ankle on a side, neck.
func joints() -> Dictionary:
	var fig := _fig()
	if fig.is_empty():
		return {}
	var b := UvFolk.bones(FolkBuild.body_of(fig), shown_pose())
	var out := {}
	var o := _origin()
	for bone: Array in b[0]:
		var ch: String = bone[0]
		var A := Vector2(float(bone[1][0]), float(bone[1][1]))
		var B := Vector2(float(bone[2][0]), float(bone[2][1]))
		var names := {"u": ["shoulder_l", "elbow_l"], "a": ["elbow_l", "wrist_l"], "U": ["shoulder_r", "elbow_r"], "A": ["elbow_r", "wrist_r"],
			"i": ["hip_l", "knee_l"], "k": ["knee_l", "ankle_l"], "I": ["hip_r", "knee_r"], "K": ["knee_r", "ankle_r"], "n": ["neck", "chest"]}
		if names.has(ch):
			out[names[ch][0]] = (A - Vector2(16, 0) + o) * scale_px
			out[names[ch][1]] = (B - Vector2(16, 0) + o) * scale_px
	return out


func _origin() -> Vector2:
	return Vector2(0, -16)  # drawn centred on the node as a unit's sprite is (32 px cell, its middle at the node)


func _draw() -> void:
	var t := texture()
	if t:
		draw_texture_rect(t, Rect2(Vector2(-t.get_width() / 2.0, -t.get_height() / 2.0) * scale_px, t.get_size() * scale_px), false)


# A Godot Animation of one folk animation (a style's, with the figure's weapon set): a discrete key per frame on every joint, so the
# AnimationPlayer poses this node and Godot's animation editor can change it. path is the node's path from the player's root.
static func to_animation(fig: Dictionary, name: String, path := NodePath(".")) -> Animation:
	var st := UvFolk.style_of(fig)
	var A := UvFolk.armed(UvFolk.anims(st), UvFolk.weapon_set(fig))
	var a: Dictionary = A.get(name, A.get("idle", {}))
	var frs: Array = a.get("frames", [])
	var fps := float(a.get("fps", 8))
	var anim_res := Animation.new()
	anim_res.length = frs.size() / fps
	anim_res.loop_mode = Animation.LOOP_LINEAR if a.get("loop", false) else Animation.LOOP_NONE
	var probe := FolkBody.new()
	var tracks := {}
	for j: String in JOINTS:
		var t := anim_res.add_track(Animation.TYPE_VALUE)
		anim_res.track_set_path(t, NodePath(String(path) + ":" + j))
		anim_res.value_track_set_update_mode(t, Animation.UPDATE_DISCRETE)
		tracks[j] = t
	for i in frs.size():
		probe.set_pose(UvFolk.full(st, frs[i]))
		for j: String in JOINTS:
			anim_res.track_insert_key(tracks[j], i / fps, probe.get(j))
	probe.free()
	return anim_res


# Back from a Godot Animation: its poses frame by frame (the values at each key time of the lean track), as folk.json frames.
static func from_animation(anim_res: Animation) -> Array:
	var out: Array = []
	var probe := FolkBody.new()
	var lt := -1
	for t in anim_res.get_track_count():
		if String(anim_res.track_get_path(t)).ends_with(":lean"):
			lt = t
	if lt < 0:
		probe.free()
		return out
	for k in anim_res.track_get_key_count(lt):
		var time := anim_res.track_get_key_time(lt, k)
		for t in anim_res.get_track_count():
			var prop := String(anim_res.track_get_path(t)).get_slice(":", 1)
			if prop in JOINTS:
				probe.set(prop, anim_res.value_track_interpolate(t, time))
		out.append(probe.pose())
	probe.free()
	return out
