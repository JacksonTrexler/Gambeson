class_name FolkSpiritFx
extends Node2D

# The spirits' and the siphon's effects at run time (docs/folk/spirits.md, FolkSpirit): the glow by power round a unit (a tree or a plain
# sprite, the Starman's own art), the siphon tethers' glitter between units, a siphoned unit's pallor (its materials' pallor uniform) and
# slowing (speed_of: the factor its owner plays it at). Whole pixels only: each halo pixel and mote is a 1 x 1 rect at a whole-pixel place,
# stepped at the effect's own tick (glow.fps, tether.fps), never sliding between ticks. Halos and motes are light: drawn additively
# (a CanvasItemMaterial in add mode, unlit), so a glow brightens what is under it instead of tinting it.

var glows: Array = []  # [{target: Node2D, node: Node2D (its halo, a child of target), level, seed, inner, outer, px}]
var tethers: Array = []  # [{src: Callable -> Vector2 (world px), dst: Callable -> Vector2, seed, on: bool}]
var pale := {}  # Node -> pallor step (set_pallor)
var add_material := CanvasItemMaterial.new()
var manual := false
var glow_tick := 0
var tether_tick := 0
var _gt := 0.0
var _tt := 0.0
var _motes: Array = []


func _init() -> void:
	z_index = 3000  # the glitter over everything on the field
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = add_material


# A glow round `target` at a level (FolkSpirit.level of its power). Its drawing: a FolkTree's render, a Sprite2D's texture.
func add_glow(target: Node2D, lv: int, seed := 0, inner := "", outer := "") -> Dictionary:
	var n := Node2D.new()
	n.name = "spirit_glow"
	n.z_index = -1
	n.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	n.material = add_material
	target.add_child(n)
	var g := {"target": target, "node": n, "level": lv, "seed": seed, "inner": inner, "outer": outer, "px": {}}
	n.draw.connect(_draw_halo.bind(g))
	glows.append(g)
	_halo(g)
	return g


func set_level(g: Dictionary, lv: int) -> void:
	g["level"] = lv
	_halo(g)


# A tether from the siphoned unit (src: its world point now) to the siphoning one (dst). Shown while on.
func add_tether(src: Callable, dst: Callable, seed := 0) -> Dictionary:
	var t := {"src": src, "dst": dst, "seed": seed, "on": true}
	tethers.append(t)
	_tether()
	return t


# A siphoned unit's pallor: its lit and glowing materials (a FolkTree's, or any CanvasItem's ShaderMaterial) take the step.
func set_pallor(target: Node, steps: int) -> void:
	pale[target] = steps
	var mats: Array = []
	if target is FolkTree:
		mats = [(target as FolkTree).lit_material, (target as FolkTree).glow_material]
	elif target is CanvasItem:
		mats = [(target as CanvasItem).material]
	for m: Variant in mats:
		if m is ShaderMaterial:
			(m as ShaderMaterial).set_shader_parameter("pallor", FolkSpirit.pallor_amount(steps))


# The playback factor of a unit by its pallor (1 untouched).
func speed_of(target: Node) -> float:
	return FolkSpirit.speed(int(pale.get(target, 0)))


static func drawing(target: Node2D) -> Dictionary:
	if target is FolkTree:
		var t := target as FolkTree
		return {} if t.current.is_empty() else FolkSpirit.opaque(t.render())
	if target is Sprite2D and (target as Sprite2D).texture:
		var s := target as Sprite2D
		var img := s.texture.get_image()
		img.convert(Image.FORMAT_RGBA8)
		var P := FolkSpirit.opaque(img)
		if s.centered:
			var o := Vector2i(img.get_width() / 2, img.get_height() / 2)
			var out := {}
			for k: Vector2i in P:
				out[k - o] = true
			return out
		return P
	return {}


func _halo(g: Dictionary) -> void:
	var t: Node2D = g["target"]
	var off := Vector2i(roundi((t as Sprite2D).offset.x), roundi((t as Sprite2D).offset.y)) if t is Sprite2D else Vector2i.ZERO
	var on := drawing(t)
	var px := FolkSpirit.halo(on, int(g["level"]), glow_tick, int(g["seed"]), String(g["inner"]), String(g["outer"]))
	if off != Vector2i.ZERO:
		var moved := {}
		for k: Vector2i in px:
			moved[k + off] = px[k]
		px = moved
	g["px"] = px
	(g["node"] as Node2D).queue_redraw()


func _draw_halo(g: Dictionary) -> void:
	var n: Node2D = g["node"]
	var P: Dictionary = g["px"]
	for k: Vector2i in P:
		n.draw_rect(Rect2(Vector2(k), Vector2.ONE), P[k])


func _tether() -> void:
	_motes = []
	for t: Dictionary in tethers:
		if bool(t["on"]):
			_motes.append_array(FolkSpirit.motes((t["src"] as Callable).call(), (t["dst"] as Callable).call(), tether_tick, int(t["seed"])))
	queue_redraw()


func _draw() -> void:
	var inv := global_transform.affine_inverse()
	for m: Array in _motes:
		var p: Vector2 = inv * Vector2(m[0] as Vector2i)
		draw_rect(Rect2(p.floor(), Vector2.ONE), m[1])


# Moves the effects on by dt: the glow's tick (glow.fps), the tethers' (tether.fps).
func advance(dt: float) -> void:
	var S := FolkSpirit.starman()
	var gf := float((S.get("glow", {}) as Dictionary).get("fps", 8))
	var tf := float((S.get("tether", {}) as Dictionary).get("fps", 12))
	_gt += dt
	_tt += dt
	while _gt >= 1.0 / gf - 1e-6:
		_gt -= 1.0 / gf
		glow_tick += 1
	while _tt >= 1.0 / tf - 1e-6:
		_tt -= 1.0 / tf
		tether_tick += 1
	for g: Dictionary in glows:
		if is_instance_valid(g["target"]):
			_halo(g)
	_tether()


func _process(delta: float) -> void:
	if not manual:
		advance(delta)
