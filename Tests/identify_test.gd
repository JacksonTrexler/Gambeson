extends Test

# Identify (Skills/identify.tres, Behaviours/identify.gd): at rank r it unravels up to r mysteries of level r or less on an item - the shallowest first -
# and leaves the rest "???".

var identify: Skill = load("res://Skills/identify.tres")


func mystery(level: int) -> Mystery:
	var m := Mystery.new()
	m.level = level
	m.text = "secret %d" % level
	return m


func test_identify_limits() -> void:
	var it := Item.new()
	it.name = "Odd Ring"
	it.mysteries = [mystery(1), mystery(1), mystery(2), mystery(3)] as Array[Mystery]
	var got := it.unravel(2, 2)
	ok(got.size() == 2 and got.all(func(m: Mystery) -> bool: return m.level == 1), "rank 2: two mysteries, the shallowest first (%d)" % got.size())
	got = it.unravel(2, 2)
	ok(got.size() == 1 and got[0].level == 2, "then only the level 2 one is left within reach")
	ok(it.unravel(2, 2).is_empty() and it.mystery_lines().count("??? (level 3)") == 1 and it.mystery_lines().has("secret 2"), "level 3 stays ??? at rank 2; the unravelled read out")
	ok(it.unravel(3, 3).size() == 1, "rank 3 reaches it")
	var shared := Item.new()
	shared.mysteries = it.mysteries
	var copy := shared.duplicate()
	copy.unravel(1, 1)
	ok(shared.unravelled.is_empty(), "a copy's unravelling leaves the shared item's own list alone")


func test_identify_cast() -> void:
	var u := v(1)
	var ring := Item.new()
	ring.slot = "trinket"
	ring.mysteries = [mystery(1), mystery(2)] as Array[Mystery]
	u.trinket = ring
	u.learned.append(slot(identify, 1)); u.sync_bar()
	stage(lancin, {u: Vector2i(4, 3), v(3): Vector2i(9, 3)})
	u.refresh()
	u.max_energy = 10
	u.energy = 10
	ok(b.cast(u, identify, u), "Identify cast on itself")
	ok(ring.unravelled.size() == 1 and ring.unravelled[0].level == 1, "rank 1 unravels one level 1 mystery on what it wears")
