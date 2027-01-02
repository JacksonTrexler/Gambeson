class_name Overlay
extends Node2D

# What the HUD marks on the battlefield, drawn between the map and the units: the hovered tile, the
# selected unit, the leader and its party, allies taking orders and how far orders reach, where the
# selected unit can walk and the move being planned, the foe a click would attack, an armed skill's
# reach and targets, tiles where something is only suspected, debris hiding units left, disturbed
# earth and the star lattice.
# Floating numbers and sleepers' "zZ" go on `top`, above the units; walking is animated here too.

const FLOOD := Color(0.15, 0.4, 0.85)  # a Flood's wash
const TILE := 32.0
const CASTER_SIZE := 0.05  # tiles a point of the caster's size adds to a skill's range (Battle.skill_range()), drawn as its circle
const TARGET_SIZE := 0.02  # and of the target's
const STEP_TIME := 0.07  # seconds per tile when a unit walks
const JUMP_TIME := 0.9  # a step over a ledge taken as a jump takes the jump's length, at most this (docs/folk/moves.md)
const GOLD := Ui.GOLD
const MOVE := Ui.MOVE
const FOE := Ui.FOE
const FRIEND := Ui.FRIEND
const ZONE := Color("#5b3f9e")
const DUBIOUS := Color("#b39ddb")
const DEBRIS := Color("#c9a66b")
const EARTH := Color("#8a6a45")
const STAR := Color("#bfe3ff")  # the star lattice: panes and their links
const STARPOWER := Color("#ffe48a")
const LEAF := [Color("#7d9a3c"), Color("#a3842f"), Color("#5f7d33"), Color("#b0662e")]  # leaves' greens and browns
# The reach shading strength over a kind of ground (&"safe", &"unsure", &"bad"; Tuning/look.tres).
static func _shade(kind: StringName) -> float:
	var t := LookTuning.current()
	return t.shade_safe if kind == &"safe" else (t.shade_unsure if kind == &"unsure" else t.shade_bad)


const GLASS := Color("#cfeaff")
const PIP := 2.0  # a pip of AP or movement on a unit's bars (_pips()): its size, with one pixel between
const PIPS := 8  # as many as fit over its bars
const PREF_EVERY := 1.0  # s between reads of the reticle's Reduce motion pref (a file read)
const DESATURATE := preload("res://Scenes/UI/desaturate.gdshader")

var hud: HUD
var top: Node2D
var _guesses: TickCounter  # the circle of guesses left by the hovered forecast (_guess_counter())
var _guesses_by: Variant = null  # [viewer, kind] it counts: another's count is shown, not ticked
var _recent: Dictionary[Unit, Array] = {}  # [time, how many] to stack numbers popping together
var _walks: Dictionary[Unit, Tween] = {}
var _walk_len: Dictionary[Unit, float] = {}  # each walk's length, in seconds at speed 1 (walking_left())
var _floats: Array[Tween] = []  # the floating numbers' tweens, hurried with the walks
var _speed := 1.0  # how fast walks run (HUD.speed(): the hurry key)
var _dice := RandomNumberGenerator.new()  # spinning dice, kept off the global RNG
var fog: Sprite2D  # the fog of war (fog_of_war()): a pixel a tile over the map's used rect, above this, below the units
var _fog_img: Image
var _weather_imgs: Array[Image] = []  # ...and the pixels they last showed
var _weather_rect := Rect2i()
var _weather_px: Array[Sprite2D] = []  # darkness (black) and haze (white) as cell pictures through the ground's masks, behind this (_weather_pictures)
var memory: TileMapLayer  # the explored ground out of sight, frozen to the look last seen (fog_of_war()): a copy of the map's cells, over it
var memory_ground: TileMapLayer  # ...and of the Ground layer's display cells (Battle.ground), clipped to the frozen cells (_memory_clip)
var memory_over: TileMapLayer  # ...and of its Over layer's (a Flood as last seen), over memory_ground in the same clip
var _memory_clip: FogMask.Clip  # lays the frozen cells, soft-edged (FogMask.lay); memory_ground, its child, shows only inside them (clip_children)
var _frozen: Dictionary[Vector2i, bool] = {}  # cells frozen onto memory / memory_ground
var _ghost: Dictionary[Vector2i, Dictionary] = {}  # cell -> {layers, trodden, marks}: its ground effects as last seen, drawn while it's out of sight (_freeze())
var _fog_rect := Rect2i()
var _fog_key := []  # the side's eyes (cells and ranges) the fog was last drawn for
var _fog_clear: Dictionary[Vector2i, bool] = {}  # the tiles drawn clear (in sight) last time
# The targeting reticles (Reticle; docs/plans/w89-reticle.md): the HUD sets the list, each {cell: Vector2i, fill: float 0..1,
# colors: Array[Color], state: &"hover" | &"filling" | &"held" | &"locked" | &"invalid"}; setting it redraws.
var reticles: Array = []:
	set(v):
		_note_reticles(v)
		reticles = v
		queue_redraw()
var reticles_on: CanvasItem  # the node the reticles were last drawn on (`top`, above the units: a test asks)
var reduce_motion := false  # the Reduce motion pref (read every PREF_EVERY s): no swell, shrink or pulse on a reticle, colour changes only
var _ground_avg := {}  # [tile source, atlas coords] -> average Color of that tile (or null): what a reticle's halo is judged against
var _clock := 0.0  # s this has run: when a reticle locked is told from it
var _locked_at: Dictionary[Vector2i, float] = {}  # cell -> _clock when its reticle locked (the flash and pulse run from it)
var _shown: Dictionary[Vector2i, Dictionary] = {}  # cell -> its reticle in the list as set
var _gone: Dictionary[Vector2i, Dictionary] = {}  # ...and one that left the list, kept: a cancel shrinks it as it was
var _bursts: Array[Dictionary] = []  # commits and cancels playing: {cell, reticle, kind, age}
var _pref_in := 0.0


func _process(delta: float) -> void:
	if hud and hud.battle and hud.command:
		_weather_pictures(hud.battle)
	_tick_reticles(delta)
	queue_redraw()  # selection pulses
	if top:
		top.queue_redraw()


func _draw() -> void:
	if not hud or not hud.command:
		return
	var b := hud.battle
	var cmd := hud.command
	var sel := hud.selected
	var pulse := 0.6 + 0.4 * sin(Time.get_ticks_msec() / 1000.0 * 4.0)
	var mine := hud.my_turn()
	var loud := hud.suspicious_marks or hud.high_contrast  # accessibility: a plain, bold ? on every suspicious tile
	var eye := hud.eyes()
	for c in hud.dubious:
		_suspect_mark(c, DUBIOUS, pulse, loud, eye.suspects(c) if eye else 0)
	for c in hud.suspect:  # concealed ground it suspects is more than it looks: a translucent ? placeholder
		_suspect_mark(c, GOLD, pulse, loud, eye.suspects(c) if eye else 0)
	_heights(b)
	_layers(b)
	_weather(b)
	_lattice(b, pulse)
	for c in b.marks:
		if _sighted(c):
			for m: Battle.Mark in b.marks[c]:
				if m in hud.tile_view(c).marks:  # only what the player's side makes out
					_mark(c, m)
	for c in _ghost:
		for m: Battle.Mark in _ghost[c].marks:
			_mark(c, m)
	for c in b.debris:
		if hud.tile_view(c).net >= 0:
			_debris(c)
	if hud.hover != HUD.NOWHERE:
		draw_rect(_rect(hud.hover, 0.5), Color(1, 1, 1, 0.3), false, 1.0)
	if hud.pads and hud.pads.cell != HUD.NOWHERE:  # the pad's cursor (PadControls)
		_brackets(_rect(hud.pads.cell, 1.0), Color(GOLD, 0.7 + 0.3 * pulse), 5.0, 2.0)
	if hud.focus_cell != HUD.NOWHERE:  # held up for a look (HUD.focus())
		_brackets(_rect(hud.focus_cell, 0.5), Color(1, 1, 1, 0.5 + 0.4 * pulse), 4.0)
	if mine:
		for u in b.members(cmd.faction()):
			if u != cmd.leader and cmd.can_order(u) and u not in cmd.ordered:
				draw_rect(_rect(u.cell, 2), Color(HUD.shade(cmd.faction().primary), 0.22))
		if sel and sel.faction == cmd.faction() and not hud.aiming():
			var at := _center(cmd.leader.cell)
			_ring(at, (cmd.reach() + 0.5) * TILE, Color(1, 1, 1, 0.3), false)
			_ring(at, (floorf(cmd.party_reach()) + 0.5) * TILE, Color(GOLD, 0.35), true)
	if not hud.reach.is_empty() and not hud.aiming():
		_draw_reach(sel)
	if not hud.plan.is_empty():
		_draw_plan(sel)
	if hud.charge != HUD.NOWHERE:
		_odds_brackets(hud.charge, &"" if hud.risk.has("band") else hud.odds(hud.hovered), FOE if hud.foe(hud.unit_seen(hud.charge)) else FRIEND, pulse)
	_gap(sel)
	for c in hud.hunch_marks:  # whom the selected unit's hunches prefer (HUD._hunch_slot()): a dashed ring in the hunch colour
		if _sighted(c):
			_ring(_center(c), TILE * 0.62, Color(SkillSlot.HUNCH, 0.45 + 0.25 * pulse), true)
	if sel and hud.aiming():
		_draw_targeting(sel, hud.armed, pulse)
	if sel and hud.picking():
		_draw_picks(pulse)
	for c in hud.traps:
		_caltrop(c, GOLD if hud.traps[c] else FOE)
	for u in cmd.party:
		_badge(u.cell, false)
	if cmd.leader.is_alive():
		_badge(cmd.leader.cell, true)
	if sel and sel.is_alive():
		_draw_suggestion(hud.suggestion)
		_brackets(_rect(sel.cell, 0.5), Color(GOLD if hud.known(sel) else Color.WHITE, pulse), 7.0)



