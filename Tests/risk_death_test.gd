extends Test

# The risk icon (Scripts/Risk.gd: F287) and Certain Death (Scripts/CertainDeath.gd, Battle._dares_walk(): F288); docs/plans/w79-risk-death.md.
# One test per seam: the band comes from the unit's own blurred estimate; each band has its own colourless pattern; the skull is belief, not
# truth; a balk pays nothing; the AI's walks (its orders too) roll the same check.

const FIRE := Vector2i(5, 4)


# Fire on FIRE; u left at `share` of what it would cost it (below 1: plainly fatal in its eyes). Returns the loss.
func _fire_by(u: Unit, share := 0.7) -> float:
	b.flames[FIRE] = Battle.Flame.new(v(4), 2)
	var loss := b.death.walk_loss(u, [FIRE])
	u.hp = maxi(1, floori(loss * share))
	return loss


func _rung(d: StringName) -> StringName:
	var t := RiskTuning.current()
	var was := t.difficulty
	t.difficulty = d
	return was


# The band is what the unit reads of the chance, through its own blur (Prediction.blur()): a blurry eye's band strays from the truth's on some
# estimates, a sharp one's never does; no positive wis mod, no icon. The HUD's walk forecast reads harm the same way.
func test_band_from_estimate() -> void:
	stage(lancin, {v(1): Vector2i(4, 4), v(3): Vector2i(8, 1)})
	var u := v(1)
	u.wisdom = 10
	ok(Risk.of(u, 0.6, ["k"]).is_empty(), "no positive wis mod: no icon")
	u.wisdom = 12
	var truth := Risk.band(0.4)
	var strays := 0
	for i in 30:
		strays += 1 if Risk.of(u, 0.6, ["k", i]).band != truth else 0
	ok(strays > 0, "a blurry eye misreads the band on some estimates (%d of 30)" % strays)
	u.wisdom = 30
	strays = 0
	for i in 30:
		strays += 1 if Risk.of(u, 0.6, ["k", i]).band != truth else 0
	ok(strays == 0, "a sharp one reads it true (%d strays)" % strays)
	ok(Risk.of(u, 0.97, ["k"]).band == 0 and Risk.of(u, 0.03, ["k"]).band == 4, "sure: the first band; hopeless: the last")
	var h := await hud(u)
	u.hp = 40
	u.max_hp = 40
	var loss := _fire_by(u, 8.0)
	var walk := {kind = &"walk", unit = u, cell = FIRE, walk = {path = [FIRE], costs = [1.0]}}
	var r := h.risk_of(walk, {})
	ok(r.get("band") == 4 and r.severity < 0.5 and not r.death, "a walk into fire: sure harm, the last band, dim at full HP (%s)" % r)
	u.hp = ceili(loss * 2.0)
	ok(h.risk_of(walk, {}).severity > r.severity, "brighter the more of its HP it would cost")


# Each band's fill is its own, and inks more the likelier failure is: told apart with no colour.
func test_pattern_per_band() -> void:
	var seen: Array = []
	var last := -1
	for band in 5:
		var p := Risk.pattern(band)
		ok(p not in seen, "band %d's pattern is its own" % band)
		seen.append(p)
		var ink := p.count(true)
		ok(ink > last, "band %d inks more than the last (%d)" % [band, ink])
		last = ink


