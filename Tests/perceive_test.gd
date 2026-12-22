extends Test

# Perceiving a skill without understanding it (Perception.understands(), perceives(), emote();
# HUD._understood(), _sensed()), and catching a failed try (Battle._caught()). docs/plans/w25-perceive.md.


# Casts hex from v(3) on t until a seed lands it (seed lands: true) or misses it; true when one did.
func hex_until(t: Unit, lands: bool) -> bool:
	for seed in 60:
		b.rng.seed = seed
		v(3).refresh()
		v(3).energy = 10
		t.timed.erase(hex.effects[0])
		var hp := t.hp
		b.cast(v(3), hex, t)
		if (t.hp < hp) == lands:
			return true
	return false


# A party of low int and high wis (a dog's: Scenes/dog.tscn) sees a foe's Hex on one of its own
# land - the HP floater, an emote over it - but not the skill's name; one of int 10 there, the name.
func test_perceives_not_understands() -> void:
	var dog: Unit = load("res://Scenes/dog.tscn").instantiate()
	ok(not Perception.understands(dog, v(3), hex) and Perception.perceives(dog), "a dog perceives a skill but doesn't understand it")
	dog.free()
	stage(nemes, {v(1): Vector2i(3, 3), v(2): Vector2i(5, 3), v(3): Vector2i(6, 3)})
	for u in [v(1), v(2)]:
		u.intelligence = 3
		u.wisdom = 14
		soak(u)
	var h := await hud(v(1))
	ok(hex_until(v(2), true), "Hex lands")
	var text := h.log_box.get_parsed_text()
	ok("Hex" not in text and "does something to" in text and "looks upset" in text, "no one of int there: no skill name, what it looks like (%s)" % text)
	var labels := h.overlay.top.get_children().filter(func(f): return f is Label).map(func(f): return f.text)
	ok(Emotes.symbol("upset") in labels and labels.any(func(x: String): return x.begins_with("-")), "an emote and the HP floater (%s)" % [labels])
	v(1).intelligence = 10
	h.log_box.clear()
	ok(hex_until(v(2), true), "Hex lands again")
	ok("Hex" in h.log_box.get_parsed_text(), "one of int 10 there understands it: its name")
	h.free()


# The ability table and a unit's information (Difficulty.ability(), Unit.information(), Perception.judge()): levels at their
# scores; the mean of int, wis and cha, or a lead stat; the `information` stat takes from it and from what reads it.
func test_information() -> void:
	var lv := [5, 6, 8, 11, 12, 14].map(func(n): return Difficulty.ability(n))
	ok(lv == [&"nonexistent", &"low", &"middling", &"middling", &"serviceable", &"high"], "a score reads as its level (%s)" % [lv])
	var u := v(1)
	u.intelligence = 6
	u.wisdom = 12
	u.charisma = 12
	ok(is_equal_approx(u.information(), 10.0) and u.information(&"wisdom") == 12.0, "the mean of int, wis and cha; a lead stat alone")
	ok(Perception.perceives(u) and not Perception.understands(u, v(3), hex), "wis 12 perceives; int 6 doesn't understand")
	var fog := effect("information", -3)
	u.afflict(fog, 1)
	ok(u.information() == 7.0 and not Perception.perceives(u), "an information effect lowers it, and what reads it")
	u.timed.erase(fog)
	u.intelligence = 12
	ok(is_equal_approx(Perception.judge(u, 12.0), 12.0 * 12.0 / 12.0) and Perception.judge(u, 12.0, true) == 12.0, "serviceable information judges a hit whole")
	u.wisdom = 3
	u.charisma = 3
	ok(Perception.judge(u, 12.0) < 8.0 and Perception.judge(u, 12.0, true) == 12.0, "poor wis and cha misjudge a hit on another, not their own")
	stage(nemes, {u: Vector2i(4, 3), v(3): Vector2i(5, 3)})
	v(3).max_hp = 40
	v(3).hp = 37
	var seen := b.read(u, v(3))
	ok(seen.hp != 37 and b.read(v(3), v(3)).hp == 37, "the same poor judge reads another's HP roughly (Perception.unit: the HUD and the AI both), its own exactly")


