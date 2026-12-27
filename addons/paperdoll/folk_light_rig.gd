class_name FolkLightRig
extends Node

# A dark map's lighting at run time (docs/folk/demo.md, FolkLight): gathers every light the units' tagged parts give off (FolkTree.lights)
# and the set pieces' (add_static) each frame, flickers them, and hands them to the three materials of the folk_lit shader: the map's
# (no rim), the units' lit parts (directional rim) and their glowing parts (full-bright). A tree registered here (add_tree) draws its
# parts with them.

const SHADER := preload("res://addons/paperdoll/shaders/folk_lit.gdshader")
const MAX := 32

@export var ambient := Color("#2a2c48")  # the night on the map
@export var unit_ambient := Color("#2a2c48")  # on the units' lit parts (light.unit_ambient, else the map's): moonlit, not black
@export var flicker_fps := 8.0
var map_mat := ShaderMaterial.new()
var unit_mat := ShaderMaterial.new()
var glow_mat := ShaderMaterial.new()
var trees: Array[FolkTree] = []
var statics: Array = []  # [{at: Vector2 world px, color, radius, power, flicker}]
var tick := 0
var manual := false  # stepped by hand (advance), as the capture does
var _t := 0.0


func _init() -> void:
	var C := FolkLight.C()
	if C.has("ambient"):
		ambient = Color(String(C["ambient"]))
	unit_ambient = FolkLight.unit_ambient() if C.has("unit_ambient") or C.has("ambient") else ambient
	for m: ShaderMaterial in [map_mat, unit_mat, glow_mat]:
		m.shader = SHADER
		m.set_shader_parameter("bands", float(C.get("bands", 4)))
		m.set_shader_parameter("glow_boost", float(C.get("glow_boost", 125)) / 100.0)
	for m: ShaderMaterial in [map_mat, unit_mat, glow_mat]:
		m.set_shader_parameter("gain", float(C.get("gain", 100)) / 100.0)
		m.set_shader_parameter("self_share", float(C.get("self", 35)) / 100.0)
		m.set_shader_parameter("most", float(C.get("most", 140)) / 100.0)
	var M: Dictionary = C.get("moon", {})
	if not M.is_empty():
		var md: Array = M.get("dir", [-1, -1])
		unit_mat.set_shader_parameter("moon", Color(String(M.get("color", "#000000"))))
		unit_mat.set_shader_parameter("moon_dir", Vector2(float(md[0]), float(md[1])))
	unit_mat.set_shader_parameter("rim", float(C.get("rim", 70)) / 100.0)
	unit_mat.set_shader_parameter("back", float(C.get("back", 30)) / 100.0)
	glow_mat.set_shader_parameter("glow", true)
	map_mat.set_shader_parameter("tint", float(C.get("tint", 0)) / 100.0)
	unit_mat.set_shader_parameter("tint", float(C.get("unit_tint", 0)) / 100.0)


# A tree lit by this rig: call before build() (or re-pose it after).
func add_tree(t: FolkTree) -> void:
	var lm := unit_mat.duplicate() as ShaderMaterial  # its own copy: its own lights reach it at self_share (owner = its index)
	var gm := glow_mat.duplicate() as ShaderMaterial
	lm.set_shader_parameter("self_id", float(trees.size()))
	gm.set_shader_parameter("self_id", float(trees.size()))
	t.lit_material = lm
	t.glow_material = gm
	trees.append(t)


# A light that stays put (a set piece's): world position and FolkLight spec keys, or tags ["light=#f0d070", "light_radius=40" ...].
func add_static(at: Vector2, tags: Variant) -> void:
	var s := {}
	if tags is Array:
		var T := {}
		for t: Variant in tags:
			var tx := String(t)
			var i := tx.find("=")
			T[tx if i < 0 else tx.substr(0, i)] = "" if i < 0 else tx.substr(i + 1)
		s = FolkLight.spec(T)
	else:
		s = (tags as Dictionary).duplicate()
	s["at"] = at
	s["part"] = "static"
	statics.append(s)


# The lights now: statics then every tree's, each power flickered (percent of full), strongest first, at most MAX.
func lights_now() -> Array:
	var all: Array = []
	for s: Dictionary in statics:
		all.append(s)
	for ti in trees.size():
		var t := trees[ti]
		if is_instance_valid(t) and t.is_visible_in_tree():
			for l: Dictionary in t.lights():
				l["owner"] = ti
				all.append(l)
	var out: Array = []
	for i in all.size():
		var l: Dictionary = (all[i] as Dictionary).duplicate()
		l["power"] = int(l["power"]) * FolkLight.flicker(int(l.get("flicker", 0)), tick, i) / 100
		out.append(l)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return absi(int(a["power"])) * int(a["radius"]) > absi(int(b["power"])) * int(b["radius"]))
	return out.slice(0, MAX)


func update() -> void:
	var L := lights_now()
	var A := PackedVector4Array()
	var B := PackedVector4Array()
	A.resize(MAX)
	B.resize(MAX)
	for i in L.size():
		var l: Dictionary = L[i]
		var at: Vector2 = l["at"]
		var c := Color(String(l["color"]))
		A[i] = Vector4(at.x, at.y, float(l["radius"]), float(l["power"]) / 100.0)
		B[i] = Vector4(c.r, c.g, c.b, float(l.get("owner", -1)))
	var mats: Array = [map_mat, unit_mat, glow_mat]
	for t in trees:
		if is_instance_valid(t):
			mats.append(t.lit_material)
			mats.append(t.glow_material)
	for m: ShaderMaterial in mats:
		m.set_shader_parameter("ambient", ambient if m == map_mat else unit_ambient)
		m.set_shader_parameter("light_count", L.size())
		m.set_shader_parameter("light_a", A)
		m.set_shader_parameter("light_b", B)


func advance(dt: float) -> void:
	_t += dt
	while _t >= 1.0 / flicker_fps:
		_t -= 1.0 / flicker_fps
		tick += 1
	update()


func _process(delta: float) -> void:
	if not manual:
		advance(delta)
