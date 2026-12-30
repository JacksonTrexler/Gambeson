class_name BioDoc
extends RefCounted

# What Bioforge edits, apart from its screen (docs/plans/review-12.md): the animation open (style, weapon set, animation, figure, its frames as
# full poses, the frame shown), the painting, modifiers and material tags tried on the body. BioOps' verbs change it by ForgeLog paths, so the
# screen's controls, a recipe replayed headless (Util/recipe.gd bioforge) and an agent's line make the same events and the same undo:
#   view            {style, wset, anim, figure, poses, frame_k}: the animation open, set as one (an undo puts the old frames back with it)
#   frame_k         the frame shown (0-based)
#   pose:<k>:<j>    joint j of frame k (FolkBody's names: leg_l_shin, eyes, hair = [dir, degree] or null, tags = [idioms] or null)
#   px:<x>:<y>      a texel of the painting (a Color; clear: Color(0, 0, 0, 0))
#   modifiers, material_tags, wind, slot, piece, species, build: plain properties
#   outs            the file actions said (save frame/anim, export anim/sheet), not edits: the screen or the CLI does them, then clears it
# `dirty` says what changed since the screen last looked (Bioforge._flush), so a stroke of a hundred texels redraws once.

const POSE_KEYS := {"lean": ["lean"], "turn": ["turn"], "shift_x": ["x"], "air": ["air"], "arm_l_upper": ["al", 0], "arm_l_fore": ["al", 1],
		"arm_r_upper": ["ar", 0], "arm_r_fore": ["ar", 1], "leg_l_thigh": ["ll", 0], "leg_l_shin": ["ll", 1], "leg_r_thigh": ["lr", 0],
		"leg_r_shin": ["lr", 1], "tilt": ["tilt"], "gaze": ["gaze"], "eyes": ["eyes"], "mouth": ["mouth"], "nose": ["nose"],
		"weapon_angle": ["w"], "weapon_over": ["over"], "hair": ["hair"], "tags": ["tags"],
		# a move's keys (docs/folk/moves.md): the head tipped, facing, veiled, its offset on the neck; the whole drawing mirrored or turned; the
		# frame's stage (its timing), smear ({part: degree} on a fast key), the hands' grip on what they hold
		"roll": ["roll"], "facing": ["facing"], "veil": ["veil"], "squint": ["squint"], "head_x": ["head", 0], "head_y": ["head", 1],
		"spin": ["spin"], "mirror": ["mirror"], "stage": ["stage"], "smear": ["smear"], "two": ["two"], "own_hand": ["own_hand"],
		"palm_off": ["palm_off"], "hold": ["hold"], "back": ["back"]}
const UNSET := {"tilt": -1, "gaze": -1, "mouth": "own", "nose": "rest", "hair": null, "tags": null, "roll": 0, "veil": 0, "squint": 0,
		"spin": 0, "mirror": false, "stage": "", "smear": {}, "two": false, "own_hand": false, "palm_off": false, "hold": null}  # written as no key at all
const DEFAULT := {"lean": 0.0, "turn": 0, "shift_x": 0.0, "air": 0.0, "eyes": "open", "weapon_over": false, "facing": 2, "back": []}  # what a pose without the key means
const CLEAR := Color(0, 0, 0, 0)

var style := "steady"
var wset := ""
var anim := "walk"
var figure := ""  # a Tavern preset's figure; "": the wanderer
var poses: Array = []
var shared := false  # the animation open is a move every style plays (the rig's moves: saved there, not under the style; docs/folk/moves.md)
var fps := 12.0  # a move's keys a second and whether it loops (a style's animation keeps its own: anim_edit)
var loop := false
var frame_k := 0:
	set(v):
		frame_k = v
		dirty["frame"] = true
var modifiers: Array = []:
	set(v):
		modifiers = v
		dirty["modifiers"] = true
var material_tags := {}:
	set(v):
		material_tags = v
		dirty["materials"] = true
var wind := "none":
	set(v):
		wind = v
		dirty["wind"] = true
var species := "":  # who the figure is built as ("": its own; FolkBuild species)
	set(v):
		species = v
		dirty["body"] = true
var build := {}:  # build keys over the figure's (FolkBuildUi.KEYS; a key at its default left out)
	set(v):
		build = v
		dirty["body"] = true
