extends Test

# Request (Skills/request.tres, Behaviours/request.gd): the Astral Envoy calls a drone (Probe, Jammer, Scanner, Interdictor) onto a tile.
# test_limit: how many are out at once follows the difficulty (Game.difficulty, else the scene's), the oldest retired past it.
# test_ai_choice: the AI weighs the four by what the fight needs (Situation.read(), DroneKind.fits, Behaviour.worth()) and calls the one
# that fits, none in a calm fight, and not a second of a kind already out.

const REQUEST := preload("res://Behaviours/request.gd")
var request: Skill = load("res://Skills/request.tres")
var metea: Skill = load("res://Skills/metea.tres")


func envoy() -> Unit:
	var e := v(1)
	e.learned.append(slot(request, 1)); e.sync_bar()
	roomy(e)
	e.max_energy = 99
	return e


func fresh(e: Unit) -> void:
	e.ap[0].amount = 99.0
	e.energy = 99


func channel(u: Unit) -> void:
	u.channel = Unit.Channel.new(metea, u.cell)
	u.channel.turns = 1


func labels(e: Unit) -> Array:
	return REQUEST.out(b, e).map(func(u: Unit) -> String: return u.nick)


func test_limit() -> void:
	var e := envoy()
	stage(lancin, {e: Vector2i(1, 4), v(3): Vector2i(9, 4)})
	var kinds := ["Probe", "Jammer", "Scanner", "Interdictor"]
	ok(b.choices_of(e, request) == kinds, "its picker lists the four: %s" % [b.choices_of(e, request)])
	var rows := [[0.5, 1, 1], [1.0, 1, 1], [1.5, 1, 2], [0.0, 1.5, 2], [0.0, 0.5, 1]]  # Game.difficulty (0: the scene's), the scene's, the limit
	for row in rows:
		for u in REQUEST.out(b, e):
			b.release(u)
		Game.difficulty = row[0]
		b.difficulty = row[1]
		for i in 4:
			fresh(e)
			ok(b.cast_at(e, request, Vector2i(3, 2 + i), true, kinds[i]), "difficulty %s/%s: %s called" % [row[0], row[1], kinds[i]])
		var held := labels(e)
		ok(held.size() == row[2], "difficulty %s/%s: %d out (%s)" % [row[0], row[1], row[2], held])
		ok(held == kinds.slice(4 - row[2]), "the oldest were retired, the newest kept (%s)" % [held])
	Game.difficulty = 0.0
	ok(request.describe(1).contains("Probe") and request.describe(1).contains("Interdictor"), "it says the four: %s" % request.describe(1))
	Exhaustion.on = true  # dear, and wears its user out as four uses: a second in a row costs far more
	fresh(e)
	var first := e.ap_cost(request, e.funding(request))
	ok(b.cast_at(e, request, Vector2i(3, 2), true, "Probe") and e.ap_cost(request, e.funding(request)) >= first * 2.0 and first >= 5.0, "dear (%s AP) and exhausting: the next costs %s" % [first, e.ap_cost(request, e.funding(request))])
	var d0: Unit = REQUEST.out(b, e)[0]
	ok(REQUEST.out(b, e)[0].has_tag(&"drone") and REQUEST.out(b, e)[0].has_tag(&"summon") and REQUEST.out(b, e)[0].raised_by == e, "a drone is a summon of the Envoy's")


# What the Envoy reads with none of its drones out.
func reads_of(e: Unit) -> Dictionary[Unit, Read]:
	for u in REQUEST.out(b, e):
		b.release(u)
	return AI._reads(b, e)


# A fight the Envoy reads, and the drone its AI calls ("" for none).
func calls(e: Unit, reads: Dictionary[Unit, Read]) -> String:
	fresh(e)
	var log: Array[String] = []
	return (labels(e)[0] if AI._summon(b, e, reads, log) else "")


