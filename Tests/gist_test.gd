extends Test

# Gist: a skill's one line computed from its data, and Perception.details(), the one gate on the numbers under it
# (docs/plans/w70-gist.md).


# One row per shape: the skill, a rank, and what its gist reads (plain) - verb, range, target, phrase.
func test_gist_shapes() -> void:
	var rows := [
		["strike", 1, "Strikes an adjacent enemy, dealing minor damage."],  # a strike
		["brainfog", 1, "Curses a nearby enemy, disabling skills."],  # a curse that disables, a hybrid range (rank + int mod)
		["heal", 1, "Heals a nearby ally, somewhat restoring health."],  # a heal
		["rally", 1, "Bolsters a nearby ally, somewhat improving luck."],  # a buff, its qualitative word...
		["rally", 3, "Bolsters a nearby ally, greatly improving luck."],  # ...growing with rank
		["skeleton", 1, "Summons nearby companions, more with each rank."],  # a summon (a behaviour's parts)
		["fireball", 1, "Blasts a distant area, dealing solid fire damage."],  # an area
		["tactician", 1, "Somewhat increases orders given."],  # an always-on passive: what happens (F285)
		["chaser", 1, "When it lands a critical, it strikes again."],  # a passive on a trigger (Gist.Parts.when)
		["coordinate", 1, "Bolsters itself, linking its teammates and pooling sight."],  # a behaviour's lead phrase before its effects' (Gist.Parts.lead())
	]
	for r: Array in rows:
		var s: Skill = load("res://Skills/%s.tres" % r[0])
		var said := Glossary.plain(Gist.of(s, r[1]))
		ok(said == r[2], "%s %d: %s" % [r[0], r[1], said])
	ok(Gist.reach(load("res://Skills/brainfog.tres")) == "{g:cha|nearby}", "rank and a mod both grow its range: a gradient (%s)" % Gist.reach(load("res://Skills/brainfog.tres")))
	var venom: Effect = load("res://Effects/venom.tres")
	ok(Gist.effect(venom) == "taking damage over time", "a status reads its phrase, whatever its numbers (%s)" % Gist.effect(venom))
	var digit := RegEx.create_from_string("\\d")
	ok(not digit.search(Glossary.plain(load("res://Skills/hex.tres").tip(1, null, _dim()))), "without the minutiae, no digits")


# The gate, as a truth table: [viewer int, viewer wis, ally cha, trained] -> [its own, an ally's, a foe's].
func test_details_truth_table() -> void:
	var me := v(1)
	var ally := v(2)
	var foe := v(3)
	me.faction = lancin
	ally.faction = lancin
	foe.faction = nemes
	var hi := float(Difficulty.ability_at(Perception.DETAIL))
	var lo := hi - 4.0
	var rows := [
		[hi, hi, hi, false, [true, true, true]],
		[lo, hi, hi, false, [false, false, false]],  # no int: nothing, even told
		[hi, lo, hi, false, [true, true, false]],  # no wis: a foe's numbers are lost on it
		[hi, hi, lo, false, [true, false, true]],  # the ally can't put its own into words
		[hi, lo, lo, false, [true, false, false]],
		[lo, hi, hi, true, [true, true, true]],  # training stands in for its int...
		[hi, lo, lo, true, [true, true, true]],  # ...or for the one stat it is short of
		[lo, lo, hi, true, [true, true, false]],  # ...but not for two
	]
	for r: Array in rows:
		me.intelligence = int(r[0])
		me.wisdom = int(r[1])
		ally.charisma = int(r[2])
		var saved := me.tags.duplicate()
		if r[3]:
			me.tags.append(&"trained")
		var got := [Perception.details(me), Perception.details(me, ally), Perception.details(me, foe)]
		me.tags = saved
		ok(got == r[4], "int %d wis %d ally cha %d trained %s: %s, want %s" % [r[0], r[1], r[2], r[3], got, r[4]])
	ok(Perception.details(null, foe), "nobody looking (a menu, a test): all of it")


func _dim() -> Unit:
	var u := v(1)
	u.intelligence = 3
	return u
