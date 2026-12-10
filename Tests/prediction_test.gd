extends Test

# The prediction budget (Prediction, Tuning/prediction.tres; docs/plans/w32-prediction.md, F147/F148): a unit guesses what an action would
# do ceil(wis mod and the action's stat mod, halved each) times a turn, once per (action, target, cell), and past it the HUD shows the
# forecast unknown and the AI reads the cheap estimate. One rule per test.

var atk: Skill = load("res://Skills/strike.tres")


# v(3) a dodger with no move AP left (its Evade is impossible: the dodge reading shows in every viewer's odds), v(1) its foe.
func ready() -> void:
	v(3).learned.clear()
	stage(lancin, {v(1): Vector2i(4, 3), v(3): Vector2i(5, 3)})
	for u in [v(1), v(3)]:
		u.wisdom = 10
		u.strength = 10
		u.dexterity = 10 if u == v(1) else 16
		u.refresh()
	v(3).ap.clear()


# What a turn's guesses are (F148): a shared pool of the wis mod, and per kind the stat mod's overage of wis, spent first.
func test_budget() -> void:
	ready()
	var u := v(1)
	ok(Prediction.kind_of(atk) == &"strength" and Prediction.kind_of(null) == Prediction.MOVE, "an action's kind is its stat, a walk's is move")
	ok(Prediction.budget(u, &"strength") == 1, "mods 0 and 0: the floor of 1")
	u.wisdom = 18; u.strength = 22; u.dexterity = 10  # wis +4, str +6, dex +0: the user's example
	var p := b.prediction
	ok(Prediction.pool(u) == 4 and Prediction.scoped(u, &"strength") == 2 and Prediction.scoped(u, Prediction.MOVE) == 0, "4 shared, 2 scoped to attacks, none to moves")
	ok(Prediction.budget(u, &"strength") == 6, "six attack guesses")
	for i in 6:
		ok(p.guess(u, &"strength", i), "attack guess %d" % i)
	ok(not p.guess(u, &"strength", 6) and not p.guess(u, Prediction.MOVE, &"m"), "a seventh is refused, and the pool is gone for moves")
	u.rounds += 1
	ok(p.guess(u, &"strength", 0) and p.guess(u, &"strength", 1) and p.guess(u, Prediction.MOVE, 0) and p.guess(u, Prediction.MOVE, 1), "a new turn: 2 attacks, then 2 moves from the pool")
	ok(p.left(u, &"strength") == 2 and p.left(u, Prediction.MOVE) == 2, "the pool's other 2 are open to either")
	ok(p.guess(u, Prediction.MOVE, 2) and p.guess(u, Prediction.MOVE, 3) and not p.guess(u, &"strength", 2), "4 moves and 2 attacks in all, no more")
	var tune := PredictionTuning.current()
	u.wisdom = 10; u.strength = 22
	tune.least = 4
	ok(Prediction.pool(u) == 4, "the floor is a knob")
	tune.least = 1
	tune.stat_weight = 0.5
	ok(Prediction.scoped(u, &"strength") == 3, "and so are the weights: the overage 6 x 0.5")
	tune.stat_weight = 1.0
	tune.wis_weight = 0.5
	u.wisdom = 18
	ok(Prediction.pool(u) == 2, "the pool's too: 4 x 0.5")
	tune.wis_weight = 1.0


# A guess is spent once per distinct key, and comes back when the unit's rounds move on.
func test_guess_is_spent_once_a_turn() -> void:
	ready()
	var u := v(1)
	u.wisdom = 14; u.refresh()  # +2: two shared
	var p := b.prediction
	ok(p.guess(u, &"strength", &"a") and p.guess(u, &"strength", &"b") and not p.guess(u, &"strength", &"c"), "two guesses, the third is refused")
	ok(p.guess(u, &"strength", &"a") and p.left(u, &"strength") == 0 and not p.guess(u, &"strength", &"c"), "thinking again of one it made is free; still none for a new one")
	ok(not p.guess(u, Prediction.MOVE, &"c"), "the pool is shared between kinds")
	u.rounds += 1
	ok(p.guess(u, &"strength", &"c"), "a new turn, a new budget")


