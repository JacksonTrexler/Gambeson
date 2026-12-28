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
var looping := false  # an emote that plays on until stopped (sleepy): stop() ends it
var loop_from := 0  # a looping emote's first looped step (after scaled()): sleep plays its doze once, then breathes between its last two
var strength := 1.0  # how strongly the playing effect plays (scaled())
var playing := ""  # the effect's name
var t := 0.0
var _alpha := 1.0
var _drawn := ""  # what it shows now (animation, frame, step, flip): a held pose redraws only when one changes


# Plays effect `name` (Assets/rigs/folk.json effects, or emotes) over `host`, dressed as `doll`, at `strength` (scaled(): 1 as written,
# less a smaller wince or cheer, more a bigger one). Nothing for a figure that isn't folk.
static func play(on: AnimatedSprite2D, as_doll: Paperdoll, name: String, at_strength := 1.0) -> FolkFx:
	var e := UvFolk.effect(name)
	if e.is_empty() or not on or not as_doll is UvDoll or not UvFolk.is_folk((as_doll as UvDoll).spec()):
		return null
	var fx := _made_on(on)
	if not fx.doll or fx.doll.signature() != (as_doll as UvDoll).signature():
		fx.doll = as_doll  # one dressed doll kept: its live frames are made once
	fx.host = on
	fx.playing = name
	fx.strength = clampf(at_strength, MIN_STRENGTH, MAX_STRENGTH)
	fx.steps = scaled(e.get("steps", []), fx.strength)
	if FolkCombat.reel_effect(name):  # a reel tips the head against its lean instead of pushing it back and up (docs/folk/combat.md)
		fx.steps = fx.steps.map(func(st: Dictionary) -> Dictionary: return FolkCombat.reeled(st))
	fx.looping = bool(e.get("loop", false))
	fx.loop_from = scaled_index(e.get("steps", []), int(e.get("loop_from", 0)), fx.strength)
	fx.fps = float(e.get("fps", 12)) * FolkRate.tempo_of((as_doll as UvDoll).spec(), name)  # the tempo (FolkRate.timed): an emote is as unhurried as the animations
	fx.t = 0.0
	fx._drawn = ""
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
			fx._drawn = ""
			fx._show()
		return null
	fx = _made_on(on)
	if not fx.doll or fx.doll.signature() != (as_doll as UvDoll).signature():
		fx.doll = as_doll
	fx.host = on
	fx.held = change.duplicate(true)
	fx._drawn = ""
	fx._show()
	return fx


# The effect on `on`, made if it has none. One that has finished is renamed as it goes (finish()), so it is never reused.
static func _made_on(on: AnimatedSprite2D) -> FolkFx:
	var fx: FolkFx = on.get_node_or_null(^"FolkFx")
	if not fx:
		fx = FolkFx.new()
		fx.name = &"FolkFx"
		fx.use_parent_material = true  # the host's shader (its saturation, a hit's red flash) shows on it too
		fx._alpha = on.self_modulate.a
		on.add_child(fx)
	return fx


const MIN_STRENGTH := 0.25
const MAX_STRENGTH := 2.0


# An effect's steps at a strength: its numbers (x, air, lean, turn, each limb angle, head, hat and gaze_add offsets, the hair's jostle,
# at most 2) times it, whole pixels rounded; the step marked "peak" held a frame longer from 1.25 and two from 1.75 (a big cheer lasts).
# Eyes, mouth, nose and look stay as written.
static func scaled(from: Array, k: float) -> Array:
	var out: Array = []
	for st: Dictionary in from:
		var c := {}
		for key: String in st:
			var v: Variant = st[key]
			if key == "peak":
				continue
			if key == "lean":
				c[key] = float(v) * k
			elif key in UvFolk.ADD:
				c[key] = roundi(float(v) * k)
			elif key in UvFolk.LIMBS:
				c[key] = (v as Array).map(func(a: Variant) -> float: return float(a) * k)
			elif key in ["head", "hat", "gaze_add"]:
				c[key] = (v as Array).map(func(a: Variant) -> int: return roundi(float(a) * k))
			elif key == "hair":
				var deg := clampi(roundi(float(v[1]) * k), 0, 2)
				if deg > 0:
					c[key] = [v[0], deg]
			else:
				c[key] = v
		var n := 1 + floori(maxf(k - 0.75, 0.0) * 2.0) if st.get("peak", false) else 1
		for i in n:
			out.append(c)
	return out


