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
signal finished  # play(): a one-shot reached its last frame

# Isolated (a unit among units, Unit.live_folk): every part a child of the tree itself, in draw order, z_index 0, so the tree draws as one
# block wherever the tree sits in the scene and two overlapping units never interleave their parts (a z_index is relative to the tree
# only as an offset: parts of two trees at the same z would mix). The joints still move (joint(), tilt_part()); each part is placed at
# its joint's whole-pixel nudge. The parts use the parent's material (a unit's saturation shader and red hit flash).
@export var isolated := false
var host: AnimatedSprite2D  # follow(): the sprite whose animation and frame it shows (a unit's, its baked frames hidden)
var host_tables := {}  # the animations the host plays, as UvFolk.tables gives them: an animation's frame is a sub-frame to pose
var host_pad := 8  # columns each side of the host's frames past the cell (UvDoll.PAD)
var _host_key := ""
var _order: Array = []

var fig: Dictionary = {}
var ctx: Dictionary = {}
var current: Dictionary = {}  # the cut on show (FolkTreePose.cut)
var nudges: Dictionary = {}  # joint -> Vector2i: whole-pixel tilts laid over every pose (tilt_part)
var held: Dictionary = {}  # pose keys laid over every pose (hold): a head turned to look, a tilt
var injury: Dictionary = {}  # its injuries as pose keys laid over every pose (injure: dirt, blood, blood_nose, blood_mouth; folk_faces.gd)
var anim := ""
var fps := 12.0
var repeat := false  # play(): a one-shot plays over and over (a preview)
var inbetween_fps := -1.0  # drawings a second, in-betweens at whole-pixel steps between the keys: below 0 each animation's draw rate (FolkRate: the project's 10, the rig's per animation, auto), 0 keys only, above 0 this rate for all
var durs: Array = []  # play(): each drawing's length of time (seconds; key priority: FolkRate.steps)
var fx := {}  # a live effect's pose change laid over what it shows (FolkFx on a tree's host: a wince, an emote, a held gaze)
var fx_next := {}  # the effect's next step, and how far toward it it has come (0..1, whole in-between steps): the effect walks too
var fx_f := 0.0
var table := {}  # play(): the animation playing, as FolkTreePose.table_keys gives it
var _poses := {}  # follow(): a sub-frame (as text) -> its key pose (UvFolk.pose_of), once a look
var _lead: Variant = null  # the hair the animation before ended on, carried into this one's first key (FolkHair.follow's lead) till it moves on
var _lead_an := ""  # follow(): the host animation last shown
var _shown_hair: Variant = null  # follow(): the hair of the key pose last shown
var _sig := ""  # the figure as text: trees of one look share their cuts (_shared)
var fast_parts := {}  # fast_motion: tag part -> its degree (FolkRuntime.tagged), from the figure's part_tags
var ghost_parts := {}  # after_image: tag part -> "count:fade"
var smear_px := {}  # fast_motion's smear on show ({} when nothing moved fast): cell pixel -> Color
var ghosts: Array = []  # after_image's history, newest last: [Image, Transform2D]
var _smear: Sprite2D
var _ghost_sprites: Array[Sprite2D] = []
static var _shared := {}  # figure text -> {pose key -> cut}: every unit of a look poses each drawing once
const SHARED_MAX := 64
static var _cut_total := 0  # cuts all looks keep (FolkLive.cuts_all_max)
static var _use := 0  # a clock of drawings shown: each cut keeps when it last showed ("used"), the least recent go first
# The frame's budget for cold work (FolkLive.cut_budget_ms): a new pose cut, an in-between solved. Past it a unit following its sprite
# keeps what it shows (an in-between its key, if that's drawn) and tries again next frame; one that has waited cut_wait_frames goes first.
static var _b_frame := -1
static var _b_spent := 0  # usec of cold work this frame
static var _b_count := 0
static var _b_avg := 1500.0  # usec: a cold job's running mean (one is let in while it should still fit)
static var _b_starve := -9  # the last frame a drawing that had waited cut_wait_frames was refused: the next slot is such a one's
var _waited := 0  # frames this tree's wanted drawing has waited on the budget
var _wait_frame := -1
var _fb := ""  # the key whose drawing an in-between waiting last tried to show
var _denied := ""  # the host key whose drawing waits (sync_host: a retry while the budget's still spent costs nothing)
var playing := false
var lit_material: Material  # lighting (folk_light.gd): the lit parts' material (FolkLightRig sets it), the glowing parts' (glow_material)
var glow_material: Material
var _joints := {}  # joint name -> Node2D
var _sprites := {}  # layer name -> Sprite2D
var _cuts := {}  # pose key -> cut, with each layer's texture
var _shown_isolated := false  # isolated as the parts on show were laid out (pose skips a drawing already on show)
var _inbs := {}  # [key frame, next key frame, step, steps] as text -> the in-between pose (shared by a look, as _cuts)
var _rates := {}  # animation -> its draw rate, and [animation, key rate, draw rate] -> the drawings each key gets (FolkRate.steps); shared by a look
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
	_order = []
	_host_key = ""
	_poses = {}
	_forget_lead()
	current = {}
	fig = f
	_sig = JSON.stringify(f, "", true)
	if not _shared.has(_sig):
		if _shared.size() >= SHARED_MAX:
			_drop_all()
		_shared[_sig] = {"ctx": UvFolk.prepare(f), "cuts": {}, "inbs": {}, "rates": {}}
	ctx = _shared[_sig]["ctx"]
	_cuts = _shared[_sig]["cuts"]
	_inbs = _shared[_sig]["inbs"]
	_rates = _shared[_sig]["rates"]
	fast_parts = FolkRuntime.tagged(f, "fast_motion")
	ghost_parts = FolkRuntime.tagged(f, "after_image")
	smear_px = {}
	ghosts = []
	_smear = null
	_ghost_sprites.clear()
	var names: Array = FolkTreePose.PARENT.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return _depth(a) < _depth(b) or (_depth(a) == _depth(b) and a < b))
	for n: String in names:
		var j := Node2D.new()
		j.name = n
		var p := String(FolkTreePose.PARENT[n])
		(self if p == "" else _joints[p] as Node).add_child(j)
		_joints[n] = j
	pose(UvFolk.pose_of(fig, {"a": "idle", "k": 0}))


