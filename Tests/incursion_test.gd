extends Test

# The Olentian Incursion (Scenes/olentian_incursion.tscn, Incursion.gd, Gravity.gd, Tuning/void.tres): platforms in rings round clouds of
# void, dark and light-swallowing; the Olent (neutral and aloof elsewhere) attack as an army of squads; gravity pulls loose units to the
# clouds a tile a turn; beat the army and the material portals open, and stepping onto one wins.

var olent: Faction = load("res://Factions/olent.tres")


func incursion() -> Node:
	Game.starter = {faction = lancin, role = load("res://Roles/fighter.tres"), name = "Brick"}
	var m: Node = load("res://Scenes/olentian_incursion.tscn").instantiate()
	m.get_node("Battle/Incursion").seed = 3
	tree.root.add_child(m)
	await tree.process_frame
	return m


func test_field() -> void:
	var m: Node = await incursion()
	var mb: Battle = m.get_node("Battle")
	var inc: Incursion = mb.get_node("Incursion")
	var t := VoidTuning.current()
	ok(mb.terrain(t.clouds[0]).name == "Void Pit" and mb.terrain(t.clouds[0] + Vector2i(0, 3)).name == "Void Sky" and mb.terrain(inc.landing).name == "Stone", "a pit at a cloud's heart, sky in its moat, a platform past it")
	ok(inc.rings.size() == t.clouds.size() and inc.rings.all(func(r: Array): return r.size() > 12), "a ring of platform round every cloud")
	var linked := {inc.landing: true}  # the rings are joined: the landing reaches the portals on foot
	var queue: Array[Vector2i] = [inc.landing]
	while not queue.is_empty():
		var at: Vector2i = queue.pop_back()
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if at + d not in linked and mb.terrain(at + d).name == "Stone":
				linked[at + d] = true
				queue.append(at + d)
	ok(inc.portals.size() == t.portals and inc.portals.all(func(c: Vector2i): return c in linked and inc.ring_of(c) == t.clouds.size() - 1), "the portals lie on the far ring, on foot from the landing")
	ok(mb.zones.any(func(z: Battle.Zone): return z.kind == &"dark" and t.clouds[0] in z.levels and z.levels[t.clouds[0]] == t.pit_dark and not (inc.landing in z.levels)) and mb.gloom == t.gloom, "darkness over the void alone, a gloomier map")
	ok(mb.player.cell == inc.landing and mb.members(mb.companion_side).size() >= 6 and mb.members(mb.companion_side).all(func(u: Unit): return inc.ring_of(u.cell) == 0), "the party lands on the first ring, with its companions")
	ok(not inc.invaders.neutral and not inc.invaders.aloof and olent.neutral and olent.aloof and inc.invaders in mb.lasting, "the Olent attack here as a copy of their side; the shared resource is as it was")
	ok(inc.squads.size() >= 3 and inc.squads.all(func(s: Squad): return s.faction == inc.invaders and s.army == &"incursion") and inc.total == inc.left(), "the army musters as squads off screen")
	ok(mb.objective_lines(mb.player.faction)[0].begins_with("Hold against the Olent: 0 / %d" % inc.total), "its objective is listed")
	m.free()


