extends Test

# Sight in every battle (Battle.sight, on unless a scene turns it off): a unit perceives others within
# its wisdom total in tiles, and makes out how they look within half that - the range shared across its
# side (Battle.in_range()). Each side remembers where it last made out its foes (Battle.sightings) -
# to begin with, where the others drew up in the open - and a unit with none in sight goes looking
# there (AI._hunt()). The museum's other tests turn it off (Test.calm()). Past its side's sight a foe
# can't be picked or struck, and the tiles there are the fog of war (Battle.sight_cells(), Overlay.fog_of_war()).


func test_on_everywhere() -> void:
	for path in ["res://Scenes/museum.tscn", "res://Scenes/meadows.tscn", "res://Scenes/astral_envoy.tscn"]:
		var scene: Node = load(path).instantiate()
		var battle: Battle = scene.get_node("Battle") if scene.has_node("Battle") else scene.find_children("Battle", "Node2D", true, false)[0]
		ok(battle.sight, "%s: sight limited" % path)
		scene.free()


func test_shared() -> void:
	stage(lancin, {v(1): Vector2i(1, 2), v(3): Vector2i(7, 2)})
	b.sight = true  # stage() calms, turning it off
	v(1).wisdom = 4
	v(3).wisdom = 4
	ok(b.in_range(v(1), v(3)) == 0 and b.read(v(1), v(3)).cell == null, "beyond its wisdom total (4): not perceived")
	stage(lancin, {v(1): Vector2i(1, 2), v(2): Vector2i(5, 2), v(3): Vector2i(7, 2)})
	b.sight = true  # stage() calms, turning it off
	v(2).wisdom = 4
	ok(b.in_range(v(1), v(3)) == 2 and b.read(v(1), v(3)).net > -2, "an ally within half its own range of it: its whole side makes it out")
	v(2).wisdom = 3
	var r := b.read(v(1), v(3))
	ok(b.in_range(v(1), v(3)) == 1 and r.cell == v(3).cell and r.name == "", "within its range but past half: where it is, not how it looks")
	ok(b.in_range(v(3), v(1)) == 0, "the other side has its own: 6 tiles off at wisdom 4, nothing")
	b.sight = false
	ok(b.in_range(v(3), v(1)) == 2, "sight off: no limit")


func test_start() -> void:
	ok(b.last_seen(lancin).has(v(3)) and b.last_seen(lancin)[v(3)] == Vector2i(8, 2) and b.last_seen(nemes).has(v(1)),
			"each side knows where the others drew up in the open")


func test_hunt() -> void:
	stage(nemes, {v(1): Vector2i(1, 2), v(3): Vector2i(8, 2)})
	b.sight = true  # stage() calms, turning it off
	v(3).wisdom = 3
	b.sightings.clear()
	AI.act(b, v(3))
	ok(v(3).cell == Vector2i(8, 2), "nothing in sight and nowhere to look: it stays put")
	b.sighted(nemes, v(1), Vector2i(1, 2))
	AI.act(b, v(3))
	ok(v(3).cell.x < 8, "it heads for where its side last made it out: %s" % v(3).cell)
	stage(nemes, {v(1): Vector2i(1, 6), v(3): Vector2i(5, 2)})
	b.sight = true  # stage() calms, turning it off
	b.sighted(nemes, v(1), Vector2i(4, 2))
	AI.act(b, v(3))
	ok(not b.last_seen(nemes).has(v(1)), "there, and no one to be found: its side forgets it")
	stage(nemes, {v(1): Vector2i(5, 4), v(3): Vector2i(5, 2)})
	b.sight = true  # stage() calms, turning it off
	AI.act(b, v(3))
	ok(b.last_seen(nemes).get(v(1)) == Vector2i(5, 4), "made out again, if only where it is: remembered there")


