extends Test

# Resolve (Scripts/Resolve.gd, Effects/resolve.tres; docs/plans/w44-resolve.md): the mirror of anxiety. Resolute turns what would stack unease into stacks of
# Resolve, up to its rank times a battle; Resolve weighs pro-social behaviour up and eases the wear of service; Leader Among Men shares a gain among the
# allies near it, each up to its rank less its distance (the user's example: rank 3, a unit 3 tiles away holding 2 gains none).

var resolute: Skill = load("res://Skills/resolute.tres")
var leader: Skill = load("res://Skills/leader_among_men.tres")
var first_aid: Skill = load("res://Skills/first_aid.tres")


func give(u: Unit, s: Skill, r := 1) -> void:
	u.learned.append(slot(s, r)); u.sync_bar()


# A row of Lancin units along y 3 from x 1: v(1), v(2) and three more villagers.
func row(n: int) -> Array[Unit]:
	var out: Array[Unit] = [v(1), v(2)]
	for i in range(2, n):
		out.append(b.summon(load("res://Scenes/villager.tscn"), lancin, Vector2i(1 + i, 3)))
	var at := {}
	for i in out.size():
		at[out[i]] = Vector2i(1 + i, 3)
	stage(lancin, at)
	return out


func test_resolute_converts_unease() -> void:
	var us := row(2)
	var u := us[0]
	var other := us[1]
	give(u, resolute, 2)
	ok(u.stat(&"resolute") == 2.0, "Resolute is on its holder at rank 2")
	var fired := [0]
	b.anxious.connect(func(_u: Unit, _n: float): fired[0] += 1)
	for i in 3:
		b.anxiety.unsettle(u, 1.0)
	ok(u.unease == 0.0 and fired[0] == 0, "it is never anxious from what would unsettle it")
	ok(Resolve.stacks(u) == 2, "...and the first two times that stacked Resolve instead, not a third (%d)" % Resolve.stacks(u))
	b.anxiety.unsettle(other, 1.0)
	ok(other.unease == 1.0 and Resolve.stacks(other) == 0, "a unit without it is unsettled as before")
	b.resolved.begin(u)
	b.anxiety.unsettle(u, 1.0)
	ok(Resolve.stacks(u) == 1, "a new battle starts it afresh")
	# what Resolve does
	b.resolved.gain(u, 3)
	ok(Resolve.boost(u) > 1.0 and Social.weigh(u, &"helpful", 1.0) > Social.weigh(other, &"helpful", 1.0) * 1.2, "it weighs pro-social behaviour up")
	ok(Social.weigh(u, &"vindictive", 1.0) == Social.weigh(other, &"vindictive", 1.0), "and an anti-social one not at all")
	Exhaustion.on = true
	other.hp = 1
	var foe := v(3)
	var served := Exhaustion.Wear.new()
	served.skill = first_aid
	served.caster = u
	served.target = other
	var against := Exhaustion.Wear.new()
	against.skill = strike
	against.caster = u
	against.target = foe
	ok(b.resolved.kept(served) < 1.0 and b.resolved.kept(against) == 1.0, "it eases the wear of a skill used for an ally, not one used on a foe")
	var bare := Exhaustion.Wear.new()
	bare.skill = first_aid
	bare.caster = other
	bare.target = u
	ok(b.resolved.kept(bare) == 1.0, "...and only for a unit that has some")


func test_leader_among_men_distance_cap() -> void:
	var us := row(6)  # x 1..6: the leader at 1, its allies 1, 2, 3, 4 and 5 tiles away
	var lead := us[0]
	give(lead, leader, 3)
	ok(lead.stat(&"leader") == 3.0, "Leader Among Men is on its holder at rank 3")
	us[3].afflict(Resolve.STATUS, 1, 2)  # 3 tiles away, already holding 2
	b.resolved.gain(lead, 3)
	ok(Resolve.stacks(lead) == 3, "the leader gains what it did")
	ok(Resolve.stacks(us[1]) == 2 and Resolve.stacks(us[2]) == 1, "an ally 1 tile away may hold rank - 1 = 2, one 2 away 1 (%d, %d)" % [Resolve.stacks(us[1]), Resolve.stacks(us[2])])
	ok(Resolve.stacks(us[3]) == 2, "one 3 tiles away holding 2 gains none: its cap is 0 (%d)" % Resolve.stacks(us[3]))
	ok(Resolve.stacks(us[4]) == 0 and Resolve.stacks(us[5]) == 0, "and those further are out of its range")
	b.resolved.gain(us[5], 1)  # a gain made out of range is not shared
	ok(Resolve.stacks(us[5]) == 1 and Resolve.stacks(lead) == 3 and Resolve.stacks(us[4]) == 0, "a gain from beyond its range is nobody's to share")
	b.resolved.gain(us[1], 1)  # a gain in range is shared with the leader and the rest
	ok(Resolve.stacks(us[2]) == 1 and Resolve.stacks(lead) == 3, "a gain by anyone in its range is shared round it, up to each cap")