# Past its guesses a unit reads the cheap odds, without the dodge; one it can still make is the judged forecast (the HUD's and the AI's).
func test_hit_past_the_budget_is_the_cheap_estimate() -> void:
	ready()
	var judged := Battle.hit_chance(v(1), atk, v(3), b, -1, v(1))
	var cheap := Battle.hit_chance(v(1), atk, v(3), b)
	ok(judged > cheap + 0.01, "(setup) the dodge shows in the judged odds (%.2f > %.2f)" % [judged, cheap])
	ok(is_equal_approx(b.prediction.hit(v(1), v(1), atk, v(3), b), judged), "with a guess: judged")
	ok(is_equal_approx(b.prediction.hit(v(1), v(1), atk, v(3), b), judged), "and again, free")
	v(1).rounds += 1
	b.prediction.guess(v(1), &"strength", &"spent elsewhere")
	ok(is_equal_approx(b.prediction.hit(v(1), v(1), atk, v(3), b), cheap), "its one guess gone: the cheap estimate")
	ok(is_equal_approx(AI._chance(v(1), atk, b.read(v(1), v(3)), b, v(3)), Battle.hit_chance(v(1), atk, v(3), b, b.read(v(1), v(3)).believed(AI.GUESS_DEFENSE))), "the AI's own odds follow it")


# A threat is weighed through the same path (AI._blow(): a foe's blow on u, as u judges it, reading its own dodge whole).
func test_threat_reads_its_own_dodge() -> void:
	ready()
	sharp(v(3))  # it makes out its foe's skills
	var r := b.read(v(3), v(1))
	ok(atk in r.skills, "(setup) it reads Strike")
	var avg := float(Battle.damage_range(v(1), atk, v(3), b).get("avg", 0.0))
	var blow := AI._blow(b, v(3), r, v(1))
	ok(is_equal_approx(blow, avg * Battle.hit_chance(v(1), atk, v(3), b, -1, v(3))) and blow > avg * Battle.hit_chance(v(1), atk, v(3), b) + 0.01, "a foe's blow on a unit that cannot Evade: the dodge it cannot make counts (%.2f)" % blow)
	v(3).rounds += 1
	b.prediction.guess(v(3), &"strength", &"spent elsewhere")
	ok(is_equal_approx(AI._blow(b, v(3), r, v(1)), avg * Battle.hit_chance(v(1), atk, v(3), b)), "past its guesses: the cheap estimate")


# No hard cap for the player (w35): its HUD guesses soft, past the budget the forecast still shows and each guess is blurrier; the AI's
# guesses stay capped (the same ledger).
func test_no_hard_cap_for_players() -> void:
	ready()
	var u := v(1)
	var p := b.prediction
	ok(p.guess(u, &"strength", 0) and not p.guess(u, &"strength", 1), "(setup) the AI's one guess, then refused")
	for i in range(1, 5):
		ok(p.guess(u, &"strength", i, 0, true) and p.over_for(u, &"strength", i) == i, "soft guess %d past the budget is made, %d over" % [i, i])
	ok(p.over_for(u, &"strength", 0) == 0 and p.over_for(u, &"strength", &"new") == 5 and not p.guess(u, &"strength", &"capped"), "an earlier one keeps its blur, the next is 5 over, and a hard guess is still refused")
	var h := await hud(u)
	h._refresh()
	var it := {kind = &"use", unit = u, skill = atk, target = v(3), ready = true}
	var first: Dictionary = h._hurt(it)
	ok(not first.is_empty() and h.odds(it) != &"unknown" and not h._hurt({kind = &"use", unit = u, skill = atk, target = v(3), ready = true}).is_empty(), "hovered past its guesses: its chance and its span still show")
	u.rounds += 1
	p.guess(u, &"strength", &"spent elsewhere")
	var again: Dictionary = h._hurt(it)
	ok(h.odds(it) != &"unknown" and again.spread > Prediction.spread(u) and again.spread < first.spread, "a turn on, its one guess gone: shown all the same, blurrier than a sure one, sharper than the 6th")
	h.free()


