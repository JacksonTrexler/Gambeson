extends Test

# Pet (Skills/pet.tres, Behaviours/pet.gd): the beast its ground suits, by the tile alone, comes to its
# side at rank level, kept by it (Unit.keeper); recast dismisses it, state kept; recast again brings it
# back anywhere. A kept pet takes orders only from its keeper: another leader orders it through the
# keeper, an order to each (Command.via()).

var pet: Skill = load("res://Skills/pet.tres")


func test_pet() -> void:
	stage(lancin, {v(1): Vector2i(3, 3), v(2): Vector2i(1, 5)})
	v(1).learned.append(slot(pet, 2)); roomy(v(1)); v(1).sync_bar()
	v(1).ground = [&"lava"] as Array[StringName]
	ok(not b.cast(v(1), pet, v(1)) and v(1).pet == null, "no beast thrives on lava: nothing comes")
	v(1).ground = [&"grass"] as Array[StringName]
	ok(b.cast(v(1), pet, v(1)), "on grass it casts")
	var p := v(1).pet
	ok(p != null and p.name.begins_with("Rabbit") and p.level == 2 and p.keeper == v(1) and p.faction == v(1).faction and b.units.values().has(p),
			"a rank II Rabbit of its side on the map, kept by it")
	ok(Command.tiles(p.cell, v(1).cell) == 1 and p.ap_left() <= 0.001, "beside it, its AP spent on arriving")
	p.hp -= 2
	var hp := p.hp
	v(1).refresh()
	ok(b.cast(v(1), pet, v(1)) and not b.units.values().has(p) and not p.is_inside_tree() and v(1).pet == p, "recast: dismissed, off the map, still its")
	v(1).ground = [&"lava"] as Array[StringName]
	v(1).refresh()
	ok(b.cast(v(1), pet, v(1)) and v(1).pet == p and b.units.values().has(p) and p.hp == hp, "recast on lava: the same rabbit back, its HP as it left")
	# Orders: v(2), not its keeper, leads.
	b.end_turn(); b.end_turn()
	b.move(p, Vector2i(1, 4))  # beside v(2), its keeper 2+ tiles off
	v(2).charisma = 12  # +1: reach 1
	var c := Command.new(b, v(2))
	ok(c.via(p) == v(1) and not c.can_order(v(1)) and not c.can_order(p), "a leader that can't reach its keeper can't order it, beside it or not")
	b.move(v(1), Vector2i(2, 5))
	ok(c.can_order(v(1)) and c.can_order(p), "with its keeper in reach (and it in the keeper's): an order through the keeper")
	c.order(p)
	ok(c.ordered.get(v(1), 0) == 1 and c.ordered.get(p, 0) == 1, "it costs the keeper an order too")
	var own := Command.new(b, v(1))
	ok(own.via(p) == null and own.can_order(p) and own.cha_for(p) == v(1).mod(&"wisdom"), "its keeper orders it itself, by its wisdom")
	ok(pet.describe(2).contains("only from it"), pet.describe(2))


# A Dog is a Pet option: tall grass calls one (before the Beastshape forms: plain grass still a Rabbit),
# a plain Dog unit kept by its caster; the Meadows scene has one.
func test_dog_pet() -> void:
	stage(lancin, {v(1): Vector2i(3, 3), v(2): Vector2i(1, 5)})
	v(1).learned.append(slot(pet, 1)); roomy(v(1)); v(1).sync_bar()
	v(1).ground = [&"grass", &"shrubbery", &"tall"] as Array[StringName]
	ok(b.cast(v(1), pet, v(1)), "tall grass casts")
	var d := v(1).pet
	ok(d != null and d.name.begins_with("Dog") and d.has_tag(&"beast") and d.keeper == v(1) and b.units.values().has(d), "a Dog, kept by it, on the map")
	var m: Node = load("res://Scenes/meadows.tscn").instantiate()
	var found := false
	for u in m.get_node("Battle/Units").get_children():
		found = found or u.name == "Dog"
	m.free()
	ok(found, "the Meadows scene has a Dog")
