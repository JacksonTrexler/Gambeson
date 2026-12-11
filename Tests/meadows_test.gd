extends Test

# Infernal Meadows (Scenes/meadows.tscn, Meadows.gd): a plane generated around the party; the
# commanders and soldiers of both sides on the player's; demons that stay in the fight with nobody
# standing (Battle.lasting), spawning in formations (Formation) beyond the party's perception
# (Battle.sight: wisdom total; appearances within half; fog halves it), up to the party's count x the
# area's difficulty; the escape portal forming where the 30th fell and opening after 3 x difficulty
# turns; stepping onto it wins (Battle.escape()). Gamut's Tower picks the difficulty (Game.difficulty).
# The battle camera keeps to the player's unit, Home to the selected one (BattleCamera).

var demons: Faction = load("res://Factions/demons.tres")


# A fresh Meadows with a Fighter starter, its own seed so the plane is the same each run.
func meadows(difficulty := 0.0) -> Node:
	Game.starter = {faction = lancin, role = load("res://Roles/fighter.tres"), name = "Brick"}
	Game.difficulty = difficulty
	var m: Node = load("res://Scenes/meadows.tscn").instantiate()
	m.get_node("Battle/Meadows").seed = 7
	tree.root.add_child(m)
	await tree.process_frame
	return m


func test_plane() -> void:
	var m: Node = await meadows()
	var mb: Battle = m.get_node("Battle")
	var md: Meadows = mb.get_node("Meadows")
	ok(mb.on_map(Vector2i.ZERO) and mb.on_map(Vector2i(12, 12)) and not mb.on_map(Vector2i(60, 60)), "generated around the party, not beyond")
	ok(mb.objective_lines(mb.player.faction) == ["Demons slain: 0 / 30"], "the battle lists its objective for the HUD's panel: the kill tally")
	ok(mb.terrain(Vector2i.ZERO).name == "Grass" and mb.depth(Vector2i(1, 0)) == 0, "the landing kept dry")
	var kinds := {}
	for x in range(-150, 150, 3):
		for y in range(-150, 150, 3):
			kinds[md.ground_at(Vector2i(x, y))] = true
	ok(kinds.has(&"pond") and kinds.has(&"shallows") and kinds.has(&"stream") and kinds.has(&"brush") and kinds.has(&"grass"), "grass, brush, ponds, shallows and streams: %s" % [kinds.keys()])
	md.ensure_around(Vector2i(60, 60))
	ok(mb.on_map(Vector2i(60, 60)), "more of it as the party goes")
	ok(mb.members(lancin).size() == 7 and demons in mb.order, "the starter, both commanders and four soldiers on its side; the demons in the order with nobody yet")
	m.free()


# Lakes (F139): a blob of pond ringed with shallows and reeds, found among the chunks (lake_of(), from the seed alone), some with a
# Siren's perch of rocks off shore; each a Locale a unit remembers, bringing Undines (1-2) and Sirens (1-3) on the demons' turn - not
# counted against the spawn cap.
func test_lakes() -> void:
	var m: Node = await meadows()
	var mb: Battle = m.get_node("Battle")
	var md: Meadows = mb.get_node("Meadows")
	md.ensure_around(Vector2i(3, -18))
	var lake: Dictionary = md.lake_of(Vector2i(0, -2))
	ok(not lake.is_empty() and lake.rocks.size() in range(2, 6) and lake.sirens in range(1, 4), "seed 7 has a lake with a perch: %s" % [lake])
	var kinds := {}
	for c in mb.cells_near(lake.center, lake.water + 4.0):
		kinds[mb.terrain(c).name] = true
	ok(kinds.has("Pond") and kinds.has("Shallows") and kinds.has("Reeds") and kinds.has("Wet Rock") and mb.screens, "pond, shallows, reeds and the perch's rocks: %s" % [kinds.keys()])
	ok(mb.locale_at(lake.rocks[0]).name.begins_with("Siren's perch") and mb.locale_at(lake.center + Vector2i(0, 4)).name.begins_with("Lake"), "the perch within the lake, both places a unit may remember")
	ok(mb.members(demons).is_empty(), "its dwellers wait for the demons' turn")
	md._populate()
	var sirens := mb.members(demons).filter(func(u: Unit): return u.has_tag(&"siren"))
	ok(sirens.size() >= lake.sirens and sirens.any(func(u: Unit): return u.cell in lake.rocks) and md.residents.size() == mb.members(demons).size() and md.alive_demons() == 0,
			"Sirens on the rocks, Undines in the water, none against the cap (%d)" % md.residents.size())
	m.free()