# The skull is what the unit believes: a sound unit a little over the loss sees none; paranoid (Wary) and anxious, the same fire is a false
# skull; the foreboding stat pushes it too; a hidden trap that would truly kill shows nothing (it doesn't know).
func test_skull_is_belief() -> void:
	stage(lancin, {v(1): FIRE, v(3): Vector2i(8, 1)})
	var u := v(1)
	u.wisdom = 12
	var loss := _fire_by(u)
	u.hp = ceili(loss * 1.3) + 1
	ok(b.death.stay_loss(u) > 0.0 and not b.death.stay_fatal(u), "sound, it trusts it survives the fire (%s HP, %s loss)" % [u.hp, loss])
	u.unease = 5.0
	u.afflict(effect("wary", 1.0), 3)
	ok(u.wary() and b.death.stay_fatal(u), "paranoid and anxious, it is convinced it dies: a false skull (bias %s)" % CertainDeath.bias(u))
	u.unease = 0.0
	u.timed.clear()
	u.afflict(effect("foreboding", 1.0), 3)
	ok(b.death.stay_fatal(u), "foreboding (Dread's lever) does the same")
	u.timed.clear()
	b.flames.clear()
	ok(not b.death.stay_fatal(u), "no fire, no skull")
	var spike: Terrain = b.terrain(Vector2i(4, 4)).duplicate()
	spike.times = 1
	spike.concealment = 9  # well hidden: it doesn't make it out
	spike.dice = Vector2i(10, 10)
	b.snares[Vector2i(4, 4)] = Battle.Snare.new(spike, v(3))
	b._views.clear()
	u.hp = 2
	ok(b.death.walk_loss(u, [Vector2i(4, 4)]) == 0.0, "a trap it can't make out costs nothing in its eyes, deadly as it is")


# Believing the walk fatal and failing the check, it balks: it stays put, spends no movement or AP, and the same walk asked again is the same
# balk (no re-roll). Passing, it walks into the fire.
func test_balk_pays_nothing() -> void:
	stage(lancin, {v(1): Vector2i(4, 4), v(3): Vector2i(8, 1)})
	var u := v(1)
	u.wisdom = 8
	_fire_by(u)
	var balks := [0]
	b.balked.connect(func(_u: Unit): balks[0] += 1)
	var was := _rung(&"impossible")
	var move := u.move_left()
	var ap := u.ap_left()
	ok(b.travel(u, FIRE).is_empty() and u.cell == Vector2i(4, 4), "it balks at the fire")
	ok(is_equal_approx(u.move_left(), move) and is_equal_approx(u.ap_left(), ap) and balks[0] == 1, "nothing paid, one balk")
	b.travel(u, FIRE)
	ok(balks[0] == 1 and u.cell == Vector2i(4, 4), "asked again this turn: the same answer, no second roll")
	b.death._dared.clear()
	_rung(&"trivial")
	ok(not b.travel(u, FIRE).is_empty() and u.cell == FIRE and balks[0] == 1, "passing the check, it walks in")
	_rung(was)


# The AI's walks go through the same gate (Battle.travel(): every AI move and an order's walk), so a unit sent to a death it believes in
# rolls and may refuse; one that doesn't believe it walks without a roll.
func test_ai_ordered_check() -> void:
	stage(nemes, {v(3): Vector2i(4, 4), v(1): Vector2i(8, 1)})
	var u := v(3)
	u.wisdom = 8
	_fire_by(u)
	var balks := [0]
	b.balked.connect(func(o: Unit): balks[0] += 1 if o == u else 0)
	var was := _rung(&"impossible")
	ok(b.travel(u, FIRE).is_empty() and balks[0] == 1, "the foe's unit balks at its believed death")
	u.hp = 99
	b.death._dared.clear()
	ok(not b.travel(u, FIRE).is_empty() and balks[0] == 1, "not believed fatal: no check, it walks")
	_rung(was)


# Dread (w79-death-skills): stacks past its wis mod + dread_over (at least dread_floor) convince a unit it will die with no harm foreseen at all: the
# health bar's skull, and a walk asks the wis check (a balk at the impossible rung). A wiser unit holds the same stacks off; a stack fades a turn.
func test_dread_convinces() -> void:
	stage(lancin, {v(1): Vector2i(4, 4), v(3): Vector2i(8, 1)})
	var u := v(1)
	u.wisdom = 10
	var at := CertainDeath.dread_at(u)
	CertainDeath.add_dread(u, floori(at))
	ok(not b.death.stay_fatal(u), "at its mark (%d stacks of %s): not yet" % [CertainDeath.dread(u), at])
	CertainDeath.add_dread(u, 1)
	ok(b.flames.is_empty() and b.death.stay_loss(u) == 0.0 and b.death.stay_fatal(u), "past it, no harm in sight: a skull all the same")
	var was := _rung(&"impossible")
	ok(b.travel(u, Vector2i(5, 4)).is_empty() and u.cell == Vector2i(4, 4), "convinced, it balks at a plain step")
	_rung(was)
	u.wisdom = 20
	ok(not b.death.stay_fatal(u), "a wiser unit holds the same stacks off (mark %s)" % CertainDeath.dread_at(u))
	var n := CertainDeath.dread(u)
	u.tick()
	u.tick()
	ok(CertainDeath.dread(u) < n, "a stack fades a turn (%d -> %d)" % [n, CertainDeath.dread(u)])


