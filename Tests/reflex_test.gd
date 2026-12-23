extends Test

# Reflex (Skills/reflex.tres, Behaviours/reflex.gd): a martial reaction. When a foe it notices begins a magical cast (the reaction trigger
# &"cast", before the cast lands), its holder uses its leftmost active on the caster, paid from its reserve dex AP alone. Jam there stops the
# cast. Unnoticed (a subtle cast it fails to make out), out of reach, no reserve or a reserve too small: nothing. A rank a turn; no chain.

var reflex: Skill = load("res://Skills/reflex.tres")
var jam: Skill = load("res://Skills/jam.tres")
var bolt: Skill = load("res://Skills/shadow_bolt.tres")
var grievance: Skill = load("res://Skills/grievance.tres")


func bar(u: Unit, skills: Array[Skill], r := 1) -> void:
	for s in skills:
		u.learned.append(slot(s, r))
	u.sync_bar()


# v(1) (Lancin) holds Reflex at rank r with Jam leftmost and a deep dex reserve; v(3) (Nemes) casts Shadow Bolt, sure to hurt, from `at`.
func scene(r := 1, at := Vector2i(5, 3)) -> void:
	bar(v(1), [jam, strike, reflex], r)
	bar(v(3), [bolt, grievance])
	put(v(1), [jam, strike, reflex])
	put(v(3), [bolt, grievance])
	v(1).dexterity = 40
	v(3).intelligence = 40
	v(3).charisma = 40
	stage(nemes, {v(1): Vector2i(4, 3), v(3): at})
	for i in [1, 3]:
		v(i).refresh()
		soak(v(i), 300)


# u's hotbar, left to right, as listed (the villagers start with a bar of their own).
func put(u: Unit, skills: Array[Skill]) -> void:
	for i in u.hotbar.size():
		u.hotbar[i] = skills[i] if i < skills.size() else null


func reserve(u: Unit) -> float:
	var n := 0.0
	for p in u.ap:
		if p.only == &"move":
			n += p.amount
	return n


func test_jams_the_cast() -> void:
	scene()
	var was := reserve(v(1))
	ok(v(3).hotbar[0] == bolt and (load("res://Behaviours/reflex.gd") as GDScript).leftmost(v(1)) == jam, "Shadow Bolt and Jam lead their bars")
	ok(b.cast(v(3), bolt, v(1)), "the cast is made (paid for)")
	ok(v(1).hp == 300, "Jam stopped it: nothing landed (%d)" % v(1).hp)
	ok(v(3).stat(&"jammed") > 0.0 and reserve(v(1)) < was, "the caster is Jammed, paid from the dex reserve (%.1f of %.1f left)" % [reserve(v(1)), was])


func test_control_lands() -> void:
	scene()
	v(1).learned.clear()
	v(1).sync_bar()
	ok(b.cast(v(3), bolt, v(1)) and v(1).hp < 300, "without Reflex, the same cast lands (%d)" % v(1).hp)


func test_needs_reserve() -> void:
	scene()
	for p in v(1).ap:
		if p.only == &"move":
			p.amount = 0.0
	b.cast(v(3), bolt, v(1))
	ok(v(1).hp < 300 and v(3).stat(&"jammed") <= 0.0, "no dex AP left: no answer, the cast lands (%d)" % v(1).hp)
	scene()
	for p in v(1).ap:
		if p.only == &"move":
			p.amount = 0.2
	var left := reserve(v(1))
	b.cast(v(3), bolt, v(1))
	ok(v(1).hp < 300 and reserve(v(1)) == left, "a reserve under the skill's price: no answer, none spent")


func test_not_paid_from_other_pools() -> void:
	scene()
	for p in v(1).ap:
		if p.only != &"move":
			p.amount = 0.0
	b.cast(v(3), bolt, v(1))
	ok(v(1).hp == 300 and v(3).stat(&"jammed") > 0.0, "paid from the dex reserve alone: other pools empty, it still answers")


func test_out_of_reach() -> void:
	scene(1, Vector2i(8, 3))
	var was := reserve(v(1))
	b.cast(v(3), bolt, v(1))
	ok(v(1).hp < 300 and v(3).stat(&"jammed") <= 0.0 and reserve(v(1)) == was, "Jam can't reach the caster: nothing happens, nothing spent (%d)" % v(1).hp)


func test_unnoticed() -> void:
	scene()
	var dull := effect("check", -60.0)
	dull.kind = &"defensive"
	v(1).afflict(dull, 9)
	v(1).wisdom = 1
	v(1).charisma = 1
	v(1).afflict(effect("wisdom", -30.0), 9)
	var named := Perception.noticed(v(1), v(3), grievance)
	b.cast(v(3), grievance, v(1))
	ok(not named and v(1).hp < 300 + 1, "the dulled holder does not make out the subtle cast (precondition)")
	ok(v(3).stat(&"jammed") <= 0.0 and reserve(v(1)) == 15.0, "so it is not answered: nothing used")
	scene()
	v(1).wisdom = 40
	v(1).charisma = 40
	b.cast(v(3), grievance, v(1))
	ok(Perception.noticed(v(1), v(3), grievance) and v(3).stat(&"jammed") > 0.0, "a keen holder makes the same cast out, and answers it")