# The plane streams: a chunk is the same whichever order it's reached in (its seed's noise alone), and
# what loops over "the tiles near here" walks only the box around it (Battle.cells_near()), so the work
# stays the area's as the plane grows - no whole-map get_used_cells() loop in Battle or the AI.
func test_streaming() -> void:
	var m: Node = await meadows()
	var mb: Battle = m.get_node("Battle")
	var md: Meadows = mb.get_node("Meadows")
	md.ensure_around(Vector2i(60, 60))
	var first := {}
	for c in mb.cells_near(Vector2i(60, 60), 16):
		first[c] = mb.map.get_cell_atlas_coords(c)
	m.free()
	m = await meadows()
	mb = m.get_node("Battle")
	md = mb.get_node("Meadows")
	md.ensure_around(Vector2i(-60, 30))
	md.ensure_around(Vector2i(60, 60))
	ok(first.size() > 600 and first.keys().all(func(c: Vector2i): return mb.map.get_cell_atlas_coords(c) == first[c]), "the same seed, reached another way: the same ground")
	var near := mb.cells_near(Vector2i(60, 60), 3)
	ok(near.size() == mb.map.get_used_cells().filter(func(c: Vector2i): return Vector2(c).distance_to(Vector2(60, 60)) <= 3.5).size(), "cells_near: every tile within reach, from its box")
	var was := mb.on_map(Vector2i(90, 90))
	mb.move(mb.player, Vector2i(83, 83))
	mb.driven.emit(mb.player, null, [] as Array[StringName], 3, false)
	ok(not was and mb.on_map(Vector2i(90, 90)), "pushed to its edge: the plane grows around it")
	for f in ["res://Scripts/Battle.gd", "res://Scripts/AI.gd", "res://Scripts/HUD.gd", "res://Scripts/Overlay.gd"]:
		var code := FileAccess.get_file_as_string(f).split("\n")
		ok(not Array(code).any(func(l: String): return "get_used_cells()" in l and not l.strip_edges().begins_with("#")), "%s loops over no whole map" % f.get_file())
	m.free()


func test_sight() -> void:
	var m: Node = await meadows()
	var mb: Battle = m.get_node("Battle")
	var me := mb.player
	me.wisdom = 12
	var s: Unit = mb.summon(load("res://Scenes/siren.tscn"), demons, me.cell + Vector2i(14, 0))
	ok(mb.read(me, s).net <= -4 and mb.read(me, s).cell == null, "beyond its wisdom total (12): not perceived at all")
	mb.move(s, me.cell + Vector2i(9, 0))
	var r := mb.read(me, s)
	ok(r.cell == s.cell and r.vibe == "" and r.name == "", "within it but past half: where it is, not how it looks")
	mb.move(s, me.cell + Vector2i(4, 0))
	ok(mb.read(me, s).net > -2, "within half: as close as anything")
	mb.conditions.append(&"fog")
	mb.move(s, me.cell + Vector2i(7, 0))
	ok(mb.perception_range(me) == 6.0 and mb.read(me, s).net <= -4, "fog halves it")
	mb.fog_rank = 2
	ok(mb.perception_range(me) == 4.0 and mb.fog_at(me.cell) == 2, "rank 2 fog: a third")
	mb.fog_rank = 0
	mb.zones.append(Battle.Zone.new(&"fog", {me.cell: 3} as Dictionary[Vector2i, int], 2, me.faction))
	ok(mb.perception_range(me) == 3.0, "a rank 3 fog zone where it stands: a quarter (strongest rank wins over the area's 1)")
	mb.zones.clear()
	m.free()


