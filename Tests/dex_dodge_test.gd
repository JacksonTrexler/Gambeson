extends Test

# The dex part of armor must move (Battle._dex_dodge(), Unit.armor_dex(); docs/plans/w28-dex-dodge.md), with Limbo (stays) and
# Blade Dance (half price) shaping the Evade it takes.

var limbo: Skill = load("res://Skills/limbo.tres")
var blade_dance: Skill = load("res://Skills/blade_dance.tres")


func ready(dex: int, passive: Skill = null, rank := 1) -> void:
	var t := v(3)
	t.learned.clear()
	if passive:
		t.learned.append(slot(passive, rank)); t.sync_bar()
	t.dexterity = dex
	stage(lancin, {v(1): Vector2i(4, 3), t: Vector2i(5, 3)})
	t.refresh()


# A foe's roll against v(3) that fell `short` of its Defense.
func miss(short: int) -> Check.Roll:
	var r := Check.Roll.new()
	r.check = Check.attack(0, 10)
	r.target = 10
	r.total = 10 - short
	return r


func test_a_miss_only_the_dex_part_made() -> void:
	ready(16)  # mod +3
	ok(v(3).armor_dex() == 3, "unarmored: its dex mod is the dex part (%d)" % v(3).armor_dex())
	var cell := v(3).cell
	var r := miss(2)
	b._dex_dodge(v(1), v(3), r)
	ok(r.hit == (v(3).cell == cell), "short by 2 of a dex part of 3: it moves to keep the miss, or the hit lands (hit %s, moved %s)" % [r.hit, v(3).cell != cell])
	ok(v(3).moved > 0.0, "and the move's price is paid (%s)" % v(3).moved)
	ready(16)
	r = miss(4)
	b._dex_dodge(v(1), v(3), r)
	ok(not r.hit and v(3).cell == Vector2i(5, 3), "short by more than the dex part: a miss, no dodge asked")
	ready(8)  # mod -1
	r = miss(1)
	b._dex_dodge(v(1), v(3), r)
	ok(not r.hit, "a dex penalty is no dodge to restrict")


func test_cant_move_restricts_it() -> void:
	ready(16)
	v(3).ap.clear()
	var r := miss(2)
	b._dex_dodge(v(1), v(3), r)
	ok(r.hit, "no move AP: the dex part is restricted and the near miss is a hit")
	b.dex_lost = 0.5
	ready(16)
	v(3).ap.clear()
	r = miss(2)
	b._dex_dodge(v(1), v(3), r)
	var half := r.hit
	r = miss(1)
	b._dex_dodge(v(1), v(3), r)
	b.dex_lost = 1.0
	ok(not half and r.hit, "losing half the dex part (2 of 3): short by 2 stays a miss, by 1 hits")
	ready(16)
	b.dex_dodges = false
	v(3).ap.clear()
	r = miss(2)
	b._dex_dodge(v(1), v(3), r)
	b.dex_dodges = true
	ok(not r.hit, "switched off: dex always armors")


func test_it_passes_the_dodge() -> void:
	ready(90)
	var r := miss(3)
	b._dex_dodge(v(1), v(3), r)
	ok(not r.hit and v(3).cell != Vector2i(5, 3), "a dex that clears the check steps off the targeted tile and the miss stands (%s)" % v(3).cell)


func test_limbo_and_blade_dance() -> void:
	ready(90, limbo, 2)
	var ev := b.evasion_for(v(3), [v(3).cell], Battle.DEX_REACH)
	ok(ev.stay and ev.slack == 1 and ev.reach == 2, "Limbo II: stays, a rung of the distance eased, reach 2 (%s, %d, %d)" % [ev.stay, ev.slack, ev.reach])
	var r := miss(3)
	b._dex_dodge(v(1), v(3), r)
	ok(not r.hit and v(3).cell == Vector2i(5, 3) and v(3).moved > 0.0, "it dodges where it stands, the move AP still paid (%s)" % v(3).moved)
	ready(90)
	var plain := b.evasion_for(v(3), [v(3).cell], Battle.DEX_REACH)
	b.plan_evasion(plain)
	ready(90, blade_dance)
	var dance := b.evasion_for(v(3), [v(3).cell], Battle.DEX_REACH)
	b.plan_evasion(dance)
	ok(dance.efficiency == 1.0 and is_equal_approx(dance.cost, plain.cost / 2.0), "Blade Dance: the same step for half the price (%s vs %s)" % [dance.cost, plain.cost])


# The forecast reads the dodge (Battle.dodge_stakes(), attack_odds()) as its viewer judges: a unit that can't Evade is hit more often
# than the old forecast said, a poor judge reads less of it, a nimble one with room reads none.
func test_forecast_reads_the_dodge() -> void:
	var atk: Skill = load("res://Skills/strike.tres")
	ready(16)
	var open := Battle.attack_odds(v(1), atk, v(3), b, -1, 0, 0, -1, true)[0]
	v(3).ap.clear()
	var stuck := Battle.attack_odds(v(1), atk, v(3), b, -1, 0, 0, -1, true)[0]
	var old := Battle.attack_odds(v(1), atk, v(3), b)[0]  # (the AI's unaware odds)
	ok(stuck > old + 0.01, "no move AP: the dex part stops counting, hits %.2f > %.2f" % [stuck, old])
	ok(open >= old and open < stuck, "room to Evade: between (%.2f)" % open)
	var tune := ForecastTuning.current()
	var was := tune.read_curve
	tune.read_curve = 1.0
	v(1).intelligence = 3; v(1).wisdom = 3; v(1).charisma = 3
	v(1).refresh()
	var blind := Battle.attack_odds(v(1), atk, v(3), b, -1, 0, 0, -1, true)[0]
	tune.read_curve = was
	ok(blind < stuck - 0.01 and blind >= old - 0.001, "a poor judge reads less of it (%.2f, %.2f, %.2f)" % [old, blind, stuck])


# The AI prices its attack through the same judged read (AI._chance()): a sound judge's estimate counts the dodge the forecast shows,
# a poor judge's is nearer the old unaware one (F140).
func test_ai_reads_the_dodge() -> void:
	var atk: Skill = load("res://Skills/strike.tres")
	ready(16)
	v(3).ap.clear()
	var seen := Battle.hit_chance(v(1), atk, v(3), b, -1, true)
	var old := Battle.hit_chance(v(1), atk, v(3), b)
	ok(seen > old + 0.01, "the setup has a dodge to read (%.2f > %.2f)" % [seen, old])
	ok(is_equal_approx(AI._chance(v(1), atk, b.read(v(1), v(3)), b, v(3)), Battle.hit_chance(v(1), atk, v(3), b, b.read(v(1), v(3)).believed(AI.GUESS_DEFENSE), true)), "the AI's chance is the judged forecast")
	v(1).intelligence = 3; v(1).wisdom = 3; v(1).charisma = 3
	v(1).refresh()
	var poor := AI._chance(v(1), atk, b.read(v(1), v(3)), b, v(3))
	ok(poor < seen - 0.01, "a poor judge's estimate counts less of it (%.2f < %.2f)" % [poor, seen])
