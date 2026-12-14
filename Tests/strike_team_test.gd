extends Test

# Strike Team (Behaviours/strike_team.gd, one kind of assault_call.gd): a strike its holder or an ally within rank tiles of it
# lands on a foe calls the rest of the team in range in, each striking the foe out of turn, and each strike roll of that assault
# that hits takes 1% of the foe's physical mitigation (Mitigation Defeated, a rank a hit).

var team: Skill = load("res://Skills/strike_team.tres")
var villager: PackedScene = load("res://Scenes/villager.tscn")
const DEFEATED := preload("res://Effects/mitigation_defeated.tres")
var used := []  # [caster, skill] of each use, in order


# v(1) holds Strike Team at rank r at (5, 1), out of its own reach of the foe v(3) at (5, 3); v(2) beside the foe, 1 tile from
# the holder, opens; `late` beside the foe on its other side, 2.24 tiles from the holder: in range from rank 3. `late` has
# Favour ahead of Strike: it joins with its strike, not its first active. Every blow lands and none fells the foe.
func _team(r: int) -> Unit:
	v(1).learned.append(slot(team, r)); v(1).sync_bar()
	var late := b.bring(villager.instantiate(), lancin, Vector2i(4, 3))
	for u: Unit in [v(2), late]:
		u.learned.append(slot(strike, 1)); u.sync_bar()
		u.dexterity = 40
		u.strength = 40
	v(3).dexterity = 1
	soak(v(3), 5000)
	stage(lancin, {v(1): Vector2i(5, 1), v(2): Vector2i(5, 2), v(3): Vector2i(5, 3), late: Vector2i(4, 3)})
	for u: Unit in b.units.values():
		u.refresh()
	b.used.connect(func(c: Unit, s: Skill, _at: Variant, _dealt: int): used.append([c, s]))
	return late


func test_team_joins() -> void:
	var late := _team(1)
	b.cast(v(2), strike, v(3))
	ok(used.size() == 1, "out of range (2.24 tiles from a rank I holder), it sits the assault out (%d uses)" % used.size())
	v(1).learned[-1].rank = 3
	v(1).sync_bar()
	b.turns_begun += 1
	used.clear()
	var before := late.ap_left()
	b.cast(v(2), strike, v(3))
	ok(used.size() == 2 and used[1] == [late, strike], "in range at rank III, it joins, with its strike over its first active (%s)" % [used.map(func(x: Array): return "%s %s" % [x[0].name, x[1].name])])
	ok(b.interrupter == null, "turns resume once the assault is done")
	ok(is_equal_approx(late.ap_left(), before), "joining is free: its own AP is untouched")
	used.clear()
	b.turns_begun += 1
	b.cast(v(2), load("res://Skills/kick.tres"), v(3))
	ok(used.all(func(x: Array): return x[0] != late), "a blow that is no strike calls no one")


func test_mitigation_defeated() -> void:
	var late := _team(3)
	v(3).afflict(effect("mitigate", 0.5, [&"physical"]), 9)
	b.cast(v(2), strike, v(3))
	var a: Unit.Applied = v(3).timed.get(DEFEATED)
	ok(a != null and a.rank == 2, "each of the assault's two hits is a rank of Mitigation Defeated (%s)" % [a.rank if a else 0])
	ok(is_equal_approx(v(3).mitigation([&"physical"] as Array[StringName]), 0.5 * 0.98), "2%% of its physical mitigation is gone (%.3f)" % v(3).mitigation([&"physical"] as Array[StringName]))
	ok(is_equal_approx(v(3).mitigation([&"fire"] as Array[StringName]), 0.0), "and none of what it doesn't have")
	v(3).timed.erase(DEFEATED)
	b.move(late, Vector2i(8, 8))
	b.turns_begun += 1
	b.cast(v(2), strike, v(3))
	ok(not v(3).timed.has(DEFEATED), "a lone strike, with no one to join it, is no assault: it defeats nothing")