func test_spawning() -> void:
	var m: Node = await meadows()
	var mb: Battle = m.get_node("Battle")
	var md: Meadows = mb.get_node("Meadows")
	ok(md.cap() == 7, "the cap: the party's 7 x difficulty 1")
	var by_water: Formation = load("res://Formations/siren_by_water.tres")
	var got := md.spawn(by_water)
	ok(got.size() == 1 and got[0].faction == demons, "a Siren by the water spawns")
	ok(md.party().all(func(u: Unit): return Vector2(u.cell).distance_to(Vector2(got[0].cell)) > mb.perception_range(u)), "beyond the whole party's perception")
	ok(md._beside(got[0].cell, &"water"), "beside water")
	var group := md.spawn(load("res://Formations/undine_and_sirens.tres"))
	ok(group.size() == 3 and group[0].tags.has(&"undine"), "an Undine and its two Sirens")
	ok(load("res://Formations/undine_and_sirens.tres").count(1.5) == 5 and load("res://Formations/sirens_by_water.tres").count(0.5) == 1, "harder areas bring more, easier fewer")
	ok(mb.last_seen(demons).size() == 7 and mb.last_seen(demons).keys().all(func(u: Unit): return u.faction == lancin), "they arrive knowing where the living are")
	var siren: PackedScene = load("res://Scenes/siren.tscn")
	var asked := mb.player.cell + Vector2i(3, 0)
	var plain := mb.summon(siren, demons, asked)
	ok(plain.cell == asked and mb.read(mb.player, plain).located(), "summon(): where it's asked, in plain view")
	var hid := mb.summon(siren, demons, asked, lancin)
	ok(md.party().all(func(o: Unit): return not mb.read(o, hid).located()), "summoned unseen by a side: none of it makes it out (Battle.read())")
	ok(mb.beyond_sight(hid.cell, md.party()) and not mb.beyond_sight(asked, md.party()), "it guessed past the party's perception range first (read only to confirm)")
	ok(hid.cell.distance_to(asked) < 30.0, "the nearest such tile, not just anywhere: %s" % [hid.cell])
	mb.conditions.append(&"fog")
	var nearer := mb.summon(siren, demons, asked, lancin)
	ok(nearer.cell.distance_to(asked) < hid.cell.distance_to(asked), "fog halves sight: it comes nearer")
	m.free()


func test_cap_counts_the_living() -> void:
	var m: Node = await meadows()
	var mb: Battle = m.get_node("Battle")
	var md: Meadows = mb.get_node("Meadows")
	for i in 3:
		md.spawn(load("res://Formations/undine_and_sirens.tres"))
	ok(md.alive_demons() == 9 and md.cap() == 7, "9 demons against the party's 7")
	for u in md.party().filter(func(x: Unit): return x != mb.player).slice(0, 4):
		u.hearts = 0
		u.damage(999)
	ok(md.party().size() == 3 and md.cap() == 3, "4 of the party fall: the cap counts the living, 3")
	md._on_turn(lancin, demons)
	ok(md.alive_demons() == 9, "the demons over it stay; none join until they're under it")
	m.free()


func test_portal() -> void:
	var m: Node = await meadows()
	var mb: Battle = m.get_node("Battle")
	var md: Meadows = mb.get_node("Meadows")
	md.spawns = false
	var last: Unit
	for i in md.kills_needed:
		last = mb.summon(load("res://Scenes/siren.tscn"), demons, mb.player.cell + Vector2i(5, 0))
		last.died.connect(md._on_kill)
		var at := last.cell
		last.damage(999)
		if i == md.kills_needed - 1:
			ok(md.portal == at, "the portal forms where the 30th fell")
	ok(md.kills == 30 and md.portal_turns == 3 and not md.opened and mb.phase != Battle.Phase.OVER, "it opens in 3 x difficulty turns; the fight goes on with no demons standing")
	ok(mb.objective_lines(mb.player.faction) == ["Demons slain: 30 / 30", "The portal opens in 3"], "the objective follows: kills, then the portal's clock")
	var exit: Skill = load("res://Skills/emergency_exit.tres")
	mb.player.learned.append(slot(exit, 2)); mb.player.sync_bar()
	load("res://Behaviours/emergency_exit.gd").open(mb, mb.player, exit, 2, 2)
	ok(md.portal_turns == 1 and mb.pockets.is_empty(), "Emergency Exit II: the forming portal 2 turns sooner, no pocket")
	md._on_turn(demons, mb.player.faction)
	ok(md.opened, "open a turn later")
	mb.move(mb.player, md.portal + Vector2i(1, 0))
	mb.traveled.emit(mb.player, mb.player.cell, [mb.player.cell, md.portal] as Array[Vector2i])
	ok(mb.phase == Battle.Phase.OVER and mb.won(mb.player.faction), "stepping onto it: the party wins at once")
	m.free()