var outs: Array = []  # [verb, what, animation] a file action each (BioOps save, export), in the order said
var slot := "torso"  # the slot the last stroke painted (the piece's slot)
var piece := "painted"  # the painted piece's file name (Assets/uv/pieces/folk/<piece>-ai.png)
var paint: Image
var edited := {}  # "style|wset|anim" -> {style, wset, anim, poses}: every animation held, its frames as last left (save_edits() writes those changed)
var dirty := {}

var view: Dictionary:
	get:
		return {style = style, wset = wset, anim = anim, figure = figure, poses = poses, frame_k = frame_k, shared = shared, fps = fps, loop = loop}
	set(v):
		style = String(v.get("style", style))
		wset = String(v.get("wset", wset))
		anim = String(v.get("anim", anim))
		figure = String(v.get("figure", figure))
		poses = v.get("poses", poses)
		shared = bool(v.get("shared", is_move(style, wset, anim)))
		fps = float(v.get("fps", fps))
		loop = bool(v.get("loop", loop))
		frame_k = int(v.get("frame_k", 0))
		_held()
		dirty["view"] = true


func _init() -> void:
	var tw: int = UvFolk.R()["texture"][0]
	var th: int = UvFolk.R()["texture"][1]
	paint = Image.create_empty(tw, th, false, Image.FORMAT_RGBA8)
	poses = frames_of(style, wset, anim)
	_held()


func key() -> String:
	return "%s|%s|%s" % [style, wset, anim]


func _held() -> void:
	edited[key()] = {style = style, wset = wset, anim = anim, poses = poses, shared = shared, fps = fps, loop = loop}


# The frames of anim for style and wset as last left here (unsaved edits kept), else as the rig has them, as full poses; [] if no such animation.
func frames_for(st: String, ws: String, an: String) -> Array:
	var k := "%s|%s|%s" % [st, ws, an]
	if edited.has(k):
		return (edited[k].poses as Array).duplicate(true)
	return frames_of(st, ws, an)


static func frames_of(st: String, ws: String, an: String) -> Array:
	var A := anims_of(st, ws)
	if not A.has(an):
		return []
	return (A[an]["frames"] as Array).map(func(p: Dictionary) -> Dictionary: return UvFolk.full(st, p))


# The animations Bioforge edits for a style and weapon set: the style's (with the set's arms), then the moves every style plays (the rig's
# moves, docs/folk/moves.md) that the style has none of its own of.
static func anims_of(st: String, ws: String) -> Dictionary:
	var A := UvFolk.armed(UvFolk.anims(st), ws)
	if FolkMoves.R().is_empty():
		return A
	A = A.duplicate()
	for n: String in FolkMoves.names():
		if not A.has(n):
			A[n] = FolkMoves.R()[n]
	return A


# Whether animation an of a style is one of the moves (none of the style's own by that name).
static func is_move(st: String, ws: String, an: String) -> bool:
	return FolkMoves.is_move(an) and not UvFolk.armed(UvFolk.anims(st), ws).has(an)


# The view after opening animation an (idle when the style has no such one): what the style, weapon, anim and figure verbs write.
func view_for(st: String, ws: String, an: String, fig: String) -> Dictionary:
	var A := anims_of(st, ws)
	if not A.has(an):
		an = "idle"
	var mv := is_move(st, ws, an)
	var k := "%s|%s|%s" % [st, ws, an]
	var f := float(edited[k].fps) if edited.has(k) else float(A[an].get("fps", 12))
	var lp := bool(edited[k].loop) if edited.has(k) else bool(A[an].get("loop", false))
	return {style = st, wset = ws, anim = an, figure = fig, poses = frames_for(st, ws, an), frame_k = 0, shared = mv, fps = f, loop = lp}


const WANDERER := "res://Assets/uv/folk/figures/a-wanderer-ai.json"


# The doll the doc describes: its figure (the wanderer when none), material tags, species (and the species' body) and build. Bioforge's
# body wears it; the CLI exports from it.
func doll() -> UvDoll:
	var d := UvDoll.new()
	d.figure = figure if figure != "" else WANDERER
	d.material_tags = material_tags.duplicate(true)
	apply_body(d)
	return d


