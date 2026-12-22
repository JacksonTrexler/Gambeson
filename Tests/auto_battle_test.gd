extends Test

# The auto battle toggle (the user, 2026-12-10 F189): a unit left to its own behaviour acts as AI.act() picks, as any unit not player-controlled;
# per unit, and for the whole party (hold the key). One rule: the toggle sends units down the AI path.


func test_auto_defers_to_ai() -> void:
	stage(lancin, {v(1): Vector2i(1, 2), v(2): Vector2i(1, 3), v(3): Vector2i(8, 2)})
	var h := await hud(v(1))
	var start := v(2).cell
	h.command.order(v(2))  # told something already: still left to itself once auto
	h.toggle_auto(v(2))
	ok(h.command.autoed(v(2)) and not h.command.autoed(v(1)), "the ally is on auto, the leader is not")
	ok(v(2).cell != start and v(2) in h.command.locked, "it acted as the AI would (walked toward the foe) and takes no second go this turn")
	h.command.new_turn()
	ok(v(2) not in h.command.ordered and v(2) in h.command.idle(), "next turn an ally on auto is among those that act on their own, orders or none")
	h.command.order(v(2))
	ok(v(2) in h.command.idle(), "even once ordered")
	h.toggle_auto(v(2))
	ok(not h.command.autoed(v(2)), "taken back off auto, the ally is the player's again")
	# the party: no one at the helm, the side plays itself and the turn passes
	h.auto_key(true)
	h._tick_auto(HudTuning.current().auto_hold * 0.5)
	ok(not h.command.auto_party, "a short press of the key does not toggle the party")
	h._tick_auto(HudTuning.current().auto_hold)
	ok(h.command.auto_party and h.autopilot() and not h.my_turn(), "held for the knob's time, the whole party is on auto and takes no orders")
	h._tick_auto(10.0)
	ok(h.command.auto_party, "one hold toggles once")
	h.auto_key(false)
	h.select(v(2))  # the one Auto button: lit for anyone while the party is on auto, and pressing it hands the party back
	h._refresh()
	ok(h.auto_button.button_pressed, "the Auto button is lit for the whole party")
	h.toggle_auto(v(2))
	ok(not h.command.auto_party and not h.command.auto_units.has(v(2)), "pressed on a unit that is on auto only with the party, it turns the party's off")
	h.toggle_auto_party()
	for i in 30:
		await tree.process_frame
	ok(b.turn == nemes, "its turn played itself and passed (the leader included)")
	h.free()


# The goal: "parties with a good build for a specific scenario should be able to clear lower to medium difficulty dungeons with minimal
# oversight and risk". A Fighter, Cleric, Ranger and Mage on auto (Tests/sims/auto_dungeon.gd) take # difficulty 0.5, never touched; most runs are cleared. AUTO_N sets the seeds (the report's win rate); the suite runs a few.
func test_party_clears_low_dungeon() -> void:
	var n := int(OS.get_environment("AUTO_N")) if OS.get_environment("AUTO_N") != "" else 4
	var sim: Variant = load("res://Tests/sims/auto_dungeon.gd").new()
	var won := 0
	var lines: Array[String] = []
	for seed in n:
		var r: Dictionary = await sim.run(tree, seed + 1)
		won += 1 if r.won else 0
		lines.append("seed %d: %s, %d waves, %d of 4 left, %d rounds" % [seed + 1, "cleared" if r.won else "failed", r.waves, r.alive, r.rounds])
	print("AUTO %d of %d cleared (%.0f%%)\n  %s" % [won, n, 100.0 * won / n, "\n  ".join(lines)])
	ok(won * 4 >= n * 3, "an auto party clears a low-difficulty dungeon most of the time (%d of %d)" % [won, n])


# The stall of w43-stalls: the turn order is rolled once, from the units there then, so a side that came after (the Olent camp's muster, a second
# wave once the first side was wiped out and dropped from the order) was never in it and its units never took a turn. summon() (bring()) now
# gives a side its place (Battle._enlist()). Cheap rule: a wiped-out side's reinforcements, and a side new to the field, each get a turn.
func test_reinforcements_get_a_turn() -> void:
	stage(lancin, {v(1): Vector2i(1, 2), v(3): Vector2i(8, 2)})
	b.phase = Battle.Phase.TURNS
	for u in [v(2), v(4), v(3)]:
		u.slay()
	ok(nemes not in b.order, "the side wiped out is out of the order")
	b.phase = Battle.Phase.TURNS
	var wave := b.summon(load("res://Scenes/villager.tscn"), nemes, Vector2i(8, 4))
	ok(wave != null and nemes in b.order, "a second wave puts its side back in the order")
	b.turn = lancin
	b.end_turn()
	ok(b.turn == nemes, "and the turn comes to it")
	var third: Faction = load("res://Factions/olent.tres")
	ok(third not in b.order and b.summon(load("res://Scenes/villager.tscn"), third, Vector2i(8, 6)) != null and third in b.order, "a side new to the field joins the order")
	var rolled := b.order.size()
	b.summon(load("res://Scenes/villager.tscn"), third, Vector2i(9, 6))
	ok(b.order.size() == rolled and b.order.count(third) == 1, "once")


# The same through the auto party's sim (Tests/sims/auto_dungeon.gd): two waves of the Rift's Undine and its Sirens on one field, at a low
# difficulty. Each wave takes turns and is cleared well inside the round cap (before the fix the second never stirred, then the round cap
# ended it), and each run is seeded.
func test_waves_and_the_formation_finish() -> void:
	var sim: Variant = load("res://Tests/sims/auto_dungeon.gd").new()
	var cleared := 0
	for seed in 3:
		var r: Dictionary = await sim.run(tree, seed + 1, 2, 0.4, 4, 25, "res://Formations/undine_and_sirens.tres")
		print("WAVES seed %d: %s" % [seed + 1, r])
		ok(r.foe_turns.all(func(n: int): return n > 0), "seed %d: every wave took its turns (%s)" % [seed + 1, r.foe_turns])
		ok(r.rounds < 40, "seed %d: the Undine and its Sirens finish within the round cap (%d rounds)" % [seed + 1, r.rounds])
		cleared += 1 if r.won else 0
	ok(cleared >= 1, "a party takes two low waves of them now and then (%d of 3)" % cleared)
