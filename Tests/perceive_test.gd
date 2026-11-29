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
	ok("Upset!" in labels and labels.any(func(x: String): return x.begins_with("-")), "an emote and the HP floater (%s)" % [labels])
	v(1).intelligence = 10
	h.log_box.clear()
	ok(hex_until(v(2), true), "Hex lands again")
	ok("Hex" in h.log_box.get_parsed_text(), "one of int 10 there understands it: its name")
	h.free()


# A foe posing as a friend (Friendly stance, a light trick: one stack of suspicion sees through it) misses a Hex on v(1): with the wis to catch it, v(1)
# holds it against it (wrongs) and grows suspicious - no longer an ally to it; without, nothing.
func test_caught_trying() -> void:
	stage(nemes, {v(1): Vector2i(4, 3), v(3): Vector2i(5, 3)})
	v(3).afflict(effect("persona", 3), 99)
	v(3).afflict(effect("trickery", 1), 99)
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