func test_fog() -> void:
	stage(nemes, {v(1): Vector2i(1, 2), v(2): Vector2i(1, 5), v(3): Vector2i(3, 2)})
	b.sight = true  # stage() calms, turning it off
	b.sightings.clear()
	v(1).wisdom = 4
	v(2).wisdom = 2
	v(3).wisdom = 1
	var hp := v(1).hp
	AI.act(b, v(3))
	ok(v(1).hp == hp and b.in_range(v(3), v(1)) == 0, "a foe 2 tiles off, past its wisdom total (1): not struck")
	var seen := b.sight_cells(lancin)
	ok(seen.has(Vector2i(5, 2)) and not seen.has(Vector2i(6, 2)) and not seen.has(Vector2i(5, 3)) and seen.has(Vector2i(1, 7)) and not seen.has(Vector2i(1, 8)),
			"the side's sight: each member's full wisdom total, joined")
	stage(lancin, {v(1): Vector2i(1, 2), v(2): Vector2i(1, 5), v(3): Vector2i(8, 2)})
	b.sight = true  # stage() calms, turning it off
	var h := await hud(v(1))
	h._refresh()
	ok(not h.pickable(v(1), v(3)) and not h.view(v(3)).located(), "past its side's sight: not shown, not pickable")
	ok(h.overlay.fog_at(Vector2i(1, 2)) == 0.0 and absf(h.overlay.fog_at(Vector2i(8, 2)) - LookTuning.current().fog_unseen) < 0.01, "fog over what it has never seen")
	b.move(v(1), Vector2i(6, 2))
	h._refresh()
	ok(h.overlay.fog_at(Vector2i(8, 2)) == 0.0 and absf(h.overlay.fog_at(Vector2i(1, 2)) - LookTuning.current().fog_explored) < 0.01, "in sight now clear; seen once, not dimmed")
	var mat := h.overlay.memory.material as ShaderMaterial
	ok(h.overlay.memory.get_cell_source_id(Vector2i(1, 2)) >= 0 and absf(float(mat.get_shader_parameter(&"saturation")) - LookTuning.current().memory_saturation) < 0.01, "seen once: the frozen ground is desaturated")
	var wz: Dictionary[Vector2i, int] = {Vector2i(1, 2): 2}
	var fz: Dictionary[Vector2i, int] = {Vector2i(2, 2): 1}
	b.zones.append(Battle.Zone.new(&"dark", wz, 3, null))
	b.zones.append(Battle.Zone.new(&"fog", fz, 3, null))
	var dk: Color = h.overlay.weather_shade(b, Vector2i(1, 2))
	var fg: Color = h.overlay.weather_shade(b, Vector2i(2, 2))
	ok(dk.r == 0.0 and dk.a > 0.0 and fg.r == 1.0 and fg.a > 0.0 and h.overlay.weather_shade(b, Vector2i(3, 2)).a == 0.0, "darkness darkens, fog is translucent white, else clear")
	var dn := Vector2i(5, 2)  # in sight now: the wash is two cell pictures through the ground's edge masks (a soft edge), not a square a cell
	var fn := Vector2i(6, 3)
	b.zones.append(Battle.Zone.new(&"dark", {dn: 1} as Dictionary[Vector2i, int], 3, null))
	b.zones.append(Battle.Zone.new(&"fog", {fn: 1} as Dictionary[Vector2i, int], 3, null))
	h.overlay._weather_pictures(b)
	var dw: Color = h.overlay.weather_at(dn)
	var fw: Color = h.overlay.weather_at(fn)
	ok(h.overlay._weather_px.size() == 2 and h.overlay._weather_px.all(func(sp: Sprite2D) -> bool: return sp.visible and (sp.material as ShaderMaterial).shader == FogMask.material(0).shader), "the weather is drawn through FogMask's pictures")
	ok(dw.r == 0.0 and absf(dw.a - h.overlay.weather_shade(b, dn).a) < 0.01 and dw.a > 0.0 and fw.r == 1.0 and absf(fw.a - h.overlay.weather_shade(b, fn).a) < 0.01 and fw.a > 0.0 and h.overlay.weather_at(Vector2i(5, 3)).a == 0.0 and h.overlay.weather_at(Vector2i(1, 2)).a == 0.0, "...each zone's cell holds its shade (darkness black, fog white), the rest and what is out of sight clear")
	b.zones.pop_back()
	b.zones.pop_back()
	h.overlay._weather_pictures(b)
	ok(h.overlay.weather_at(dn).a == 0.0, "...gone with the zone")
	b.gloom = 1.5
	b.haze = 0.5
	b.zones.append(Battle.Zone.new(&"dark", wz, 3, null))
	b.fog_rank = 1
	ok(absf(h.overlay.weather_shade(b, Vector2i(1, 2)).a - LookTuning.current().dark_shade * 2 * 1.5) < 0.01, "a gloomier map: darkness deeper")
	ok(absf(h.overlay.weather_shade(b, Vector2i(3, 2)).a - LookTuning.current().haze_shade * 0.5) < 0.01, "a less hazy map: a thinner wash")
	b.gloom = 1.0
	b.haze = 1.0
	b.fog_rank = 0
	b.zones.clear()
	var far := Vector2i(1, 2)
	var old := b.map.get_cell_atlas_coords(far)
	var src := b.map.get_cell_source_id(far)
	b.map.set_cell(far, src, Vector2i(old.x + 1, old.y))  # changed out of sight
	h._refresh()
	ok(h.overlay.memory.get_cell_atlas_coords(far) == old and h.overlay.memory.get_cell_source_id(far) == src, "ground changed out of sight keeps the look last seen")
	var o: Overlay = h.overlay
	var leaf := Terrain.new()
	leaf.name = "Leaves ??"
	leaf.obscures = true
	b.lay_layer(far, leaf, false)  # laid out of sight: not drawn, not ghosted
	b.lay_layer(Vector2i(6, 2), leaf, false)  # laid in sight, then left
	h._refresh()
	ok(not o._sighted(far) and not o._ghost.has(far) and o._sighted(Vector2i(6, 2)), "a layer laid out of sight leaves no ghost")
	b.move(v(1), Vector2i(1, 2))
	h._refresh()
	var ghost: Dictionary = o._ghost.get(Vector2i(6, 2), {})
	ok(ghost.get("layers", []).size() == 1 and not o._ghost.has(far), "a layer left behind is frozen to its look last seen; the new one in sight is live")
	b.layers.erase(Vector2i(6, 2))
	h._refresh()
	ok(o._ghost.has(Vector2i(6, 2)) and o.memory.get_cell_source_id(far) == -1, "gone out of sight: its ghost stays; seen again: the frozen look is dropped")
	b.move(v(1), Vector2i(6, 2))
	h._refresh()
	ok(not o._ghost.has(Vector2i(6, 2)), "seen again: the ghost is dropped")
	var times: Array[int] = []
	for i in 20:  # the fog's own refresh over a step, ghosts and all (the HUD's other work left out)
		b.move(v(1), Vector2i(1 + (i % 2) * 5, 2))
		var t0 := Time.get_ticks_usec()
		o.fog_of_war(b, lancin)
		times.append(Time.get_ticks_usec() - t0)
	times.sort()  # (the median move: a few stretched by other sims' load are not the code's)
	ok(times[10] < 1000 * load_factor(), "fog refresh with ghosts under 1 ms a move (median %d us)" % times[10])
	h.free()


