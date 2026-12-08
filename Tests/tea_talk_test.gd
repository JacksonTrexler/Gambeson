extends Test

# Tea Talk and Gossip (w35-gossip-rest, Tea Talk's behaviour): the check ladder by how the target takes the unit (Battle.gossip_rung():
# medium for a friend, difficult for a neutral, very hard for one aggravated but not hostile, impossible for a foe), the charges (rank, capped by
# the cha mod, at least 1), what a won Gossip gives (the target's recalls), the reach (rank + cha mod), and in battle the leftovers by cast, at
# disadvantage, which commits the unit to resting.

var tea_talk: Skill = load("res://Skills/tea_talk.tres")


func test_gossip() -> void:
	var u := v(1)
	u.learned.append(slot(tea_talk, 3)); u.sync_bar()
	stage(lancin, {u: Vector2i(2, 3), v(2): Vector2i(3, 3), v(3): Vector2i(4, 3), v(4): Vector2i(5, 3)})
	b.phase = Battle.Phase.PREP
	u.wisdom = 8  # no foe studies
	u.charisma = 10  # mod 0
	ok(Prep.rank(u, &"gossip") == 3 and Prep.total(u, &"gossip") == 1, "rank 3 Tea Talk: 3 to the roll, but 1 Gossip: capped by its cha mod 0, at least 1")
	u.charisma = 16  # mod +3
	ok(Prep.total(u, &"gossip") == 3, "cha mod 3: all three")
	ok(b.gossip_rung(u, v(2)) == &"standard" and b.gossip_rung(u, v(3)) == &"impossible", "a friend: medium; a foe: impossible")
	ok(Battle.GOSSIP_RUNGS[&"ignore"] == &"difficult" and Battle.GOSSIP_RUNGS[&"avoid"] == &"unfair", "a neutral: difficult; one aggravated but not outright hostile: very hard")
	var f: Faction = v(3).faction.duplicate()
	f.aloof = true
	v(3).faction = f
	ok(b.gossip_rung(u, v(3)) == &"difficult", "a real neutral (aloof) reads as difficult")
	v(2).recalls = [{kind = Memories.FORCE, key = "orcs", name = "orcs", cell = Vector2i(9, 3), detail = 1, since = 0, count = 3, share = 1.0}] as Array[Dictionary]
	u.charisma = 40  # a roll that cannot fail a medium check
	u.wisdom = 14
	ok(Memories.force_slots(u) > 0 and Memories.recalled(u, Memories.FORCE).is_empty(), "it recalls nothing yet")
	ok(b.prepare(u, v(2)) == &"study_ally" and b.prepare(u, v(2)) == &"gossip" and Memories.recalled(u, Memories.FORCE).size() == 1, "a friend: studied first (as before), then a Gossip, and it tells its recalls")
	u.wisdom = 8
	ok(b.prepare(u, v(2)) == &"" and b.uses_left(u, &"gossip") == 2, "once a unit")
	u.charisma = 16
	u.cell = Vector2i(0, 0)
	v(3).cell = Vector2i(3, 3)  # rank 3 + cha mod 3: 6 tiles
	ok(b.gossip_reach(u) == 6 and b.prepare(u, v(3)) == &"gossip", "within rank + cha mod tiles")
	u.cell = Vector2i(0, 0)
	v(4).cell = Vector2i(9, 3)
	ok(b.prepare(u, v(4)) == &"", "beyond it (and a foe either way)")
	ok(not b.gossip(u, v(4)) and b.gossip_rung(u, v(4)) == &"impossible", "a foe: nothing said")


# In battle, leftover Gossips by casting Tea Talk, while it could rest, at disadvantage; it costs no AP, and commits it to resting.
func test_cast() -> void:
	var u := v(1)
	u.learned.append(slot(tea_talk, 2)); u.sync_bar()
	stage(lancin, {u: Vector2i(2, 3), v(2): Vector2i(3, 3), v(3): Vector2i(4, 3)})
	u.charisma = 16
	b.begin()
	var edges := []
	var all_ap: float = u.ap_left()
	b.gossiped.connect(func(by: Unit, _of: Unit, won: bool, _told: int): edges.append([by, won]))
	ok(not b.cast(u, tea_talk, v(3)), "a foe: no")
	ok(b.uses_left(u, &"gossip") == 2 and b.cast(u, tea_talk, v(2)) and b.uses_left(u, &"gossip") == 1 and edges.size() == 1, "a friend: a Gossip spent, a check made")
	ok(u.resting and is_equal_approx(u.ap_left(), all_ap) and u.activity() == &"rest", "it cost no AP, committed it to resting, and it still rests")
	var at := u.cell
	b.travel(u, at + Vector2i(0, 2))
	ok(u.cell == at and not b.cast(u, strike, v(3)), "committed: it neither walks nor attacks")


