extends Test

# Bonds (Scripts/Bonds.gd): grown from Battle's signals, started by sworn units and skilled leaders, read by Command.cha_for() and
# Assault's step aside; seen on the card through an easy wis check.

var heal: Skill = load("res://Skills/heal.tres")


func al() -> Unit:
	return b.get_node("Units/Alabaster")


func ic() -> Unit:
	return b.get_node("Units/Icor")


# Each kind of event, against the constants: one table.
func test_growth() -> void:
	stage(lancin, {v(1): Vector2i(1, 2), v(2): Vector2i(1, 3), v(3): Vector2i(8, 2), v(4): Vector2i(8, 5)})
	var bo := b.bonds
	var far := Bonds.FIGHT
	v(1).faction = lancin; v(2).faction = lancin; v(3).faction = nemes
	v(1).charisma = 10; v(2).charisma = 10  # no skilled leader about, till the end
	b.used.emit(v(1), strike, v(3), 2)
	b.used.emit(v(2), strike, v(3), 2)
	b.turn = nemes
	ok(is_equal_approx(bo.of(v(1), v(2)), far * Bonds.ADJ_X), "fought side by side a turn: FIGHT x ADJ_X (%s)" % bo.of(v(1), v(2)))
	bo.set_bond(v(1), v(2), 0.0)
	b.move(v(2), Vector2i(1, 7))
	b.used.emit(v(1), strike, v(3), 2); b.used.emit(v(2), strike, v(3), 2)
	b.turn = lancin
	ok(is_equal_approx(bo.of(v(1), v(2)), far), "apart, same fight: FIGHT alone (%s)" % bo.of(v(1), v(2)))
	bo.set_bond(v(1), v(2), 0.0)
	b.used.emit(v(1), heal, v(2), 0)
	ok(is_equal_approx(bo.of(v(1), v(2)), Bonds.ASSIST), "a skill for allies on it: ASSIST")
	bo.set_bond(v(1), v(2), 0.0)
	v(2).hp = 6
	b.used.emit(v(1), heal, v(2), -5)  # from 1 HP
	ok(is_equal_approx(bo.of(v(1), v(2)), Bonds.SAVE), "a heal from a close call: SAVE")
	bo.set_bond(v(1), v(2), 0.0)
	b.used.emit(v(1), strike, v(2), 3)
	ok(is_equal_approx(bo.of(v(1), v(2)), -Bonds.ASSIST), "hurt by an ally: -ASSIST")
	bo.set_bond(v(1), v(2), 0.0)
	b.brought_back.emit(v(2), v(1))
	ok(is_equal_approx(bo.of(v(1), v(2)), Bonds.SAVE), "brought back: SAVE")
	# Takedowns: by its BST over the taker's.
	b.move(v(2), Vector2i(5, 5))  # out of NEAR
	for x: Unit in [v(1), v(2), v(3), v(4)]:
		for s in Unit.CORE.slice(0, 6):
			x.set(s, 10)
	bo.set_bond(v(1), v(2), 0.0)
	b.used.emit(v(2), strike, v(3), 1)  # it helped
	b.neutralized.emit(v(3), v(1), &"killed")
	ok(is_equal_approx(bo.of(v(1), v(2)), Bonds.TAKEDOWN), "a takedown, shared with who hurt it: TAKEDOWN (%s)" % bo.of(v(1), v(2)))
	b.neutralized.emit(v(3), v(1), &"killed")
	ok(is_equal_approx(bo.of(v(1), v(2)), Bonds.TAKEDOWN), "counted once")
	bo.set_bond(v(1), v(2), 0.0)
	v(4).faction = nemes
	v(4).strength = 25  # 75 over 60: much higher
	b.move(v(2), Vector2i(1, 4))  # within NEAR
	b.neutralized.emit(v(4), v(1), &"killed")
	ok(Difficulty.compared(75, 60) == &"much higher" and is_equal_approx(bo.of(v(1), v(2)), Bonds.TAKEDOWN * 2.5),
			"a much stronger foe, an ally near: x2.5 (%s)" % bo.of(v(1), v(2)))
	# A skilled leader foments.
	b.turn = nemes; b.turn = lancin  # (the fighting so far counted)
	bo.set_bond(v(1), v(2), 0.0)
	b.move(v(2), Vector2i(1, 3))  # in its reach (1)
	v(1).tags.append(&"leader")
	b.used.emit(v(1), heal, v(2), 0)
	ok(is_equal_approx(bo.of(v(1), v(2)), Bonds.ASSIST * Bonds.FOMENT), "within a skilled leader's reach: x FOMENT")
	bo.dampen(v(1), v(2), -40.0, 1)
	ok(is_equal_approx(bo.of(v(1), v(2)), Bonds.ASSIST * Bonds.FOMENT - 40.0), "dampened")
	b.turn = nemes; b.turn = lancin
	ok(is_equal_approx(bo.of(v(1), v(2)), Bonds.ASSIST * Bonds.FOMENT), "for its rounds only")