# The species and build onto a doll (as FolkBuildUi's species picker sets them: a species takes its body).
func apply_body(d: UvDoll) -> void:
	d.species = StringName(species)
	var own := StringName(UvDoll.new().body)  # a doll's own body (no species: back to it, so an undo is whole)
	d.body = StringName(String((FolkBuild.R()["species"][species] as Dictionary).get("body", own))) if species != "" else own
	d.build = build.duplicate()


# The figure an export draws: the doll's, in the style and weapon set open.
func fig() -> Dictionary:
	var f := doll().spec().duplicate()
	f["style"] = style
	if wset != "":
		f["weapon_set"] = wset
	return f


# The rig edit "Save animation" writes: the frames open as an animation of the style (BioforgeBody.save_anim, the save verb's CLI).
static func anim_save(st: String, an: String, frames: Array) -> Dictionary:
	return {"styles": {st: {"anims": {an: {"fps": 12, "loop": false, "frames": frames.map(func(p: Dictionary) -> Dictionary: return p.duplicate(true))}}}}}


# --- the paths ForgeLog reads and writes (pose:<k>:<joint>, px:<x>:<y>)

func _get(property: StringName) -> Variant:
	var s := String(property)
	if s.begins_with("pose:"):
		var parts := s.split(":")
		return raw(int(parts[1]), parts[2])
	if s.begins_with("px:"):
		var parts := s.split(":")
		return paint.get_pixel(int(parts[1]), int(parts[2]))
	return null


func _set(property: StringName, value: Variant) -> bool:
	var s := String(property)
	if s.begins_with("pose:"):
		var parts := s.split(":")
		set_joint(int(parts[1]), parts[2], value)
		return true
	if s.begins_with("px:"):
		var parts := s.split(":")
		paint.set_pixel(int(parts[1]), int(parts[2]), value)
		dirty["paint"] = true
		return true
	return false


# Joint j of frame k as it reads (a missing key: what it means).
func joint(k: int, j: String) -> Variant:
	var v: Variant = raw(k, j)
	return v if v != null else UNSET.get(j, DEFAULT.get(j))


# Joint j of frame k as the frame holds it: null when it has no such key (the path's value: an undo puts the key's absence back).
func raw(k: int, j: String) -> Variant:
	if k < 0 or k >= poses.size() or not POSE_KEYS.has(j):
		return null
	var p: Dictionary = poses[k]
	var spec: Array = POSE_KEYS[j]
	if spec.size() == 2:
		return float((p.get(spec[0], [0, 0]) as Array)[spec[1]])
	return p.get(spec[0])


func set_joint(k: int, j: String, v: Variant) -> void:
	if k < 0 or k >= poses.size() or not POSE_KEYS.has(j):
		return
	var p: Dictionary = poses[k]
	var spec: Array = POSE_KEYS[j]
	if spec.size() == 2:
		var limb: Array = (p.get(spec[0], [0, 0]) as Array).duplicate()
		limb[spec[1]] = float(v)
		p[spec[0]] = limb
	elif v == null or (UNSET.has(j) and ForgeLog.same(v, UNSET[j])):
		p.erase(spec[0])
	else:
		p[spec[0]] = ForgeLog.copy(v)
	_held()
	dirty["pose"] = true


# --- saving: what Bioforge's Save writes, for every animation held

# The rig edit (nested as folk.json nests it) that puts frames `changes` ({k: full pose}) into anim of style (or of weapon set wset, when the set
# has its own frames for it): Bioforge's Save frame for one frame, save_edits() for all.
static func anim_edit(st: String, ws: String, an: String, changes: Dictionary) -> Dictionary:
	var R := UvFolk.R()
	if ws != "" and (R["weapons"][ws]["anims"] as Dictionary).has(an) and (R["weapons"][ws]["anims"][an] as Dictionary).has("frames"):
		var frs: Array = (R["weapons"][ws]["anims"][an]["frames"] as Array).duplicate(true)
		for k: int in changes:
			if k < frs.size():
				frs[k] = changes[k]
		return {"weapons": {ws: {"anims": {an: {"frames": frs}}}}}
	var own: Dictionary = R["styles"][st].get("anims", {})
	var A := UvFolk.anims(st)
	if not own.has(an) and not A.has(an):  # a new one (built from idioms): whole
		var all: Array = changes.keys()
		all.sort()
		return {"styles": {st: {"anims": {an: {"fps": 12, "loop": false, "frames": all.map(func(k: int) -> Dictionary: return changes[k])}}}}}
	var a: Dictionary = own.get(an, A.get(an, {})).duplicate(true)
	for k: int in changes:
		if k < (a["frames"] as Array).size():
			a["frames"][k] = changes[k]
	return {"styles": {st: {"anims": {an: a}}}}