# Tiles the selected unit expects to reach, shaded by how the ground is judged (HUD.ground()),
# with a line around the area.
# A ? marking a suspicious tile: faint and tinted by default, bold and fuller in high-contrast /
# "mark suspicious" mode (an overlay stands in for a real grit texture for now).
func _suspect_mark(c: Vector2i, tint: Color, pulse: float, loud: bool, stacks := 0) -> void:
	draw_rect(_rect(c, 2), Color(tint, 0.2 if loud else 0.12))
	var a := (0.85 if loud else 0.25) + 0.2 * pulse
	draw_string(ThemeDB.fallback_font, _center(c) + Vector2(-3, 4), "?", HORIZONTAL_ALIGNMENT_CENTER, 6,
			12 if loud else 10, Color(tint if not loud else Color(1, 1, 1), a))
	if stacks > 1:  # how suspicious it has grown of the tile (a Clairvoyance ping adds one a turn): a small count in the corner
		draw_string(ThemeDB.fallback_font, _rect(c).position + Vector2(TILE - 6, 8), str(stacks), HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color(1, 1, 1, 0.5 + 0.3 * pulse))


func _draw_reach(sel: Unit) -> void:
	var inside := func(c: Vector2i) -> bool: return c in hud.reach or c == sel.cell
	var sides := [[Vector2i.UP, 0, 1], [Vector2i.RIGHT, 1, 2], [Vector2i.DOWN, 2, 3], [Vector2i.LEFT, 3, 0]]
	var dark := HudTuning.current().dear_darken
	for c in hud.reach:
		var r := _rect(c)
		var kind: StringName = hud.grounds.get(c, &"safe")
		var col: Color = HUD.GROUND[kind]
		if hud.dearer(hud.reach[c]):  # past its dex AP: a step costs more of the shared AP
			col = col.darkened(dark)
		draw_rect(r.grow(-1), Color(col, _shade(kind)))
		var corners := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
		for s in sides:
			if not inside.call(c + s[0]):
				draw_line(corners[s[1]], corners[s[2]], Color(MOVE, 0.7), 1.0)


# What the selected unit would prefer (Suggestion): a pulsing, subtle glow on the tile it would move to and on the foe and the ally it would use
# its offensive and supportive skills on. Brightness, rate and colours: Tuning/suggestion.tres.
func _draw_suggestion(sg: Suggestion) -> void:
	var t := SuggestionTuning.current()
	if sg == null or not t.enabled or sg.empty():
		return
	var wave := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * TAU * t.pulse_rate)
	var a := t.intensity * sg.share * (t.floor_share + (1.0 - t.floor_share) * wave)
	var glows := []
	if sg.tile != null:
		glows.append([sg.tile, t.tile_color])
	if sg.foe and is_instance_valid(sg.foe) and sg.foe.is_alive():
		glows.append([sg.foe.cell, t.foe_color])
	if sg.friend and is_instance_valid(sg.friend) and sg.friend.is_alive():
		glows.append([sg.friend.cell, t.friend_color])
	for g in glows:
		var r := _rect(g[0], 1.0)
		draw_rect(r, Color(g[1], a))
		_brackets(_rect(g[0], 1.0), Color(g[1], minf(a * 2.2, 1.0)), 4.0, 1.0)


func _draw_plan(sel: Unit) -> void:
	var path: Array = hud.plan.path
	var ln: Array = hud.plan.line
	var costs: Array = hud.plan.get("costs", [])
	var dear := MOVE.darkened(HudTuning.current().dear_darken)  # a step past its dex AP, on the dearer shared AP (HUD.dearer())
	var tint: Array[Color] = []
	var spent := 0.0
	for i in ln.size():
		spent += costs[i] if i < costs.size() else 0.0
		tint.append(dear if hud.dearer(spent) else MOVE)
	var prev := _center(sel.cell)
	for i in ln.size():
		var p := _center(ln[i])
		var kept := i < path.size()
		if kept and hud.grounds.get(ln[i], &"safe") == &"unsure":  # a step it can't count on: dashed
			draw_dashed_line(prev, p, Color(tint[i], 0.85), 1.5, 3.0)
		else:
			draw_line(prev, p, Color(tint[i], 0.85) if kept else Color(FOE, 0.3), 1.5 if kept else 1.0)
		prev = p
	for i in ln.size():
		var kept := i < path.size()
		draw_circle(_center(ln[i]), 2.0 if kept else 1.5, tint[i] if kept else Color(FOE, 0.45))
	if not path.is_empty():
		_brackets(_rect(path[-1], 2), MOVE, 5.0)


func _draw_targeting(sel: Unit, s: Skill, pulse: float) -> void:
	var b := hud.battle
	var col := GOLD if s.dual else (FOE if s.hostile else FRIEND)
	if s.on_tile():
		_ring(_center(sel.cell), b.area_reach(sel, s) * TILE, Color(GOLD, 0.6), true)
		var c := hud.hover
		if c != HUD.NOWHERE and hud.why_not(sel, s, c) == "":
			if s.behaviour(&"trap"):
				_brackets(_rect(c, 1.5), Color(GOLD, pulse), 6.0)
				_caltrop(c, Color(GOLD, 0.5 + 0.3 * pulse))
			elif s.behaviour(&"observe"):  # what it would look over: wis mod (at least 1) + rank tiles around c
				_ring(_center(c), (maxi(sel.mod(&"wisdom"), 1) + sel.rank(s)) * TILE, Color(FRIEND, 0.4 + 0.3 * pulse), false)
				_brackets(_rect(c, 1.5), Color(FRIEND, pulse), 6.0)
			elif s.behaviour(&"cone"):  # the cone itself; whoever stands in it glows (HUD.caught)
				for at in s.footprint(b, sel, c):
					draw_rect(_rect(at, 1), Color(ZONE, 0.22))
			else:
				var levels := _levels(b, sel, s, c)
				for at in levels:
					draw_rect(_rect(at, 1), Color(ZONE, 0.18 + 0.12 * levels[at]))
				if levels.is_empty():  # a one-tile cast with no footprint (jump, summon, guard): the tile itself
					_brackets(_rect(c, 1.5), Color(col, pulse), 6.0)
		return
	_ring(_center(sel.cell), b.skill_range(sel, s) * TILE, Color(col, 0.55), true)
	for u in hud.marked:
		var mark := (FOE if hud.foe(u) else FRIEND) if s.dual else col
		_brackets(_rect(u.cell, 1.5), Color(mark, pulse), 6.0)
		if u.cell == hud.hover:
			draw_rect(_rect(u.cell, 1.5), Color(mark, 0.18))


# The levels an area skill would lay about c, for its preview: its behaviours' own (levels(): zone, layer - their Pattern), and
# level 1 on any other tile of its footprint (Skill.footprint(): fireball, flamewall, a star tile placed).
func _levels(b: Battle, sel: Unit, s: Skill, c: Vector2i) -> Dictionary[Vector2i, int]:
	var out: Dictionary[Vector2i, int] = {}
	var cast := b.cast_of(sel, s, null, sel.rank(s), s.hostile)
	for x in s.behaviours:
		if x and x.has_method(&"levels"):
			var lv: Dictionary = x.call(&"levels", cast, c)
			for at: Vector2i in lv:
				out[at] = maxi(out.get(at, 0), lv[at])
	for at in s.footprint(b, sel, c):
		if at not in out:
			out[at] = 1
	return out


# The foes picked by hand (HUD.picked): brackets and their number, of the most the skill takes.
func _draw_picks(pulse: float) -> void:
	for t in hud.preview():  # nothing picked yet: the default targets, faint
		_brackets(_rect(t.cell, 1.5), Color(FOE, 0.25 + 0.15 * pulse), 6.0, 1.0)
	for i in hud.picked.size():
		var at: Vector2i = hud.picked[i].cell
		_brackets(_rect(at, 1.5), Color(FOE, 0.6 + 0.4 * pulse), 6.0)
		draw_string(ThemeDB.fallback_font, _rect(at).position + Vector2(TILE - 7, TILE - 3), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(1, 0.55, 0.5))


# The target's brackets say how likely the hit is (HUD.odds()): solid likely, broken even, faint
# unlikely; wavering (jittering, pulsing) when its Defense can't be made out. Not an attack: solid.
func _odds_brackets(c: Vector2i, band: StringName, col: Color, pulse: float) -> void:
	var r := _rect(c, 1.5)
	draw_rect(r, Color(col, 0.15))
	match band:
		&"even":
			var arm := 6.0
			_brackets(r, Color(col, 0.9), arm * 0.45)  # each arm broken in two
			var corners := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
			var dirs := [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]
			for i in 4:
				var o: Vector2 = corners[i]
				draw_line(o + Vector2(dirs[i].x * arm * 0.7, 0), o + Vector2(dirs[i].x * arm, 0), Color(col, 0.9), 1.5)
				draw_line(o + Vector2(0, dirs[i].y * arm * 0.7), o + Vector2(0, dirs[i].y * arm), Color(col, 0.9), 1.5)
		&"unlikely":
			_brackets(r, Color(col, 0.35), 6.0, 1.0)
		&"unknown":
			var t := Time.get_ticks_msec() / 1000.0
			var j := Vector2(sin(t * 9.0), cos(t * 7.0)) * 1.2
			_brackets(Rect2(r.position + j, r.size), Color(col, 0.35 + 0.5 * pulse), 6.0)
		_:
			_brackets(r, Color(col, pulse), 6.0)