# Every shared drawing dropped (the rig changed: Bioforge.forget_rig).
static func forget() -> void:
	_drop_all()
	FolkTreePose.forget()
	FolkRate.forget()


static func _drop_all() -> void:
	_shared.clear()
	_cut_total = 0


# May a unit do cold work now (FolkLive.cut_budget_ms): the frame's first job always, then each that should still fit (the jobs' running
# mean); while a drawing has waited cut_wait_frames, only such a one (no unit starves behind the others' new drawings).
static func _budget_ok(waited: int) -> bool:
	if not _budget_open(waited):
		return false
	if waited >= int(FolkLive.of(&"cut_wait_frames")):
		_b_starve = -9
	return true


# Whether _budget_ok would let it (taking nothing; a starving drawing refused says so, for the next slot).
static func _budget_open(waited: int) -> bool:
	var ms := float(FolkLive.of(&"cut_budget_ms"))
	if ms <= 0.0:
		return true
	_b_tick()
	var starving := waited >= int(FolkLive.of(&"cut_wait_frames"))
	var ok := (starving or Engine.get_process_frames() - _b_starve > 1) and (_b_count == 0 or _b_spent + int(_b_avg) <= int(ms * 1000.0))
	if not ok and starving:
		_b_starve = Engine.get_process_frames()
	return ok


static func _b_tick() -> void:
	var f := Engine.get_process_frames()
	if f != _b_frame:
		_b_frame = f
		_b_spent = 0
		_b_count = 0


static func _spent(t0: int) -> void:
	_b_tick()
	var dt := Time.get_ticks_usec() - t0
	_b_spent += dt
	_b_count += 1
	_b_avg = lerpf(_b_avg, float(dt), 0.1)


# A look's cuts past FolkLive.cuts_max (or all looks' past cuts_all_max): the least recently shown half of them dropped (each cut holds a
# texture per part: kept unbounded, a busy fight of 40 looks ran into the renderer's texture limit).
func _trim() -> void:
	if _cuts.size() >= int(FolkLive.of(&"cuts_max")):
		_cut_total -= _halve(_cuts)
	if _cut_total >= int(FolkLive.of(&"cuts_all_max")):
		for sg: String in _shared:
			_cut_total -= _halve(_shared[sg]["cuts"])


