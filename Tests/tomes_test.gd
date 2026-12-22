extends Test

# Skill Tomes (F189): one template (Items/skill_tome.tres) with a skill and a slot as parameters (Item.tome()); a weapon's
# skill is the leftmost beside the bar, a trinket's the rightmost (Unit.traits(), tome_place()), and the disable order
# (Unit.disable_order()): pillars, then what the build imposes (always-on passives), then the elective right to left, a
# trinket tome's skill first of them and a weapon tome's last. A Demonologist drops them, and is an aficionado of demons.

var template: Item = load("res://Items/skill_tome.tres")
var summon_demon: Skill = load("res://Skills/summon_demon.tres")
var meadow_dog: PackedScene = load("res://Scenes/meadows_dog.tscn")
var patron: PackedScene = load("res://Scenes/demonologist.tscn")


func bare(u: Unit) -> Unit:
	u._role_slots.clear(); u.sync_bar()
	u.innate.clear(); u.sync_bar()
	u.learned.clear(); u.sync_bar()
	u.trinket = null
	u.weapon = null
	u.armor = null
	u.hotbar.clear()
	u._fill_bar()
	return u


func test_tome() -> void:
	stage(lancin, {v(1): Vector2i(1, 2)})
	var u := bare(v(1))
	var kick: Skill = load("res://Skills/kick.tres")
	var wt := Item.tome(template, summon_demon, "weapon")
	var tt := Item.tome(template, kick, "trinket")
	ok(wt.slot == "weapon" and wt.skills.size() == 1 and wt.skills[0] == summon_demon and &"tome" in wt.tags and template.skills.is_empty() and wt.icon() != null, "one template, a copy per skill and slot; the template stays empty")
	u.equip(wt); u.equip(tt)
	ok(u.rank(summon_demon) == 1 and u.rank(kick) == 1 and u.slot_cost(kick) == 0 and u.own_rank(kick) == 0, "worn: the skills with no slot and no learning, at the tome's rank")
	var order := u.traits()
	ok(order.find(summon_demon) < order.find(kick) and order.front() == summon_demon and order.back() == kick, "the weapon tome's skill leftmost beside the bar, the trinket's rightmost")
	var loot: Loot = load("res://Loot/demonologist.tres")
	var got := {}
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var drops := 0
	for i in 400:
		var it := loot.roll(rng)
		if it:
			drops += 1
			if not it.skills.is_empty():  # (the Leashbell is the one drop that isn't a tome)
				got[it.skills[0]] = true
	ok(drops > 0 and drops < 80 and got.size() == 2 and got.has(summon_demon), "a Demonologist very rarely drops a tome, of a demon-summoning skill, or a Leashbell (%d in 400)" % drops)
	var d: Unit = patron.instantiate()
	b.add_child(d)
	var dog: Unit = meadow_dog.instantiate()
	b.add_child(dog)
	ok(d.familiar_with(dog) and not d.familiar_with(u) and d.stat(&"recon", Perception.sizing(dog)) > d.stat(&"recon", Perception.sizing(u)), "an aficionado of demons knows what a demon has: more recon on one, and no more on anything else")
	dog.free()
	d.free()
	stage(lancin, {v(1): Vector2i(1, 2)})
	stage(nemes, {v(2): Vector2i(9, 2)})
	var far := v(1)
	far.intelligence = 1; far.wisdom = 1; far.charisma = 1
	v(2).faction = nemes
	v(2).tags.append(&"demon")
	var plain := Perception.unit(b, far, v(2))
	far.innate.append(slot(load("res://Skills/aficionado_demon.tres"), 1)); far.sync_bar()
	var known := Perception.unit(b, far, v(2))
	ok(plain.skills.is_empty() and known.skills.size() == v(2).kit.size() and not known.stats.is_empty() and v(2).kit.size() > 0, "and it reads a demon's skills and stats at a glance, which the same eyes without it do not")


func test_disable_order() -> void:
	stage(lancin, {v(1): Vector2i(1, 2)})
	var u := bare(v(1))
	var pillar := Skill.new()
	pillar.name = "Pillar"
	pillar.passive = true
	pillar.tags = [&"pillar"]
	pillar.effects = [effect("initiative", 1.0)]
	u.learned.append_array([slot(strike), slot(hex), slot(favour), slot(pillar)]); u.sync_bar()
	var kick: Skill = load("res://Skills/kick.tres")
	u.equip(Item.tome(template, summon_demon, "weapon")); u.equip(Item.tome(template, kick, "trinket"))
	var order := u.disable_order()
	ok(order[0] == [pillar], "pillar skills first, as one")
	ok(order[1] == [favour], "then what the build imposes (an always-on passive), whichever slot it sits in")
	ok(order[2] == [kick] and order[-1] == [summon_demon] and order.size() >= 6, "then the elective, right to left: a trinket tome's skill first, a weapon tome's last")
	u.disable(kick, 2)
	ok(kick in u.disabled and kick not in u.actives and u.disable_order().all(func(g: Array): return kick not in g), "a tome's skill can be disabled like any, and is not reached twice")


# Summon Demon draws from the Demons pool (Formations/summoned_demons.tres), not one fixed beast: rank 1 reaches the first two (dogs), rank 2 all three
# (a Bellows among them), each a demon (aficionado reads it) on the caster's side; Open Meadow Portal's gate carries the same summon.
func test_demon_pool() -> void:
	var caster := v(1)
	caster.learned.append(slot(summon_demon, 2)); caster.sync_bar()
	roomy(caster)
	stage(lancin, {caster: Vector2i(4, 3), v(3): Vector2i(12, 8)})
	var seen := {}
	for i in 14:
		caster.refresh(); caster.energy = caster.max_energy
		ok(b.cast_at(caster, summon_demon, Vector2i(6, 3 + i % 4)), "cast %d" % i)
	for u: Unit in b.members(lancin):
		if u.raised_by == caster:
			seen[u.scene_file_path] = true
			ok(u.has_tag(&"demon"), "%s is a demon of the caster's raising" % u.name)
	ok(seen.size() >= 2, "rank 2 draws more than one kind of demon: %s" % [seen.keys()])
	ok(summon_demon.describe(2).contains("Demons"), "it says where they come from: %s" % summon_demon.describe(2))
	var gate: Unit = load("res://Scenes/meadow_portal.tscn").instantiate()
	b.add_child(gate)
	ok(gate.learned.any(func(x: Slot) -> bool: return x.skill == summon_demon) and gate.has_tag(&"demon"), "the gate it opens carries the same summon")
	gate.free()
