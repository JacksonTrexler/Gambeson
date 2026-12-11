extends Test

# Doom (Skills/doom.tres, Behaviours/doom.gd; docs/plans/w44-doom.md): its caster and every unit near it, friend and foe, take rank - distance
# unease unless a very difficult wis save (blurry: a share) holds it off.

var doom: Skill = load("res://Skills/doom.tres")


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
