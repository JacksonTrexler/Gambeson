extends Test

# Behaviours/summon_per_rank.gd, through Skeleton (Skills/skeleton.tres): a tile cast raises per_rank x rank
# units of its scene on the caster's side, on the free tiles nearest the tile aimed at, spent for the turn;
# they are ordinary units - tagged, killed like any other, and told as such (neutralized).

var skeleton: Skill = load("res://Skills/skeleton.tres")


func test_summon_per_rank() -> void:
	var caster := v(1)
	caster.learned.append(slot(skeleton, 2)); caster.sync_bar()
	roomy(caster)
	stage(lancin, {caster: Vector2i(4, 3), v(3): Vector2i(9, 3)})
	var before := b.members(lancin).size()
	ok(b.cast_at(caster, skeleton, Vector2i(6, 3)), "cast on a tile 2 away")
	var raised := b.members(lancin).filter(func(u: Unit): return &"undead" in u.tags)
	ok(raised.size() == 4 and b.members(lancin).size() == before + 4, "rank 2: 2 x 2 skeletons, on the caster's side (%d)" % raised.size())
	# the AP rule: they keep rank + cast mod (+ Wake and Rake's rank, by the summon tag), the rest spent
	var keep: int = 2 + caster.mod(&"intelligence", caster.skill_tags(skeleton))
	ok(raised.all(func(u: Unit): return &"summon" in u.tags and Command.tiles(u.cell, Vector2i(6, 3)) <= 1 and is_equal_approx(u.ap_left(), minf(keep, u._ap_start.reduce(func(a, x): return a + x, 0.0)))), "each by the tile aimed at, keeping rank + mod AP (%d), the rest spent" % keep)
	ok(raised[0].ap_left() > 0.0 or keep <= 0, "it keeps some")
	ok(skeleton.describe(2).contains("4 Skeletons") or skeleton.describe(2).contains("{r:4} Skeletons"), "it says the count: %s" % skeleton.describe(2))
	var got := []
	b.neutralized.connect(func(u: Unit, _by: Unit, how: StringName): got.append([u, how]))
	raised[0].hp = 0
	ok(got == [[raised[0], &"killed"]], "a skeleton dies like any unit: %s" % [got])
	var wake: Skill = load("res://Skills/wake_and_rake.tres")
	caster.learned.append(slot(wake, 3)); caster.sync_bar()
	ok(wake.describe(3).contains("3"), "Wake and Rake says its rank: %s" % wake.describe(3))
	caster.ap[0].amount = 99.0
	ok(b.cast_at(caster, skeleton, Vector2i(6, 4)), "a second cast, with Wake and Rake III")
	var more := b.members(lancin).filter(func(u: Unit): return &"undead" in u.tags and u not in raised)
	ok(more.size() == 4 and more.all(func(u: Unit): return is_equal_approx(u.ap_left(), minf(keep + 3, u._ap_start.reduce(func(a, x): return a + x, 0.0)))), "Wake and Rake adds its rank (3) to what they keep")
	ok(more.all(func(u: Unit): return u.ap_left() > raised[1].ap_left()), "more than the first batch kept")
	b.end_turn()
	b.end_turn()
	ok(raised[1].ap_left() > 0.0, "next turn it has its AP")


# The AI raises a host (AI._summon(), priced by Behaviour.bodies()): with a foe in sight and room under its soft cap,
# near itself toward the foe; not with no foe in sight, nor with its hand full.
func test_ai_raises_host() -> void:
	var caster := v(1)
	caster.learned.append(slot(skeleton, 1)); caster.sync_bar()
	roomy(caster)
	caster.intelligence = 14  # soft cap 1 + 2: room for a cast's two
	caster.ap[0].amount = 99.0
	stage(lancin, {caster: Vector2i(4, 3), v(3): Vector2i(30, 3)})
	var log: Array[String] = []
	ok(not AI._summon(b, caster, AI._reads(b, caster), log), "no foe within sight: no host")
	b.move(v(3), Vector2i(10, 3))
	var before := b.members(lancin).size()
	var reads := AI._reads(b, caster)
	ok(AI._summon(b, caster, reads, log), "a foe 6 tiles off: it raises one (%s)" % [log])
	var raised := b.members(lancin).filter(func(u: Unit): return &"undead" in u.tags)
	ok(raised.size() == 2 and b.members(lancin).size() == before + 2, "rank I: two bodies")
	ok(raised.all(func(u: Unit): return Command.tiles(u.cell, Vector2i(10, 3)) < Command.tiles(caster.cell, Vector2i(10, 3))), "on tiles toward the foe")
	var cap: int = skeleton.behaviours[0].cap(b.cast_of(caster, skeleton, null, 1, true))
	while raised.size() < cap:  # its own in hand up to the soft cap (rank + int mod)
		var more := b.summon(load("res://Scenes/skeleton.tscn"), lancin, Vector2i(5, 5))
		more.raised_by = caster
		raised.append(more)
	caster.ap[0].amount = 99.0
	ok(not AI._summon(b, caster, reads, log), "its hand full (the soft cap, %d): no more" % cap)


# F266: a unit from another plane (planar: Summon Demon's) arrives with Portitis: its AP and dex AP held back for its first turn or so, by a share a very hard
# blurred Con save sets (Battle.portitis(), StackTuning); a conjured or raised one (Skeleton) is untouched.
func test_portitis() -> void:
	var caster := v(1)
	var demon: Skill = load("res://Skills/summon_demon.tres")
	caster.learned.append(slot(skeleton, 1)); caster.learned.append(slot(demon, 1)); caster.sync_bar()
	roomy(caster)
	stage(lancin, {caster: Vector2i(4, 3), v(3): Vector2i(9, 3)})
	var tune := StackTuning.current()
	var was := tune.portitis_difficulty
	tune.portitis_difficulty = &"impossible"
	ok(b.cast_at(caster, skeleton, Vector2i(6, 3)), "cast a skeleton")
	var bones: Array = b.members(lancin).filter(func(u: Unit): return u.raised_by == caster)
	ok(not bones.is_empty() and bones.all(func(u: Unit): return not u.has_tag(&"planar") and not _dazed(u)), "a raised skeleton is not planar: no Portitis")
	caster.ap[0].amount = 99.0
	ok(b.cast_at(caster, demon, Vector2i(6, 5)), "cast a demon")
	var from: Array = b.members(lancin).filter(func(u: Unit): return u.raised_by == caster and u not in bones)
	var d: Unit = from[0]
	ok(d.has_tag(&"planar") and _dazed(d), "a demon is planar and arrives with Portitis (AP and dex AP)")
	ok(d.stat(&"ap") < 0.0 and d.stat(&"dex_ap") < 0.0 and not d.helpless(), "it holds back AP and dex AP, and it is not helpless")
	d.timed.clear()
	ok(not _dazed(d), "(cleared)")
	tune.portitis_difficulty = &"trivial"
	ok(b.portitis(d) == 0.0 and not _dazed(d), "a clear pass of the save: no Portitis")
	tune.portitis_difficulty = was
	ok(b.portitis(bones[0]) == 0.0 and not _dazed(bones[0]), "no planar tag: untouched however it rolls")
	ok(demon.describe(1).contains("Portitis"), "the demon's text names it")


func _dazed(u: Unit) -> bool:
	return u.timed.keys().any(func(e: Effect): return e.name == "Portitis")