func test_tower_difficulty() -> void:
	var m: Node = await meadows(1.5)
	var mb: Battle = m.get_node("Battle")
	ok(mb.difficulty == 1.5 and Game.difficulty == 0.0 and mb.get_node("Meadows").cap() == 11, "Gamut's Tower's pick: harsh (1.5), the cap 7 x 1.5 rounded up")
	ok(Difficulty.area(1.5) == &"difficult" and Difficulty.area(0.5) == &"approachable", "area difficulty on the check ladder")
	m.free()
	Game.dungeon = load("res://Dungeons/infernal_meadows.tres")
	m = await meadows(1.0)
	mb = m.get_node("Battle")
	ok(mb.rewards.filter(func(it: Item): return it.charts.is_empty()).map(func(it: Item): return it.name) == ["Health Potion", "Mana Potion", "Heart"] and Game.dungeon == null, "entered from the tower: its rewards at that floor")
	m.free()


func test_camera() -> void:
	var m: Node = await meadows()
	var mb: Battle = m.get_node("Battle")
	var cam: BattleCamera = m.get_node("Camera")
	var fake := {selected = null}
	ok(cam.target() == mb.player, "on the player's unit")
	var other: Unit = mb.members(lancin).filter(func(u: Unit): return u != mb.player)[0]
	cam.focus = other
	ok(cam.target() == other, "Home's pick: kept to")
	cam.home()
	ok(cam.focus == null and cam.target() == mb.player, "Home again: back to the player's unit")
	cam.hud = Eyes.new(mb)
	mb.move(other, mb.player.cell + Vector2i(8, 0))
	mb.traveled.emit(other, other.cell, [other.cell] as Array[Vector2i])
	ok(cam.target() == other, "follows the active unit once it's far off centre")
	var lurker: Unit = mb.summon(load("res://Scenes/siren.tscn"), demons, mb.player.cell + Vector2i(30, 0))
	mb.traveled.emit(lurker, lurker.cell, [lurker.cell] as Array[Vector2i])
	ok(cam.target() == other, "not to a demon acting out of sight")
	var at := cam.global_position
	cam.pan(Vector2(40, 0))
	ok(cam.target() == null and cam.global_position == at + Vector2(40, 0), "panned: it holds there")
	ok(InputMap.has_action(&"camera_left") and &"camera_down" in KeyBinds.actions() and KeyBinds.key_of(&"camera_up") == "Up", "the arrow keys, rebindable")
	var view := Vector2(480, 270)
	var side: Array[Rect2] = [Rect2(0, 0, 77, 270)]
	var ev := func(p: Vector2) -> Vector2: return BattleCamera.edge_vec(p, view, side)
	var near := func(a: float, b: float) -> bool: return absf(a - b) < 0.03
	ok(ev.call(Vector2(240, 0)) == Vector2(0, -1) and ev.call(Vector2(300, 270)).y > 0.9 and ev.call(Vector2(240, 135)) == Vector2.ZERO, "an edge pan pushes out from the middle: top up, bottom down, the middle nowhere")
	ok(near.call(ev.call(Vector2(240, 1)).length(), 1.0) and near.call(ev.call(Vector2(479, 1)).length(), 1.0) and near.call(ev.call(Vector2(479, 135)).length(), 1.0) and ev.call(Vector2(479, 1)).x > 0.5 and ev.call(Vector2(479, 1)).y < -0.5, "top-middle, the corner and the side move the view equally fast, the corner on the diagonal")
	ok(ev.call(Vector2(240, 20)) == Vector2.ZERO and ev.call(Vector2(240, 10)).length() > 0.0 and ev.call(Vector2(240, 10)).length() < ev.call(Vector2(240, 3)).length(), "a dead zone round the middle, then a ramp: deeper into the edge, faster")
	ok(ev.call(Vector2(1, 100)) == Vector2.ZERO and ev.call(Vector2(1, 1)) == Vector2.ZERO, "over a HUD panel at the edge: no pan")
	ok(BattleCamera.map_gain(Vector2(240, 135), view) == 0.75 and BattleCamera.map_gain(Vector2(480, 270), view) == 1.0 and BattleCamera.map_gain(Vector2(1920, 270), view) == 2.0 and BattleCamera.map_gain(Vector2(960, 540), view) > 1.2 and BattleCamera.map_gain(Vector2.ZERO, view) == 0.75, "a bigger map pans faster, kept between 0.75 and 2")
	var swipe := InputEventPanGesture.new()
	swipe.delta = Vector2(0, 10)
	swipe.position = Vector2(300, 100)
	at = cam.global_position
	var home := at
	cam._input(swipe)
	ok(cam.global_position == at + BattleCamera.gesture_by(swipe.delta, cam.zoom.x, BattleCamera.map_gain(cam.map_size(), cam.get_viewport_rect().size), cam.gesture_speed()) and cam.global_position.y > at.y, "a two-finger trackpad scroll pans the view")
	cam._gesture_until = 0  # (a platform sending native gestures and touches both: the touches wait a moment after one)
	var touch := func(i: int, down: bool) -> void:
		var t := InputEventScreenTouch.new()
		t.index = i
		t.pressed = down
		cam._input(t)
	var finger := InputEventScreenDrag.new()
	finger.relative = Vector2(20, 0)
	at = cam.global_position
	cam._input(finger)
	touch.call(0, true)
	cam._input(finger)
	ok(cam.global_position == at, "one finger: no pan (it's a mouse click or drag)")
	touch.call(1, true)
	cam._input(finger)
	ok(cam.global_position == at + BattleCamera.drag_by(finger.relative / 2.0, cam.zoom.x, cam.settings.drag_sensitivity), "two fingers drag the view the ground following them")
	touch.call(0, false)
	touch.call(1, false)
	var drag := InputEventMouseMotion.new()
	drag.relative = Vector2(20, 0)
	drag.button_mask = MOUSE_BUTTON_MASK_MIDDLE
	cam.global_position = home  # (the faster default pan has carried the view to its edge by now)
	at = cam.global_position
	cam._input(drag)
	ok(cam.global_position.is_equal_approx(at + BattleCamera.drag_by(drag.relative, cam.zoom.x, cam.settings.drag_sensitivity)) and cam.global_position.x < at.x, "a middle-drag pans the view the ground following the pointer")
	drag.button_mask = 0
	at = cam.global_position
	cam._input(drag)
	ok(cam.global_position == at, "a motion with no middle button held doesn't pan")
	# PanZoomCamera: a pinch zooms about the pointer, the point under it staying put; limits; a view-changed signal
	cam.pan(Vector2.ZERO)
	var size := cam.get_viewport_rect().size
	var cursor := Vector2(size.x * 0.75, size.y * 0.25)
	var under := func() -> Vector2: return cam.global_position + (cursor - size / 2.0) / cam.zoom.x
	var seen := []
	cam.view_changed.connect(func(_c: Vector2, z: float): seen.append(z))
	var world: Vector2 = under.call()
	cam.settings.zoom_sensitivity = 1.0  # (the player's slider is another test's)
	var pinch := InputEventMagnifyGesture.new()
	pinch.position = cursor
	pinch.factor = 1.5
	cam._input(pinch)
	cam.step_zoom(0.016)
	ok(cam.zoom.x > 1.0 and cam.zoom.x < 1.5, "a pinch glides toward its zoom, not at once")
	cam.step_zoom(10.0)
	ok(is_equal_approx(cam.zoom.x, 1.5) and (under.call() - world).length() < 0.01 and not seen.is_empty() and is_equal_approx(seen[-1], 1.5), "a pinch zooms about the cursor: the ground under it stays, and the view says it changed")
	pinch.factor = 100.0
	cam._input(pinch)
	cam.step_zoom(10.0)
	ok(cam.zoom.x == cam.settings.zoom_max, "zoom stops at its limit")
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel.pressed = true
	wheel.position = cursor
	cam._input(wheel)
	cam.step_zoom(10.0)
	ok(cam.zoom.x < cam.settings.zoom_max and cam.zoom.x > cam.settings.zoom_min, "the wheel zooms too")
	cam.zoom_to(cam.settings.zoom_min, size / 2.0)
	cam.pan(Vector2(100000, 100000))
	ok(cam.global_position.x <= cam.bounds.end.x + cam.settings.bounds_margin, "the view stays within the map's bounds")
	mb.turn_changed.emit(lancin, demons)
	ok(not cam.panned and cam.target() == mb.player, "a new turn: back to the player's unit")
	cam.zoom_to(2.0, size / 2.0)
	cam.pan(Vector2(30, 0))
	cam.reset_view()
	cam.step_zoom(INF)
	ok(is_equal_approx(cam.zoom.x, cam.home_zoom) and not cam.panned and cam.focus == null, "the reset key: the starting zoom, the hold on a pan or on Home let go")
	cam.hud.free()
	m.free()