static func _halve(cuts: Dictionary) -> int:
	var ks: Array = cuts.keys()
	ks.sort_custom(func(a: String, b: String) -> bool: return int(cuts[a].get("used", 0)) < int(cuts[b].get("used", 0)))
	var n := ks.size() / 2
	for i in n:
		cuts.erase(ks[i])
	return n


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
	_put(_merged(p, sub), sub, false)


# The pose with what lies over every pose: the figure's own keys under it, the held keys and injuries over it.
func _merged(p: Dictionary, sub: Dictionary) -> Dictionary:
	var own: Variant = fig.get("pose_keys")  # the figure's own face and stance keys under every pose (a gaunt knight's sunken eyes: lid, bags); an emote's win
	if own is Dictionary and not (own as Dictionary).is_empty():
		var q: Dictionary = (own as Dictionary).duplicate(true)
		q.merge(p, true)
		p = q
	if not held.is_empty():
		var was := FolkTreePose.head_shift(p, sub) if p.has("at_neck") else Vector2i.ZERO
		p = p.duplicate(true)
		p.merge(held, true)
		if p.has("at_neck"):  # an in-between's walked head stays where it walked under a held look, tilt or turn
			var d := FolkTreePose.head_shift(p, sub) - was
			p["at_neck"] = [int(p["at_neck"][0]) - d.x, int(p["at_neck"][1]) - d.y]
	if not injury.is_empty():
		p = p.duplicate(true)
		p.merge(injury, true)
	return p


# Show a merged pose, cut once a look. budget: a cold cut waits on the frame's budget; cached_only: only a pose cut already. False: not
# shown, nothing changed.
func _put(p: Dictionary, sub: Dictionary, budget: bool, cached_only := false) -> bool:
	var key := JSON.stringify([p, sub], "", true)
	if not _cuts.has(key):
		if cached_only or (budget and not _budget_ok(_waited)):
			return false
		var t0 := Time.get_ticks_usec()
		_trim()
		var c := FolkTreePose.cut(fig, ctx, p, sub)
		for L: Dictionary in c["layers"]:
			_texture(L)
		_cuts[key] = c
		_cut_total += 1
		_spent(t0)
	var prev := current
	current = _cuts[key]
	_use += 1
	current["used"] = _use
	if is_same(prev, current) and _shown_isolated == isolated:
		return true  # the same drawing (an in-between that hasn't reached the next whole pixel): nothing on show changes
	_show()
	var fp := FolkCombat.fast(fast_parts, sub)  # a flourish's spin smears the main item, tagged or not (docs/folk/combat.md)
	if not (fp.is_empty() and ghost_parts.is_empty()) and not is_same(prev, current):
		_motion(prev, fp)
	elif fp.is_empty() and _smear:
		smear_px = {}
		_smear.visible = false
	return true


# The runtime motion tags on the new drawing (docs/folk/runtime.md): fast_motion's smear on the parts that moved fast since the last one
# (FolkRuntime.smear; nothing when they didn't), after_image's ghosts of the tagged parts where they were the last few drawings (each
# fainter, at the place the tree was then: a unit's ghosts trail it across the field), shown only while they differ from now.
func _motion(prev: Dictionary, fp: Dictionary) -> void:
	smear_px = {}
	for part: String in fp:
		var sm := FolkRuntime.smear(fig, prev, current, part, int(fp[part]))
		for k: Vector2i in sm:
			if not smear_px.has(k) or (smear_px[k] as Color).a < (sm[k] as Color).a:
				smear_px[k] = sm[k]
	if smear_px.is_empty():
		if _smear:
			_smear.visible = false
	else:
		if not _smear:
			_smear = Sprite2D.new()
			_smear.name = "fast_motion"
			_smear.centered = false
			_smear.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			_smear.use_parent_material = true
			add_child(_smear)
		var lo := Vector2i(1 << 20, 1 << 20)
		var hi := -lo
		for k: Vector2i in smear_px:
			lo = lo.min(k)
			hi = hi.max(k)
		var img := Image.create_empty(hi.x - lo.x + 1, hi.y - lo.y + 1, false, Image.FORMAT_RGBA8)
		for k: Vector2i in smear_px:
			img.set_pixelv(k - lo, smear_px[k])
		_smear.texture = ImageTexture.create_from_image(img)
		_smear.offset = Vector2(lo)
		_smear.z_index = 4096 if not isolated else 0
		_smear.visible = true
		move_child(_smear, -1)
	if ghost_parts.is_empty():
		return
	var conf := FolkRuntime.ghost_conf(String(ghost_parts.values()[0]))
	var parts := {}
	for part: String in ghost_parts:
		parts[part] = true
	var now := FolkRuntime.ghost_image(current, parts)
	ghosts.append([now, global_transform if is_inside_tree() else transform])
	while ghosts.size() > int(conf.x) + 1:
		ghosts.pop_front()
	while _ghost_sprites.size() < int(conf.x):
		var g := Sprite2D.new()
		g.name = "after_image_%d" % _ghost_sprites.size()
		g.centered = false
		g.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		g.top_level = true
		g.visible = false
		add_child(g)
		_ghost_sprites.append(g)
	var tr: Transform2D = ghosts[-1][1]
	for i in _ghost_sprites.size():
		var g := _ghost_sprites[i]
		var at := ghosts.size() - 2 - i
		if at < 0 or not FolkRuntime.trails(ghosts[at][0], now, (ghosts[at][1] as Transform2D).origin.distance_to(tr.origin)):
			g.visible = false
			continue
		g.texture = ImageTexture.create_from_image(ghosts[at][0])
		g.global_transform = ghosts[at][1] if is_inside_tree() else ghosts[at][1]
		g.modulate = Color(1, 1, 1, snappedf(pow(conf.y / 100.0, i + 1), 0.05))
		g.z_index = -1 if not isolated else 0
		g.visible = true
		move_child(g, 0)  # behind the parts


