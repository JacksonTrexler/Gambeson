extends Test

# Units riding one another on a tile (Battle.ride(), pop(), stack_at(); tag `stacking`; StackTuning): the top one takes the blows, the next takes its
# place as it falls (FIFO), and a hurt top one Pops onto a smaller stack of friends (F189, the Battlestack).

var library: Faction = load("res://Factions/librarium.tres")


# A stack of n battlestacks on c, top first.
func pile(c: Vector2i, n: int) -> Array[Unit]:
	var out: Array[Unit] = []
	for i in n:
		var u := b.summon(load("res://Scenes/battlestack.tscn"), library, c if i == 0 else Vector2i(c.x + 3, c.y + 3))
		if i > 0:
			ok(b.ride(u, out[0]), "book %d rides the stack" % i)
		out.append(u)
	return out


func test_top_takes_blows() -> void:
	stage(lancin, {v(1): Vector2i(5, 4)})
	var tune := StackTuning.current()
	var was := tune.pop_chance
	tune.pop_chance = 0.0
	var s := pile(Vector2i(6, 4), 3)
	ok(b.stack_at(Vector2i(6, 4)) == s and b.unit_at(Vector2i(6, 4)) == s[0] and s.all(func(u: Unit) -> bool: return u.cell == Vector2i(6, 4)), "three books share a tile, the first on top")
	v(1).refresh()
	ok(b.cast(v(1), strike, s[0]), "a strike at the stack")
	ok(s[0].hp < s[0].max_hp and s[1].hp == s[1].max_hp and s[2].hp == s[2].max_hp, "a blow on the stack lands on the top book alone")
	s[0].slay()
	ok(b.unit_at(Vector2i(6, 4)) == s[1] and b.stack_at(Vector2i(6, 4)) == [s[1], s[2]] and b.inside[s[2]] == s[1], "as it falls the next takes the top, in order")
	tune.height = 2
	var extra := b.summon(load("res://Scenes/battlestack.tscn"), library, Vector2i(9, 7))
	ok(not b.ride(extra, s[1]) and b.stack_at(Vector2i(6, 4)).size() == 2, "a stack is no taller than StackTuning.height")
	tune.height = 6
	tune.pop_chance = was


# F230: an area skill (Fireball's blast, a cone) covers the whole stack, riders too; only a single blow stops at the top.
func test_area_hits_every_rider() -> void:
	var fireball: Skill = load("res://Skills/fireball.tres")
	var tune := StackTuning.current()
	var was := tune.pop_chance
	tune.pop_chance = 0.0
	stage(lancin, {v(1): Vector2i(3, 4), v(2): Vector2i(1, 1)})
	var caster := v(1)
	caster.intelligence = 40
	caster.learned.append(slot(fireball, 3))
	caster.sync_bar()
	var s := pile(Vector2i(6, 4), 3)
	var cell := Vector2i(6, 4)
	ok(b.units_in(cell, 0.0, Callable(), true).size() == 1 and b.units_in(cell, 0.0, Callable(), true, true).size() == 3, "units_in lists a stack's riders only when asked")
	var tries := 0
	while tries < 8 and s.all(func(u: Unit) -> bool: return u.hp == u.max_hp):
		caster.refresh()
		b.cast_at(caster, fireball, cell)
		tries += 1
	ok(s.all(func(u: Unit) -> bool: return u.hp < u.max_hp), "a blast on the stack hurts the top book and each rider (%s)" % [s.map(func(u: Unit): return u.hp)])
	tune.pop_chance = was


func test_pop_to_smaller_stack() -> void:
	stage(lancin, {v(1): Vector2i(5, 4)})
	var tune := StackTuning.current()
	var was := tune.pop_chance
	tune.pop_chance = 1.0
	var a := pile(Vector2i(6, 4), 3)
	var big := pile(Vector2i(8, 4), 2)
	var small := pile(Vector2i(6, 7), 1)
	a[0].hp = 2  # hurt below StackTuning.pop_below of its max
	ok(b.stack_at(small[0].cell) == [small[0], a[0]] and b.stack_at(Vector2i(6, 4)) == [a[1], a[2]] and b.stack_at(Vector2i(8, 4)).size() == 2,
			"it Pops off the top onto the smallest stack in reach, riding at its bottom; the one under it is the top")
	a[1].hp = 1
	ok(b.stack_at(Vector2i(6, 4)).size() == 2 and b.unit_at(Vector2i(6, 4)) == a[1], "no stack with fewer on it in reach: it stays")
	ok(big.size() == 2, "(the larger stack was never the choice)")
	tune.pop_chance = was


