@tool
class_name FolkTree
extends Node2D

# A folk unit as a live tree of parts (docs/folk/tree.md; Jackson, 2026-12-25: "godot/engine composition tree: helm/hair sandwich
# (dangly front) over head over neck over torso sandwich ... arms attached at shoulders ... torso is connected to pelvis ... connected
# to legs (upper leg, knee anchor connected to lower leg) connected to feet/boots. each part can tilt"). Each part is a Sprite2D on a
# joint Node2D; joints nest as the body does (pelvis > torso > neck > head, torso > shoulder > elbow > wrist, pelvis > hip > knee >
# ankle), so a nudge on a joint moves it and all it carries by whole pixels. Draw order is each sprite's z_index (back hair lowest, the
# far arm under the torso, the near arm over it, the torso's collar over the neck, the head's layers, the helmet on top).
#
# build(fig) takes a folk figure (the dictionaries UvFolk.prepare takes); pose(p) shows a folk pose (folk.json frame keys); play(anim,
# fps) plays an animation's key poses with in-betweens at whole-pixel steps (FolkTreePose.timeline), at any frame rate. The cell is
# drawn with its top-left at this node's origin (32 x 32, the ground row at y 30, the body's middle at x 16).

signal looped

var fig: Dictionary = {}
var ctx: Dictionary = {}
var current: Dictionary = {}  # the cut on show (FolkTreePose.cut)
var nudges: Dictionary = {}  # joint -> Vector2i: whole-pixel tilts laid over every pose (tilt_part)
var held: Dictionary = {}  # pose keys laid over every pose (hold): a head turned to look, a tilt
var anim := ""
var fps := 12.0
var playing := false
var _joints := {}  # joint name -> Node2D
var _sprites := {}  # layer name -> Sprite2D
var _cuts := {}  # pose key -> cut, with each layer's texture
var _frames: Array = []
var _i := 0
var _t := 0.0


func _ready() -> void:
	set_process(playing)


# Make the tree for a figure: its joints, nested, and nothing drawn until a pose.
func build(f: Dictionary) -> void:
	for c in get_children():
		remove_child(c)
		c.free()
	_joints.clear()
	_sprites.clear()
	_cuts.clear()
	current = {}
	fig = f
	ctx = UvFolk.prepare(f)
	var names: Array = FolkTreePose.PARENT.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return _depth(a) < _depth(b) or (_depth(a) == _depth(b) and a < b))
	for n: String in names:
		var j := Node2D.new()
		j.name = n
		var p := String(FolkTreePose.PARENT[n])
		(self if p == "" else _joints[p] as Node).add_child(j)
		_joints[n] = j
	pose(UvFolk.pose_of(fig, {"a": "idle", "k": 0}))


static func _depth(n: String) -> int:
	var d := 0
	while String(FolkTreePose.PARENT.get(n, "")) != "":
		n = FolkTreePose.PARENT[n]
		d += 1
	return d


func joint(n: String) -> Node2D:
	return _joints.get(n)


# Show one pose. sub: look, eyes, grip, gleam, weapon (as UvFolk.frame's sub-frame keys).
func pose(p: Dictionary, sub := {}) -> void:
	if not held.is_empty():
		p = p.duplicate(true)
		p.merge(held, true)
	var key := JSON.stringify([p, sub], "", true)
	if not _cuts.has(key):
		var c := FolkTreePose.cut(fig, ctx, p, sub)
		for L: Dictionary in c["layers"]:
			_texture(L)
		_cuts[key] = c
	current = _cuts[key]
	_show()


# A whole-pixel tilt on a joint, carried by the parts it holds (a head nudged back in a run, a shoulder dropped): kept over every pose.
func tilt_part(n: String, d: Vector2i) -> void:
	if d == Vector2i.ZERO:
		nudges.erase(n)
	else:
		nudges[n] = d
	if not current.is_empty():
		_show()


# Pose keys kept over every pose (look: turn -2..2, tilt 0..15, gaze), as Unit.hold_pose keeps them on a unit. {} lets go.
func hold(change: Dictionary) -> void:
	held = change.duplicate(true)


# Play an animation at a frame rate: its key poses with whole-pixel in-betweens, as many frames as the rate fits in the keys' time.
func play(a: String, rate := 12.0) -> void:
	play_frames(a, FolkTreePose.frames_at(fig, a, rate), rate)


# Play an animation as exactly n frames, shown rate frames a second.
func play_frames(a: String, n: int, rate := 12.0) -> void:
	anim = a
	fps = rate
	_frames = FolkTreePose.timeline(fig, a, n)
	_i = 0
	_t = 0.0
	playing = true
	set_process(true)
	pose(_frames[0])


func frame_count() -> int:
	return _frames.size()


func frame_index() -> int:
	return _i


# Move on by dt seconds (the demo and the capture step it by hand).
func advance(dt: float) -> void:
	if _frames.is_empty():
		return
	_t += dt
	var step := 1.0 / fps
	var moved := false
	while _t >= step - 1e-6:
		_t -= step
		_i += 1
		if _i >= _frames.size():
			_i = 0
			looped.emit()
		moved = true
	if moved:
		pose(_frames[_i])


func _process(delta: float) -> void:
	if playing:
		advance(delta)


# The tree as one cell image: its parts put down in draw order where the nodes show them (with the nudges).
func render() -> Image:
	return FolkTreePose.render(current, nudges)


func _texture(L: Dictionary) -> void:
	var px: Dictionary = L["px"]
	if px.is_empty():
		return
	var lo := Vector2i(1 << 20, 1 << 20)
	var hi := -lo
	for k: Vector2i in px:
		lo = Vector2i(mini(lo.x, k.x), mini(lo.y, k.y))
		hi = Vector2i(maxi(hi.x, k.x), maxi(hi.y, k.y))
	var img := Image.create_empty(hi.x - lo.x + 1, hi.y - lo.y + 1, false, Image.FORMAT_RGBA8)
	for k: Vector2i in px:
		img.set_pixelv(k - lo, px[k])
	L["tex"] = ImageTexture.create_from_image(img)
	L["at"] = lo


func _show() -> void:
	var J: Dictionary = current["joints"]
	for n: String in _joints:
		var p := String(FolkTreePose.PARENT[n])
		var at: Vector2i = J.get(n, Vector2i.ZERO)
		var base: Vector2i = J.get(p, Vector2i.ZERO) if p != "" else Vector2i.ZERO
		(_joints[n] as Node2D).position = Vector2(at - base + (nudges.get(n, Vector2i.ZERO) as Vector2i))
	var seen := {}
	for L: Dictionary in current["layers"]:
		if not L.has("tex"):
			continue
		var nm: String = L["name"]
		seen[nm] = true
		var sp: Sprite2D = _sprites.get(nm)
		var parent: Node2D = _joints[String(L["node"])]
		if sp == null:
			sp = Sprite2D.new()
			sp.name = nm.replace(":", "_")
			sp.centered = false
			sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			parent.add_child(sp)
			_sprites[nm] = sp
		elif sp.get_parent() != parent:
			sp.reparent(parent, false)
		sp.texture = L["tex"]
		sp.offset = Vector2((L["at"] as Vector2i) - (J.get(String(L["node"]), Vector2i.ZERO) as Vector2i))
		sp.position = Vector2.ZERO
		sp.z_index = int(L["z"])
		sp.visible = true
	for nm: String in _sprites:
		if not seen.has(nm):
			(_sprites[nm] as Sprite2D).visible = false