# Which ghosts show now: [Image, opacity] oldest first (render_fx, the tests).
func ghosts_shown() -> Array:
	var out: Array = []
	for i in range(_ghost_sprites.size() - 1, -1, -1):
		var g := _ghost_sprites[i]
		if g.visible and g.texture:
			out.append([g.texture.get_image(), g.modulate.a])
	return out


# The tree as one cell image with its motion tags drawn: the ghosts (oldest first, at their opacity, in the cell), the parts, the smear.
func render_fx() -> Image:
	var img := Image.create_empty(int(UvFolk.R()["cell"]), int(UvFolk.R()["cell"]), false, Image.FORMAT_RGBA8)
	for g: Array in ghosts_shown():
		var gi: Image = g[0]
		for y in gi.get_height():
			for x in gi.get_width():
				var c := gi.get_pixel(x, y)
				if c.a8 > 0:
					img.set_pixel(x, y, img.get_pixel(x, y).blend(Color(c.r, c.g, c.b, c.a * float(g[1]))))
	var top := render()
	img.blend_rect(top, Rect2i(Vector2i.ZERO, top.get_size()), Vector2i.ZERO)
	for k: Vector2i in smear_px:
		if k.x >= 0 and k.y >= 0 and k.x < img.get_width() and k.y < img.get_height():
			img.set_pixelv(k, img.get_pixelv(k).blend(smear_px[k]))
	return img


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


# Its injuries shown over every pose from now on ({} heals them all): dirt 0..3, blood 0..3, blood_nose, blood_mouth (folk_faces.gd).
func injure(keys: Dictionary) -> void:
	if keys == injury:
		return
	injury = keys.duplicate(true)
	_host_key = ""
	if host:
		sync_host()
	elif not _frames.is_empty():
		_pose_frame(_frames[_i])


# Play an animation at a draw rate (drawings a second; below 0 its own: draw_rate()): its key poses with whole-pixel in-betweens, every key
# at its own time and the in-betweens filling the time between (key priority, FolkTreePose.table_schedule), the animation as long as its
# keys. Any name a unit plays (UvFolk.tables: "attacking", "attack!", "staff.cast", a style's own) or its stem (FolkTreePose.table_keys).
func play(a: String, rate := -1.0) -> void:
	var lead: Variant = (_frames[_i][0] as Dictionary).get("hair") if _i < _frames.size() else null  # the hair settles across the seam
	table = FolkTreePose.table_keys(fig, a, {}, lead)
	anim = a
	if rate < 0.0:
		rate = draw_rate(a)
	fps = rate
	_frames = []
	durs = []
	for d: Dictionary in FolkTreePose.table_schedule(fig, table, rate):
		_frames.append([d["pose"], d["sub"]])
		durs.append(float(d["dur"]))
	_start()