# A target just out of reach: the gap shows as two rings, the skill's reach around the unit and a
# ring around the target.
func _gap(sel: Unit) -> void:
	var it := hud.hovered
	if not sel or it.is_empty() or not it.skill or not (it.target is Unit) or it.target == sel:
		return
	var out: bool = (it.kind == &"use" and not it.ready and it.why == "Out of reach") or (it.kind == &"refuse" and it.why == "Out of reach")
	var reach_tiles := hud.battle.skill_range(sel, it.skill, it.target)
	if not out:  # in reach, or a walk away from being: a near miss from where the unit stands still shows
		_near_miss(sel, it.target, reach_tiles)
		return
	_ring(_center(sel.cell), reach_tiles * TILE, Color(FOE, 0.55), true)
	_ring(_center(it.target.cell), TILE * 0.6, Color(FOE, 0.75), false)
	_near_miss(sel, it.target, reach_tiles)


# A miss by less than Luck.MARGIN tiles, where luck decides: each unit's circle at the size it adds to
# the range (Battle.skill_range(): 0.05 a point of the caster's, 0.02 of the target's), the margin as a
# dashed ring past the reach ring (bright if the caster is the luckier, so it rounds in), and the gap
# itself, a short line from the reach ring's edge to the target's circle.
func _near_miss(sel: Unit, target: Unit, reach_tiles: float) -> void:
	var a := _center(sel.cell)
	var b := _center(target.cell)
	var gap := a.distance_to(b) / TILE - reach_tiles
	if gap <= 0.0 or gap >= Luck.MARGIN:
		return
	var lucky := sel.luck - target.luck > 0
	var col := Color(FOE, 0.6 if lucky else 0.3)
	var rt := target.stat(&"size") * TARGET_SIZE * TILE
	_ring(a, sel.stat(&"size") * CASTER_SIZE * TILE, col, false)
	_ring(b, rt, col, false)
	_ring(a, (reach_tiles + Luck.MARGIN) * TILE, col, true)
	var dir := (b - a).normalized()
	draw_dashed_line(a + dir * reach_tiles * TILE, b - dir * rt, Color(FOE, 0.5), 1.0, 2.0)


# The tile's centre in this node's space (the map sits at the battle's origin, as this does).
func _center(c: Vector2i) -> Vector2:
	return hud.battle.map.position + hud.battle.map.map_to_local(c)


func _rect(c: Vector2i, inset := 0.0) -> Rect2:
	var half := TILE / 2.0 - inset
	return Rect2(_center(c) - Vector2(half, half), Vector2(half, half) * 2.0)


func _brackets(r: Rect2, col: Color, arm := 6.0, w := 1.5) -> void:
	var corners := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	var dirs := [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]
	for i in 4:
		draw_line(corners[i], corners[i] + Vector2(dirs[i].x * arm, 0), col, w)
		draw_line(corners[i], corners[i] + Vector2(0, dirs[i].y * arm), col, w)


func _ring(at: Vector2, radius: float, col: Color, dashed: bool) -> void:
	if not dashed:
		draw_arc(at, radius, 0.0, TAU, 72, col, 1.0)
		return
	var n := maxi(int(TAU * radius / 5.0), 8)
	for i in range(0, n, 2):
		draw_arc(at, radius, TAU * i / n, TAU * (i + 1) / n, 3, col, 1.0)


# The fog of war over what side f's sight doesn't reach (Battle.sight_cells(), the same reach as its
# reads: in_range()): ground never seen dark, ground seen once (Battle.explored) dimmed, in sight clear.
# Redrawn only when the side's eyes move or change (a key of their cells and ranges), and then only the
# tiles that changed; the whole used rect is filled only when it changes (a pocket, the Meadows growing).
# Hidden where sight isn't limited.
func fog_of_war(b: Battle, f: Faction) -> void:
	if not b.sight or f == null:
		if fog:
			fog.hide()
		if b.ground:
			b.ground.show_only(null)
		return
	var key := []
	for a in b.members(f):
		key.append([a.cell, b.perception_range(a)])
	var rect := b.map.get_used_rect()
	if fog and fog.visible and key == _fog_key and rect == _fog_rect:
		return
	_fog_key = key
	var now := b.sight_cells(f)
	if fog == null:
		fog = FogMask.picture(&"Fog")  # each cell's shade blended into its neighbours' by the ground's edge masks: no square edge (wt2b-art)
		get_parent().add_child(fog)
		get_parent().move_child(fog, get_index() + 1)
	fog.show()
	if memory == null:
		memory = TileMapLayer.new()
		memory.name = &"Memory"
		memory.tile_set = b.map.tile_set
		memory.texture_filter = b.map.texture_filter
		memory.material = ShaderMaterial.new()
		memory.material.shader = DESATURATE
		(memory.material as ShaderMaterial).set_shader_parameter(&"saturation", LookTuning.current().memory_saturation)
		get_parent().add_child(memory)
		get_parent().move_child(memory, get_index())
	memory.position = b.map.position
	if b.ground and memory_ground == null:
		_memory_clip = FogMask.Clip.new(&"MemoryClip")  # the frozen cells with the ground's soft edge (FogMask.lay), as the fog and Over's sight clip
		memory_ground = TileMapLayer.new()
		memory_ground.name = &"MemoryGround"
		memory_ground.tile_set = b.ground.tile_set
		memory_ground.texture_filter = b.ground.texture_filter
		memory_ground.material = memory.material
		memory_ground.position = Vector2.ZERO  # (the clip sits on the dual grid, as the Ground layer does)
		_memory_clip.add_child(memory_ground)
		memory_over = TileMapLayer.new()
		memory_over.name = &"MemoryOver"
		memory_over.tile_set = b.ground.tile_set
		memory_over.texture_filter = b.ground.texture_filter
		memory_over.material = memory.material
		memory_over.position = Vector2.ZERO
		_memory_clip.add_child(memory_over)
		get_parent().add_child(_memory_clip)
		get_parent().move_child(_memory_clip, get_index())
	if _memory_clip:
		_memory_clip.position = b.map.position + b.ground.position
	var seen: Dictionary = b.explored.get(f, {})
	if rect != _fog_rect or _fog_img == null:
		_fog_rect = rect
		_fog_img = Image.create(maxi(rect.size.x, 1), maxi(rect.size.y, 1), false, Image.FORMAT_LA8)
		_fog_img.fill(Color(0, 0, 0, minf(LookTuning.current().fog_unseen * b.gloom, 1.0)))
		for c: Vector2i in seen:
			_fog_px(c, LookTuning.current().fog_explored)
		_fog_clear.clear()
		memory.clear()
		_ghost.clear()
		_frozen.clear()
		if memory_ground:
			memory_ground.clear()
			memory_over.clear()
		for c: Vector2i in seen:
			if not now.has(c):
				_freeze(b, c)
	for c in _fog_clear:
		if not now.has(c):
			_fog_px(c, LookTuning.current().fog_explored)
			_freeze(b, c)
	for c in now:
		_fog_px(c, 0.0)
		if not _fog_clear.has(c):
			memory.erase_cell(c)
			_ghost.erase(c)
			_thaw(c)
	_fog_clear = now
	if b.ground:
		b.ground.show_only(now)
	if _memory_clip:
		FogMask.lay(_memory_clip, rect, _frozen)
	FogMask.show_picture(fog, b.map.position + Vector2(rect.position) * TILE, rect.position, _fog_img)


# Freeze c to the look it has as it leaves sight: the map's cell copied onto memory (only the moves, not the map).
func _freeze(b: Battle, c: Vector2i) -> void:
	_ghost.erase(c)
	var ls: Array = []
	for l: Battle.Layer in b.layers.get(c, []):
		var k := Battle.Layer.new(l.terrain, l.passes)
		k.repairing = l.repairing
		k.repair_goal = l.repair_goal
		ls.append(k)
	var ms: Array = hud.tile_view(c).marks.duplicate() if hud and b.marks.has(c) else []
	if not ls.is_empty() or not ms.is_empty():
		_ghost[c] = {"layers": ls, "trodden": b.unit_at(c) != null, "marks": ms}
	var src := b.map.get_cell_source_id(c)
	if src < 0 or (b.ground and b.ground.look_of(c)):  # ground with art: its memory is the Ground layer's (below)
		memory.erase_cell(c)
	else:
		memory.set_cell(c, src, b.map.get_cell_atlas_coords(c), b.map.get_cell_alternative_tile(c))
	if memory_ground:  # the 4 display cells touching c, as they look now; the clip shows only c's quarter of each
		_frozen[c] = true
		for t in GroundLayer.TOUCH:
			var d := c + t
			if b.ground.get_cell_source_id(d) < 0:
				memory_ground.erase_cell(d)
			else:
				memory_ground.set_cell(d, b.ground.get_cell_source_id(d), b.ground.get_cell_atlas_coords(d))
			if b.ground.over_layer.get_cell_source_id(d) < 0:
				memory_over.erase_cell(d)
			else:
				memory_over.set_cell(d, b.ground.over_layer.get_cell_source_id(d), b.ground.over_layer.get_cell_atlas_coords(d), b.ground.over_layer.get_cell_alternative_tile(d))


# c back in sight: off the Ground memory, and a display cell none of whose corners stay frozen is let go.
func _thaw(c: Vector2i) -> void:
	if not _frozen.erase(c):
		return
	for t in GroundLayer.TOUCH:
		var d := c + t
		if GroundLayer.CORNERS.all(func(k: Vector2i) -> bool: return not _frozen.has(d + k)):
			memory_ground.erase_cell(d)
			memory_over.erase_cell(d)


# Whether c is drawn live: in sight, or no fog. Out of it, only its _ghost shows.
func _sighted(c: Vector2i) -> bool:
	return fog == null or not fog.visible or _fog_clear.has(c)


