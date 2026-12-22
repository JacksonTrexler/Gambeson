extends Test

# Illusory ground (Scripts/Mirage.gd, Terrain/illusory_spikes.tres): one state per viewer and illusion (Layer.seen).

const SPIKES := "res://Terrain/illusory_spikes.tres"


func _layer(c: Vector2i, rank: int, by: Unit) -> Battle.Layer:
	return b.lay_mirage(c, load(SPIKES), by, rank, 4)


func test_attack_eases_look() -> void:
	var seer := v(3)
	var caster := v(1)
	stage(lancin, {caster: Vector2i(1, 2), seer: Vector2i(5, 5)})
	var cell := Vector2i(5, 6)
	var plain := 0
	var struck := 0
	for i in 60:
		var l := _layer(cell, 7, caster)
		seer.suspicion.clear()
		plain += int(Mirage.look(b, seer, cell, l))
		l.seen.clear()
		seer.suspicion.clear()
		var t := IllusionTuning.current()
		struck += int(Mirage.look(b, seer, cell, l, t.struck_bonus, t.struck_edge))
		b.layers.erase(cell)
	ok(struck > plain + 10, "a blow through an illusion makes it much easier to look at (%d plain, %d struck of 60)" % [plain, struck])
	var l := _layer(cell, 1, caster)  # via Battle.expose: the attacker looks as the blow goes through
	var hits := 0
	for i in 20:
		l.seen.clear()
		seer.suspicion.clear()
		b.expose(cell, [&"pierce"], seer)
		hits += int(Mirage.level(seer, cell, l) > 0)
	ok(hits > 15, "expose() sends its attacker's look (%d of 20 unmasked at rank 1)" % hits)


func test_unmasked_is_not_immune() -> void:
	var victim := v(3)
	var caster := v(1)
	stage(lancin, {caster: Vector2i(1, 2), victim: Vector2i(5, 5)})
	var cell := Vector2i(5, 5)
	victim.max_hp = 400
	var l := _layer(cell, 4, caster)
	var lost := {0: 0, 1: 0, 2: 0}
	for lvl in 3:
		for i in 30:
			victim.hp = victim.max_hp
			victim.illusory = 0
			victim.suspicion.clear()
			l.seen.clear()
			if lvl > 0:
				l.seen[victim] = lvl
			Mirage.step(b, victim, cell)
			lost[lvl] += victim.max_hp - victim.hp
	ok(lost[0] > 0 and lost[1] > 0 and lost[1] * 10 < lost[0] * 8, "unmasked, it takes well under what fooled does of the illusion (%d vs %d vs %d)" % [lost[1], lost[0], lost[2]])
	ok(lost[2] == 0, "immune, nothing")
	victim.hp = victim.max_hp
	victim.illusory = 0
	l.seen.clear()
	Mirage.step(b, victim, cell)
	ok(victim.illusory > 0 and Mirage.level(victim, cell, l) == 1, "fooled, the blow is Illusion Damage, and it knows now (unmasked)")
	ok(Mirage.level(caster, cell, l) == 2, "the caster's side is always immune")


# F234: a walker plans round an illusory tile by how much of it still bites: IllusionTuning.fooled_share fooled (w55: Illusion Damage recovers, so a point is
# worth under a real one), known_share unmasked,
# none immune (the caster's side crosses it as plain ground, Mirage.weight()).
func test_walkers_weigh_what_they_know() -> void:
	var dest := Vector2i(6, 4)
	var cell := Vector2i(7, 4)
	stage(lancin, {v(1): Vector2i(1, 1), v(2): Vector2i(8, 4), v(3): Vector2i(1, 5)})
	var w := v(2)
	w.movement = 9
	w.intelligence = 12  # it plans (a negative foresight allowance walks the line)
	w.refresh()
	sharp(w)
	var l := _layer(cell, 3, v(1))
	var owed := {}
	var ways := {}
	for who in [[lancin, 2], [nemes, 0], [nemes, 1], [nemes, 2]]:
		w.faction = who[0]
		l.seen[w] = who[1]
		b._views.clear()
		var key: String = "%s%d" % [who[0].name, who[1]]
		owed[key] = b.hazard(w, cell, b.read(w, cell)).get(&"hp", 0.0)
		ways[key] = cell in b.route(w, dest, b.line(Vector2i(8, 4), dest, w.luck, w))
	var mean := 3.5
	var tune := IllusionTuning.current()
	ok(is_equal_approx(owed[nemes.name + "0"], mean * tune.fooled_share) and is_equal_approx(owed[nemes.name + "1"], mean * tune.known_share), "fooled it weighs fooled_share of the dice, unmasked known_share (%s)" % [owed])
	ok(tune.fooled_share < 1.0 and tune.fooled_share >= tune.known_share, "a point of Illusion Damage weighs under a point of HP, and more once it is known to be only that")
	ok(owed[lancin.name + "2"] == 0.0 and owed[nemes.name + "2"] == 0.0 and ways[lancin.name + "2"] and ways[nemes.name + "2"], "immune it weighs none and walks straight over it (%s)" % [ways])
	ok(not ways[nemes.name + "0"] and not ways[nemes.name + "1"], "fooled or unmasked, it goes round (%s)" % [ways])