func test_magical_only() -> void:
	scene()
	put(v(3), [strike, bolt])
	v(3).strength = 40
	var seen := []
	b.reacted.connect(func(u: Unit, _s: Skill, _r): seen.append(u))
	ok(b.cast(v(3), strike, v(1)) and seen.is_empty(), "a plain blow is no caster's cast: not answered (%d)" % seen.size())


func test_foes_only() -> void:
	scene()
	stage(lancin, {v(1): Vector2i(4, 3), v(2): Vector2i(5, 3), v(3): Vector2i(6, 3)})
	bar(v(2), [bolt])
	v(2).intelligence = 40
	v(2).refresh()
	var was := reserve(v(1))
	b.cast(v(2), bolt, v(3))
	ok(v(3).hp < 300 and v(2).stat(&"jammed") <= 0.0 and reserve(v(1)) == was, "an ally's cast is not answered (%d)" % v(3).hp)


func test_leftmost_only() -> void:
	scene()
	put(v(1), [strike, jam, reflex])
	b.cast(v(3), bolt, v(1))
	ok(v(3).hp < 300 and v(3).stat(&"jammed") <= 0.0 and v(1).hp < 300, "Strike leftmost: it is the one used (a blow, no Jam), the cast lands (%d, %d)" % [v(3).hp, v(1).hp])


func test_a_rank_a_turn() -> void:
	scene()
	b.cast(v(3), bolt, v(1))
	v(3).timed.clear()
	v(3).refresh()
	b.cast(v(3), bolt, v(1))
	ok(v(1).hp < 300, "rank I answers one cast a turn: the second lands (%d)" % v(1).hp)
	scene(2)
	b.cast(v(3), bolt, v(1))
	v(3).timed.clear()
	v(3).refresh()
	b.cast(v(3), bolt, v(1))
	ok(v(1).hp == 300, "rank II answers two")


# An answer is no cast to answer: v(1) answers with Shadow Bolt (a magical cast); v(3)'s own Reflex (Jam leftmost) does not answer that.
func test_no_chain() -> void:
	scene()
	bar(v(3), [reflex])
	bar(v(3), [jam])
	bar(v(1), [bolt])
	put(v(3), [bolt, jam, reflex])
	put(v(1), [bolt, reflex])
	v(3).dexterity = 40
	v(3).refresh()
	var seen := []
	b.reacted.connect(func(u: Unit, s: Skill, _r): seen.append([u, s]))
	b.cast(v(3), bolt, v(1))
	ok(seen.size() == 1 and seen[0][0] == v(1), "one answer only: v(1)'s (%s)" % [seen.size()])
	ok(v(1).stat(&"jammed") <= 0.0, "v(3)'s Reflex did not answer v(1)'s answer")


# The AI weighs it (?816, w86-ai-follow): a caster that reads a Reflex holder with a Jam leftmost, in reach of the cast, with reserve to pay it, counts
# the cast partly foiled (AI._foiled(): Behaviour.foils() on the `cast` moment, Reflex's CAST_FOIL x Jam's breaks()); nothing where it wouldn't answer.
func test_ai_weighs_it() -> void:
	scene()
	var reads := AI.reads_from({v(1): b.read(v(3), v(1))})
	ok(AI._foiled(b, v(3), bolt, v(1), reads) == 0.0, "its recon reads no skills: nothing to weigh")
	sharp(v(3))
	reads = AI.reads_from({v(1): b.read(v(3), v(1))})
	var f := AI._foiled(b, v(3), bolt, v(1), reads)
	ok(f > 0.5 and f <= (load("res://Behaviours/reflex.gd") as GDScript).CAST_FOIL + 0.0001, "read, a Jam leftmost on a Reflex holder foils the cast (%.2f)" % f)
	ok(AI._foiled(b, v(3), strike, v(1), reads) == 0.0, "a plain blow is no caster's cast: nothing")
	put(v(1), [strike, jam, reflex])
	ok(AI._foiled(b, v(3), bolt, v(1), reads) == 0.0, "Strike leftmost breaks no concentration: nothing")
	var stun: Skill = load("res://Skills/stun.tres")
	bar(v(1), [stun])
	put(v(1), [stun, strike, reflex])
	ok(AI._foiled(b, v(3), bolt, v(1), reads) > 0.0, "a Stun leftmost breaks it too, as likely as its save fails")
	put(v(1), [jam, strike, reflex])
	for p in v(1).ap:
		if p.only == &"move":
			p.amount = 0.0
	ok(AI._foiled(b, v(3), bolt, v(1), reads) == 0.0, "no reserve to pay it: nothing")
	scene(1, Vector2i(8, 3))
	reads = AI.reads_from({v(1): b.read(v(3), v(1))})
	ok(AI._foiled(b, v(3), bolt, v(1), reads) == 0.0, "the caster out of Jam's reach: nothing")
