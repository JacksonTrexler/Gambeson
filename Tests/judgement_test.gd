extends Test

# What a viewer makes of another's stats by its wisdom (Judgement, StatScale, JudgementTuning; w35), the Sycophant's report and guess, and what a
# poor charisma passes on (Judgement.shares(), Memories.shared()). docs/plans/w35-judgement.md.


# A viewer that makes out stats (recon) and a foe of str 16, dex 11, con 14, int 6, wis 9, cha 12.
func foes() -> Array[Unit]:
	stage(lancin, {v(1): Vector2i(4, 3), v(3): Vector2i(5, 3)})
	sharp(v(1))
	var f := v(3)
	f.strength = 16; f.dexterity = 11; f.constitution = 14; f.intelligence = 6; f.wisdom = 9; f.charisma = 12
	return [v(1), f]


# The ladder: the reference table's words, and a viewer's wisdom climbing it - the whole hexagon, the stats nearest its own best, the triad,
# an adjective or two, one general word - each tier's cut-off a level word of the table (the knob).
func test_tier_ladder() -> void:
	var lv := [0, 2, 3, 5, 6, 8, 11, 12, 14].map(func(n): return StatScale.level(n))
	ok(lv == [&"dismal", &"dismal", &"negative", &"negative", &"low", &"middling", &"middling", &"serviceable", &"high"], "the table reads a score as its level (%s)" % [lv])
	var pair := foes()
	var o := pair[0]
	var f := pair[1]
	var tiers := []
	var read := func(wis: int) -> Judgement:
		o.wisdom = wis
		return b.read(o, f).judged
	var j: Judgement = read.call(14)
	tiers.append(j.tier)
	ok(j.stats.size() == 6 and j.stats[&"strength"] == 16 and j.stats[&"intelligence"] == 6, "good wis: the whole hexagon, judged (%s)" % [j.stats])
	j = read.call(9)
	tiers.append(j.tier)
	var near := Judgement.near_best(o)
	ok(j.stats.size() == 3 and j.stats.keys().all(func(s: StringName): return s in near), "middling wis: only the stats nearest its own best (%s of %s)" % [j.stats, near])
	ok(j.stats.keys().all(func(s: StringName): return j.stats[s] < f.stat(s)), "...and it reads them short (a middling judge underestimates)")
	j = read.call(6)
	tiers.append(j.tier)
	ok(j.stats.is_empty() and j.triad.keys().size() == 3 and is_equal_approx(j.triad.values().reduce(func(a, x): return a + x, 0.0), 1.0), "low wis: only the triad's three shares of 1 (%s)" % [j.triad])
	j = read.call(4)
	tiers.append(j.tier)
	ok(j.words == ["strong", "dumb"], "negative wis: an adjective or two (%s)" % [j.words])
	j = read.call(1)
	tiers.append(j.tier)
	ok(j.words.size() == 1 and j.words[0] in ["scary", "annoyance"], "dismal wis: one general word, a foe's (%s)" % [j.words])
	ok(tiers == Judgement.TIERS, "five tiers, best to worst (%s)" % [tiers])
	var mate := Judgement.general(o, v(2), v(2).core_stats(), b.read(o, v(2)))
	ok(mate in ["friend", "liability"], "an ally reads as a friend or a liability (%s)" % mate)
	var t := JudgementTuning.current()
	var was := t.full
	t.full = &"high"
	ok(read.call(12).tier == Judgement.SOME, "a cut-off is a level word of the table: wis 12 is short of `high`")
	t.full = was
	o.wisdom = 12


