extends Test

# The Sting rules: Venomous Sting (Behaviours/on_hit.gd) poisons a foe a `sting`-tagged use lands on, once per use,
# for rank turns, and not for a use without the tag; a Blowgun (Items/blowgun.tres) adds its rank to the range of skills
# carrying `sting`, read by tag (a Strike's range is untouched).

var sting: Skill = load("res://Skills/sting.tres")
var venomous: Skill = load("res://Skills/venomous_sting.tres")
var blowgun: Item = load("res://Items/blowgun.tres")


func test_venomous_sting_poisons_by_tag() -> void:
	v(1).learned.append(slot(sting, 2))
	v(1).learned.append(slot(venomous, 2))
	v(1).sync_bar()
	roomy(v(1))
	stage(lancin, {v(1): Vector2i(4, 3), v(3): Vector2i(5, 3), v(2): Vector2i(1, 5), v(4): Vector2i(4, 4)})
	v(1).refresh()
	ok(venomous.describe(2) != "" and "sting" in venomous.describe(2), "it says what it does: %s" % venomous.describe(2))
	sharp(v(1))
	for i in 8:  # a hit lands within a few tries
		v(3).hp = v(3).max_hp
		b.cast(v(1), sting, v(3))
		v(1).refresh()
		if v(3).stat(&"poison") > 0.0:
			break
	ok(v(3).stat(&"poison") > 0.0, "a landed Sting poisons")
	ok(v(3).stat(&"information") < 0.0, "and numbs")
	var strike: Skill = load("res://Skills/strike.tres")
	v(1).learned.append(slot(strike, 1))
	for i in 8:
		b.cast(v(1), strike, v(4))
		v(1).refresh()
	ok(v(4).stat(&"poison") == 0.0, "a Strike (no sting tag) does not poison")


func test_blowgun_range_by_tag() -> void:
	v(1).learned.append(slot(sting, 1))
	v(1).learned.append(slot(load("res://Skills/strike.tres"), 1))
	stage(lancin, {v(1): Vector2i(4, 3), v(3): Vector2i(5, 3), v(2): Vector2i(1, 5), v(4): Vector2i(4, 4)})
	var strike: Skill = load("res://Skills/strike.tres")
	var base := sting.span(v(1))
	var base_strike := strike.span(v(1))
	v(1).equip(blowgun)
	ok(sting.span(v(1)) == base + blowgun.rank, "a Blowgun adds its rank (%d) to a Sting's range: %d -> %d" % [blowgun.rank, base, sting.span(v(1))])
	ok(strike.span(v(1)) == base_strike, "a Strike's range is untouched")


# The rider is data (Behaviours/on_hit.gd): the same passive set to `strike` and another status puts that on a foe a Strike lands on.
func test_on_hit_data() -> void:
	var p: Skill = venomous.duplicate()
	var h: Behaviour = venomous.behaviours[0].duplicate()
	h.needs = &"strike"
	h.status = effect("information", -1)
	h.says = ""
	p.behaviours = [h] as Array[Behaviour]
	var strike: Skill = load("res://Skills/strike.tres")
	v(1).learned.append(slot(strike, 1))
	v(1).learned.append(slot(p, 2))
	v(1).sync_bar()
	roomy(v(1))
	stage(lancin, {v(1): Vector2i(4, 3), v(3): Vector2i(5, 3), v(2): Vector2i(1, 5)})
	v(1).refresh()
	sharp(v(1))
	for i in 8:
		b.cast(v(1), strike, v(3))
		v(1).refresh()
		if v(3).stat(&"information") < 0.0:
			break
	ok(v(3).stat(&"information") < 0.0 and v(3).stat(&"poison") == 0.0, "a landed Strike puts its status, not venom")
	ok("{x:strike} skill that lands also puts" in h.describe(2), h.describe(2))
