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
func _pack(r: int, close := 0) -> Dictionary:
	PackTuning.current().close_in = close  # (the sequence tests keep the packmates where they stand)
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


# A packmate out of reach steps in, free, before it strikes (PackTuning.close_in; Battle.close_in()): `off` stands 2 tiles from the
# foe's open side (6, 3) and reaches the foe after one step, `far` needs five to (5, 2), so only close_in 5 brings it in; close_in 0
# keeps both out, as the pack was. (The foe's other sides: the holder's, and a trap at (5, 4), which a step never takes.)
func test_close_in() -> void:
	var w := _pack(4, 2)  # rank IV: every packmate in the holder's reach may follow
	b.move(w.a_, Vector2i(5, 2))
	b.move(v(2), Vector2i(8, 0))
	b.move(w.off, Vector2i(7, 4))
	var seen := []
	var walked := {}
	b.used.connect(func(u: Unit, _s: Skill, _t: Unit, _d: int): seen.append(u))
	b.traveled.connect(func(u: Unit, _f: Vector2i, p: Array[Vector2i]): walked[u] = p.size())
	b.cast(v(1), v(1).actives[0], v(3))
	ok(w.off in seen and w.far not in seen, "two free tiles: the packmate one step off joins, the one five off sits out (%s)" % [seen.map(func(u: Unit): return u.name)])
	ok(walked.get(w.off, 0) == 1 and w.off.cell == Vector2i(6, 3), "it stepped once, to the foe's open side, and Battle.traveled told (%s)" % [walked])
	b.move(w.a_, Vector2i(8, 1))  # (5, 2) is open again
	PackTuning.current().close_in = 5
	b.turns_begun += 1
	seen.clear()
	b.cast(v(1), v(1).actives[0], v(3))
	ok(w.far in seen and w.far.cell == Vector2i(5, 2), "five free tiles bring the far one in (%s)" % [seen.map(func(u: Unit): return u.name)])
	PackTuning.current().close_in = 0
	b.turns_begun += 1
	b.move(w.off, Vector2i(7, 4))
	seen.clear()
	b.cast(v(1), v(1).actives[0], v(3))
	ok(w.off not in seen, "close_in 0: out of reach sits it out")
	PackTuning.current().close_in = 2


# A packmate closing in takes the foe's backstab tile over the nearest (PackTuning.flank; Battle.closing()): the foe at (5, 3) faces west,
# `w` two steps from (4, 3) in front of it and from (5, 2) on its flank (a tie in nearness, the front one found first): flank 1 takes the
# flank, flank 0 the first found.
func test_flank() -> void:
	stage(lancin, {v(1): Vector2i(8, 0), v(2): Vector2i(8, 1), v(3): Vector2i(5, 3), v(4): Vector2i(8, 2)})
	v(3).facing = Vector2(-1, 0)
	var w := wolf(Vector2i(3, 1))
	var strike_skill := w.actives[0]
	var tune := PackTuning.current()
	tune.flank = 0.0
	var plain := b.closing(w, strike_skill, v(3), 3, tune.flank)
	tune.flank = 1.0
	var picked := b.closing(w, strike_skill, v(3), 3, tune.flank)
	ok(plain.size() == 2 and plain[-1] == Vector2i(4, 3), "no pull: the first nearest tile, in front of the foe (%s)" % [plain])
	ok(picked.size() == 2 and picked[-1] == Vector2i(5, 2) and v(3).side_of(Vector2i(5, 2)) == &"flank", "pull 1: its flank, a tile as near (%s)" % [picked])
	ok(not b.close_in(w, strike_skill, v(3), 3).is_empty() and w.cell == Vector2i(5, 2), "close_in uses the knob (%s)" % [w.cell])
	tune.flank = 1.0