# Stands in for the HUD: the player's unit's eyes.
class Eyes:
	extends Node
	var selected: Unit = null
	var b: Battle
	func _init(battle: Battle) -> void:
		b = battle
	func view(u: Unit) -> Read:
		return b.read(b.player, u)


# Squads (F132): a formation arrives as one entity off screen, counted against the cap, closing on the party, exploding into
# its units as one nears or an information skill (Battle.scried) reaches it; the units carry its id, one force to Memories.
func test_squads() -> void:
	var m: Node = await meadows()
	var mb: Battle = m.get_node("Battle")
	var md: Meadows = mb.get_node("Meadows")
	md.spawns = false
	var pack: Formation = load("res://Formations/dog_pack.tres")
	Formation.tuning().seek_tags = []  # the dogs are predators (they would muster 5); this counts a plain 4
	Formation._seeking.clear()
	var s := md.muster(pack)
	ok(s != null and md.squads == [s] and mb.members(demons).is_empty() and s.size() == 4 and md.alive_demons() == 4, "mustered: one entity off screen, its 4 units counted")
	s.cell = mb.player.cell + Vector2i(30, 0)
	md.advance()
	ok(md.party().all(func(u: Unit): return u.squad == &"party"), "the party is a squad")
	var from := s.cell
	md.advance()
	ok(s.cell != from and not s.exploded, "it closes on the party a turn at a time")
	var far := md.muster(pack)
	far.cell = mb.player.cell + Vector2i(40, 0)
	for i in 40:
		md.advance()
		if s.exploded:
			break
	ok(s.exploded and md.squads == [far] and s.members.size() == 4 and s.members.all(func(u: Unit): return u.squad == s.id and u.faction == demons), "nearing the party's perception it explodes into its units, marked with its id")
	mb.scried.emit(mb.player, 60)
	ok(far.exploded and md.squads.is_empty() and mb.members(demons).size() == 8, "an information skill's reach explodes it early")
	mb.player.cell = s.members[0].cell + Vector2i(1, 0)
	mb.player.hp = mb.player.max_hp
	for u in [mb.player]:
		u.wisdom = 14; u.intelligence = 10; u.charisma = 10
	Memories.take(mb, mb.player)
	var forces := Memories.recalled(mb.player, Memories.FORCE)
	ok(forces.any(func(f: Dictionary): return f.name == String(s.id) and f.count == 4), "Memories recalls a squad as one force: %s" % [forces])
	Formation.tuning().seek_tags = [&"predator"]
	Formation._seeking.clear()
	m.free()