# The range widens with uncertainty (w35): a less wise unit, and each guess past the budget, widen the possible range round the confirmed
# one; a self-aware unit also reads the chance it fails into its floor and flashes slower and more muted the less sure it is.
func test_range_widens_with_uncertainty() -> void:
	ready()
	var u := v(1)
	u.wisdom = 16; u.refresh()  # +3
	var sharp := Prediction.read(u, 4.0, 8.0, 0.5)
	ok(sharp.aware and sharp.lo == 4.0 and sharp.hi == 8.0 and sharp.plo < 4.0 * 0.5 + 0.01 and sharp.phi > 8.0, "aware: a possible range round the confirmed one (%s)" % sharp)
	var over := Prediction.read(u, 4.0, 8.0, 1.0, 2)
	var blind := Prediction.read(u, 4.0, 8.0, 1.0, 0)
	ok(over.phi > blind.phi and over.plo < blind.plo and over.spread > blind.spread and over.sure < blind.sure, "two guesses past the budget: wider, less sure")
	u.wisdom = 6; u.refresh()  # -2
	var dull := Prediction.read(u, 4.0, 8.0, 0.5)
	ok(not dull.aware and dull.spread > sharp.spread and dull.phi > sharp.phi and dull.plo == dull.lo * (1.0 - dull.spread), "a less wise unit: wider, and not aware of its chance of failing or its own spread")
	ok(Prediction.spread(u, 99) == PredictionTuning.current().spread_max and Prediction.sureness(u, 99) == 0.0, "the widest has a ceiling (a knob)")
	var sure := Prediction.flash(1.0)
	var vague := Prediction.flash(0.2)
	ok(vague.rate < sure.rate and vague.alpha < sure.alpha and vague.colour != sure.colour, "a less sure unit flashes slower and more muted")


# w37 (F148): re-checking costs nothing, and a new guess waits out a hover confirm first; the wait grows with the guesses made, most past the
# soft cap (the budget). A hover only (HUD._replan()); an action reads without waiting.
func test_hover_confirm_and_free_rechecks() -> void:
	ready()
	var u := v(1)
	var h := await hud(u)
	h._refresh()
	var tune := PredictionTuning.current()
	var p := b.prediction
	h.hover_cell(Vector2i(5, 3))
	ok(h.hurt.is_empty() and h.odds(h.hovered) == &"unknown" and not p.known(u, Prediction.kind_of(atk), Prediction.attack_key(u, atk, v(3))), "a new target: the forecast waits on the confirm, nothing spent")
	h.tick_confirm(tune.confirm_base * 0.5)
	ok(h.hurt.is_empty(), "half the confirm: still waiting")
	h.tick_confirm(tune.confirm_base)
	ok(not h.hurt.is_empty() and p.spent(u, Prediction.kind_of(atk)) == 1, "held long enough: it shows, and the guess is spent")
	h.hover_cell(Vector2i.ZERO)
	h.hover_cell(Vector2i(5, 3))
	ok(not h.hurt.is_empty() and h._waits.is_empty(), "the same skill on the same target again: free, no wait")
	h.free()


func test_confirm_grows_past_the_soft_cap() -> void:
	ready()
	var u := v(1)
	var p := b.prediction
	var kind := Prediction.kind_of(atk)
	var tune := PredictionTuning.current()
	var times: Array[float] = []
	for i in 6:
		times.append(p.confirm(u, kind))
		p.guess(u, kind, i, 0, true)  # budget 1: the first is within it, the rest past it
	ok(is_equal_approx(times[0], tune.confirm_base) and times[1] > times[0], "within the budget: the short base; the next, past it, is longer")
	var steps: Array[float] = []
	for i in range(1, 6):
		steps.append(times[i] - times[i - 1])
	ok(steps[1] > steps[0] and steps[2] > steps[1] and steps[3] > steps[2] and times[5] >= 2.0 and times[5] <= tune.confirm_max, "past the cap each takes longer than the last, a few paths in costing seconds, never more than the max (%s)" % [times])


# w38 (F184): Prediction counts a stat's guesses by Insight.bonus(), the reading Judgement judges by: Trained Eye lifts both.
func test_trained_eye_lends_guesses() -> void:
	ready()
	var u := v(1)
	u.wisdom = 10; u.strength = 22  # str +6 over wis +0
	ok(Prediction.scoped(u, &"strength") == 6 and Prediction.scoped(u, &"strength") == int(Insight.bonus(u, &"strength")), "6 mods over: 6 guesses, as Insight counts them")
	u.afflict(effect("trained_eye", 2), 9)
	ok(Prediction.scoped(u, &"strength") == 8 and Prediction.scoped(u, &"strength") == int(Insight.bonus(u, &"strength")), "Trained Eye 2 adds 2 more, the same as it lends evaluation (%d)" % Prediction.scoped(u, &"strength"))