# Where original step n falls among an effect's steps scaled at k (its peaks held longer: scaled()).
static func scaled_index(from: Array, n: int, k: float) -> int:
	var at := 0
	for j in mini(n, from.size()):
		at += 1 + floori(maxf(clampf(k, MIN_STRENGTH, MAX_STRENGTH) - 0.75, 0.0) * 2.0) if (from[j] as Dictionary).get("peak", false) else 1
	return at


# Ends a playing effect on `on` (a looping emote: sleepy), keeping what is held.
static func stop(on: AnimatedSprite2D) -> void:
	var fx: FolkFx = on.get_node_or_null(^"FolkFx") if on else null
	if fx:
		fx.steps = []
		fx.looping = false
		fx._drawn = ""
		fx._show()


func _process(delta: float) -> void:
	t += delta * (host.speed_scale if host else 1.0)
	_show()


func _show() -> void:
	var i := int(t * fps)
	if looping and not steps.is_empty() and i >= steps.size():
		var lf := clampi(loop_from, 0, steps.size() - 1)
		i = lf + (i - lf) % (steps.size() - lf)
	if not host or (i >= steps.size() and held.is_empty()):
		finish()
		return
	var tree := _tree()
	var sub := 0  # on the live tree: the in-between toward the next step (a slow emote walks a pixel at a time between its steps)
	var subs := 1
	var nx := -1
	if tree and i < steps.size() and tree.fx_rate() > 0.0:
		subs = maxi(1, roundi(tree.fx_rate() / fps))
		nx = i + 1 if i + 1 < steps.size() else (clampi(loop_from, 0, steps.size() - 1) if looping else -1)
		var raw := t * fps
		sub = clampi(floori((raw - floorf(raw)) * subs), 0, subs - 1) if nx >= 0 else 0
	var drawn := "%s|%d|%d|%s|%d" % [host.animation, host.frame, i if i < steps.size() else -1, host.flip_h, sub]
	if drawn == _drawn:
		return
	var change := held.duplicate(true)
	if i < steps.size():
		change = UvFolk.pose_plus(change, steps[i]) if not change.is_empty() else steps[i]
	if tree:  # a unit on the live tree: the effect is a pose change the tree lays over what it plays (in-betweens and all); nothing drawn here
		var next := {}
		if sub > 0:
			next = UvFolk.pose_plus(held.duplicate(true), steps[nx]) if not held.is_empty() else steps[nx]
		tree.set_fx(change, next, float(sub) / float(subs))
		texture = null
		_drawn = drawn
		return
	var tex := doll.live_texture(host.animation, host.frame, change)
	if not tex:
		finish()
		return
	texture = tex
	_drawn = drawn
	centered = host.centered
	offset = host.offset
	flip_h = host.flip_h
	host.self_modulate.a = 0.0


# The live part tree drawing the host (Unit.folk_tree), if any.
func _tree() -> FolkTree:
	var t := host.get_node_or_null(^"FolkTree") as FolkTree if host else null
	return t if t and t.host == host else null


func finish() -> void:
	var tree := _tree()
	if tree:
		tree.set_fx({})
	if host:
		host.self_modulate.a = _alpha
	name = &"FolkFxDone"  # out of the way of the next play() this frame: a node queued for deletion would take the host's alpha with it
	visible = false
	set_process(false)
	queue_free()