# Evaluation by stat (the user, 2026-12-08; Insight, Judgement.ability()): a middling wisdom with a good stat judges that stat better, 2:1 (half
# the stat's mods over its wisdom's, a mod over lifting a score point), and Trained Eye makes its first `rank` mods count 1:1. A fighter sizes up a fighter.
func test_evaluation_by_stat() -> void:
	var pair := foes()
	var o := pair[0]
	var f := pair[1]  # str 16
	o.wisdom = 8
	o.strength = 10
	var str_of := func() -> float: return b.read(o, f).judged.stats.get(&"strength", -1.0)
	o.strength = 16  # a fighter: str mod +3 over wis mod -1 (taken as 0) is 3 mods over
	ok(Insight.over(o, &"strength") == 3 and Insight.bonus(o, &"strength") == 3.0, "3 mods over wis: 3 score points (2:1)")
	ok(str_of.call() == roundf(16.0 * 11.0 / 12.0), "a fighter with middling wis reads a fighter's str as at wis 11, not 8 (%s)" % str_of.call())
	var rank := effect("trained_eye", 2)
	o.afflict(rank, 9)
	ok(Insight.bonus(o, &"strength") == 5.0, "Trained Eye 2: the first 2 mods count 1:1, the third 2:1 (%s)" % Insight.bonus(o, &"strength"))
	ok(str_of.call() == 16.0, "...and wis 13 reads it exactly (%s)" % str_of.call())
	o.timed.erase(rank)
	o.strength = 10
	ok(Insight.bonus(o, &"strength") == 0.0, "an average stat lends nothing to a poor wis")
	o.wisdom = 6
	o.strength = 16
	var j: Judgement = b.read(o, f).judged
	ok(j.tier == Judgement.SOME and j.stats.keys() == [&"strength"], "wis 6 alone is a triad reader; with a str it lifts to 9 it reads that stat (%s)" % [j.stats])
	o.strength = 10
	ok(b.read(o, f).judged.tier == Judgement.TRIAD, "...and without it, the triad again")


# A Sycophant partner's report to the leader reading through it (Battle.read, Perception.report()): a foe seems weaker by the skew, the Sycophant
# itself (and any ally) stronger, unless the leader's wisdom check sees through it; and it guesses whom its leader would go for (AI._intent()).
func test_sycophant() -> void:
	stage(lancin, {v(1): Vector2i(1, 3), v(2): Vector2i(2, 3), v(3): Vector2i(8, 3)})
	var lead := v(1)
	var syc := v(2)
	syc.follows = lead
	syc.afflict(effect("synergy", 1), 9)
	sharp(syc)
	v(3).strength = 16
	var blind := effect("check", -40)  # a wisdom check it cannot win: the report stands
	blind.checks = [&"wisdom"] as Array[StringName]
	lead.afflict(blind, 9)
	var str_of := func(of: Unit) -> float: return b.read(lead, of).stats.get(&"strength", -1.0)
	ok(str_of.call(v(3)) == 16.0, "an honest partner: the foe as it is")
	syc.bio = Bio.new()
	syc.bio.behaviour = &"sycophant"
	var weaker := Perception.skew(syc, &"power", Perception.FOE, true)
	var boasts := Perception.skew(syc, &"power", Perception.ALLY, true)
	ok(weaker < 1.0 and boasts > 1.0, "its tale is told by the one skew hook (%s foes, %s allies)" % [weaker, boasts])
	ok(str_of.call(v(3)) == roundf(16.0 * weaker), "a Sycophant's report: the foe weaker (%s)" % str_of.call(v(3)))
	sharp(lead)
	var boast: float = str_of.call(syc)
	ok(boast == roundf(syc.stat(&"strength") * boasts) and b.read(lead, syc).judged.stats[&"strength"] == boast, "and itself stronger (%s of %s), in the judged hexagon too" % [boast, syc.stat(&"strength")])
	lead.timed.erase(blind)
	var keen := effect("check", 40)
	keen.checks = [&"wisdom"] as Array[StringName]
	lead.afflict(keen, 9)
	ok(str_of.call(syc) == syc.stat(&"strength"), "a leader whose wisdom check sees through it reads it as it is")
	lead.timed.erase(keen)
	# its guess: the foe its leader would go for (the nearest to the leader), over the one nearer itself
	stage(lancin, {v(1): Vector2i(1, 3), v(2): Vector2i(6, 3), v(3): Vector2i(2, 3), v(4): Vector2i(8, 3)})
	syc.follows = lead
	sharp(syc)
	syc.bio.behaviour = &""
	var reads := AI._reads(b, syc)
	ok(AI._best_target(syc, reads) == v(4) and AI._intent(b, syc, reads).is_empty(), "no Sycophant: the foe nearer to it")
	syc.bio.behaviour = &"sycophant"
	var guess := AI._intent(b, syc, reads)
	syc.set_meta(&"intent", guess)
	ok(guess.keys() == [v(3)] and AI._intended(syc, v(3)) == JudgementTuning.current().sycophant_want * SocialTuning.current().trust and AI._best_target(syc, reads) == v(3), "a Sycophant guesses its leader's foe and wants it over the nearer one")
	syc.remove_meta(&"intent")