# w38 (F184, F200): a unit plans as far as its int mod and as wide as its wis mod (and move guesses); replies are weighed to that depth.
func test_depth_and_breadth_follow_mods() -> void:
	ready()
	var u := v(1)
	var t := AnticipationTuning.current()
	u.intelligence = 10; u.wisdom = 10; u.dexterity = 10
	ok(Anticipation.depth(u) == 0 and Anticipation.breadth(u) == 3, "mods 0: no replies, the 3 nearest tiles")
	u.intelligence = 14; u.wisdom = 14
	ok(Anticipation.depth(u) == 2 and Anticipation.breadth(u) == 7, "int +2: 2 plies; wis +2: 3 + 2 x 2 = 7 tiles")
	u.intelligence = 30; u.wisdom = 30
	ok(Anticipation.depth(u) == t.depth_cap and Anticipation.breadth(u) == t.breadth_cap, "capped however sharp")
	u.wisdom = 10; u.dexterity = 18  # dex +4 over wis +0: 4 move guesses widen it
	ok(Anticipation.breadth(u) == 7, "a good move stat widens it: 3 + 4 (%d)" % Anticipation.breadth(u))
	var cells: Array[Vector2i] = [Vector2i(9, 9), Vector2i(5, 4), Vector2i(4, 4), Vector2i(8, 8), Vector2i(6, 6), Vector2i(7, 7), Vector2i(3, 3), Vector2i(2, 2)]
	u.dexterity = 10
	var near := Anticipation.shortlist(u, cells)
	ok(near.size() == 3 and near[0] == Vector2i(4, 4), "it prices the 3 nearest of the ring (%s)" % [near])
	var known := [[Vector2i(10, 3), 1.5, 3.0, 8.0]]  # a foe 6 tiles from the tile, walking 3, reaching 1.5
	var c := Vector2i(4, 3)
	u.intelligence = 10
	ok(Anticipation.replies(u, c, known) == 0.0, "depth 0: no reply weighed")
	u.intelligence = 12
	ok(Anticipation.replies(u, c, known) == 0.0, "depth 1: a foe 6 tiles off cannot strike it next turn")
	u.intelligence = 14
	var two := Anticipation.replies(u, c, known)
	ok(is_equal_approx(two, minf(8.0, float(u.hp)) * t.reply_discount * t.reply_weight), "depth 2: its blow lands a ply later, discounted (%s)" % two)
	ok(Anticipation.replies(u, Vector2i(0, 0), known) == 0.0 and Anticipation.replies(u, Vector2i(9, 3), known) > two, "a far tile is spared it; a tile beside the foe takes it at once")


# w42 (F179): the hit brackets read the odds as blurred as the HP range is (the same spread): a sharp unit barely errs, a dull one may misread a
# likely blow; the same look reads the same every time. A siphon's forecast carries what it would take of the target's Energy.
func test_brackets_blur_and_siphon_taken() -> void:
	ready()
	var u := v(1)
	u.wisdom = 30; u.refresh()
	var keys: Array = []
	for i in 40:
		keys.append(["a", "strike", "t%d" % i, "odds"])
	var worst := func(unit: Unit) -> float:
		var w := 0.0
		for k in keys:
			w = maxf(w, absf(Prediction.blur(unit, 0.5, k) - 0.5))
		return w
	var sharp: float = worst.call(u)
	u.wisdom = 10; u.refresh()
	var dull: float = worst.call(u)
	ok(sharp <= 0.5 * Prediction.spread(u) + 0.001 or sharp < dull, "a sharp unit's odds err less (%s vs %s)" % [sharp, dull])
	ok(dull > sharp and dull <= 0.5 * Prediction.spread(u) + 0.0001 and Prediction.blur(u, 0.5, keys[3]) == Prediction.blur(u, 0.5, keys[3]), "a dull one's err by up to its spread, the same each look (%s)" % dull)
	var sip: Skill = load("res://Skills/energy_transfer.tres")
	v(1).learned.append(slot(sip, 1)); v(1).sync_bar()
	v(3).energy = 3
	var more := b.foresee(v(1), sip, v(3))
	ok(more.has("taken") and more.taken.hi <= 3 and more.taken.hi >= 1, "a siphon forecasts the Energy it takes, no more than the target holds (%s)" % [more.get("taken")])
