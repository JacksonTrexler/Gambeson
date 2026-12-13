extends Test

# Pack Hunt (Behaviours/pack_hunt.gd, Tuning/pack.tres): its holder's blow on a foe (the reaction trigger &"struck") calls its
# packmates in, up to rank of them, each a free action on the same foe, one after another (Battle.grant_interrupt()). Packmates
# are the allies of a pack tag (a Wolf) within reach tiles of the holder that can strike the foe; each follows once a turn and a
# follow-up calls nobody. The pack also keeps one beat in a side's turn (AI.kin()).

var hunt: Skill = load("res://Skills/pack_hunt.tres")
var wolf_scene: PackedScene = load("res://Scenes/wolf.tscn")


func wolf(c: Vector2i) -> Unit:
	var w := b.bring(wolf_scene.instantiate(), lancin, c)
	w.facing = Vector2.ZERO
	return w


# v(1) (rank r Pack Hunt) beside the foe v(3) at (5, 3), sure to hit; v(2) an untagged ally beside the foe. The wolves, brought
# in the order b_, a_: a_ nearer the foe than b_, far out of the holder's reach, and out of the wolves' reach of the foe.
func _pack(r: int) -> Dictionary:
	v(1).learned.append(slot(hunt, r)); v(1).sync_bar()
	v(1).dexterity = 40
	v(3).dexterity = 1
	soak(v(3), 5000)
	var w := {b_ = wolf(Vector2i(6, 4)), a_ = wolf(Vector2i(5, 4)), off = wolf(Vector2i(4, 5)), far = wolf(Vector2i(0, 3))}
	stage(lancin, {v(1): Vector2i(4, 3), v(2): Vector2i(5, 2), v(3): Vector2i(5, 3), w.b_: Vector2i(6, 4), w.a_: Vector2i(5, 4), w.off: Vector2i(4, 5), w.far: Vector2i(0, 3)})
	w.b_.afflict(effect("reach", 1.0), 99)  # it reaches the foe from a tile off
	for u: Unit in b.units.values():
		u.refresh()
	return w


func test_sequence() -> void:
	var w := _pack(2)
	var seen := []
	b.used.connect(func(u: Unit, _s: Skill, t: Unit, _d: int): seen.append([u, t]))
	b.cast(v(1), v(1).actives[0], v(3))
	ok(seen == [[v(1), v(3)], [w.a_, v(3)], [w.b_, v(3)]], "its blow, then the two nearest packmates in reach, nearest first, all on the same foe (%s)" % [seen.map(func(x: Array): return x[0].name)])
	ok(b.interrupter == null, "the pack's turn is over")
	seen.clear()
	b.cast(v(1), v(1).actives[0], v(3))
	ok(seen.size() == 1, "a packmate follows once a turn: none again (%d uses)" % seen.size())
	b.turns_begun += 1
	seen.clear()
	b.cast(v(1), v(1).actives[0], v(3))
	ok(seen.size() == 3 and seen[1][0] == w.a_, "a new turn: the pack follows again (%d uses)" % seen.size())


func test_rank_and_kin() -> void:
	var w := _pack(1)
	var seen := []
	b.used.connect(func(u: Unit, _s: Skill, _t: Unit, _d: int): seen.append(u))
	b.cast(v(1), v(1).actives[0], v(3))
	ok(seen == [v(1), w.a_], "rank I: one follower, the nearest (%s)" % [seen.map(func(u: Unit): return u.name)])
	ok(AI.kin(w.a_, w.far) and AI.kin(w.a_, w.b_) and not AI.kin(w.a_, v(2)), "a pack is kin: one beat in its side's turn")
	PackTuning.current().as_one = false
	ok(AI.kin(w.a_, w.b_), "(wolves are one kind, whatever the pack knob)")
	PackTuning.current().as_one = true
	var order := AI.in_groups([w.a_, v(2), w.far, v(1), w.b_] as Array[Unit])
	ok(order.find(w.far) == order.find(w.a_) + 1 or order.find(w.far) == order.find(w.a_) - 1 or order.find(w.far) == order.find(w.b_) + 1, "the pack acts back to back (%s)" % [order.map(func(u: Unit): return u.name)])