func test_ai_choice() -> void:
	var e := envoy()
	Game.difficulty = 0.0
	b.difficulty = 1.0
	stage(lancin, {e: Vector2i(1, 4), v(3): Vector2i(9, 1), v(4): Vector2i(9, 4)})
	var third: Unit = b.summon(load("res://Scenes/villager.tscn"), nemes, Vector2i(9, 7))
	var cast := b.cast_of(e, request, null, 1, true)
	var bh: Behaviour = request.behaviours[0]
	# the weighing, as a table: signals -> best kind (worths below nothing count as none)
	var table := [
		[{hidden = 0.0, channels = 0.0, unreadable = 0.0, converging = 0.0}, ""],
		[{hidden = 3.0}, "Probe"],
		[{channels = 1.0}, "Jammer"],
		[{unreadable = 3.0}, "Scanner"],
		[{converging = 2.0}, "Interdictor"],
		[{hidden = 1.0, channels = 2.0, converging = 1.0}, "Jammer"],
	]
	for row in table:
		var w := bh.worth(cast, row[0])
		var best := ""
		var most := 0.0
		for k in w:
			if w[k] > most:
				best = k
				most = w[k]
		ok(best == row[1], "%s: %s (%s)" % [row[0], row[1] if row[1] != "" else "none", w])
	# the AI's whole turn through it: a channel, converging melee foes, an unreadable foe, a hider; and a calm fight
	ok(calls(e, reads_of(e)) == "", "foes far off, nothing amiss: none called (the cost isn't worth it)")
	channel(v(3))
	ok(calls(e, reads_of(e)) == "Jammer", "a foe channeling a spell: the Jammer")
	v(3).channel = null
	b.move(v(3), Vector2i(5, 2))
	b.move(v(4), Vector2i(5, 4))
	b.move(third, Vector2i(5, 6))
	ok(calls(e, reads_of(e)) == "Interdictor", "three melee foes within 6 tiles: the Interdictor")
	b.move(v(3), Vector2i(9, 1))
	b.move(v(4), Vector2i(9, 4))
	b.move(third, Vector2i(9, 7))
	var tricky := reads_of(e)
	tricky[v(3)].trick = true
	tricky[v(4)].doubted = true
	ok(calls(e, tricky) == "Scanner", "foes it suspects of trickery: the Scanner")
	var hiding := reads_of(e)
	for t in [v(3), v(4), third]:
		hiding[t].cell = null
		hiding[t].concealed = true
	ok(calls(e, hiding) == "Probe", "foes it can only make out as something concealed: the Probe")
	# one of a kind is enough; at the limit a better fit must beat the one out by a margin to retire it
	var scene: PackedScene = load("res://Scenes/drone_probe.tscn")
	var probe := b.summon(scene, lancin, Vector2i(2, 4))
	probe.raised_by = e
	probe.set_meta(REQUEST.SEQ, 1)
	fresh(e)
	var log: Array[String] = []
	ok(not AI._summon(b, e, hiding, log), "a Probe already out, the hiders still hiding: no second")
	channel(v(3))
	ok(not AI._summon(b, e, AI._reads(b, e), log), "a lone channeler (12) is not worth retiring the Probe for, at the limit: its margin and its cost")
	for t in [v(4), third]:
		channel(t)
	fresh(e)
	ok(AI._summon(b, e, AI._reads(b, e), log) and labels(e) == ["Jammer"], "three channelers are: the Jammer replaces the Probe (%s)" % [labels(e)])
	Game.difficulty = 0.0


# Each drone is a working unit: it takes its turn through the AI without a script error, with its job's skills (a Probe's Observe, a Jammer's
# Jam, a Scanner's Inquisitor, an Interdictor's Obstruct: the existing skills at work, their rules tested where they live).
func test_drones_act() -> void:
	var e := envoy()
	stage(lancin, {e: Vector2i(1, 4), v(3): Vector2i(6, 4)})
	var jobs := {"Probe": "observe", "Jammer": "jam", "Scanner": "inquisitor", "Interdictor": "obstruct"}
	var at := 2
	for k: DroneKind in request.behaviours[0].kinds:
		var u := b.summon(k.scene, lancin, Vector2i(at, 4))
		at += 1
		var has := u.slots.any(func(x: Slot) -> bool: return x.rank > 0 and x.skill.resource_path.ends_with("/%s.tres" % jobs[k.label]))
		u.refresh()
		AI.act(b, u)
		ok(u.nick == k.label and u.is_alive() and has, "%s: a unit with its job's skill (%s), acting" % [k.label, jobs[k.label]])


# F251: the Jammer goes for a channeler first, then a caster (a magical skill read on it), past a plainer foe that stands nearer; the Scanner's reads
# are its side's (Battle.synergized(): a raised unit with Synergy), so the Envoy reads what only it makes out.
func test_jammer_and_scanner() -> void:
	var e := envoy()
	stage(lancin, {e: Vector2i(1, 4), v(3): Vector2i(7, 4), v(4): Vector2i(10, 4), v(2): Vector2i(9, 4)})
	var jam: Unit = b.summon(load("res://Scenes/drone_jammer.tscn"), lancin, Vector2i(6, 4))
	sharp(jam)
	var foes := [v(3), v(4), v(2)]
	for t: Unit in foes:
		t.faction = nemes
	ok(AI._best_target(jam, AI._reads(b, jam)) == v(3), "nothing to jam: the nearest foe")
	for t: Unit in [v(3), v(4)]:  # villagers 3 and 4 carry Hex: bare of it, only v(2) is the caster
		t.learned.clear()
		t.innate.clear()
		t.innate.append(slot(load("res://Skills/strike.tres"), 1))
		t.sync_bar()
	v(2).learned.append(slot(metea, 1))
	v(2).sync_bar()
	ok(AI._best_target(jam, AI._reads(b, jam)) == v(2), "one that holds a magical skill (a caster) draws it from the nearer one (%s)" % [AI._best_target(jam, AI._reads(b, jam)).name])
	channel(v(4))
	ok(AI._best_target(jam, AI._reads(b, jam)) == v(4), "one channeling draws it before the caster")
	var scan: Unit = b.summon(load("res://Scenes/drone_scanner.tscn"), lancin, Vector2i(2, 4))
	scan.raised_by = e
	b.move(jam, Vector2i(3, 4))
	ok(scan.stat(&"synergy") > 0.0 and scan in b.synergized(e) and e in b.synergized(scan) and jam in b.synergized(scan), "the Scanner's reads are the Envoy's and its side's (%s)" % [b.synergized(scan).map(func(u: Unit): return u.name)])
	scan.raised_by = null
	ok(scan not in b.synergized(e) and jam not in b.synergized(scan), "a unit nobody raised shares nothing without a party")
	for t: Unit in foes:
		t.channel = null
