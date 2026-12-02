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
	ok(b._near(null, fireball, -3, 12) and not b._near(null, fireball, -4, 12) and not b._near(null, load("res://Skills/hex.tres"), -3, 12), "Battle._near: the shared near-miss path of every blurry skill's roll")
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