# Grave Sight ?? (death_sight): an ally holding it, within its rank in tiles, sharpens the unit's death sight the more the nearer and the higher its
# rank: the paranoid false skull and Dread's conviction both clear beside a rank III holder; out of reach they come back; rank I sharpens less.
func test_sight_sharpens() -> void:
	var sight: Skill = load("res://Skills/grave_sight.tres")
	var o := v(2)
	o.learned.append(slot(sight, 3)); o.sync_bar(); o.refresh()
	stage(lancin, {v(1): FIRE, o: Vector2i(5, 5), v(3): Vector2i(8, 1)})
	var u := v(1)
	u.wisdom = 12
	var loss := _fire_by(u)
	u.hp = ceili(loss * 1.3) + 1
	u.unease = 5.0
	u.afflict(effect("wary", 1.0), 3)
	var near := b.death.sight(u)
	ok(is_equal_approx(near, RiskTuning.current().sight_per_rank * 3.0) and not b.death.stay_fatal(u), "a rank III holder a tile off: sharp (%s), no false skull" % near)
	CertainDeath.add_dread(u, 6)
	ok(CertainDeath.convinced(u) and not CertainDeath.convinced(u, b.death.sight(u)), "and Dread's push is cut too: 6 stacks no longer convince it")
	b.move(o, Vector2i(1, 1))
	ok(b.death.sight(u) == 0.0 and b.death.stay_fatal(u), "out of its reach: the skull is back")
	b.move(o, Vector2i(5, 5))
	o.learned.back().rank = 1; o.refresh()
	ok(b.death.sight(u) > 0.0 and b.death.sight(u) < near, "rank I, a tile off: less sharp (%s)" % b.death.sight(u))


# The belief counts what waits for it besides the ground (docs/plans/w86-ai-follow.md, ?815): the wounds ticking on it before its next turn
# (Battle.ticking(): a bleed, poison) and the foes' replies its planner reads on the tile (Exposure.at(), only for a unit that plans replies:
# its int mod; reply_seen only spares the reads of foes too far to matter).
func test_replies_and_wounds() -> void:
	stage(lancin, {v(1): Vector2i(4, 4), v(3): Vector2i(6, 4)})
	var u := v(1)
	u.wisdom = 30
	u.intelligence = 14
	u.hp = 3
	u.max_hp = 40
	sharp(u)
	v(3).strength = 40
	ok(b.death.replies(u, u.cell) > 0.0 and b.death.stay_fatal(u), "a foe beside its tile that can strike it dead: the skull (%.1f of %d HP)" % [b.death.replies(u, u.cell), u.hp])
	ok(b.death.walk_loss(u, [Vector2i(3, 4)]) > 0.0, "and the tile it walks to is read the same")
	u.intelligence = 8
	ok(b.death.replies(u, u.cell) == 0.0 and not b.death.stay_fatal(u), "a dull unit plans no replies: no skull")
	u.intelligence = 14
	b.move(v(3), Vector2i(30, 30))
	ok(b.death.replies(u, u.cell) == 0.0, "a foe too far to reach it is not counted")
	var bleed := effect("bleed", 5.0)
	u.afflict(bleed, 3)
	u.timed[bleed].since = -1  # put on in an earlier turn: it takes this one
	ok(is_equal_approx(b.ticking(u), 5.0) and b.death.stay_fatal(u), "a bleed due before its next turn that outlasts its HP: the skull with no foe near (%.1f)" % b.ticking(u))
	u.timed[bleed].since = b.turns_begun
	ok(b.ticking(u) == 0.0 and not b.death.stay_fatal(u), "one put on this turn doesn't tick yet")