func _fog_px(c: Vector2i, a: float) -> void:
	var p := c - _fog_rect.position
	if p.x >= 0 and p.y >= 0 and p.x < _fog_rect.size.x and p.y < _fog_rect.size.y:
		_fog_img.set_pixel(p.x, p.y, Color(0, 0, 0, a))


# The shade the fog of war lays on c (0: clear), as last drawn: for the tests.
func fog_at(c: Vector2i) -> float:
	var p := c - _fog_rect.position
	if not fog or not fog.visible or _fog_img == null or p.x < 0 or p.y < 0 or p.x >= _fog_rect.size.x or p.y >= _fog_rect.size.y:
		return 0.0
	return _fog_img.get_pixel(p.x, p.y).a


# Drawn on `top`, above the units: a "zZ" by the bars of each unit seen to be asleep, and what the
# hovered plan would consume on the selected unit's own bars (HUD.spend) and take off its target's HP
# (HUD.hurt).
func draw_top() -> void:
	if not hud:
		return
	_draw_reticles(top)  # above the units and their bars, under the HUD's panels
	var font := ThemeDB.fallback_font
	var sel := hud.selected
	if sel and sel.is_alive() and not hud.spend.is_empty():
		var reads: Dictionary = hud.spend.get(&"read", {})
		for key in hud.spend:
			var bar := _bar_for(sel, key)
			if bar and bar.visible:
				var r: Dictionary = reads.get(key, {})
				var sure := maxf(float(hud.spend[key]) - float(r.get("hi", 0.0)), 0.0)  # what is certain, then the estimate's layers
				_drain_bar(sel, bar, sure, Color.WHITE)
				if not r.is_empty():
					_loss_layers(sel, bar, sure, r)
		for key in hud.spend.get("unsure", []):
			var bar := _bar_for(sel, key)
			if bar and bar.visible:
				_unsure_mark(sel, bar)
		_pips(sel)
	if not hud.hurt.is_empty():
		var t: Unit = hud.hurt.unit
		if t.hp_bar.visible:
			_loss_layers(t, t.hp_bar, 0.0, hud.hurt)
		for key: Variant in hud.taken_split(t):  # the sure part, then what more it might take: one band on each bar it draws on (Energy, reserves), no text
			var bands := taken_bands(key)
			for i in bands.size():
				top.draw_rect(bands[i], Color(Color.WHITE, (0.7 if i == 0 else 0.4) * (0.7 + 0.3 * sin(Time.get_ticks_msec() / 1000.0 * 6.0))))
	_guess_counter()
	_lives()
	if not hud.risk.is_empty():
		_risk_icon(hud.risk)
	for u in hud.skulls:
		if u.is_alive() and u.hp_bar.visible:
			var k := RiskTuning.current().skull_size * 0.75
			_skull(u.position + u.hp_bar.position + Vector2(-k - 1.0, (u.hp_bar.size.y - k) / 2.0), k)
	if not hud.aspect.is_empty():  # one word over the target: it is hit from its side or behind
		var t: Unit = hud.aspect.unit
		var word := String(hud.aspect.side)
		var w := font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 7).x
		var at := t.position + Vector2(-w / 2.0, t.trim.position.y - 3.0)
		top.draw_string_outline(font, at, word, HORIZONTAL_ALIGNMENT_LEFT, -1, 7, 2, Color(0, 0, 0, 0.8))
		top.draw_string(font, at, word, HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Glossary.colour(hud.aspect.side).lightened(0.35))
	var col := Color(HUD.SLEEP, 0.6 + 0.4 * sin(Time.get_ticks_msec() / 1000.0 * 3.0))
	for u in hud.sleepers:
		var at := u.position + Vector2(13, -TILE / 2.0 + 4)
		for z in [["z", Vector2.ZERO, 6], ["Z", Vector2(3, -4), 8]]:
			top.draw_string_outline(font, at + z[1], z[0], HORIZONTAL_ALIGNMENT_LEFT, -1, z[2], 2, Color(0, 0, 0, 0.7))
			top.draw_string(font, at + z[1], z[0], HORIZONTAL_ALIGNMENT_LEFT, -1, z[2], col)


# The risk icon (HUD.risk: Risk.gd, F287) in the corner of the tile it is about: its band's hue AND fill pattern (outline only up to solid,
# so it reads with no colour), as bright as failing would be severe; the colourblind ramp under high contrast. A believed death (CertainDeath)
# shows the skull in its place. One small square, no text.
func _risk_icon(r: Dictionary) -> void:
	var c: Vector2i = r.cell
	if r.get("death", false):
		var k := RiskTuning.current().skull_size
		_skull(_center(c) + Vector2(TILE / 2.0 - k - 1.0, -TILE / 2.0 + 1.0), k)
		return
	if not r.has("band"):
		return
	var size := RiskTuning.current().size
	var at := _center(c) + Vector2(TILE / 2.0 - size - 1.0, -TILE / 2.0 + 1.0)
	var col := Risk.colour(r.band, r.severity, hud.high_contrast)
	var box := Rect2(at, Vector2(size, size))
	top.draw_rect(box.grow(1.0), Color(0, 0, 0, 0.75))
	top.draw_rect(box, col, false, 1.0)
	var px := (size - 2.0) / Risk.CELLS
	var cells := Risk.pattern(r.band)
	for i in cells.size():
		if cells[i]:
			top.draw_rect(Rect2(at + Vector2(1.0 + (i % Risk.CELLS) * px, 1.0 + floorf(i / float(Risk.CELLS)) * px), Vector2(px, px)), col)


# Certain Death's skull (Icons/UI/skull.png), white on a black square (black is the risk ramp's last word), `k` px, its top left at `at`.
func _skull(at: Vector2, k: float) -> void:
	top.draw_rect(Rect2(at, Vector2(k, k)).grow(1.0), Color(0, 0, 0, 0.9))
	top.draw_texture_rect(hud.skull_icon, Rect2(at, Vector2(k, k)), false, Color(1, 1, 1, 0.75 + 0.25 * sin(Time.get_ticks_msec() / 1000.0 * 4.0)))


# A small circle by the target's HP bar with the guesses its viewer has left, while a forecast shows (HUD.hurt): a TickCounter, so a run of
# hovers ticks it down (the user, F164). It is shown, not ticked, when it first appears or counts another viewer's or kind's guesses.
func _guess_counter() -> void:
	if _guesses == null:
		_guesses = TickCounter.new()
		_guesses.hide_zero = false
		_guesses.visible = false
		top.add_child(_guesses)
	var h: Dictionary = hud.hurt
	var t: Variant = h.get("unit")
	if h.is_empty() or not (t is Unit) or not t.hp_bar.visible:
		_guesses.visible = false
		_guesses_by = null
		return
	var tune := HudTuning.current()
	_guesses.radius = tune.guess_ring
	var bar: ProgressBar = t.hp_bar
	_guesses.position = t.position + bar.position + Vector2(bar.size.x + tune.guess_gap + tune.guess_ring, bar.size.y / 2.0) - _guesses.size / 2.0
	_guesses.set_value(int(h.left), _guesses.visible and h.by == _guesses_by)
	_guesses_by = h.by
	_guesses.visible = true


# Under each stack of 2+ (Battle.stack_at(): books riding one another) the top unit's sprite is drawn again behind itself, lagging, so the stack
# jiggles (StackEcho); and a numbered heart sits beside the health bar of every unit with lives (LivesChip, Battle.lives_of(): a stack's books, the
# Astral Princess's hearts; F243). Only units drawn with a health bar get the heart.
func _lives() -> void:
	var b := hud.battle
	for u: Unit in b.get_node("Units").get_children():
		var n := b.lives_of(u) if u.is_alive() and u.visible and not b.inside.has(u) else 0
		var chip: LivesChip = u.get_node_or_null("LivesChip")
		var echo: StackEcho = u.get_node_or_null("StackEcho")
		var riders := b.stack_at(u.cell).size() - 1 if u.has_tag(&"stacking") and not b.inside.has(u) else 0
		if n > 0 and u.hp_bar.visible:
			if chip == null:
				chip = LivesChip.new()
				chip.name = "LivesChip"
				u.add_child(chip)
			chip.position = u.hp_bar.position + Vector2(Unit.BAR_WIDTH + 4.5, 2.0)
			chip.value = n
		elif chip:
			chip.free()
		if riders > 0:
			if echo == null:
				echo = StackEcho.new()
				echo.name = "StackEcho"
				echo.source = u.sprite
				u.add_child(echo)
			echo.riders = riders
		elif echo:
			echo.free()


# The bar u shows a pool on: HP, Energy, or a reserve it holds (the first, the second, or one of the
# slivers after: Unit.more_bars). Null for what has no bar (AP and movement: _pips()).
func _bar_for(u: Unit, key: Variant) -> ProgressBar:
	if key is Reserve:
		var i := u.held_reserves().find(key)
		if i < 0:
			return null
		return u.reserve_bar if i == 0 else (u.second_bar if i == 1 else (u.more_bars[i - 2] if i - 2 < u.more_bars.size() else null))
	if key == &"hp":
		return u.hp_bar
	return u.energy_bar if key == &"energy" else null