# A foe posing as a friend (Friendly stance, a light trick: one stack of suspicion sees through it) misses a Hex on v(1): with the wis to catch it, v(1)
# holds it against it (wrongs) and grows suspicious - no longer an ally to it; without, nothing.
func test_caught_trying() -> void:
	stage(nemes, {v(1): Vector2i(4, 3), v(3): Vector2i(5, 3)})
	v(3).afflict(effect("persona", 3), 99)
	v(3).afflict(effect("trickery", 1), 99)
	v(3).charisma = 14  # (Trickery rank 3: v(1)'s recon rank 1 and the margin, a stack from seen through)
	v(3).stance = "Friendly"
	v(1).armor = bulwark()
	soak(v(1))
	ok(b.read(v(1), v(3)).attitude(v(1)) == &"ally", "fooled: it takes the caster for an ally")
	var hits := [0]  # blows landed are wrongs too (Unit.hit())
	b.attack_rolled.connect(func(_c, _t, r: Check.Roll): hits[0] += 1 if r.hit else 0)
	v(1).wisdom = -20  # can't meet a medium check
	ok(hex_until(v(1), false), "Hex misses")
	ok(v(3).wrongs.get(lancin, 0) == hits[0] and v(1).suspects(v(3)) == 0 and b.read(v(1), v(3)).attitude(v(1)) == &"ally", "missing the check: none the wiser")
	v(1).wisdom = 60
	ok(hex_until(v(1), false), "Hex misses again")
	ok(v(3).wrongs.get(lancin, 0) == hits[0] + 1 and v(1).suspects(v(3)) >= 1, "caught: a wrong held against the caster, and suspicion (%s)" % [v(3).wrongs])
	ok(b.read(v(1), v(3)).attitude(v(1)) != &"ally", "its true intent shows: no longer an ally")


# Seeded play repeats: the same seed plays a failed-skill catch (Battle._caught()) out the same, rng draws included; and what the
# HUD asks every frame, so can't roll (Perception.noticed(), scramble(), Bonds.seen()), is fixed by names, not by instance ids,
# which move with every earlier allocation: a fresh pair of the same names gets the same answers (docs/plans/w26-rng.md).
func test_seeded_repeats() -> void:
	stage(nemes, {v(1): Vector2i(4, 3), v(3): Vector2i(5, 3)})
	v(3).afflict(effect("persona", 3), 99)
	v(3).afflict(effect("trickery", 1), 99)
	v(3).charisma = 12  # (Trickery rank 2: fools v(1)'s rank 0 by the margin, a stack from seen through)
	v(3).stance = "Friendly"
	v(1).armor = bulwark()
	soak(v(1))
	v(1).wisdom = 10
	var play := func() -> Array:
		var out := []
		for seed in 12:
			b.rng.seed = seed
			v(3).refresh()
			v(3).energy = 10
			v(3).wrongs.clear()
			v(1).suspicion.clear()
			v(1).timed.erase(hex.effects[0])
			v(1).hp = v(1).max_hp
			b.cast(v(3), hex, v(1))
			out.append([v(1).hp, v(3).wrongs.get(lancin, 0), v(1).suspects(v(3)), b.rng.state])
		return out
	var first: Array = play.call()
	ok(first == play.call() and first.any(func(r: Array): return r[2] > 0) and first.any(func(r: Array): return r[2] == 0), "a seed plays the same: caught and not (%s)" % [first])
	var grievance := sk("grievance")
	var fresh := func() -> Array:
		Node.new().free()  # moves every instance id on
		var us: Array[Unit] = []
		for n in 3:
			var u: Unit = load("res://Scenes/villager.tscn").instantiate()
			u.name = "Probe%d" % n
			us.append(u)
		b.bonds.set_bond(us[1], us[2], Bonds.STEP * 2)
		us[0].afflict(effect("scrambled", 1), 9)
		var out := []
		var tags := Perception.scramble(us[0], us[1], 4)
		for i in 40:
			us[0].name = "Viewer%d" % i
			us[0].wisdom = i - 10
			us[0].charisma = i - 10
			out.append([Perception.noticed(us[0], us[1], grievance), b.bonds.seen(us[0], us[1]).size()])
		for u in us:
			u.free()
		return [tags, out]
	var a: Array = fresh.call()
	var c: Array = fresh.call()
	ok(a == c and a[1].any(func(r): return r[0]) and a[1].any(func(r): return not r[0]) and a[1].any(func(r): return r[1] > 0), "the same names get the same answers on fresh units (%s)" % [a])