# A move's edit (the rig's moves, docs/folk/moves.md): the whole move, every frame as held, its keys a second and whether it loops, so a
# move made anew or of another length replaces what the rig had.
static func move_edit(an: String, frames: Array, f: float, lp: bool) -> Dictionary:
	var R := UvFolk.R()
	var was: Dictionary = (R.get("moves", {}) as Dictionary).get(an, {}) if R.get("moves") is Dictionary else {}
	var a := {"fps": f, "loop": lp, "frames": frames.map(func(p: Dictionary) -> Dictionary: return p.duplicate(true))}
	if was.has("title"):
		a["title"] = was["title"]
	return {"moves": {an: a}}


# Every frame held that differs from the rig, as one rig edit ({} when none does).
func edits() -> Dictionary:
	var out := {}
	for k: String in edited:
		var h: Dictionary = edited[k]
		if bool(h.get("shared", false)):  # a move: whole, when anything about it differs from the rig's
			var M: Variant = FolkMoves.R().get(h.anim)
			var was: Array = frames_of(h.style, h.wset, h.anim) if M is Dictionary else []
			var same: bool = M is Dictionary and ForgeLog.same(h.poses, was) and is_equal_approx(float(M.get("fps", 12)), float(h.fps)) \
					and bool(M.get("loop", false)) == bool(h.loop)
			if not same and not (h.poses as Array).is_empty():
				out = UvRig.merge(out, move_edit(h.anim, h.poses, h.fps, h.loop))
			continue
		var rig := frames_of(h.style, h.wset, h.anim)
		var changes := {}
		for i in (h.poses as Array).size():
			if i >= rig.size() or not ForgeLog.same(h.poses[i], rig[i]):
				changes[i] = (h.poses[i] as Dictionary).duplicate(true)
		if not changes.is_empty():
			out = UvRig.merge(out, anim_edit(h.style, h.wset, h.anim, changes))
	return out


func painted() -> bool:
	return paint.get_used_rect().get_area() > 0


# The painting as a piece file: <dir><id>-ai.png, its sidecar (the tones it used) and its SpritePart linking the PNG.
static func write_piece(img: Image, piece_slot: String, id: String, dir := "res://Assets/uv/pieces/folk/") -> String:
	var used := {}
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a > 0:
				for c2: Dictionary in UvFolk.R().get("colors", []):
					var m := String(c2["material"])
					var names := PartData.ramp_names(m)
					if not names.is_empty() and c in PartData.ramp(m, names[0]):
						used[m] = PartData.ramp(m, names[0]).map(func(t: Color) -> String: return "#" + t.to_html(false))
	var png := dir + id + "-ai.png"
	var side := {"title": id.replace("-", " ") + " ??", "ai": true, "kind": "piece", "rig": UvFolk.RIG, "slot": piece_slot, "materials": used}
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	img.save_png(png)
	var f := FileAccess.open(png.get_basename() + ".json", FileAccess.WRITE)
	f.store_string(JSON.stringify(side, " ") + "\n")
	f.close()
	# The piece links the PNG just written (as every hand-made piece's .tres does), not a copy of its pixels: ResourceSaver would embed an
	# image for a PNG not imported yet, and the copy would stop following the file. It loads once the editor reimports.
	var tres := FileAccess.open(png.get_basename() + ".tres", FileAccess.WRITE)
	tres.store_string('[gd_resource type="Resource" script_class="SpritePart" format=3]\n\n[ext_resource type="Script" path="%s" id="1_part"]\n[ext_resource type="Texture2D" path="%s" id="2_tex"]\n\n[resource]\nscript = ExtResource("1_part")\nslot = &"%s"\ntexture = ExtResource("2_tex")\ntitle = "%s"\nai = true\n' % [(SpritePart as Script).resource_path, png, piece_slot, side["title"]])
	tres.close()
	return png
