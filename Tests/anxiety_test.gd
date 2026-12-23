extends Test

# Anxiety (Scripts/Anxiety.gd, Wellbeing.gd; Tuning/anxiety.tres; docs/plans/w38-anxiety.md): composure checks that get harder the more a unit has
# had to make and above all the more it fails; unease dulls intelligence (and so prediction depth) and good behaviours; nothing is a check unless a
# blow or a support spell did nothing.

func ready() -> void:
	stage(lancin, {v(1): Vector2i(4, 3), v(3): Vector2i(5, 3)})
	var u := v(1)
	u.intelligence = 14
	u.charisma = 10
	u.wisdom = 10
	u.refresh()
	u.hp = u.max_hp


# The difficulty climbs with checks made, and more with failures; a sound mind (high cha, wis, wellbeing) still meets it at first.
func test_escalating_difficulty() -> void:
	ready()
	var u := v(1)
	var first := Anxiety.dc(u)
	u.unease_checks = 4
	var tired := Anxiety.dc(u)
	u.unease = 3.0
	var failing := Anxiety.dc(u)
	ok(first < tired and tired < failing, "more checks are harder, and failed ones harder yet (%d, %d, %d)" % [first, tired, failing])
	ok(failing - tired > tired - first, "a failure weighs more than a check made")
	u.unease = 0.0
	u.unease_checks = 0
	var calm := Anxiety.composure(u)
	u.charisma = 20
	u.wisdom = 20
	u.refresh()
	ok(Anxiety.composure(u) > calm, "a sound mind brings more to the check")
	u.hp = 1
	var hurt := Wellbeing.mod(u)
	u.hp = u.max_hp
	ok(Wellbeing.mod(u) > hurt, "wellbeing: a hurt unit feels worse")
	u.afflict(effect("strength", -2), 3)
	ok(Wellbeing.mod(u) < Wellbeing.mod(v(3)) or Wellbeing.debuff_load(u) > 0.0, "and so does a debuffed one")


# A blow that did nothing tests the attacker; its unease takes intelligence (so prediction depth) and the weight of its good side.
func test_unease_dulls() -> void:
	ready()
	var u := v(1)
	u.charisma = 1
	u.wisdom = 1
	u.refresh()
	var depth := Anticipation.depth(u)
	var fired := [0]
	b.anxious.connect(func(_u: Unit, _n: float): fired[0] += 1)
	var guard := 0
	while u.unease < 4.0 and guard < 60:
		b.anxiety.note(u)
		guard += 1
	ok(fired[0] > 0 and u.unease >= 4.0, "a poor mind fails and grows anxious (%s)" % u.unease)
	ok(Anticipation.depth(u) < depth and u.mod(&"intelligence") < 2, "unease takes intelligence and prediction depth (%d -> %d)" % [depth, Anticipation.depth(u)])
	ok(Anxiety.damp(u, 1.0) < 1.0 and Anxiety.damp(u, -1.0) == -1.0, "it shrinks good weights, never bad ones")
	var was := u.unease
	b.turn = null
	b.turn = lancin
	ok(u.unease < was, "its unease eases with the turns")
	u.unease = 0.0
	ok(Anticipation.depth(u) == depth, "calm again, it plans as before")
	# a blow that works, or a miss by a hair, tests nothing
	var n := u.unease_checks
	b.used.emit(u, strike, v(3), 4)
	ok(u.unease_checks == n, "damage dealt is no cause for anxiety")
	var roll := Check.Roll.new()
	roll.total = 3
	roll.target = 3 + AnxietyTuning.current().wide_margin
	b.attack_rolled.emit(u, v(3), roll)
	b.used.emit(u, strike, v(3), 0)
	ok(u.unease_checks == n + 1, "a miss by a wide margin tests it")
	roll.total = 4
	b.attack_rolled.emit(u, v(3), roll)
	b.used.emit(u, strike, v(3), 0)
	ok(u.unease_checks == n + 1, "a near miss does not")
	roll.hit = true
	b.attack_rolled.emit(u, v(3), roll)
	b.used.emit(u, strike, v(3), 0)
	ok(u.unease_checks == n + 2, "a hit that did nothing (an immune foe) does")


