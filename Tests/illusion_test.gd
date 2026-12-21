extends Test

# Illusions (Behaviours/illusion.gd, Battle.hollow() / lure_cost() / _contact(), the three Illusion spells): one summon whose
# read goes by the viewer. Fooled (its trickery against recon), a foe pays to pass it and the lure round it, won't harm it, and a
# last look at it can fail. Seen through, it has no substance: passed through free, no hurt either way. It fades with its spell.

func raise(skill: Skill, rank: int, at: Vector2i) -> Unit:
	var caster := v(1)
	caster.learned.append(slot(skill, rank)); caster.sync_bar()
	roomy(caster)
	stage(lancin, {caster: Vector2i(4, 3), v(3): Vector2i(10, 3), v(4): Vector2i(10, 4)})
	ok(b.cast_at(caster, skill, at), "%s cast on %s" % [skill.name, at])
	var made := b.members(lancin).filter(func(u: Unit): return u.illusion != null)
	ok(made.size() == 1 and &"illusion" in made[0].tags and &"summon" in made[0].tags, "one illusion, tagged Illusion and Summon")
	return made[0]


# Blinthe's Beautiful Boy II: those it fools pay to walk through it and within one tile of it, refuse to hit it, and
# can't be hurt... while one that sees through it walks through free, and nothing passes between them.
func test_walk_through() -> void:
	var boy := raise(sk("blinthes_beautiful_boy"), 2, Vector2i(7, 3))
	var fooled := v(3)
	fooled.wisdom = 10  # (recon rank 0: the image's Trickery rank 2.5 fools it by the margin; a wis-12 eye would see through a rank II image)
	var seeing := sharp(v(4))
	ok(b.read(fooled, boy).deceived and b.read(fooled, boy).faction == nemes, "fooled, it reads as its own side's ally")
	ok(not b.hollow(fooled, boy) and b.hollow(seeing, boy) and b.hollow(v(2), boy), "seen through by recon, and by the caster's side")
	var lure := IllusionTuning.current().lure_cost
	ok(b.pass_cost(fooled, boy) > 0.0 and b.pass_cost(seeing, boy) == 0.0, "a body to pass for the fooled, none for one who sees through it")
	ok(b.lure_cost(fooled, Vector2i(8, 3)) == lure and b.lure_cost(fooled, Vector2i(9, 3)) == 0.0, "its lure: rank 2 reaches 1 tile, at the tuning's cost")
	ok(b.lure_cost(seeing, Vector2i(8, 3)) == 0.0, "none for the one who sees through it")
	var step := func(u: Unit) -> float:  # entering its tile from the next one, as walk() prices it
		return b.stride(u, Vector2i(8, 3), Vector2i(7, 3), b.terrain(Vector2i(8, 3)), b.terrain(Vector2i(7, 3)), {}, boy)
	var plain: float = step.call(seeing)
	ok(is_equal_approx(plain, b._cost(seeing, b.terrain(Vector2i(8, 3)), b.terrain(Vector2i(7, 3)))) and step.call(fooled) >= plain + lure + b.pass_cost(fooled, boy),
			"stepping onto it: plain ground for the one, the body and the lure on top for the other (%s vs %s)" % [plain, step.call(fooled)])
	seeing.movement = 30
	seeing.refresh()
	ok(b.walk(seeing, Vector2i(5, 3)).path.has(Vector2i(7, 3)), "walks right through where it stands")
	fooled.wisdom = 1  # as its turn starts a fooled unit looks harder at what fools it (doubt()): this one fails
	boy.charisma = 60
	boy.refresh()
	seeing.afflict(effect("recon", 30, [&"evaluate"] as Array[StringName]), 9)  # (its cha 60 is in its Trickery rank: the one who saw through it still does)
	b.end_turn()
	fooled.learned.append(slot(sk("strike"))); fooled.sync_bar()
	b.move(fooled, Vector2i(8, 3))
	fooled.ap[0].amount = 99.0
	var hp := boy.hp
	ok(not b.cast(fooled, sk("strike"), boy) and boy.hp == hp, "the fooled won't raise a hand against it")
	ok(boy.hit(9, [] as Array[StringName], seeing) == 0 and boy.hit(9, [] as Array[StringName], fooled) > 0 and boy.hp < hp, "a blow from one who sees through it does nothing; the fooled's would")
	hp = seeing.hp
	ok(seeing.hit(9, [] as Array[StringName], boy) == 0 and seeing.hp == hp, "and it can't hurt that one")