# Play an animation as exactly n frames, shown rate frames a second (evenly: a key may fall between two frames).
func play_frames(a: String, n: int, rate := 12.0) -> void:
	if table.is_empty() or anim != a:
		table = FolkTreePose.table_keys(fig, a)
	anim = a
	fps = rate
	durs = []
	_frames = FolkTreePose.table_timeline(fig, table, n)
	_start()


func _start() -> void:
	_i = 0
	_t = 0.0
	playing = true
	set_process(true)
	_pose_frame(_frames[0])


# Whether the animation playing loops (a one-shot stops on its last frame and says so: finished).
func loops() -> bool:
	return bool(table.get("loop", true))


func _pose_frame(f: Array) -> void:
	if fx.is_empty():
		pose(f[0], f[1])
		return
	var p: Dictionary = (f[0] as Dictionary).duplicate()
	p.erase("at")  # an effect over a preview's in-between: on the eased pose (the walk was the keys' alone)
	p.erase("at_neck")
	pose(UvFolk.pose_plus(p, fx), f[1])


# A live effect's pose change over what it shows ({} lets go): FolkFx plays on a tree this way. next, f: its next step and how far
# toward it the effect has come (0..1), so a slow emote (a doze at 4 steps a second) walks between its steps a pixel at a time.
func set_fx(change: Dictionary, next := {}, f := 0.0) -> void:
	if change == fx and next == fx_next and f == fx_f:
		return
	fx_next = next.duplicate(true) if f > 0.0 and next != change else {}
	fx_f = f if not fx_next.is_empty() else 0.0
	fx = change.duplicate(true)
	_host_key = ""
	if host:
		sync_host()
	elif not _frames.is_empty():
		_pose_frame(_frames[_i])


func frame_count() -> int:
	return _frames.size()


func frame_index() -> int:
	return _i


# Move on by dt seconds (the demo and the capture step it by hand).
func advance(dt: float) -> void:
	if _frames.is_empty():
		return
	_t += dt
	var moved := false
	while _t >= _dur() - 1e-6:
		_t -= _dur()
		_i += 1
		if _i >= _frames.size():
			if not loops() and not repeat:
				_i = _frames.size() - 1
				playing = false
				finished.emit()
				break
			_i = 0
			looped.emit()
		moved = true
	if moved:
		_pose_frame(_frames[_i])


# How long the drawing on show lasts (seconds).
func _dur() -> float:
	return float(durs[_i]) if _i < durs.size() else 1.0 / maxf(fps, 0.01)


# The draw rate of an animation on this tree (drawings a second; 0 keys only): inbetween_fps when set, else FolkRate's (the figure's, the
# rig's per animation, the project's; auto from the keys), worked out once a look.
func draw_rate(a: String) -> float:
	if inbetween_fps >= 0.0:
		return inbetween_fps
	if not _rates.has(a):
		_rates[a] = FolkRate.rate_of(fig, a, FolkTreePose.table_keys(fig, a, host_tables))
	return _rates[a]


# The rate a live effect (FolkFx) walks between its steps at: inbetween_fps when set, else the project's (auto: the bounds' middle).
func fx_rate() -> float:
	if inbetween_fps >= 0.0:
		return inbetween_fps
	var p: Variant = FolkRate.project()
	if p is String:
		var b := FolkRate.bounds()
		return roundf((b.x + b.y) / 2.0)
	return float(p)


# The drawings each key frame of a host's animation gets at its draw rate (key priority, FolkRate.steps): an, its key frames' lengths
# (the sprite's frame durations over its rate, keys a second), whether it loops.
func host_steps(an: String) -> Array:
	var fr: Array = (host_tables.get(an, {}) as Dictionary).get("frames", [])
	var sf := host.sprite_frames if is_instance_valid(host) else null
	if fr.is_empty() or not sf or not sf.has_animation(an):
		return []
	var rate := sf.get_animation_speed(an) * (absf(host.get_playing_speed()) if host.is_playing() else 1.0)
	var D := draw_rate(an)
	var k := "%s|%s|%s" % [an, rate, D]
	if not _rates.has(k):
		var d: Array = []
		for i in fr.size():
			d.append((sf.get_frame_duration(an, i) if i < sf.get_frame_count(an) else 1.0) / maxf(rate, 0.01))
		var mins: Array = []
		for sub: Dictionary in fr:
			mins.append(int(sub.get("draw", 1)))
		_rates[k] = FolkRate.steps(d, bool((host_tables[an] as Dictionary).get("loop", false)), D, mins, FolkRate.most_of(fig, fr), FolkRate.spared(fr))
	return _rates[k]