# A keeper or pet taking a big hit tests the other's composure (AnxietyTuning.partner_hit); Mutual Respect on either spares both.
func test_partner_hit() -> void:
	ready()
	var k := v(1)
	var p := v(2)
	k.keeper = p  # p keeps k (a pair)
	p.pet = k
	k.charisma = 1
	k.wisdom = 1
	k.refresh()
	var t := AnxietyTuning.current()
	var blow := {damage = int(ceil(t.partner_hit * p.max_hp)), by = v(3), tags = [] as Array[StringName]}
	var n := k.unease_checks
	b.anxiety.on_hit(p, blow)
	ok(k.unease_checks == n + 1, "its partner taking a hit of %d%% of its HP tests it" % roundi(t.partner_hit * 100.0))
	blow.damage = int(t.partner_hit * p.max_hp) - 1
	b.anxiety.on_hit(p, blow)
	ok(k.unease_checks == n + 1, "a lighter one does not")
	blow.damage = p.max_hp
	p.afflict(effect("respect", 1), 9)
	b.anxiety.on_hit(p, blow)
	b.anxiety.on_hit(k, blow)
	ok(k.unease_checks == n + 1 and p.unease_checks == 0, "Mutual Respect on either spares both")


# Cool (F252, docs/plans/w48-cool.md): sheds unease gain, more with rank, and weighs reactive behaviours (the `reactive` tag) less.
func test_cool() -> void:
	ready()
	var u := v(1)
	var plain := [Anxiety.eased(u, 1.0), Social.weigh(u, &"helpful", 4.0), Social.weigh(u, &"loyal", 4.0)]
	u.bio = Bio.new()
	u.bio.behaviour = &"cool"
	var r1 := [Anxiety.eased(u, 1.0), Social.weigh(u, &"helpful", 4.0), Social.weigh(u, &"loyal", 4.0)]
	u.bio.ranks[&"cool"] = 3
	var r3 := [Anxiety.eased(u, 1.0), Social.weigh(u, &"helpful", 4.0), Social.weigh(u, &"loyal", 4.0)]
	ok(plain[0] == 1.0 and r1[0] < plain[0] and r3[0] < r1[0], "Cool gains less unease, less again at rank 3 (%s)" % [[plain[0], r1[0], r3[0]]])
	ok(r1[1] < plain[1] and r3[1] < r1[1], "it weighs a reactive behaviour (helpful) less, less again at rank 3")
	ok(r1[2] == plain[2], "a behaviour that is not reactive (loyal) is untouched")
	u.unease = 0.0
	b.anxiety.unsettle(u, 2.0)
	ok(is_equal_approx(u.unease, 2.0 * r3[0]), "unsettle() applies it to the unease it adds")


# F238: a craven unit's two fear numbers (SwarmTuning craven_reach: how far off it backs away from the aggressive) grow with its unease, as its HP line does
# (the herd's side of it is in ai_tactics_test.test_true_colors).
func test_craven_reach_grows() -> void:
	var u := v(3)
	u.bio = Bio.new()
	u.bio.behaviour = &"timid"
	sharp(u)
	var reach := int(Anxiety.fear_reach(u, float(SwarmTuning.current().craven_reach)))
	stage(nemes, {u: Vector2i(8, 3), v(1): Vector2i(8 - reach - 1, 3)})
	var aggressive := func() -> Dictionary[Unit, Read]:
		var r := b.read(u, v(1))
		r.stance = &"aggressive"  # (a Persona's word for what it is, forced: the plain read says foe)
		return {v(1): r}
	var log: Array[String] = []
	ok(not AI._flee(b, u, aggressive.call(), log), "calm, an aggressive foe just past its reach is no cause to back off")
	u.unease = 4.0
	ok(Anxiety.fear_reach(u, 3.0) > 3.0 and Anxiety.craven_hp(u, 0.8) > 0.8, "unease widens its reach and its HP line")
	ok(AI._flee(b, u, aggressive.call(), log), "with unease on it, the same foe is within what it fears (%s)" % [log])


# The fret stat (Unnerved ??, Phantom Pain ??'s touch): as its side's turn begins it calms, then takes its fret in unease, no check; a unit without it only calms.
func test_fret() -> void:
	stage(lancin, {v(1): Vector2i(1, 3), v(3): Vector2i(5, 3), v(4): Vector2i(7, 3)})
	var u := v(3)
	u.unease = 2.0
	v(4).unease = 2.0
	u.afflict(load("res://Effects/unnerved.tres"), 3)
	b.turn = nemes
	var t := AnxietyTuning.current()
	ok(is_equal_approx(v(4).unease, 2.0 - t.calm), "unfretted, it calms (%s)" % v(4).unease)
	ok(is_equal_approx(u.unease, 2.0 - t.calm + Anxiety.eased(u, 1.0, b.bonds)), "Unnerved, it frets anew (%s)" % u.unease)
	ok("unease" in load("res://Effects/unnerved.tres").describe(1).to_lower(), load("res://Effects/unnerved.tres").describe(1))