# The lures a search prices with are found once for it (Battle._lure_open()), and not kept past it: one that moves or dies after is seen next time.
func test_lure_found_per_search() -> void:
	var fooled := v(3)
	fooled.wisdom = 10
	ok(b.lure_cost(fooled, Vector2i(8, 3)) == 0.0, "no lure yet")
	var boy := raise(sk("blinthes_beautiful_boy"), 2, Vector2i(7, 3))
	var lure := IllusionTuning.current().lure_cost
	b._lure_open()
	ok(b.lure_cost(fooled, Vector2i(8, 3)) == lure, "inside a search: its lure is found")
	b.walk(fooled, Vector2i(5, 3))  # (a search of its own, nested)
	ok(b._lures != null, "the nested search left the outer one's list in place")
	b._lure_close()
	ok(b._lures == null, "the list goes with the search")
	b.move(boy, Vector2i(7, 5))
	ok(b.lure_cost(fooled, Vector2i(8, 3)) == 0.0 and b.lure_cost(fooled, Vector2i(8, 5)) == lure, "after it: the lure moved, and is read where it is")
	boy.hp = 0
	ok(b.lure_cost(fooled, Vector2i(8, 5)) == 0.0, "and one that dies lures no more")


# Gamut's Gorgeous Girl: a fooled foe that reaches it makes a last look at it; failing, it is stunned, passing it grows
# suspicious. And it fades once its spell has run out, with no fall to pay out.
func test_final_look() -> void:
	var girl := raise(sk("gamuts_gorgeous_girl"), 1, Vector2i(7, 3))
	girl.charisma = 60
	girl.refresh()
	b.end_turn()
	var lost := v(3)
	lost.wisdom = 1
	b.travel(lost, Vector2i(8, 3))
	ok(lost.timed.keys().any(func(e: Effect): return e.stat == "helpless"), "fooled, it reaches her and fails its last look: stunned")
	var wise := v(4)
	wise_checks(wise, 60)  # (its last look at wis 60, its read of her as it was: fooled)
	wise.charisma = 1
	girl.charisma = 1
	girl.refresh()
	wise.afflict(effect("recon", -3, [&"evaluate"] as Array[StringName]), 9)  # (her Trickery rank, worn to 0 at cha 1, still fools its rank -2)
	b.travel(wise, Vector2i(8, 4))
	ok(not wise.timed.keys().any(func(e: Effect): return e.stat == "helpless") and wise.suspects(girl) == 1, "passing it, it isn't stunned, and grows suspicious of her")
	var spoils := b.spoils.size()
	for i in 12:
		if is_instance_valid(girl) and b.unit_at(Vector2i(7, 3)) == girl:
			b.end_turn()
	ok(b.unit_at(Vector2i(7, 3)) != girl and b.spoils.size() == spoils, "gone when its spell runs out, nothing dropped")


# Projection: an image of the caster set rank tiles off that walks where the caster does. Where the caster couldn't follow (void) it is dissonant
# (Illusion.dissonance()), and Perception.trickery() takes the tuning's ease off: a viewer sees through it more easily. The pair sense as one:
# once a viewer suspects either, both names end in a "?"; its own side sees the image as Illusory.
func test_dissonance() -> void:
	var caster := v(1)
	var spell := sk("projection")
	var image := raise(spell, 2, Vector2i(5, 3))
	ok(image.cell == Vector2i(6, 3) and ProjectionSpell.of(b, caster) == image and ProjectionSpell.of(b, image) == image, "rank 2 sets the image 2 tiles off toward the aim")
	var viewer := v(3)
	var plain := Perception.trickery(image, Read.new(), viewer, b)
	ok(plain > 0.0 and image.illusion.dissonance(b, image) == 0, "on ground its kind could stand on there is no dissonance")
	b.paint(Vector2i(7, 3), load("res://Terrain/void_pit.tres"))
	b.travel(caster, Vector2i(5, 3))
	ok(image.cell == Vector2i(7, 3), "the caster walked 1 east and the image did too")
	var eased := Perception.trickery(image, Read.new(), viewer, b)
	ok(image.illusion.dissonance(b, image) == 1 and is_equal_approx(eased, maxf(plain - IllusionTuning.current().dissonance_ease, 0.0)) and eased < plain,
			"over void it does what its caster couldn't, and fools less (%s to %s)" % [plain, eased])
	ok(b.read(v(2), image).name.begins_with(IllusionTuning.current().adjective + " ") and not b.read(viewer, caster).name.ends_with(IllusionTuning.current().mark), "its own side reads Illusory; a viewer that suspects nothing has no mark")
	viewer.suspicion[image] = 1
	ok(b.read(viewer, caster).name.ends_with(IllusionTuning.current().mark), "suspecting the image, a viewer marks the caster too")
