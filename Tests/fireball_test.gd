extends Test

# Fireball (Skills/fireball.tres, Behaviours/fireball.gd; Scripts/Blast.gd, Check.aim(); docs/plans/w28-blur-fireball.md): an aimed explosion
# of 1 + ln(rank) tiles; a medium check of d20 + int mod + range rank to aim it - passing, whole; a near miss (a blurry skill) as if
# rank 1 with no mod; a clear miss nothing, however wide.

var fireball: Skill = load("res://Skills/fireball.tres")


# v(1) (int `int_`) casts Fireball at `rank` on (4,3); v(3) stands there, v(4) beside it (4,4), v(2) well clear (7,3).
func fire(rank: int, int_: int) -> bool:
	v(1).learned.clear()
	v(1).learned.append(slot(fireball, rank)); v(1).sync_bar()
	stage(lancin, {v(1): Vector2i(1, 3), v(3): Vector2i(4, 3), v(4): Vector2i(5, 4), v(2): Vector2i(7, 3)})
	v(1).intelligence = int_
	v(1).refresh()
	v(1).energy = 99
	for u in [v(2), v(3), v(4)]:
		u.faction = nemes
		soak(u)
	return b.cast_at(v(1), fireball, Vector2i(4, 3))


func test_blast() -> void:
	ok(is_equal_approx(Blast.size(1), 1.0) and Blast.size(3) > Blast.size(2) and Blast.size(2) > 1.5, "size 1 + ln(rank)")
	ok(Blast.size(8) - Blast.size(4) < Blast.size(2) - Blast.size(1), "it widens ever more slowly")
	ok(Blast.tiles(b, Vector2i(4, 3), 1.0).size() == 5 and Blast.tiles(b, Vector2i(4, 3), 1.5).size() == 9, "round: a plus, then the square at 1.5")
	ok(Check.aim(0, 12) == Check.Aim.HIT and Check.aim(-3, 12) == Check.Aim.NEAR and Check.aim(-4, 12) == Check.Aim.MISS, "hit, near (under 33% of the DC), clear miss")
	ok(Check.aim(-1, 12, []) == Check.Aim.MISS, "unblurry: a miss is a miss")
	ok(b.near_miss(null, fireball, -3, 12) and not b.near_miss(null, fireball, -4, 12) and not b.near_miss(null, load("res://Skills/hex.tres"), -3, 12), "Battle.near_miss(): the shared near-miss path of every blurry skill's roll")
	Check.blur_curve = 2.0
	ok(Check.blur(0, 20) < 0.5 and Check.blur(-9, 20) == 1.0, "the blur ramp's curve is a parameter (default 1: linear)")
	Check.blur_curve = 1.0
	Check.blur_band = 0.5
	ok(Check.aim(-5, 12) == Check.Aim.NEAR , "and so is its band")
	Check.blur_band = Check.BLUR


func test_fireball() -> void:
	ok(fire(1, 60), "cast on a tile in reach")
	ok(v(3).hp < v(3).max_hp and v(4).hp == v(4).max_hp and v(2).hp == v(2).max_hp, "a pass: rank 1 (size 1) takes the tile and its neighbours, not (7,3)")
	ok(fire(2, 60) and v(4).hp < v(4).max_hp and v(2).hp == v(2).max_hp, "rank 2 (1.69): the diagonal too, still not (7,3)")
	var hit := v(3).max_hp - v(3).hp
	ok(hit > 0, "high damage to the centre")
	ok(fire(2, -60), "a clear miss still spends the cast")
	ok(v(3).hp == v(3).max_hp and v(4).hp == v(4).max_hp, "a clear miss: nobody hurt, however wide")
	ok(fireball.describe(2).contains("ln") or fireball.describe(2).contains("blast"), fireball.describe(2))


# Every roll of a blurry skill reads the one near-miss path (Battle.near_miss(), ?442), not only Fireball's: a drag's contest, an engulf's
# contest and each blow of a Strike chain. Over seeded casts of each, blurry: a contest lost (an attack short of its Defense) by a
# near margin still lands, a clear one doesn't; the same skill unblurry never lands a lost roll. (Table: path -> [skill, one cast]).
func test_near_paths() -> void:
	var lost := [false]
	b.contested.connect(func(_c, _t, mine: int, theirs: int): lost[0] = lost[0] or mine < theirs)
	b.attacked.connect(func(_c, _t, _d20: int, total: int, dc: int): lost[0] = lost[0] or total < dc)
	var drown := sk("drown")
	var coal := sk("coalescing")
	var mist := [null]  # the one Undine, reused
	var paths := {
		&"drag": [drown, func() -> Array:
			var siren: Unit = b.get_node("Units/Siren")
			stage(nemes, {siren: Vector2i(8, 6), v(1): Vector2i(8, 5)})
			v(1).timed.clear()
			return [siren, v(1), func() -> bool: return drown.effects[0] in v(1).timed]],
		&"engulf": [coal, func() -> Array:
			if not mist[0]:
				mist[0] = b.summon(load("res://Scenes/undine.tscn"), nemes, Vector2i(5, 4))
				mist[0].toggle(sk("vaporize"))
			var u: Unit = mist[0]
			b.inside.erase(u)
			stage(nemes, {v(1): Vector2i(4, 4), u: Vector2i(5, 4)})
			return [u, v(1), func() -> bool: return b.inside.has(u)]],
		&"chain": [strike, func() -> Array:
			var t := duel(strike)
			return [v(1), t, func() -> bool: return t.hp < t.max_hp]],
	}
	for path in paths:
		var s: Skill = paths[path][0]
		var got := {}
		for blurry in [false, true]:
			if blurry:
				s.tags.append(&"blurry")
			var landed_lost := 0
			var missed_lost := 0
			for seed_i in 40:
				b.rng.seed = seed_i + 100
				var rig: Array = paths[path][1].call()
				var caster: Unit = rig[0]
				var t: Unit = rig[1]
				for u in [caster, t]:
					u.strength = 10
					u.refresh()
					soak(u)
					u.energy = 99
				if path == &"chain":
					t.dexterity = 26  # defense high enough to miss now and then
					t.refresh()
				lost[0] = false
				b.cast(caster, s, t)
				if lost[0]:
					if rig[2].call():
						landed_lost += 1
					else:
						missed_lost += 1
			if blurry:
				s.tags.erase(&"blurry")
			got[blurry] = [landed_lost, missed_lost]
		ok(got[false][0] == 0 and got[false][1] > 0, "%s: unblurry, a lost roll never lands (%s)" % [path, got[false]])
		ok(got[true][0] > 0 and got[true][1] > 0, "%s: blurry, a near miss lands and a clear one still misses (%s)" % [path, got[true]])