func _process(delta: float) -> void:
	if host:
		sync_host()
	elif playing:
		advance(delta)


# Show what a sprite plays, frame for frame (a unit's AnimatedSprite2D: its timing, lead-ins, flourishes and fallbacks stay its own), as
# live parts: the sprite's animation and frame are a sub-frame of tables (UvFolk.tables of the same figure), posed as UvFolk.frame poses
# it, so the tree shows the baked frame's pixels; flipped as the sprite is. While a live effect (FolkFx) draws over the sprite, it hides.
func follow(s: AnimatedSprite2D, tables: Dictionary, pad := 8) -> void:
	isolated = true
	use_parent_material = true
	if is_instance_valid(host) and host != s:
		_unhook(host)
	host = s
	for sig: Signal in [s.frame_changed, s.animation_changed, s.sprite_frames_changed]:  # posed the moment the sprite moves on, not a frame late
		if not sig.is_connected(sync_host):
			sig.connect(sync_host)
	host_tables = tables
	host_pad = pad
	_host_key = ""
	_forget_lead()
	playing = false
	set_process(true)
	sync_host()


# Nothing carried into the next animation's first key (a rebuilt or re-followed tree, or one hidden since the last drawing).
func _forget_lead() -> void:
	_lead = null
	_lead_an = ""
	_shown_hair = null


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		_forget_lead()  # a hidden tree's last hair is stale by the time it shows again (a different animation starts clean)


func _unhook(s: AnimatedSprite2D) -> void:
	for sig: Signal in [s.frame_changed, s.animation_changed, s.sprite_frames_changed]:
		if sig.is_connected(sync_host):
			sig.disconnect(sync_host)


func _exit_tree() -> void:
	if is_instance_valid(host) and is_queued_for_deletion():
		_unhook(host)


# The host's key frame (its animation and frame), and between it and the next one the in-between its progress has reached, at the
# animation's draw rate with key priority (host_steps: a walk of 8 keys at 16 a second drawn at 10 a second draws its keys and nothing
# between; an idle of 8 keys at 6 a second at 10 draws 1, 2, 2, 1 ... drawings a key), each joint a pixel at a time
# (FolkTreePose.inbetween). The host keeps every rule of when and what (Unit.animate); the tree draws how. A key frame shows exactly what
# the baked frame would.
func sync_host() -> void:
	if not is_instance_valid(host):
		host = null
		return
	var an := String(host.animation)
	var fr: Array = (host_tables.get(an, {}) as Dictionary).get("frames", [])
	if fr.is_empty():
		visible = false
		return
	var i := clampi(host.frame, 0, fr.size() - 1)
	if an != _lead_an:  # a new animation: its first key carries on the hair the last one ended on (FolkHair.follow's lead)
		_lead = _shown_hair if _lead_an != "" else null
		_lead_an = an
	elif i > 0:
		_lead = null
	var steps := 1
	var step := 0
	var j := -1
	if host.is_playing() and host.sprite_frames and host.sprite_frames.has_animation(host.animation) and draw_rate(an) > 0.0:
		var rate := host.sprite_frames.get_animation_speed(host.animation) * absf(host.get_playing_speed())
		var S := host_steps(an) if rate > 0.0 else []
		if i < S.size():
			steps = int(S[i])
			step = clampi(floori(host.frame_progress * steps), 0, steps - 1)
		j = i + 1 if i + 1 < fr.size() else (0 if bool((host_tables[an] as Dictionary).get("loop", false)) else -1)
	if j < 0:
		step = 0
	var key := "%s|%d|%d/%d|%s|%s|%s|%s|%s|%s" % [an, i, step, steps, host.flip_h, host.offset, host.centered, fx.hash(), fx_next.hash(), fx_f]
	if key == _denied and key != _host_key and not _budget_open(_waited):
		_wait_tick()
	elif key != _host_key:
		var sub: Dictionary = fr[i]
		var p: Variant = _host_pose(fr, i, j, step, steps, fx, true)
		if p != null and not fx_next.is_empty():  # an effect between two of its steps: from this drawing with the one toward the next
			var q: Variant = _host_pose(fr, i, j, step, steps, fx_next, true)
			if q == null:
				p = null
			elif q != p:
				var k := JSON.stringify([fr[i], fr[j] if step > 0 else {}, step, steps, fx, fx_next, fx_f, held, injury, p.get("hair")], "", true)
				if not _inbs.has(k):
					if not _budget_ok(_waited):
						p = null
					else:
						var t0 := Time.get_ticks_usec()
						if _inbs.size() >= int(FolkLive.of(&"inbs_max")):
							_inbs.clear()
						_inbs[k] = FolkTreePose.inbetween(fig, p, q, fx_f, sub, sub)
						_spent(t0)
				if p != null:
					p = _inbs[k]
		var shown := p != null and _put(_merged(p, sub), sub, true)
		if shown:
			_host_key = key
			_shown_hair = (p as Dictionary).get("hair")
			_waited = 0
			_denied = ""
			_fb = ""
			if step == 0 and fx.is_empty():
				_fill_clock(i)
		else:  # past the frame's budget: an in-between shows its key while it waits (if drawn), else what's on show stays
			_denied = key
			_wait_tick()
			var fb := "%s|%d|%d|%d" % [an, i, fx.hash(), injury.hash()]
			if step > 0 and fb != _fb and FolkLive.of(&"inbetweens_wait"):
				_fb = fb  # (tried once a key: what it shows doesn't change while it waits)
				var kp: Dictionary = _host_pose(fr, i, -1, 0, 1, fx)
				_put(_merged(kp, sub), sub, true, true)
		var cell := int(UvFolk.R()["cell"])
		var fw := cell + 2 * host_pad
		var left := (-fw / 2.0 if host.centered else 0.0) + host.offset.x
		var top := (-cell / 2.0 if host.centered else 0.0) + host.offset.y
		scale.x = -1.0 if host.flip_h else 1.0
		position = Vector2(left + fw - host_pad if host.flip_h else left + host_pad, top)
	visible = true


