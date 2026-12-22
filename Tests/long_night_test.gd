extends Test

# The round count (Battle.round_now()) and the rule that reads it, Long Night ?? (Behaviours/long_night.gd): each hit its
# holder takes deals 1 less every 2 rounds of the battle, up to rank, never below 1 (through the hurt hook).

var long_night: Skill = load("res://Skills/long_night.tres")


func test_long_night_grows_by_round() -> void:
	v(1).learned.append(slot(long_night, 2))
	v(1).sync_bar()
	stage(lancin, {v(1): Vector2i(4, 3), v(3): Vector2i(5, 3)})
	ok(long_night.describe(2).contains("rounds"), "it says what it does: %s" % long_night.describe(2))
	_round(1)
	var base := _took(10)  # (whatever it mitigates of its own)
	ok(base > 2, "round 1: the hit as it was (%d)" % base)
	_round(2)
	ok(_took(10) == base - 1, "round 2: 1 less (%d of %d)" % [_took(10), base])
	_round(9)
	ok(_took(10) == base - 2, "round 9: rank II caps it at 2 less (%d of %d)" % [_took(10), base])
	ok(_took(2) == 1, "never below 1 (%d)" % _took(2))


# The AI reckons the blows it takes through it (Behaviour.spared(), AI._taken(): a blow it can only guess; damage_range() reads it for one it makes out): a foe's best blow reads smaller the longer the battle has run.
func test_the_ai_reads_the_softened_blow() -> void:
	v(1).learned.append(slot(long_night, 2))
	v(1).sync_bar()
	v(3).strength = 30
	stage(lancin, {v(1): Vector2i(4, 3), v(3): Vector2i(5, 3)})
	b.sighted(lancin, v(3), v(3).cell)
	_round(1)
	var reads := AI._reads(b, v(1))
	var early := AI._blow(b, v(1), reads[v(3)], v(3))
	_round(9)
	var late := AI._blow(b, v(1), reads[v(3)], v(3))
	ok(early > late and early - late <= 2.0, "late in the fight its blows read smaller (%.2f then, %.2f at round 9)" % [early, late])


# What a hit of n takes off v(1), its HP restored.
func _took(n: int) -> int:
	v(1).hp = v(1).max_hp
	v(1).hit(n, [&"physical"] as Array[StringName])
	return v(1).max_hp - v(1).hp


# Sets the battle's turn count to the first of round r (however many sides there are).
func _round(r: int) -> void:
	b.turns_begun = 0
	while b.round_now() < r and b.turns_begun < 100:
		b.turns_begun += 1
	ok(b.round_now() == r, "round %d" % r)