# Spawn luck (F137, Tuning/spawn.tres): luck trims a group by at most 1 (unlucky adds, to the same limit); a group of challenge
# seekers gains instead, never past most; the party's luck is what Meadows passes down.
func test_spawn_luck() -> void:
	var pack: Formation = load("res://Formations/dog_pack.tres")
	var t := Formation.tuning()
	t.seek_tags = []  # the dogs bear predator (a seeker by tag); with no tag read they are not seekers
	Formation._seeking.clear()
	ok(not pack.seeking() and pack.count(1.0) == 4 and pack.count(1.0, 1) == 4 and pack.count(1.0, 2) == 3 and pack.count(1.0, 40) == 3, "luck trims one at most: %d" % pack.count(1.0, 40))
	ok(pack.count(1.0, -4) == 5 and pack.count(1.0, 0) == 4, "bad luck adds one at most")
	ok(pack.count(0.5, 40) == pack.least, "never below its least")
	t.seek_tags = [&"predator"]  # the Meadows dogs bear it
	Formation._seeking.clear()
	ok(pack.seeking() and pack.count(1.0, 40) == 5 and pack.count(2.0, 0) == 6, "seekers gain one instead of the luck cut, up to most")
	var m: Node = await meadows()
	var md: Meadows = m.get_node("Battle/Meadows")
	ok(md.party_luck() == roundi(md.party()[0].luck), "Meadows passes the party's luck")
	m.free()
