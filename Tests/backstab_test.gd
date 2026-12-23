extends Test

# Backstab (Skills/backstab.tres, Behaviours/roll_tweak.gd; directional): a blow that ambushes from the rear
# (hit tags ambush + rear) rolls its damage dice rank times and keeps the highest (Behaviour.rolls(),
# Battle.damage_dice()); the forecast (damage_range()) says the same.

var backstab: Skill = load("res://Skills/backstab.tres")
var blow: Skill


func setup(rank: int) -> void:
	blow = strike.duplicate()  # one d20 blow, no chain: the best of its rolls shows in the damage
	blow.behaviours = []  # no chain (Behaviours/chain.gd: Strike's only behaviour)
	blow.hits_per_rank = false
	blow.tiers = [blow.tiers[0].duplicate()] as Array[Tier]
	blow.tiers[0].dice = Vector2i(1, 20)
	blow.tiers[0].power = 0
	stage(lancin, {v(1): Vector2i(4, 3), v(3): Vector2i(5, 3)})
	v(1).learned.append(slot(blow, 1)); v(1).learned.append(slot(backstab, rank)); v(1).sync_bar()
	v(1).strength = 10
	v(1).weapon = null
	v(1).afflict(effect("concealment", 9), 9)  # an ambush
	v(3).afflict(effect("defense", -60), 9)  # every blow lands
	soak(v(3), 100000)
	v(1).refresh()


func test_rolls_table() -> void:
	setup(3)
	var t := func(tags: Array) -> int:
		var typed: Array[StringName] = []
		typed.assign(tags)
		return Battle.damage_rolls(v(1), typed)
	ok(t.call([&"ambush", &"rear"]) == 3 and t.call([&"rear", &"ambush", &"blunt"]) == 3, "ambush from the rear: rank III rolls three times")
	ok(t.call([&"ambush"]) == 1 and t.call([&"rear"]) == 1 and t.call([&"ambush", &"flank"]) == 1 and t.call([]) == 1, "an ambush not from behind, or a rear blow in the open: once")
	v(1).learned.clear(); v(1).sync_bar(); v(1).refresh()
	ok(t.call([&"ambush", &"rear"]) == 1, "without Backstab: once")
	ok(&"directional" in backstab.tags and Glossary.TERMS.has(&"directional"), "Backstab is directional, a Glossary term")


# The rolls themselves: the best of rank draws, the same draws a lone roll would make in a row.
func test_keeps_highest() -> void:
	setup(3)
	var tags: Array[StringName] = [&"ambush", &"rear"]
	for seed in [1, 2, 3, 4, 5]:
		b.rng.seed = seed
		var got := b.damage_dice(v(1), Vector2i(1, 20), tags)
		b.rng.seed = seed
		var want := maxi(maxi(b.roll(Vector2i(1, 20)), b.roll(Vector2i(1, 20))), b.roll(Vector2i(1, 20)))
		ok(got == want, "seed %d: the highest of three (%d, %d)" % [seed, got, want])
	b.rng.seed = 9
	var a := b.damage_dice(v(1), Vector2i(1, 20), [&"ambush"] as Array[StringName])
	b.rng.seed = 9
	ok(a == b.roll(Vector2i(1, 20)), "no rear: one roll, drawn as ever")


# A real cast from behind (the foe faces away), against from its front: the means and the forecast agree.
func test_cast_and_forecast() -> void:
	setup(3)
	var mean := func(facing: Vector2) -> float:
		var sum := 0
		for i in 120:
			v(1).ambush_rolls = 0
			v(1).refresh()
			v(3).facing = facing
			var was := v(3).hp
			b.cast(v(1), blow, v(3))
			sum += was - v(3).hp
		return sum / 120.0
	v(3).facing = Vector2(1, 0)  # away from v(1): its rear
	ok(&"rear" in Battle.hit_tags(v(1), blow, v(3), b), "from behind")
	var seen := Battle.damage_range(v(1), blow, v(3), b)  # (before the casts: they erode its concealment)
	v(3).facing = Vector2(-1, 0)
	var shown := Battle.damage_range(v(1), blow, v(3), b)
	var behind: float = mean.call(Vector2(1, 0))
	var front: float = mean.call(Vector2(-1, 0))
	ok(behind > front + 3.0, "behind keeps the best of three d20s: %.1f against %.1f from the front" % [behind, front])
	ok(absf(seen.avg - behind) < 2.0 and absf(shown.avg - front) < 2.0, "the forecast's average matches the cast's: %.1f / %.1f and %.1f / %.1f" % [seen.avg, behind, shown.avg, front])
	ok(is_equal_approx(Battle.best_average(Vector2i(1, 20), 1), 10.5) and is_equal_approx(Battle.best_average(Vector2i(1, 2), 2), 1.75), "best_average: d20 once 10.5, best of two coins 1.75")
