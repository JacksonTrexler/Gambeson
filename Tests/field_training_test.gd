extends Test

# Field Training (Skills/field_training.tres, its coordinates stat; Unit.partner(), heel(), AI._coordinate()): a pet within
# its keeper's rank tiles sets its own temper aside and coordinates - it goes for whom its keeper struck, else follows
# closely, Following Closely (+rank movement and move AP) until it's ordered or walks apart.

var field_training: Skill = load("res://Skills/field_training.tres")


func _pair() -> void:
	stage(lancin, {v(1): Vector2i(3, 3), v(2): Vector2i(5, 3), v(3): Vector2i(8, 6), v(4): Vector2i(6, 1)})
	v(1).learned.append(slot(field_training, 2)); roomy(v(1)); v(1).sync_bar()
	v(2).keeper = v(1); v(1).pet = v(2)
	v(2).bio = Bio.new(); v(2).bio.behaviour = &"timid"; v(2).bio.also = [&"vindictive"] as Array[StringName]


func test_coordinated() -> void:
	_pair()
	ok(v(2).partner() == v(1) and v(2).temper() == &"coordinated" and not v(2).tempered(&"timid") and not v(2).tempered(&"vindictive"),
			"within rank 2 tiles of its keeper: coordinated, its own tempers set aside")
	b.move(v(2), Vector2i(6, 3))
	ok(v(2).partner() == null and v(2).temper() == &"timid" and v(2).tempered(&"vindictive"), "3 tiles off: stranded, its own temper")
	b.move(v(2), Vector2i(5, 3))
	var order := AI.in_groups([v(2), v(4), v(1)] as Array[Unit])
	ok(order.find(v(2)) == order.find(v(1)) + 1 and AI.kin(v(1), v(2)), "it acts right after its keeper, no pause: %s" % [order])
	# Following closely: rank more pace and move AP, lost when ordered.
	var walk := v(2).move_left()
	v(2).heel()
	ok(Unit.FOLLOWING in v(2).timed and v(2).move_left() >= walk + 2.0 and is_equal_approx(dex_tiles(v(2)), 3.0 * 1.4), "Following Closely: rank 2 dex AP and a pace of 7 (x1.4), so at least 2 more tiles (%s -> %s)" % [walk, v(2).move_left()])
	Command.new(b, v(1)).order(v(2))
	ok(Unit.FOLLOWING not in v(2).timed and is_equal_approx(v(2).move_left(), walk), "ordered: lost, movement and AP")
	v(2).refresh(); v(2).heel()
	b.travel(v(2), Vector2i(7, 3))
	ok(Unit.FOLLOWING not in v(2).timed, "walked 4 tiles off its keeper: lost")
	# Its turn: no one struck, it follows closely; its keeper struck v(4), it goes for v(4) over the nearer v(3).
	v(2).refresh()
	b.move(v(2), Vector2i(5, 3))
	b.move(v(3), Vector2i(10, 8))
	AI.act(b, v(2))
	ok(Command.tiles(v(2).cell, v(1).cell) <= 1 and Unit.FOLLOWING in v(2).timed, "its turn, no one struck: beside its keeper, following closely")
	v(2).refresh()
	b.move(v(2), Vector2i(3, 5)); b.move(v(3), Vector2i(4, 6)); b.move(v(4), Vector2i(5, 1))
	v(4).last_hit_by = v(1)
	var log := AI.act(b, v(2))
	ok(Command.tiles(v(2).cell, v(4).cell) <= 1, "its keeper struck v(4): it goes for it, past the nearer v(3): %s" % [log])
	ok(field_training.describe(2).contains("coordinate"), field_training.describe(2))  # data: the coordinates stat says it (Effect)


# The Druid's seam: Sylvan offers Pet (after First Aid) and Field Training behind it, so a Druid's own pet coordinates.
func test_druid_pet() -> void:
	var sylvan: SkillRoot = load("res://Trees/sylvan.tres")
	var pet: Skill = load("res://Skills/pet.tres")
	ok(sylvan.depth(pet) == 3 and sylvan.depth(field_training) == 4, "Sylvan: Pet, then Field Training after it")
	stage(lancin, {v(1): Vector2i(3, 3), v(2): Vector2i(8, 6)})
	v(1).learned.append(slot(pet, 1)); v(1).learned.append(slot(field_training, 2)); roomy(v(1)); v(1).sync_bar()
	v(1).ground = [&"grass"] as Array[StringName]
	ok(b.cast(v(1), pet, v(1)) and v(1).pet != null and v(1).pet.keeper == v(1), "a Druid's Pet comes, kept by it")
	var p := v(1).pet
	ok(p.partner() == v(1) and p.temper() == &"coordinated", "Field Training on it: coordinated within rank tiles")