func _wait_tick() -> void:
	if Engine.get_process_frames() != _wait_frame:
		_wait_frame = Engine.get_process_frames()
		_waited += 1


# The host's drawing with a live effect's change on it: key frame i, or the in-between step of steps toward key frame j (the effect on both
# keys first, so its change walks with the rest). budget: a cold in-between waits on the frame's budget (null: not now).
func _host_pose(fr: Array, i: int, j: int, step: int, steps: int, change: Dictionary, budget := false) -> Variant:
	var an := String(host.animation) if is_instance_valid(host) else ""
	var p := _key_pose(fr[i], an, i)
	if not change.is_empty():
		p = UvFolk.pose_plus(p, change)
	if step > 0:
		var q := _key_pose(fr[j], an, j)
		if not change.is_empty():
			q = UvFolk.pose_plus(q, change)
		if q != p:
			return _inbetween(fr[i], fr[j], p, q, step, steps, change, budget)
	return p


# FolkTreePose.inbetween of two key poses, once a look (the joints' whole-pixel solve is the costly part of a frame that's drawn already).
# budget: a cold solve waits on the frame's budget (null: not now).
func _inbetween(si: Dictionary, sj: Dictionary, p: Dictionary, q: Dictionary, step: int, steps: int, change := {}, budget := false) -> Variant:
	var k := JSON.stringify([si, sj, step, steps, change, p.get("hair")], "", true)  # (a first key's hair carries a lead)
	if not _inbs.has(k):
		if budget and not _budget_ok(_waited):
			return null
		var t0 := Time.get_ticks_usec()
		if _inbs.size() >= int(FolkLive.of(&"inbs_max")):
			_inbs.clear()
		_inbs[k] = FolkTreePose.inbetween(fig, p, q, FolkTreePose.ease_t(si, float(step) / float(steps)), si, sj)
		_spent(t0)
	return _inbs[k]


func _key_pose(sub: Dictionary, an := "", i := -1) -> Dictionary:
	if an != "" and i >= 0 and FolkDepth.on():  # a key of the host's animation: its depth choices settled along that animation's keys
		var ak := "@" + an + ("|%s" % [_lead] if _lead != null else "")
		if not _poses.has(ak):
			var fr: Array = (host_tables.get(an, {}) as Dictionary).get("frames", [])
			var ps: Array = []
			for f: Dictionary in fr:
				ps.append(UvFolk.pose_of(fig, f))
			FolkDepth.settle(fig, ps, bool((host_tables.get(an, {}) as Dictionary).get("loop", false)))
			FolkHair.follow(fig, ps, fr, bool((host_tables.get(an, {}) as Dictionary).get("loop", false)), _lead)  # the hair along the keys (folk_hair.gd)
			FolkTreePose.hair_follow(ps, bool((host_tables.get(an, {}) as Dictionary).get("loop", false)))  # (as table_keys: then no hair snap)
			_poses[ak] = ps
		var P: Array = _poses[ak]
		if i < P.size():
			return P[i]
	var k := JSON.stringify(sub, "", true)
	if not _poses.has(k):
		_poses[k] = UvFolk.pose_of(fig, sub)
	return _poses[k]