# The forecast prices a packmate's blow from the tile close_in() walks it to: pulled to the foe's flank, where a flank blow hits harder, it is worth more
# than from the tile in front of it, for the same bite.
func test_forecast_from_flank() -> void:
	stage(lancin, {v(1): Vector2i(8, 0), v(2): Vector2i(8, 1), v(3): Vector2i(5, 3), v(4): Vector2i(8, 2)})
	v(1).learned.append(slot(hunt, 2)); v(1).sync_bar()
	v(1).cell = Vector2i(4, 4)
	v(3).facing = Vector2(-1, 0)
	soak(v(3), 5000)
	var w := wolf(Vector2i(3, 1))
	w.afflict(effect("damage", 5, [&"flank"]), 99)  # a flank blow hits harder
	var tune := PackTuning.current()
	tune.close_in = 3
	var worth := []
	for pull in [0.0, 1.0]:
		tune.flank = pull
		var f := Behaviour.Forecast.new()
		f.battle = b
		f.caster = v(1)
		f.skill = v(1).actives[0]
		f.target = v(3)
		f.worth = 0.0
		hunt.behaviours[0].forecasting(b, v(1), 2, f)
		worth.append(f.worth)
	tune.flank = 1.0
	ok(worth[0] > 0.0 and worth[1] > worth[0], "its blow from the rear tile is worth more than from the front (%s)" % [worth])


# The AI weighs the pack its blow calls in (Behaviour.forecasting()): the same blow scores higher with packmates in reach than with
# none, a pack's holder goes ahead of the pups that follow it (Behaviour.leads(): AI.in_groups()), and a follow-up never counts one.
func test_ai_opens() -> void:
	var w := _pack(2)
	var s: Skill = v(1).actives[0]
	var with_pack := AI.score(v(1), s, b.read(v(1), v(3)), b, v(3))
	for k: String in ["a_", "b_", "off", "far"]:
		b.once_a_turn(w[k], &"hunted", true)  # none will follow this turn
	var without := AI.score(v(1), s, b.read(v(1), v(3)), b, v(3))
	ok(with_pack > without * 1.3, "a blow that calls the pack in is worth more than one that calls no one (%.2f vs %.2f)" % [with_pack, without])
	w.far.learned.clear()  # a pup: of the pack, with no Pack Hunt of its own
	w.far.sync_bar()
	var order := AI.in_groups([w.far, w.b_, w.a_] as Array[Unit])
	ok(order.slice(0, 2).has(w.a_) and order.slice(0, 2).has(w.b_) and order[2] == w.far, "the wolves holding Pack Hunt go before the pup that follows (%s)" % [order.map(func(u: Unit): return u.name)])


# The pack's cast: an alpha holds Pack Hunt II, a pup only runs with the pack (the tag), and rough ground calls a Ranger's Wolf pet,
# a packmate by tag and by keeper (Behaviours/pet.gd KENNELS).
func test_wolves() -> void:
	var alpha: Unit = load("res://Scenes/wolf_alpha.tscn").instantiate()
	var pup: Unit = load("res://Scenes/wolf_pup.tscn").instantiate()
	ok(alpha.learned.any(func(x: Slot): return x.skill == hunt and x.rank == 2) and alpha.has_tag(&"pack") and alpha.nick.ends_with("??"), "an alpha holds Pack Hunt II (a made-up name: ??)")
	ok(pup.learned.all(func(x: Slot): return x.skill != hunt) and pup.has_tag(&"pack") and pup.nick.ends_with("??"), "a pup has the pack tag and no Pack Hunt")
	alpha.free()
	pup.free()
	var pets: Skill = load("res://Skills/pet.tres")
	stage(lancin, {v(1): Vector2i(3, 3), v(2): Vector2i(1, 5)})
	v(1).learned.append(slot(pets, 1)); roomy(v(1)); v(1).sync_bar()
	v(1).ground = [&"rough", &"stone"] as Array[StringName]
	ok(b.cast(v(1), pets, v(1)) and v(1).pet != null and v(1).pet.name.begins_with("Wolf") and v(1).pet.keeper == v(1), "rough ground calls a Wolf, kept by its caster")
	ok(load("res://Behaviours/pack_hunt.gd").packmate(v(1), v(1).pet), "and it is a packmate of its keeper's Pack Hunt")