# AP and movement have no bar on the map, so what a plan will spend of them shows as pips in a strip over
# u's bars: a blue pip a point of AP, a grey one a point of movement (the card's AP and MV colours), the
# last one short for a part, pulsing as the drain segments do; a "?" at the end of the strip for a cost
# of theirs it can't foresee. No text and no bar of its own: nothing shows without a plan.
func _pips(u: Unit) -> void:
	var row := 0
	var unsure: Array = hud.spend.get("unsure", [])
	var left := u.position.x - Unit.BAR_WIDTH / 2.0
	var y := u.position.y + u.trim.position.y - 1.0
	var a := 0.8 + 0.2 * sin(Time.get_ticks_msec() / 1000.0 * 6.0)
	for pair in [[&"ap", HUD.AP_COLOR], [&"move", HUD.MOVE_COLOR]]:
		var n := float(hud.spend.get(pair[0], 0.0))
		if n <= 0.0 and pair[0] not in unsure:
			continue
		var x := left
		for i in mini(ceili(n), PIPS):
			var w := PIP * clampf(n - i, 0.0, 1.0)
			var r := Rect2(x, y - row * (PIP + 2.0) - PIP, maxf(w, 1.0), PIP)
			top.draw_rect(r.grow(0.75), Color(0, 0, 0, 0.6))
			top.draw_rect(r, Color(pair[1], a))
			x += PIP + 1.0
		if pair[0] in unsure:
			var q := Vector2(x + 0.5, y - row * (PIP + 2.0))
			top.draw_string_outline(ThemeDB.fallback_font, q, "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 6, 2, Color(0, 0, 0, 0.6 * a))
			top.draw_string(ThemeDB.fallback_font, q, "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 6, Color(HUD.MUTED, a))
		row += 1


# The loss band a hovered siphon (HUD.hurt.taken, from Battle.foresee) lays on one of its target's bars (`key`: &"energy", or a Reserve it holds), off the
# bar's end: the part it takes for sure (HUD.taken_split()'s x), then the part it might (up to y), as rects in the overlay's space; [] when none shows.
func taken_bands(key: Variant = &"energy") -> Array[Rect2]:
	var out: Array[Rect2] = []
	if not hud or hud.hurt.is_empty() or not hud.hurt.has("taken"):
		return out
	var t: Unit = hud.hurt.unit
	var bar := _bar_for(t, key)
	var span: Vector2 = hud.taken_split(t).get(key, Vector2.ZERO)
	if not bar or not bar.visible or bar.max_value <= 0.0 or span.y <= 0.0:
		return out
	var at := t.position + bar.position
	var w := bar.size.x / bar.max_value
	var end := bar.value * w
	for s: Vector2 in [Vector2(0.0, span.x), Vector2(span.x, span.y)]:
		if s.y > s.x:
			var from := clampf(end - s.y * w, 0.0, bar.size.x)
			var to := clampf(end - s.x * w, 0.0, bar.size.x)
			out.append(Rect2(at.x + from, at.y, to - from, bar.size.y))
	return out


# A pulsing segment at the end of one of u's bars: the `amount` about to come off it.
func _drain_bar(u: Unit, bar: ProgressBar, amount: float, col: Color) -> void:
	_band(u, bar, 0.0, amount, col, 6.0, 1.0)


# A pulsing segment of one of u's bars from `from` to `to` off its end (the part between those amounts of loss), flashing at `rate`;
# `mute` 1 is the full swing, less a smaller one.
func _band(u: Unit, bar: ProgressBar, from: float, to: float, col: Color, rate: float, mute: float) -> void:
	if to <= from or bar.max_value <= 0.0:
		return
	var a := lerpf(0.3, 0.45 + 0.4 * sin(Time.get_ticks_msec() / 1000.0 * rate), mute)  # (muted: a smaller swing round a steady glow, never gone)
	var r := Rect2(u.position + bar.position, bar.size)
	var hi := r.size.x * clampf((bar.value - from) / bar.max_value, 0.0, 1.0)
	var lo := r.size.x * clampf((bar.value - to) / bar.max_value, 0.0, 1.0)
	top.draw_rect(Rect2(r.position.x + lo, r.position.y, hi - lo, r.size.y), Color(col, col.a * a))


# A predicted loss (Prediction.read(): lo/hi confirmed, plo/phi possible) as nested translucent layers from `base` off the bar's end, the
# surer the part, the more layers on it. A self-aware unit shows all four edges and flashes by how sure it is (Prediction.flash():
# slower, more muted and greyer the less sure, its band wider); one that is not shows only the blurred range, flashing as if sure.
func _loss_layers(u: Unit, bar: ProgressBar, base: float, r: Dictionary) -> void:
	var aware: bool = r.aware
	var f := Prediction.flash(float(r.sure) if aware else 1.0)
	var edges: Array = [r.plo, r.lo, r.hi, r.phi] if aware else [r.plo, r.phi]
	edges.sort()
	var col: Color = f.colour
	col.a = 0.5 if aware else 0.7
	for e: float in edges:
		_band(u, bar, base, base + e, col, f.rate, f.alpha)


# A muted, flashing ? just right of one of u's bars: a cost there it can't foresee.
func _unsure_mark(u: Unit, bar: ProgressBar) -> void:
	var a := 0.35 + 0.45 * absf(sin(Time.get_ticks_msec() / 1000.0 * 3.5))
	var at := u.position + bar.position + Vector2(bar.size.x + 1.5, bar.size.y + 2.0)
	top.draw_string_outline(ThemeDB.fallback_font, at, "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 6, 2, Color(0, 0, 0, 0.6 * a))
	top.draw_string(ThemeDB.fallback_font, at, "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 6, Color(HUD.MUTED, a))


# A known trap: a little four-spiked caltrop low in the tile (gold for your side's own).
func _caltrop(c: Vector2i, col: Color) -> void:
	var at := _center(c) + Vector2(0, 9)
	for i in 4:
		var d := Vector2.from_angle(TAU * i / 4.0 + PI / 4.0) * 4.0
		draw_line(at - d, at + d, Color(0, 0, 0, 0.5), 2.5)
	for i in 4:
		var d := Vector2.from_angle(TAU * i / 4.0 + PI / 4.0) * 4.0
		draw_line(at, at + d, col, 1.5)
	draw_circle(at, 1.5, col)


# A few short strokes scattered low in the tile: debris (Battle.debris).
func _debris(c: Vector2i) -> void:
	var at := _center(c)
	for s in [[Vector2(-8, 6), 0.4], [Vector2(-1, 10), -0.6], [Vector2(6, 5), 1.1]]:
		var d := Vector2.from_angle(s[1]) * 2.5
		draw_line(at + s[0] - d, at + s[0] + d, Color(0, 0, 0, 0.45), 2.5)
		draw_line(at + s[0] - d, at + s[0] + d, DEBRIS, 1.2)


# Disturbed earth (Battle.earthworks): a brown wash, furrowed.
# The star lattice (Battle.panes, Battle.starpower): a faint pane on each tile, a line to each lattice
# neighbour side-on, and on each source a star that brightens as it fills.
func _lattice(b: Battle, pulse: float) -> void:
	for c in b.panes if b.ground == null else []:  # (with the Ground layer a starpane shows as its art: no square over it)
		draw_rect(_rect(c, 5), Color(STAR, 0.08))
		draw_rect(_rect(c, 5), Color(STAR, 0.3), false, 1.0)
	for c in b.panes.keys() + b.starpower.keys():
		for d in [Vector2i.RIGHT, Vector2i.DOWN]:
			if b.on_lattice(c + d):
				draw_line(_center(c), _center(c + d), Color(STAR, 0.35), 1.0)
	for c in b.starpower:
		var full := b.charge[c] / float(Battle.STAR_CAPACITY)
		var at := _center(c)
		var pts := PackedVector2Array()
		for i in 10:
			var rad := (7.0 if i % 2 == 0 else 3.0) * (0.8 + 0.2 * pulse)
			pts.append(at + Vector2.from_angle(-PI / 2 + i * PI / 5) * rad)
		draw_colored_polygon(pts, Color(STARPOWER, 0.35 + 0.55 * full))


# The layers laid over tiles, bottom up (Battle.layers): leaves as scattered leaves (faint while someone
# stands in them: they're see-through then), glass as a pale sheen, a cracked startile as cracked
# glass with its repair's progress; one with art (Terrain.look) as that. Starpanes and startiles are drawn
# as the lattice (_lattice()).
# The two looks over ground in sight, apart from the fog of war's own (remembered ground is desaturated, never dimmed):
# darkness (dark zones) darkens it; actual fog (Battle.fog_at(): area rank and fog zones) lays translucent white.
# The darkness and the haze are two cell pictures through the ground's edge masks (_weather_pictures: a soft edge, never a square), drawn
# behind this; with no fog of war, the haze of an area-wide fog is one wash over the whole used rect, here.
func _weather(b: Battle) -> void:
	if (b.fog_rank > 0 or &"fog" in b.conditions) and not (fog and fog.visible):
		var r := b.map.get_used_rect()
		var area := Rect2(_rect(r.position, 0).position, Vector2(r.size) * TILE)
		draw_rect(area, Color(1, 1, 1, minf(LookTuning.current().haze_shade * b.fog_at(Vector2i(-99999, -99999)) * b.haze, minf(LookTuning.current().haze_max * b.haze, 1.0))))


# The cells the weather washes in sight (zones of darkness and fog; with fog of war and an area-wide fog, all the ground in sight) as two pictures,
# a pixel a cell (alpha: weather_shade), behind this: darkness black, haze white. Hidden when no cell has one.
func _weather_pictures(b: Battle) -> void:
	var cells: Dictionary[Vector2i, bool] = {}
	for z: Battle.Zone in b.zones:
		if z.kind == &"dark" or z.kind == &"fog":
			for c: Vector2i in z.levels:
				cells[c] = true
	if (b.fog_rank > 0 or &"fog" in b.conditions) and fog and fog.visible:
		for c: Vector2i in _fog_clear:
			cells[c] = true
	if cells.is_empty():
		for sp in _weather_px:
			sp.hide()
		return
	var rect := b.map.get_used_rect()
	var imgs: Array[Image] = []
	for i in 2:
		imgs.append(Image.create(maxi(rect.size.x, 1), maxi(rect.size.y, 1), false, Image.FORMAT_LA8))
		imgs[i].fill(Color(0, 0, 0, 0))
	var any := false
	for c in cells:
		var p := c - rect.position
		if not _sighted(c) or p.x < 0 or p.y < 0 or p.x >= rect.size.x or p.y >= rect.size.y:
			continue
		var col := weather_shade(b, c)
		if col.a > 0.0:
			imgs[0 if col.r == 0.0 else 1].set_pixel(p.x, p.y, Color(0, 0, 0, col.a))
			any = true
	if _weather_px.is_empty():
		if not any:
			return
		for i in 2:
			_weather_px.append(FogMask.picture([&"Darkness", &"Haze"][i], [Color.BLACK, Color.WHITE][i]))
			_weather_px[i].show_behind_parent = true
			add_child(_weather_px[i])
	_weather_imgs = imgs
	_weather_rect = rect
	for i in 2:
		_weather_px[i].visible = any
		if any:
			FogMask.show_picture(_weather_px[i], b.map.position + Vector2(rect.position) * TILE, rect.position, imgs[i])


# The wash a cell has as last drawn (the tests): weather_shade through the pictures, clear where none.
func weather_at(c: Vector2i) -> Color:
	var p := c - _weather_rect.position
	if _weather_px.is_empty() or not _weather_px[0].visible or p.x < 0 or p.y < 0 or p.x >= _weather_rect.size.x or p.y >= _weather_rect.size.y:
		return Color(0, 0, 0, 0)
	for i in 2:
		var a := _weather_imgs[i].get_pixel(p.x, p.y).a
		if a > 0.0:
			return Color(float(i), float(i), float(i), a)
	return Color(0, 0, 0, 0)


# The wash over c in sight: black at DARK_SHADE per level of a dark zone (darkness darkens), white at HAZE_SHADE per
# fog rank (fog is a translucent white); clear where neither. Darkness wins where both lie.
func weather_shade(b: Battle, c: Vector2i) -> Color:
	var dark := 0
	for z: Battle.Zone in b.zones:
		if z.kind == &"dark" and not z.allied:
			dark = maxi(dark, z.levels.get(c, 0))
	if dark > 0:
		return Color(0, 0, 0, minf(LookTuning.current().dark_shade * dark * b.gloom, minf(LookTuning.current().dark_max * b.gloom, 1.0)))
	return Color(1, 1, 1, minf(LookTuning.current().haze_shade * b.fog_at(c) * b.haze, minf(LookTuning.current().haze_max * b.haze, 1.0)))


# The wash a ground of height h gets: white above LookTuning.height_flat, black below, clear at it.
static func height_shade(h: int) -> Color:
	var t := LookTuning.current()
	var d := h - t.height_flat
	return Color(1, 1, 1, t.height_step * d) if d > 0 else Color(0, 0, 0, t.height_step * -d)


func _heights(b: Battle) -> void:
	var t := LookTuning.current()
	if not t.overlay_heights and b.ground != null:  # the Ground layer has heights baked: wash, shades and rims on the dual grid (wt2-dress)
		return
	for c: Vector2i in b.heights:
		if not _sighted(c):
			continue
		var h := b.heights[c]
		var wash := height_shade(h)
		if wash.a > 0.0:
			draw_rect(_rect(c, 0), wash)
		for side: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]:  # a cliff: a line along an edge that drops
			var drop: int = h - b.heights.get(c + side, h)
			if drop > 0:
				var r := _rect(c, 0)
				var corners := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
				var k := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT].find(side)
				draw_line(corners[k], corners[(k + 1) % 4], Color(0, 0, 0, minf(t.cliff_shade * drop, t.cliff_max)), 1.5)


func _layers(b: Battle) -> void:
	for c: Vector2i in b.layers:
		if _sighted(c):
			_stack(c, b.layers[c], b.unit_at(c) != null)
	for c in _ghost:
		_stack(c, _ghost[c].layers, _ghost[c].trodden, true)


func _stack(c: Vector2i, st: Array, trodden: bool, ghost := false) -> void:
	var over := hud and hud.battle and hud.battle.ground and (not ghost or memory_over)  # layers with art: the Ground layer's Over draws them (wt2-dress)
	for i in range(st.size() - 1, -1, -1):
		var l: Battle.Layer = st[i]
		var t := l.terrain
		var drawn: bool = t.art != null and over  # its art (leaves, glass, star tiles) is on Over: only its state is drawn here
		if drawn:
			pass
		elif &"flood" in t.tags:  # water laid over a tile (Well Up, an Arena's flood): bluer the deeper (rank)
			draw_rect(_rect(c, 0), Color(FLOOD, minf(0.25 + 0.1 * l.rank, 0.75)))
		elif t.look:  # a layer with art of its own shows it (a generator)
			draw_texture_rect(t.look, _rect(c, 0), false)
		if t.pane or t.source:
			continue
		if t.regrows and l.repair_goal > 0:  # Stardust regrowing: rounds done of its signal distance
			draw_arc(_center(c), 5.0, -PI / 2, -PI / 2 + TAU * float(l.repairing) / l.repair_goal, 24, Color(STARPOWER, 0.9), 1.5)
		if drawn:
			if t.repairs_into != "" and l.repair_goal > 0:  # a cracked startile mending: how far it's come (its cracks are in its art)
				draw_arc(_center(c), 5.0, -PI / 2, -PI / 2 + TAU * float(l.repairing) / l.repair_goal, 24, Color(STARPOWER, 0.9), 1.5)
		elif t.unstable:
			_glass(c, l)
		elif t.obscures:
			_leaves(c, trodden)


func _leaves(c: Vector2i, trodden: bool) -> void:
	var r := _rect(c, 2)
	var seed := absi(c.x * 73856093 ^ c.y * 19349663)
	for i in 9:
		var k := (seed >> (i * 3)) & 0xFFFF
		var at := r.position + Vector2(fmod(k * 0.61, r.size.x), fmod(k * 0.37 + i * 7.3, r.size.y))
		var ang := float(k % 628) / 100.0
		var col: Color = LEAF[(k + i) % LEAF.size()]
		var pts := PackedVector2Array()
		for j in 6:
			var a := ang + j * TAU / 6.0
			pts.append(at + Vector2(cos(a) * 3.2, sin(a) * 1.6).rotated(ang))
		draw_colored_polygon(pts, Color(col, 0.28 if trodden else 0.85))


func _glass(c: Vector2i, l: Battle.Layer) -> void:
	var r := _rect(c, 1.5)
	draw_rect(r, Color(GLASS, 0.16))
	draw_rect(r, Color(GLASS, 0.5), false, 1.0)
	draw_line(r.position + Vector2(4, r.size.y * 0.45), r.position + Vector2(r.size.x * 0.45, 4), Color(1, 1, 1, 0.35), 1.0)
	if l.terrain.repairs_into != "":  # a cracked startile: cracks, and how far its mending's come
		var m := r.get_center()
		for d in [Vector2(-9, -6), Vector2(8, -8), Vector2(7, 9), Vector2(-8, 7)]:
			draw_polyline(PackedVector2Array([m, m + d * 0.5 + Vector2(d.y, -d.x) * 0.15, m + d]), Color(1, 1, 1, 0.55), 1.0)
		if l.repair_goal > 0:
			draw_arc(m, 5.0, -PI / 2, -PI / 2 + TAU * float(l.repairing) / l.repair_goal, 24, Color(STARPOWER, 0.9), 1.5)


# A mark on a tile (Battle.marks): disturbed earth is furrowed; the rest are translucent squares in the
# mark's colour that swell out (Charge!) or fall in (Routed!), over and over, inside a faint outline.
func _mark(c: Vector2i, m: Battle.Mark) -> void:
	if m.kind == &"earthwork":
		_earth(c)
		return
	var k := fmod(Time.get_ticks_msec() / 1000.0 * 0.8, 1.0)
	if m.swell < 0:
		k = 1.0 - k
	var r := _rect(c, 1)
	draw_rect(r, Color(m.tint, 0.16))
	draw_rect(r, Color(m.tint, 0.7), false, 1.0)
	var half := (TILE / 2.0 - 1.0) * lerpf(0.2, 1.0, k)
	var inner := Rect2(_center(c) - Vector2(half, half), Vector2(half, half) * 2.0)
	draw_rect(inner, Color(m.tint, 0.5 * (1.0 - 0.6 * k) if m.swell >= 0 else 0.5 * (0.4 + 0.6 * k)))
	var g := _center(c)  # a glyph that reads without the colour: a chevron up for what swells (Charge!), a cross for what drags (Routed!)
	var ink := Color(1, 1, 1, 0.85)
	if m.swell > 0:
		draw_polyline(PackedVector2Array([g + Vector2(-3, 1), g + Vector2(0, -2), g + Vector2(3, 1)]), ink, 1.0)
	elif m.swell < 0:
		draw_line(g + Vector2(-3, -3), g + Vector2(3, 3), ink, 1.0)
		draw_line(g + Vector2(-3, 3), g + Vector2(3, -3), ink, 1.0)


func _earth(c: Vector2i) -> void:
	var r := _rect(c, 1)
	draw_rect(r, Color(EARTH, 0.22))
	for i in 3:
		var y := r.position.y + r.size.y * (i + 1) / 4.0
		draw_line(Vector2(r.position.x + 4, y), Vector2(r.end.x - 4, y - 3), Color(EARTH, 0.5), 1.0)


# A diamond in the tile's top-left corner: filled for the leader, hollow for party members.
func _badge(c: Vector2i, filled: bool) -> void:
	var o := _rect(c).position + Vector2(5, 5)
	var pts := PackedVector2Array([o + Vector2(0, -3), o + Vector2(3, 0), o + Vector2(0, 3), o + Vector2(-3, 0)])
	if filled:
		draw_colored_polygon(pts, GOLD)
	pts.append(pts[0])
	draw_polyline(pts, Color(0, 0, 0, 0.6) if filled else GOLD, 1.0)


# A number (or word) that rises off a unit and fades. Ones that pop together stack upward. rounded: how its amount
# was rounded (Luck.rounded()): down italic, up bold (the user, 2026-11-20).
func float_text(u: Unit, text: String, col: Color, rounded := 0) -> void:
	var l := _float(u, text, col)
	_face(l, rounded)
	var tw := _paced(l)
	tw.tween_property(l, "position:y", l.position.y - float(l.get_meta(&"rise")), 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.35).set_delay(0.55)
	tw.tween_callback(l.queue_free)


# An emote over u (Emotes.look(): a symbol like ">:(", turned where it reads as a face), rising and fading as a number does.
# The label's meta "emote" is the word.
func float_emote(u: Unit, word: String) -> void:
	var look := Emotes.look(word)
	var l := _float(u, look["symbol"], look["col"])
	l.set_meta(&"emote", word)
	l.add_theme_font_size_override(&"font_size", Ui.SIZE_LARGE)
	l.pivot_offset = l.size / 2.0
	l.rotation_degrees = look["turn"]
	var tw := _paced(l)
	tw.tween_property(l, "position:y", l.position.y - float(l.get_meta(&"rise")), 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if look.get("shake", false):  # a head shaken: side to side as it rises (Emotes "no")
		var x := l.position.x
		var shake := create_tween()
		for i in 4:
			shake.tween_property(l, "position:x", x + (2.0 if i % 2 == 0 else -2.0), 0.08)
		shake.tween_property(l, "position:x", x, 0.08)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.35).set_delay(0.55)
	tw.tween_callback(l.queue_free)


# An anxious unit (Battle.anxious; AnxietyTuning.squiggles, jitter): short squiggles radiating off it, one more per point of unease, and a
# shake of its sprite that grows with it.
func float_anxiety(u: Unit, unease: float) -> void:
	var t := AnxietyTuning.current()
	var n := mini(t.squiggles + maxi(ceili(unease) - 1, 0), t.squiggle_cap)
	var col: Color = Emotes.look("anxious")["col"]
	var centre := u.position + Vector2(0, -8)
	for i in n:
		var a := TAU * i / n + 0.3
		var dir := Vector2.from_angle(a)
		var line := Line2D.new()
		line.width = 1.0
		line.default_color = col
		var pts := PackedVector2Array()
		for k in 7:
			pts.append(dir * (7.0 + k * 1.3) + dir.orthogonal() * (1.4 if k % 2 == 0 else -1.4))
		line.points = pts
		line.position = centre
		line.modulate.a = 0.0
		top.add_child(line)
		var tw := line.create_tween()
		tw.set_speed_scale(_speed)
		_floats.append(tw)
		tw.tween_property(line, "modulate:a", 1.0, 0.08)
		tw.parallel().tween_property(line, "position", centre + dir * 4.0, 0.9)
		tw.parallel().tween_property(line, "modulate:a", 0.0, 0.4).set_delay(0.5)
		tw.tween_callback(line.queue_free)
	var amp := t.jitter * unease
	if amp > 0.0 and is_instance_valid(u.sprite):
		var sj := u.sprite.create_tween()
		sj.set_speed_scale(_speed)
		for k in 8:
			sj.tween_property(u.sprite, "offset", Vector2(randf_range(-amp, amp), randf_range(-amp, amp)) * (1.0 - k / 8.0), 0.04)
		sj.tween_property(u.sprite, "offset", Vector2.ZERO, 0.04)


# A passive's sign over u (HUD._on_passive(), Battle.passive_fired): its icon before "Name amount", in its colour, rising
# and fading as a number does. sparkle: a small glint beside it (Luck: pulling its weight without undue attention).
func float_sign(u: Unit, icon: Texture2D, text: String, col: Color, rounded := 0, sparkle := false) -> void:
	var l := _float(u, text, col)
	_face(l, rounded)
	var font := l.get_theme_font(&"font")
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	l.size.x = maxf(64.0, w + 24.0)  # room for the icon and glint, still centred on the unit (or where _float() nudged it)
	l.position.x = u.position.x - l.size.x / 2.0 + float(l.get_meta(&"dx"))
	var left := (l.size.x - w) / 2.0
	var mid := l.get_minimum_size().y / 2.0  # the words sit at the top of the label
	if icon:
		var t := TextureRect.new()
		t.texture = icon
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		t.size = Vector2(7, 7)
		t.position = Vector2(left - 8.5, mid - 3.5)
		l.add_child(t)
	if sparkle:  # a four-pointed glint off the end of the words, that turns and fades
		var g := Polygon2D.new()
		g.polygon = PackedVector2Array([Vector2(0, -3), Vector2(0.7, -0.7), Vector2(3, 0), Vector2(0.7, 0.7), Vector2(0, 3), Vector2(-0.7, 0.7), Vector2(-3, 0), Vector2(-0.7, -0.7)])
		g.color = col.lightened(0.5)
		g.position = Vector2(left + w + 3.5, mid)
		g.scale = Vector2(0.2, 0.2)
		l.add_child(g)
		var gt := _paced(l)
		gt.tween_property(g, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		gt.parallel().tween_property(g, "rotation", PI / 4.0, 0.6)
		gt.tween_property(g, "scale", Vector2(0.3, 0.3), 0.35)
	var tw := _paced(l)
	tw.tween_property(l, "position:y", l.position.y - float(l.get_meta(&"rise")), 1.1).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.4).set_delay(0.75)
	tw.tween_callback(l.queue_free)


# The faces a rounded amount is drawn in (float_text(), float_sign()): made once from the floaters' font.
static var _faces: Dictionary = {}  # [base font, rounded] -> FontVariation


func _face(l: Label, rounded: int) -> void:
	if rounded != 0:
		l.add_theme_font_override(&"font", face(l.get_theme_font(&"font"), rounded))


# base slanted (rounded < 0: rounded down) or emboldened (rounded > 0: up), made once. The log's RichTextLabels take
# these as their italics and bold faces (HUD._ready()).
static func face(base: Font, rounded: int) -> FontVariation:
	var key := [base, signi(rounded)]
	var f: FontVariation = _faces.get(key)
	if f == null:
		f = FontVariation.new()
		f.base_font = base
		if rounded < 0:
			f.variation_transform = Transform2D(Vector2(1, 0), Vector2(0.25, 1), Vector2.ZERO)  # slanted: rounded down
		else:
			f.variation_embolden = 0.8  # heavier: rounded up
		_faces[key] = f
	return f


# u's sprite tinted toward col, share of the way (25%: a faint wash), and back, briefly (HUD._on_wary()).
func flash(u: Unit, col: Color, share := 0.25) -> void:
	var to := Color.WHITE.lerp(col, share)
	var tw := u.create_tween().set_speed_scale(_speed)
	for ch in ["r", "g", "b"]:
		tw.parallel().tween_property(u, "modulate:" + ch, to[ch], 0.15)
	tw.chain()
	for ch in ["r", "g", "b"]:
		tw.parallel().tween_property(u, "modulate:" + ch, 1.0, 0.45)


# A roll an ally's Self-evaluation saw, tallied up above u like the initiative dice: the d20
# spins, lands, then its mods take it to the total, which holds a moment and fades.
func float_roll(u: Unit, d20: int, total: int) -> void:
	var l := _float(u, "?", Color.WHITE)
	var tw := _paced(l)
	tw.tween_method(func(_i: int): l.text = str(_dice.randi_range(1, 20)), 0, 8, 0.36)
	tw.tween_callback(func():
		l.text = str(d20)
		l.add_theme_color_override(&"font_color", GOLD if d20 == 20 else (FOE if d20 == 1 else Color.WHITE)))
	tw.tween_interval(0.3)
	tw.tween_callback(func(): l.text = "%d %s %d = %d" % [d20, "+" if total >= d20 else "-", absi(total - d20), total])
	tw.tween_interval(0.9)
	tw.tween_property(l, "modulate:a", 0.0, 0.35)
	tw.tween_callback(l.queue_free)


# A tween on l that runs at the hurry speed (hurry() keeps it so while the key is held).
func _paced(l: Label) -> Tween:
	var tw := l.create_tween()
	tw.set_speed_scale(_speed)
	_floats = _floats.filter(func(t: Tween) -> bool: return t.is_valid())
	_floats.append(tw)
	if l.has_meta(&"wait") and float(l.get_meta(&"wait")) > 0.0:
		tw.tween_interval(float(l.get_meta(&"wait")))
		tw.tween_callback(l.show)
	return tw


const FLOAT_BASE := 28.0  # a float's top above its unit's centre: flush over its own bars
const FLOAT_LINE := 9.0  # the height one stacked float takes (its text, with its outline)
const FLOAT_RISE := 10.0  # how far a float climbs
const FLOAT_WAIT := 0.4  # seconds a float past the places over its unit waits, per set of them
const FLOAT_ROOM := 46.0  # the most a float may climb and stack above its base, with no unit in the way


# How high a float over u may go before it covers another unit's bars or floats: the ground between its base (FLOAT_BASE above u) and the
# nearest unit above in its column, whose bars and own floats (a line of text over them) it keeps clear of. 0: no room to rise at all.
func float_room(u: Unit) -> float:
	var room := FLOAT_ROOM
	for o: Unit in hud.battle.get_node("Units").get_children():
		var up := u.position.y - o.position.y
		if o == u or not o.is_alive() or not o.visible or up <= 0.0 or absf(o.position.x - u.position.x) >= TILE:
			continue
		var bound := -up - FLOAT_BASE + FLOAT_LINE + 1.0  # o's own floats start FLOAT_BASE over it: the foot of their text, relative to u's centre
		if o.trim and o.trim.visible:
			bound = maxf(bound, -up + o.trim.position.y + o.trim.size.y)  # ...or its bars' foot, if that sits lower
		room = minf(room, -FLOAT_BASE - bound)
	return maxf(room, 0.0)


# Where the n-th float in a burst over u goes: a line each (FLOAT_LINE apart, as many as float_room() fits), then a column to each side
# of the first (text-width wide); past those it waits (a FLOAT_WAIT per full set) for the places to clear, and takes them again.
# {top: its y relative to u, dx: its x, rise: how far it climbs, the same for the burst, wait: seconds before it shows}.
func float_slot(u: Unit, n: int, width: float) -> Dictionary:
	var room := float_room(u)
	var lines := maxi(floori((room - FLOAT_RISE) / FLOAT_LINE) + 1, 1)  # (room left for the full climb above the top line)
	var col := (n / lines) % 3
	var row := n % lines
	return {wait = n / (lines * 3) * FLOAT_WAIT, top = -FLOAT_BASE - row * FLOAT_LINE, dx = [0.0, width / 2.0 + 14.0, -width / 2.0 - 14.0][col],
			rise = clampf(room - (lines - 1) * FLOAT_LINE, 0.0, FLOAT_RISE)}  # (one climb for the burst: the lines keep their gaps)


func _float(u: Unit, text: String, col: Color) -> Label:
	var now := Time.get_ticks_msec() / 1000.0
	var n := 0
	if u in _recent and now - _recent[u][0] < 0.5:
		n = _recent[u][1] + 1
	_recent[u] = [now, n]
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override(&"font_size", Ui.SIZE_TITLE)
	l.add_theme_color_override(&"font_color", col)
	l.add_theme_color_override(&"font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override(&"outline_size", 3)
	l.size = Vector2(64, 12)
	var slot := float_slot(u, n, ThemeDB.fallback_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, Ui.SIZE_TITLE).x)
	l.position = u.position + Vector2(-32 + slot.dx, slot.top)
	l.set_meta(&"dx", slot.dx)
	l.set_meta(&"rise", slot.rise)
	l.set_meta(&"wait", slot.wait)
	l.visible = slot.wait <= 0.0  # (shown by its tween, _paced())
	top.add_child(l)
	return l


# Battle.traveled: the unit's already on its new cell; walk its sprite there tile by tile.
func walk(u: Unit, from: Vector2i, path: Array[Vector2i]) -> void:
	if u in _walks and _walks[u].is_valid():
		_walks[u].kill()
	var map := hud.battle.map
	u.position = map.map_to_local(from)
	var tw := u.create_tween()
	var gait := DollLook.walk_anim(u)  # sneak while hidden (anims.json moves, docs/folk/moves.md)
	u.animate(gait)  # its walk plays while it goes (a figure without one waits: DollLook.resolve), then it rests
	var over := DollLook.over_anim(u)  # a step up or down a ledge: the jump, for a unit that knows a jump skill
	var hs: Dictionary = hud.battle.heights
	var at := from
	for c in path:
		if c.x != at.x:
			tw.tween_callback(u.face_x.bind(c.x - at.x))  # each step turns its sprite the way it goes (flip, don't draw twice)
		var leap := over != &"" and hs.has(at) and hs.has(c) and int(hs[at]) != int(hs[c])
		if leap:
			tw.tween_callback(u.animate.bind(over))
		at = c
		tw.tween_property(u, "position", map.map_to_local(c), clampf(u.anim_length(over), STEP_TIME, JUMP_TIME) if leap else STEP_TIME)
		if leap:
			tw.tween_callback(u.animate.bind(gait))
	tw.tween_callback(u.animate)
	tw.tween_callback(func() -> void: u.facing = u.facing)  # at rest, the way it faces again
	tw.set_speed_scale(_speed)
	_walks[u] = tw
	_walk_len[u] = path.size() * STEP_TIME


# Seconds till the last walk under way is done, at the speed they're going (HUD: units moving together).
func walking_left() -> float:
	var left := 0.0
	for u in _walks.keys():
		if not _walks[u].is_valid():
			_walks.erase(u)
			_walk_len.erase(u)
			continue
		left = maxf(left, _walk_len[u] - _walks[u].get_total_elapsed_time())
	return maxf(left, 0.0) / _speed


# Walks under way, and ones to come, run at speed s (HUD._hurry()).
func hurry(s: float) -> void:
	if is_equal_approx(s, _speed):
		return
	_speed = s
	for tw in _walks.values():
		if tw.is_valid():
			tw.set_speed_scale(s)
	_floats = _floats.filter(func(tw: Tween) -> bool: return tw.is_valid())
	for tw in _floats:
		tw.set_speed_scale(s)


# A unit that fell leaves the map: by its death effect if it has one (Unit.death_fx(): the sprite plays it, its bars go at once),
# else it fades.
func fade(u: Unit) -> void:
	var fx := u.death_fx()
	if fx == null:
		u.create_tween().tween_property(u, "modulate:a", 0.0, 0.6)
		return
	for c in u.get_children():
		if c != u.sprite and c is CanvasItem:
			c.hide()
	fx.play(u.sprite)
	var tw := u.create_tween()
	tw.tween_interval(fx.total())
	tw.tween_property(u, "modulate:a", 0.0, 0.1)


# A unit gone from the battle without a fall (an illusion that ran out: Battle.left): its death effect plays on a copy of its sprite.
func leave(u: Unit, parent: Node) -> void:
	var fx := u.death_fx()
	if fx:
		SpriteFX.play_on_ghost(fx, u.sprite, parent)


# The reticles, drawn on `top` (above the units and their bars; before, under them the diamond was mostly hidden on a unit target): a diamond on each target's tile, then the commits and cancels still playing out (Reticle.parts()).
func _draw_reticles(on: CanvasItem) -> void:
	var high := hud.high_contrast
	for r: Dictionary in reticles:
		_paint(on, r.cell, Reticle.parts(_on_ground(r), _clock - _locked_at.get(r.cell, _clock), high, reduce_motion))
	for b in _bursts:
		_paint(on, b.cell, Reticle.burst_parts(_on_ground(b.reticle), b.kind, b.age, high, reduce_motion))


# The reticle with the average colour of the tile under it as `ground`, so its halo can hold against it (Reticle.halo_for).
func _on_ground(r: Dictionary) -> Dictionary:
	var map := hud.battle.map
	var src := map.get_cell_source_id(r.cell)
	if src < 0:
		return r
	var key := [src, map.get_cell_atlas_coords(r.cell)]
	if not _ground_avg.has(key):
		_ground_avg[key] = _tile_average(map.tile_set.get_source(src), key[1])
	var look := r.duplicate()
	if _ground_avg[key] is Color:
		look.ground = _ground_avg[key]
	return look


func _tile_average(source: TileSetSource, at: Vector2i) -> Variant:
	var atlas := source as TileSetAtlasSource
	if atlas == null or atlas.texture == null:
		return null
	var img := atlas.texture.get_image()
	if img == null:
		return null
	var rect := atlas.get_tile_texture_region(at)
	var sum := Color(0, 0, 0, 0)
	var n := 0
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			var px := img.get_pixel(x, y)
			if px.a > 0.5:
				sum += px
				n += 1
	return Color(sum.r / n, sum.g / n, sum.b / n) if n > 0 else null


func _paint(on: CanvasItem, c: Vector2i, lines: Array[Dictionary]) -> void:
	reticles_on = on
	var at := _center(c)
	for l in lines:
		on.draw_line(at + l.a, at + l.b, l.color, l.width)


# A new list of reticles: a cell newly locked starts its flash, a cell that left is kept in _gone for a cancel.
func _note_reticles(list: Array) -> void:
	var prev := _shown
	_shown = {}
	for r: Dictionary in list:
		var c: Vector2i = r.cell
		_shown[c] = r
		_gone.erase(c)
		if r.get("state") != Reticle.LOCKED:
			_locked_at.erase(c)
		elif prev.get(c, {}).get("state") != Reticle.LOCKED:
			_locked_at[c] = _clock
	for c: Vector2i in prev:
		if not _shown.has(c):
			_gone[c] = prev[c]
			_locked_at.erase(c)


func _tick_reticles(delta: float) -> void:
	_clock += delta
	_pref_in -= delta
	if _pref_in <= 0.0:
		_pref_in = PREF_EVERY
		reduce_motion = bool(Prefs.get_pref("reduce_motion", false))
	for b in _bursts:
		b.age += delta
	_bursts = _bursts.filter(func(b: Dictionary) -> bool: return b.age < Reticle.life_of(b.kind))


# The target locked on and the order went out: its diamond swells and fades, once. colors: the skill's stat colour(s).
func reticle_burst(cell: Vector2i, colors: Array[Color]) -> void:
	_bursts.append({cell = cell, reticle = {cell = cell, fill = 1.0, colors = colors, state = Reticle.LOCKED}, kind = Reticle.COMMIT, age = 0.0})
	_gone.erase(cell)
	queue_redraw()


# The pointer left or the arm was cancelled: its diamond shrinks and fades grey, once, as filled as it was (the lock keeps its progress elsewhere).
func reticle_cancel(cell: Vector2i) -> void:
	var r: Dictionary = _shown.get(cell, _gone.get(cell, {cell = cell, fill = 0.0, colors = [], state = Reticle.HOVER}))
	_bursts.append({cell = cell, reticle = r, kind = Reticle.CANCEL, age = 0.0})
	_gone.erase(cell)
	queue_redraw()