# A timing track's blank frame (FolkRuntime.clock) given this key frame's drawing once, for what reads the sprite's texture (a portrait,
# a ghost of it as it falls, a stack's echo): the tree still draws; the sprite stays hidden.
func _fill_clock(i: int) -> void:
	var sf := host.sprite_frames
	if not sf or not sf.has_animation(host.animation) or i >= sf.get_frame_count(host.animation):
		return
	var t := sf.get_frame_texture(host.animation, i)
	if t == null or not t.has_meta(&"folk_blank"):
		return
	var cell := int(UvFolk.R()["cell"])
	var img := Image.create_empty(cell + 2 * host_pad, cell, false, Image.FORMAT_RGBA8)
	img.blit_rect(render(), Rect2i(0, 0, cell, cell), Vector2i(host_pad, 0))
	sf.set_frame(host.animation, i, ImageTexture.create_from_image(img), sf.get_frame_duration(host.animation, i))


# The tree as one cell image: its parts put down in draw order where the nodes show them (with the nudges).
func render() -> Image:
	return FolkTreePose.render(current, nudges)


# The lights its parts give off now (lighting tags, folk_light.gd): [{part, at (Vector2, world px), color, radius, power, flicker}].
func lights() -> Array:
	var out: Array = []
	for l: Dictionary in current.get("lights", []):
		var w := l.duplicate()
		var at: Vector2 = l["at"]
		var part := String(l.get("part", ""))
		var nd := part if nudges.has(part) else ""
		if nd != "":
			at += Vector2(nudges[nd] as Vector2i)
		w["at"] = global_transform * at
		out.append(w)
	return out


func _texture(L: Dictionary) -> void:
	var px: Dictionary = L["px"]
	if px.is_empty():
		return
	var made: Variant = L.get("tex_of")  # a dressed bone's pixels another cut drew already (FolkTreePose.cut): its texture too
	if made is Dictionary and (made as Dictionary).has("tex"):
		L["tex"] = made["tex"]
		L["at"] = made["at"]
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
	if made is Dictionary:
		made["tex"] = L["tex"]
		made["at"] = lo


func _show() -> void:
	_shown_isolated = isolated
	var J: Dictionary = current["joints"]
	for n: String in _joints:
		var p := String(FolkTreePose.PARENT[n])
		var at: Vector2i = J.get(n, Vector2i.ZERO)
		var base: Vector2i = J.get(p, Vector2i.ZERO) if p != "" else Vector2i.ZERO
		(_joints[n] as Node2D).position = Vector2(at - base + (nudges.get(n, Vector2i.ZERO) as Vector2i))
	var seen := {}
	var order: Array = []  # isolated: the parts shown, in draw order
	for L: Dictionary in current["layers"]:
		if not L.has("tex"):
			continue
		var nm: String = L["name"]
		seen[nm] = true
		var sp: Sprite2D = _sprites.get(nm)
		var parent: Node2D = self if isolated else _joints[String(L["node"])]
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
		sp.visible = true
		if lit_material and not isolated:
			sp.material = glow_material if L.get("glow", false) and glow_material else lit_material
		if isolated:
			sp.use_parent_material = true
			sp.offset = Vector2(L["at"] as Vector2i)
			sp.position = Vector2(FolkTreePose.nudge_of(String(L["node"]), nudges))
			sp.z_index = 0
			order.append(sp)
			continue
		sp.offset = Vector2((L["at"] as Vector2i) - (J.get(String(L["node"]), Vector2i.ZERO) as Vector2i))
		sp.position = Vector2.ZERO
		sp.z_index = int(L["z"])
	for nm: String in _sprites:
		if not seen.has(nm):
			(_sprites[nm] as Sprite2D).visible = false
	if isolated and order != _order:  # children draw in child order: the shown parts last, in this pose's order
		for sp: Sprite2D in order:
			move_child(sp, -1)
		_order = order