func test_gravity() -> void:
	var m: Node = await incursion()
	var mb: Battle = m.get_node("Battle")
	var inc: Incursion = mb.get_node("Incursion")
	var g: Gravity = mb.get_node("Gravity")
	var t := VoidTuning.current()
	var cloud := t.clouds[0]
	var sky := cloud + Vector2i(0, 3)
	ok(mb.terrain(sky).name == "Void Sky", "the moat is sky")
	var u: Unit = mb.summon(load("res://Scenes/olent_floater.tscn"), inc.invaders, sky + Vector2i(1, 0))
	u.learned.append(slot(load("res://Skills/floaty.tres")))
	u.sync_bar()
	u.refresh()
	var easy := t.resist
	t.resist = &"impossible"  # a weakling cannot hold fast: the pull always lands (the resist check is below)
	u.strength = 1
	u.dexterity = 1
	var was := Vector2(u.cell).distance_to(Vector2(cloud))
	var told := []
	mb.driven.connect(func(x: Unit, _by: Unit, tags: Array[StringName], _went: int, _hit: bool): told.append([x, tags]))
	ok(u.has_tag(&"floating") and g.pull(u) == t.pull and Vector2(u.cell).distance_to(Vector2(cloud)) < was and u.is_alive() and told[0][1] == [&"gravity"], "a floater over void is drawn a tile toward the cloud, told as forced movement, and stays up")
	var walker := mb.player
	var at := walker.cell
	ok(g.pull(walker) == 0 and walker.cell == at, "a walker on a platform is not pulled")
	mb.move(u, Vector2i(0, 0))
	ok(g.pull(u) == 0, "past the radius, no pull")
	t.resist = easy
	ok(g.rank_of(cloud) == VoidTuning.current().cloud_rank and mb.terrain(cloud).gravity_rank == 1, "a cloud's reach is its rank in tiles: the Incursion lifts its pits over the filler pit's 1")
	mb.move(u, sky)
	u.strength = 40  # a strong, nimble unit holds fast (str-dex hybrid save against the pit's rank)
	u.dexterity = 40
	var held := u.cell
	ok(g.pull(u) == 0 and u.cell == held, "a unit that passes the str-dex check is not drawn")
	m.free()


func test_phases() -> void:
	var m: Node = await incursion()
	var mb: Battle = m.get_node("Battle")
	var inc: Incursion = mb.get_node("Incursion")
	var s := inc.squads[0]
	var heads := s.scenes.size()
	mb.roll_initiative()
	ok(mb.rolls[inc.invaders].size() == inc.total, "the army off screen rolls initiative a head, so its side's figure shows its strength")
	s.cell = inc.landing + Vector2i(1, 0)  # perceived right beside the party: it still arrives at a distance
	inc.arrive(s)
	ok(s.members.all(func(u: Unit): return inc.hostile_to(inc.invaders).all(func(p: Unit): return Vector2(p.cell).distance_to(Vector2(u.cell)) >= VoidTuning.current().standoff)), "an army unit arrives at least the standoff from the party")
	ok(s.members.all(func(u: Unit): return u.has_tag(&"planar")) and mb.portitis(mb.player) == 0.0 and not mb.player.has_tag(&"planar"), "an Olent arrives planar (Portitis meets a unit of the void), the party's own is never")
	mb.summon(load("res://Scenes/olent_floater.tscn"), inc.invaders, inc.landing + Vector2i(0, 1))  # an Olent that is not of the army
	ok(inc.left() <= inc.total and mb.objective_lines(mb.player.faction)[0].begins_with("Hold against the Olent: 0 / %d" % inc.total), "someone else fighting for the Olent is not an army head: never a negative count")
	ok(s.exploded and s.members.size() == heads and s.members.all(func(u: Unit): return u.faction == inc.invaders and mb.footing(u, u.cell)), "a squad explodes into its units, all on footing")
	var all := inc.heads.duplicate()
	for q in inc.squads.duplicate():
		inc.arrive(q)
	ok(inc.phase == &"defend" and inc.left() == inc.heads.size() and inc.left() >= all.size(), "the army still stands: the portals are dormant")
	mb.move(mb.player, inc.portals[0])
	inc._step(mb.player, [] as Array[Vector2i])
	ok(mb.phase != Battle.Phase.OVER, "a dormant portal does nothing")
	mb.move(mb.player, inc.landing)
	for u in mb.members(inc.invaders):  # (the floater too)
		u.slay()
		Downed.succumb(u, &"slain")  # a Knight's Tenacity puts it down, not out
	inc._check()
	ok(inc.phase == &"exit" and inc.marks.all(func(k: PortalMark): return k.turns == 0) and mb.objective_lines(mb.player.faction)[0] == "The portals are open", "the army beaten: the portals open")
	ok(mb.phase != Battle.Phase.OVER, "beating the army doesn't end the battle")
	mb.move(mb.player, inc.portals[0])
	inc._step(mb.player, [] as Array[Vector2i])
	ok(mb.phase == Battle.Phase.OVER and mb.won(mb.player.faction), "a unit of the player's side on an open portal wins")
	m.free()
