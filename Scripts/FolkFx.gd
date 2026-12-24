class_name FolkFx
extends Sprite2D

# A live effect on a folk figure (docs/sprite-components.md section 14): a wince or a lean away from a hit laid over whatever its sprite
# is playing. The sprite keeps animating underneath (a walk goes on); this draws the same frame re-posed by the effect's step (UvDoll.
# live_texture) in its place for the few frames the effect lasts, then hands back. Unit.wince() starts one.

var host: AnimatedSprite2D
var doll: UvDoll
var steps: Array = []
var held := {}  # a pose change kept on until let go (Unit.hold_pose: a gaze at a target, a tilted head, a wind in the hair); an effect lays over it
var fps := 12.0
var t := 0.0
var _alpha := 1.0


# Plays effect `name` (Assets/rigs/folk.json effects) over `host`, dressed as `doll`. Nothing for a figure that isn't folk.
static func play(on: AnimatedSprite2D, as_doll: Paperdoll, name: String) -> FolkFx:
	var e := UvFolk.effect(name)
	if e.is_empty() or not on or not as_doll is UvDoll or not UvFolk.is_folk((as_doll as UvDoll).spec()):
		return null
	var fx: FolkFx = on.get_node_or_null(^"FolkFx")
	if not fx:
		fx = FolkFx.new()
		fx.name = &"FolkFx"
		fx._alpha = on.self_modulate.a
		on.add_child(fx)
	if not fx.doll or fx.doll.signature() != (as_doll as UvDoll).signature():
		fx.doll = as_doll  # one dressed doll kept: its live frames are made once
	fx.host = on
	fx.steps = e.get("steps", [])
	fx.fps = float(e.get("fps", 12))
	fx.t = 0.0
	fx._show()
	return fx


# Keeps pose change `change` on `on` (any folk pose keys: gaze, tilt, gaze_add, hair, lean, head, an arm...) frame after frame, at run
# time, over whatever it plays, until hold(on, doll, {}) lets go. Effects still play over it.
static func hold(on: AnimatedSprite2D, as_doll: Paperdoll, change: Dictionary) -> FolkFx:
	if not on or not as_doll is UvDoll or not UvFolk.is_folk((as_doll as UvDoll).spec()):
		return null
	var fx: FolkFx = on.get_node_or_null(^"FolkFx")
	if change.is_empty():
		if fx:
			fx.held = {}
			fx._show()
		return null
	if not fx:
		fx = FolkFx.new()
		fx.name = &"FolkFx"
		fx._alpha = on.self_modulate.a
		on.add_child(fx)
	if not fx.doll or fx.doll.signature() != (as_doll as UvDoll).signature():
		fx.doll = as_doll
	fx.host = on
	fx.held = change.duplicate(true)
	fx._show()
	return fx


func _process(delta: float) -> void:
	t += delta * (host.speed_scale if host else 1.0)
	_show()


func _show() -> void:
	var i := int(t * fps)
	if not host or (i >= steps.size() and held.is_empty()):
		finish()
		return
	var change := held.duplicate(true)
	if i < steps.size():
		change = UvFolk.pose_plus(change, steps[i]) if not change.is_empty() else steps[i]
	var tex := doll.live_texture(host.animation, host.frame, change)
	if not tex:
		finish()
		return
	texture = tex
	centered = host.centered
	offset = host.offset
	flip_h = host.flip_h
	host.self_modulate.a = 0.0


func finish() -> void:
	if host:
		host.self_modulate.a = _alpha
	queue_free()