# Sworn units and skilled leaders start bonded.
func test_start() -> void:
	ok(is_equal_approx(b.bonds.of(al(), v(1)), Bonds.SWORN) and al().faction == v(1).faction, "Alabaster (lancin) with a Lancin unit")
	ok(is_equal_approx(b.bonds.of(ic(), v(3)), Bonds.SWORN) and ic().faction == v(3).faction, "Icor (nemes) with a Nemes unit")
	ok(b.bonds.of(v(1), v(2)) == 0.0 and b.bonds.of(al(), ic()) == 0.0, "nobody else")
	var bo := Bonds.new(b)
	v(2).follows = v(1)
	v(1).tags.append(&"leader")
	bo.start([v(1), v(2), v(3)])
	ok(is_equal_approx(bo.of(v(1), v(2)), Bonds.LEAD) and bo.of(v(1), v(3)) == 0.0, "a skilled leader with its follower")


# Coordination: the bond's rungs add to the mod a leader commands by (Command.cha_for()) and to stepping aside; a bond at odds costs.
func test_coordination() -> void:
	stage(lancin, {v(1): Vector2i(1, 2), v(2): Vector2i(1, 3)})
	v(2).faction = lancin
	var c := Command.new(b, v(1))
	var base := c.cha_for(v(2))
	b.bonds.set_bond(v(1), v(2), Bonds.STEP * 2)
	ok(c.cha_for(v(2)) == base + 2, "two rungs: +2 to command it by")
	b.bonds.set_bond(v(1), v(2), -Bonds.STEP)
	ok(c.cha_for(v(2)) == base - 1 and c.slots(v(2)) == maxi(base - 1, 0), "at odds: -1, a slot fewer")
	# The card: seen by a viewer passing an easy wis check; the pair itself always knows.
	ok(seen(v(1), v(2), v(1)) == -1, "the pair sees it")
	v(3).wisdom = -30  # can't pass it
	var dull := seen(v(3), v(2), v(1))
	v(3).wisdom = 30
	ok(dull == 0 and seen(v(3), v(2), v(1)) == -1, "a sharp onlooker sees it, a dull one doesn't (%d)" % dull)
	b.bonds.set_bond(v(1), v(2), Bonds.STEP - 1)
	ok(seen(v(1), v(2), v(1)) == 0, "under a rung: nothing to see")


# The rungs of u's bond with o that viewer makes out; 0: none.
func seen(viewer: Unit, u: Unit, o: Unit) -> int:
	for p: Array in b.bonds.seen(viewer, u):
		if p[0] == o:
			return p[1]
	return 0


# Every emote word a source can return has a look in the one table (Emotes.LOOKS), else it would draw as "?".
func test_emote_looks() -> void:
	var words := {Perception.EMOTE_MAD: 1}
	for w in Bonds.EMOTES + Perception.EMOTES.map(func(p: Array): return p[1]) + ["upset"]:
		if w != "":
			words[w] = 1
	for w in words:
		ok(Emotes.LOOKS.has(w), "a look for '%s'" % w)


# A rung crossed emits Battle.bond_shifted once (not within a rung); the emote word goes by direction; the sheet's tie row words it.
func test_shift_and_sheet() -> void:
	stage(lancin, {v(1): Vector2i(1, 2), v(2): Vector2i(1, 3)})
	var got := []
	b.bond_shifted.connect(func(x: Unit, y: Unit, was: int, now: int): got.append([x, y, was, now]))
	b.bonds.add(v(1), v(2), Bonds.STEP - 1)
	ok(got.is_empty(), "within a rung: no signal")
	b.bonds.add(v(1), v(2), 1.0)
	ok(got.size() == 1 and got[0][2] == 0 and got[0][3] == 1, "a rung up: once (%s)" % [got])
	ok(Bonds.emote(0, 1) == "friendly" and Bonds.emote(1, 2) == "friendly" and Bonds.emote(2, 3) == "loving" and Bonds.emote(0, -1) == "frustrated" \
			and Bonds.emote(-1, -2) == "mad" and Bonds.emote(2, 1) == "", "emote words by rung and direction")
	b.bonds.set_bond(v(1), v(2), Bonds.STEP * 2)
	var sheet := CharacterSheet.new()
	sheet.ties = func(u: Unit) -> Array: return b.bonds.seen(v(1), u).map(func(p: Array): return Bonds.line(p[1], String(p[0].name)))
	sheet.open(v(1), false)
	var t := sheet.find_child("Tie", true, false) as Label
	ok(t != null and t.text == Bonds.BOND_WORDS[5] % String(v(2).name), "the sheet's tie row: %s" % (t.text if t else "none"))
	sheet.free()
	# a dampen that costs a rung emits too (the Grievance emote); the party screen's rows come from the kept bonds
	got.clear()
	b.bonds.set_bond(v(1), v(2), 0.0)
	b.bonds.dampen(v(1), v(2), -Bonds.STEP, 2)
	ok(got.size() == 1 and got[0][2] == 0 and got[0][3] == -1, "a dampened rung: once (%s)" % [got])
	var rows := Bonds.roster_lines({"0:1": Bonds.STEP * 2, "1:2": -Bonds.STEP * 3, "0:2": Bonds.STEP - 1}, ["Ann", "Bo", "Cy"])
	ok(rows == ["Bo: Can't stand Cy.", "Ann: Close to Bo."], "party rows, strongest first, none under a rung: %s" % [rows])
