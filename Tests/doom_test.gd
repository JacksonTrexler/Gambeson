extends Test

# Doom (Skills/doom.tres, Behaviours/doom.gd; docs/plans/w44-doom.md): its caster and every unit near it, friend and foe, take rank - distance
# unease unless a very difficult wis save (blurry: a share) holds it off.

var doom: Skill = load("res://Skills/doom.tres")
var dread: Skill = load("res://Skills/dread.tres")


func _stage() -> void:
	var u := v(1)
	u.learned.clear()
	u.learned.append(slot(doom, 4))
	u.sync_bar()
	u.energy = 99
	stage(lancin, {u: Vector2i(4, 3), v(2): Vector2i(5, 3), v(3): Vector2i(7, 3), v(4): Vector2i(10, 3)})
	for o: Unit in [v(1), v(2), v(3), v(4)]:
		o.unease = 0.0
		o.refresh()
		o.afflict(effect("wisdom", -30), 9)  # a clear fail by anyone: the save is no chance here


# Unease falls off a point a tile from the caster (rank 4: 4 on it, 3 beside it, 1 three tiles out, none six out), and friend and foe alike take it.
func test_doom_falls_off_with_distance() -> void:
	_stage()
	ok(b.cast(v(1), doom, v(1)), "it casts")
	ok(v(1).unease == 4.0 and v(2).unease == 3.0 and v(3).unease == 1.0 and v(4).unease == 0.0,
			"rank - distance: caster %s, ally 1 tile %s, foe 3 tiles %s, 6 tiles %s" % [v(1).unease, v(2).unease, v(3).unease, v(4).unease])
	ok(&"evil" in doom.tags and &"friendly_fire" in doom.tags and &"dangerous" in doom.tags, "an evil spell, friendly fire, dangerous")
	var warlock: Role = load("res://Roles/warlock.tres")
	ok(&"evil" in warlock.tags and warlock.options.has(doom), "the dark caster class is evil, and offered it")
	ok((load("res://Trees/shadow.tres") as SkillRoot).branch(doom) != null and (load("res://Trees/mortis_arcalis.tres") as SkillRoot).branch(doom) != null, "on the dark casters' trees")


# A mind that clearly passes the very difficult wis save keeps it all off (the caster saves like the rest); a poor one takes it all.
func test_doom_wisdom_save() -> void:
	_stage()
	v(2).afflict(effect("wisdom", 80), 9)  # an unshakable mind
	v(1).afflict(effect("wisdom", 80), 9)
	ok(b.cast(v(1), doom, v(1)), "it casts")
	ok(v(2).unease == 0.0 and v(1).unease == 0.0 and v(3).unease == 1.0, "a clear pass keeps it off (its caster's save too); the rest still take it (%s, %s, %s)" % [v(1).unease, v(2).unease, v(3).unease])


# F248: the AI casts Doom when the unease it puts on foes beats what it costs its side and itself: many foes near and no allies, or a caster Resolute
# (its Resolve conversions left) or sure of its save; not among allies, nor with no foe to see.
func test_ai_casts_doom() -> void:
	var u := v(1)
	u.learned.clear()
	u.learned.append(slot(doom, 5))
	u.sync_bar()
	u.energy = 99
	stage(lancin, {u: Vector2i(4, 3), v(2): Vector2i(5, 3), v(3): Vector2i(6, 3), v(4): Vector2i(4, 5)})
	for o: Unit in [v(1), v(2), v(3), v(4)]:
		o.unease = 0.0
		o.refresh()
		sharp(o)
		o.afflict(effect("wisdom", -30), 9)  # a clear fail by anyone: the save is no chance here
	v(2).faction = lancin  # one ally beside it, three foes
	v(3).faction = nemes
	v(4).faction = nemes
	var r := AI._reads(b, u)
	var log: Array[String] = []
	u.ap[0].amount = 99.0
	ok(not AI._radiate(b, u, r, log), "an ally beside it and its own unease cost as much as the foes' gain: no Doom")
	v(2).faction = nemes  # now all foes, and the caster is Resolute: its own unease is a stack of Resolve
	u.afflict(effect("resolute", 1), 9)
	r = AI._reads(b, u)
	u.ap[0].amount = 99.0
	ok(AI._radiate(b, u, r, log), "three foes near and a Resolute caster: it casts Doom (%s)" % [log])
	ok(v(3).unease > 0.0 or v(2).unease > 0.0, "and it landed on the foes")


# w55: on a calm turn (no foe in sight) AiTuning.calm_reach lets a radiating skill (Doom) still be planned for a foe its side last made out near, and not
# with none known; a self-only readying (Dread, its Torment pricing unease a gain) needs no foe at all. 0 puts it back to a foe in sight.
func test_calm_radiate() -> void:
	var tune := AiTuning.current()
	var was := tune.calm_reach
	var u := v(1)
	u.learned.clear()
	u.learned.append(slot(doom, 5))
	u.sync_bar()
	u.energy = 99
	stage(lancin, {u: Vector2i(4, 3), v(2): Vector2i(5, 3), v(3): Vector2i(6, 3), v(4): Vector2i(4, 5)})
	for o: Unit in [v(2), v(3), v(4)]:
		o.faction = nemes
	for o: Unit in [v(1), v(2), v(3), v(4)]:
		o.unease = 0.0
		o.refresh()
		sharp(o)
		o.afflict(effect("wisdom", -30), 9)
	u.afflict(effect("resolute", 1), 9)
	var calm := AI.reads_from({})  # nobody in sight
	var log: Array[String] = []
	u.ap[0].amount = 99.0
	tune.calm_reach = 4
	b.sightings.clear()
	ok(not AI._radiate(b, u, calm, log), "calm, no foe known: no Doom")
	b.sighted(u.faction, v(3), v(3).cell)
	tune.calm_reach = 0
	ok(not AI._radiate(b, u, calm, log), "reach 0: a foe it last made out is not enough")
	tune.calm_reach = 4
	ok(AI._radiate(b, u, calm, log) and (v(2).unease > 0.0 or v(3).unease > 0.0), "a foe its side last made out within 4 tiles: Doom, calm as it is (%s)" % [log])
	var w := v(4)  # a Torment holder with Dread alone readies with no foe known at all (the Resolute caster above would price unease at 0)
	w.faction = lancin  # (it is lancin's turn)
	w.timed.clear()
	w.learned.clear()
	w.learned.append(slot(dread, 2))
	w.learned.append(slot(load("res://Skills/torment.tres"), 1))
	w.sync_bar()
	w.refresh()
	sharp(w)
	w.unease = 0.0
	w.wisdom = 14
	w.constitution = 10
	w.energy = 99
	b.sightings.clear()
	w.ap[0].amount = 99.0
	ok(AI._radiate(b, w, calm, log) and w.unease > 0.0, "a Torment holder readies with Dread: no foe known at all (%s)" % [log])
	tune.calm_reach = 0
	w.unease = 0.0
	w.ap[0].amount = 99.0
	ok(not AI._radiate(b, w, calm, log) and w.unease == 0.0, "reach 0: it does not")
	tune.calm_reach = was