# known_ground(): ground its side has seen is what it is; never-seen ground reads as plain (the unknown rule); sight off, no fog.
func test_walk_marks_ground_passed() -> void:
	stage(lancin, {v(1): Vector2i(1, 2), v(2): Vector2i(1, 8), v(3): Vector2i(3, 8)})
	b.sight = true
	v(1).refresh()
	v(1).wisdom = 2
	var back := Vector2i(1, 2)
	var w := b.travel(v(1), Vector2i(6, 2))
	ok(w.size() >= 3 and v(1).cell != back, "it walked")
	var seen: Dictionary = b.explored[v(1).faction]
	ok(seen.has(w[0] + Vector2i(0, 1)) and seen.has(back + Vector2i(0, 1)), "ground beside a passed cell is explored without planning from it")
	ok(not seen.has(Vector2i(3, 8)), "far ground stays unseen")


func test_known_ground_follows_explored() -> void:
	stage(nemes, {v(1): Vector2i(1, 2), v(2): Vector2i(1, 5), v(3): Vector2i(3, 2)})
	b.sight = true
	var brier := Terrain.new()
	brier.name = "Briers ??"
	var near := Vector2i(2, 2)
	var far := Vector2i(9, 2)
	b.lay_layer(near, brier, false)
	b.lay_layer(far, brier, false)
	v(1).wisdom = 2
	ok(b.known_ground(v(1), near) == b.terrain(near) and b.known_ground(v(1), far) == b.PLAIN, "seen ground as it is, never-seen ground plain")
	ok(not b.explored[v(1).faction].has(far) and b.explored[v(1).faction].has(near), "explored holds the sight's disc")
	b.explored[v(1).faction][far] = true
	ok(b.known_ground(v(1), far) == b.terrain(far), "ground the side saw once is known out of sight")
	b.sight = false
	b.explored.clear()
	ok(b.known_ground(v(1), far) == b.terrain(far), "no fog without sight: all known")