# A Defiant inverts that read (AI._intent(), the one read it shares with Sycophant): it wants the foe its leader would want least, over the one the
# leader would go for, and an enemy leader it makes out (and, less, its followers); it rolls trickery checks at advantage (Bio.edge()).
func test_defiant() -> void:
	stage(lancin, {v(1): Vector2i(1, 3), v(2): Vector2i(6, 3), v(3): Vector2i(2, 3), v(4): Vector2i(8, 3)})
	var lead := v(1)
	var def := v(2)
	def.follows = lead
	sharp(def)
	def.bio = Bio.new()
	def.bio.behaviour = &"sycophant"
	var reads := AI._reads(b, def)
	var follow := AI._intent(b, def, reads)
	ok(follow.keys() == [v(3)], "a Sycophant reads the foe its leader would go for (%s)" % [follow])
	def.bio.behaviour = &"defiant"
	var oppose := AI._intent(b, def, reads)
	ok(oppose.keys() == [v(4)] and oppose[v(4)] == JudgementTuning.current().defiant_want, "a Defiant wants the other: the foe its leader would want least (%s)" % [oppose])
	def.set_meta(&"intent", oppose)
	ok(AI._best_target(def, reads) == v(4), "...and goes for it over the one its leader is after")
	def.remove_meta(&"intent")
	v(4).follows = v(3)  # an enemy leader (v(3)) with a follower: opposed whoever its own leader would go for
	oppose = AI._intent(b, def, AI._reads(b, def))
	var guard := JudgementTuning.current().defiant_guard * JudgementTuning.current().defiant_want
	ok(oppose.get(v(3), 0.0) == JudgementTuning.current().defiant_want and oppose.get(v(4), 0.0) == JudgementTuning.current().defiant_want + guard, "an enemy leader it makes out draws its want, its follower a share besides (%s)" % [oppose])
	ok(Bio.edge(def, &"trickery") == 1 and Bio.edge(lead, &"trickery") == 0, "a Defiant has advantage on trickery checks; others do not")
	ok(Bio.modifier(def.bio, &"control") < Bio.modifier(null, &"control") and Bio.modifier(def.bio, &"control") < 0.0, "and is the worst of partners (Bio.modifier control)")


# Poor charisma passes on less (Judgement.shares(), Memories.shared()): detail down a rung per level short, nothing from the very poor; a Sycophant
# tells of a foe force as weaker unless the hearer's wisdom sees through it. Gossip (Memories.tell) goes through the same.
func test_poor_charisma_shares() -> void:
	stage(lancin, {v(1): Vector2i(1, 3), v(2): Vector2i(2, 3)})
	var from := v(2)
	var to := v(1)
	to.afflict(effect("recall", 3, [&"force"] as Array[StringName]), 9)  # room for what it is told
	var levels := [12, 9, 7].map(func(c: int) -> int:
		from.charisma = c
		return Judgement.shares(from))
	ok(levels == [0, 1, -1], "charisma 12 shares all, 9 a level less, 7 (low) nothing (%s)" % [levels])
	var m := {kind = Memories.FORCE, key = "x", name = "x", cell = Vector2i(9, 9), detail = 2, since = 0, count = 8, share = 1.0}
	from.charisma = 12
	ok(Memories.shared(b, from, to, m).detail == 2, "serviceable charisma: told as it recalls it")
	from.charisma = 9
	ok(Memories.shared(b, from, to, m).detail == 1, "middling charisma: a rung less of detail")
	from.charisma = 7
	from.recalls = [m] as Array[Dictionary]
	ok(Memories.shared(b, from, to, m).is_empty() and Memories.tell(from, to, b) == 0 and to.recalls.is_empty(), "poor charisma: nothing is passed on, in Gossip too")
	from.charisma = 12
	ok(Memories.tell(from, to, b) == 1 and to.recalls.size() == 1, "a good talker tells it")
	from.bio = Bio.new()
	from.bio.behaviour = &"sycophant"
	var blind := effect("check", -40)
	blind.checks = [&"wisdom"] as Array[StringName]
	to.afflict(blind, 9)
	var said := Memories.shared(b, from, to, m)
	ok(said.count == 6 and is_equal_approx(said.share, 0.75), "a Sycophant tells of a foe force as weaker (%s, %s)" % [said.count, said.share])