# The AI Pops on its own turn (AI._pop): a hurt top book with a smaller stack in reach hops off; a healthy one stays. And the stack's height
# shows as a numbered heart on the top (Overlay._lives(), LivesChip), following as a rider leaves.
func test_ai_pop_and_badge() -> void:
	stage(lancin, {v(1): Vector2i(5, 4)})
	var tune := StackTuning.current()
	var was := tune.pop_chance
	tune.pop_chance = 0.0  # only the AI's own choice Pops
	var a := pile(Vector2i(6, 4), 3)
	var small := pile(Vector2i(6, 7), 1)
	var h := await hud(v(1))
	h.overlay._lives()
	var tc: LivesChip = a[0].get_node_or_null("LivesChip")
	ok(tc != null and tc.value == 3 and a[0].get_node_or_null("StackEcho") != null and small[0].get_node_or_null("StackEcho") == null, "a stack of 3 carries a heart reading 3 and a jiggling echo; a lone book no echo")
	a[0].hp = 5
	var healthy := AI.act(b, a[0])
	ok(b.stack_at(Vector2i(6, 4)).size() == 3 and a[0].cell == Vector2i(6, 4), "a book above StackTuning.pop_below stays put on its turn: %s" % [healthy])
	a[0].hp = 2
	var log := AI.act(b, a[0])
	ok(a[0].cell == small[0].cell and b.stack_at(small[0].cell) == [small[0], a[0]] and b.stack_at(Vector2i(6, 4)).size() == 2, "a low book hops onto the smaller stack by its own choice: %s" % [log])
	h.overlay._lives()
	ok(a[1].get_node("LivesChip").value == 2 and small[0].get_node("LivesChip").value == 2 and a[0].get_node_or_null("LivesChip") == null, "hearts follow: 2 and 2, none on the book now riding")
	tune.pop_chance = was


# F243 naming: a stack reads "<count> Stacked <noun>", the noun by how well its viewer makes it out (Read.net); a lone book keeps its name.
func test_stack_name() -> void:
	stage(lancin, {v(1): Vector2i(5, 4)})
	var a := pile(Vector2i(6, 4), 3)
	ok(b.stack_name(a[0], "Battlestack", 0) == "Thrice Stacked Battlestack", "net 0: %s" % b.stack_name(a[0], "Battlestack", 0))
	ok(b.stack_name(a[0], "x", -1) == "Thrice Stacked Stack" and b.stack_name(a[0], "x", 1) == "Thrice Stacked Tome" and b.stack_name(a[0], "x", 3) == "Thrice Stacked Book", "the noun follows what is made out")
	ok(b.stack_name(v(1), "Villager", 3) == "Villager" and b.lives_of(a[0]) == 3, "a unit not stacking keeps its name; a stack's lives are its books")


# w55: a unit that falls shares its XP among the foes within XP_NEAR, a stack's riders too (Battle._share() through units_in).
func test_riders_share_xp() -> void:
	stage(lancin, {v(1): Vector2i(1, 1), v(2): Vector2i(5, 4)})
	var s := pile(Vector2i(6, 4), 3)
	var paid: Array[Unit] = []
	b.gained_xp.connect(func(u: Unit, _n: int, _levels: int, _from: Unit, _saved: bool): paid.append(u))
	v(2).slay()
	ok(s.all(func(u: Unit) -> bool: return u in paid), "the top book and both riders are paid (%d paid)" % paid.size())


# w55: units_in takes a reach of each unit's own (a Callable), INF for one the rule takes at any distance (an or-clause); `where` is asked first.
func test_units_in_per_unit_reach() -> void:
	stage(lancin, {v(1): Vector2i(1, 1), v(2): Vector2i(4, 1), v(3): Vector2i(8, 1)})
	var asked := []
	var reach := func(o: Unit) -> float: asked.append(o); return 3.0 if o == v(2) else 2.0
	var got := b.units_in(Vector2i(1, 1), reach, func(o: Unit) -> bool: return o != v(1))
	ok(got == [v(2)] and v(1) not in asked, "each by its own reach: the one 3 away with reach 3 yes, 7 away with reach 2 no; the unit `where` dropped never asks")
	var far := b.units_in(Vector2i(1, 1), func(o: Unit) -> float: return INF if o == v(3) else 0.0, Callable(), true)
	ok(v(3) in far and v(2) not in far, "INF takes one at any distance, the rest at reach 0")
