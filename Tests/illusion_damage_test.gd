extends Test

# Illusion Damage (Unit.illusory, Behaviours/mentalist.gd, the `illusory` tag, Perception.illusory_known() / hp_unsure()): a Mentalist's illusion
# hurts the foe it fools as real HP that is only in the mind. It lasts rank rounds, reads as health still there to those who can't tell,
# as a pale recoverable segment to those who can, and an aware unit rests some of it back. One generic "unsure HP" state is set by more
# than one source (numbness, a brave face, a heal that fell short).

func sturdy(u: Unit) -> Unit:
	u.max_hp = 60
	u.hp = 60
	return u


func mentalist(rank: int) -> Unit:
	var m := v(1)
	m.learned.append(slot(sk("mentalist"), rank)); m.learned.append(slot(sk("gamuts_gorgeous_girl"), 1)); m.sync_bar()
	roomy(m)
	stage(lancin, {m: Vector2i(4, 3), v(3): Vector2i(10, 3), v(4): Vector2i(10, 4)})
	m.refresh()
	ok(b.cast_at(m, sk("gamuts_gorgeous_girl"), Vector2i(7, 3)), "an illusion raised")
	return b.members(lancin).filter(func(u: Unit): return u.illusion != null)[0]


func test_illusion_damage() -> void:
	var image := mentalist(3)
	var foe := sturdy(v(3))
	var friend := v(4)
	var was := foe.hp
	foe.hit(12, [&"physical"] as Array[StringName], image)
	ok(foe.illusory > 0 and foe.illusory == was - foe.hp and foe.illusory_turns == 3, "its blow is Illusion Damage for rank rounds (%d, %d)" % [foe.illusory, foe.illusory_turns])
	ok(not Perception.illusory_known(b, foe, foe) and Perception.pale(b, foe, foe) == 0, "it looks like ordinary harm to the one hurt")
	var other := Perception.unit(b, friend, foe)
	ok(other.hp != null and other.hp >= foe.hp + foe.illusory and other.pale == 0, "to one that can't tell it reads as health still there (%s vs %d)" % [other.hp, foe.hp])
	var caster := Perception.unit(b, v(1), foe)
	ok(caster.pale == foe.illusory and caster.hp == foe.hp, "to the caster's side it is a pale segment past the real HP (%d)" % caster.pale)
	var sure := foe.illusory
	foe.tick()
	foe.tick()
	ok(foe.illusory == sure and foe.hp == was - sure, "held for its rounds")
	foe.tick()
	ok(foe.illusory == 0 and foe.hp == was, "then it fades whole (%d, hp %d of %d)" % [foe.illusory, foe.hp, was])
	foe.hit(12, [&"physical"] as Array[StringName], friend)
	ok(foe.illusory == 0, "a blow from no Mentalist's illusion is real damage")


func test_aware_rest() -> void:
	mentalist(1)
	var foe := sturdy(v(3))
	foe.hit(10, [&"physical"] as Array[StringName], b.members(lancin).filter(func(u: Unit): return u.illusion != null)[0])
	var held := foe.illusory
	ok(held > 0 and b.recover_illusory(foe) == 0, "unaware, resting recovers none of it")
	foe.illusory_aware = true
	foe.wisdom = 14
	var hp := foe.hp
	ok(b.recover_illusory(foe) == 2 and foe.hp == hp + 2 and foe.illusory == held - 2, "aware, it recovers its wis mod of it (2): %d, %d vs %d" % [foe.illusory, foe.hp, hp])
	foe.wisdom = 8
	var every := IllusionTuning.current().rest_every
	var got := 0
	for i in every:
		got += b.recover_illusory(foe)
	ok(got == 1, "wis mod 0 or below: 1 every %d rests" % every)


func test_unsure_hp_sources() -> void:
	var image := mentalist(2)
	var foe := sturdy(v(3))
	var healer := v(4)
	ok(not Perception.hp_unsure(b, healer, foe) and not Perception.hp_unsure(b, foe, foe), "sure to begin with")
	foe.afflict(load("res://Effects/numbed.tres"), 3, 2)
	ok(Perception.hp_unsure(b, foe, foe) and not Perception.hp_unsure(b, healer, foe), "source 1: numbness, in its own reading")
	foe.timed.clear()
	foe.afflict(load("res://Effects/brave_face.tres"), 3, 1)
	ok(Perception.hp_unsure(b, healer, foe) and Perception.unit(b, healer, foe).unsure and not Perception.hp_unsure(b, foe, foe), "source 2: a brave face, in the others'")
	foe.timed.clear()
	foe.hit(14, [&"physical"] as Array[StringName], image)
	ok(foe.illusory > 0, "(hurt by the illusion)")
	foe.hp = foe.max_hp - foe.illusory - 5
	healer.wisdom = 1  # its free look (doubt()) will fail
	image.timed[Illusion.ILLUSORY].rank = 9  # trickery enough that one stack of suspicion doesn't see through it
	foe.healed_by = healer
	foe.heal(20)
	ok(healer.suspects(image) >= 1, "source 3: a heal that fell short makes the healer suspicious of its source (%s, %d/%d, hp %d)" % [healer.suspicion, foe.illusory, foe.max_hp, foe.hp])
	ok(Perception.hp_unsure(b, healer, foe) and Perception.unit(b, healer, foe).unsure, "and a ? on the HP until it is sure")
	foe.healed_by = healer
	b.suspect(healer, image, IllusionTuning.current().aware_stacks)
	ok(Perception.illusory_known(b, healer, foe) and not Perception.hp_unsure(b, healer, foe), "sure of it, the ? gives way to the pale segment")


# Lunaire: fire that is Illusion Damage, from the skill's tag alone. A foe failing its blurry wis save takes it unaware, one passing takes less
# of it and sees it for what it is.
func test_lunaire() -> void:
	var lunaire := sk("lunaire")
	v(1).learned.append(slot(lunaire, 2)); v(1).sync_bar()
	roomy(v(1))
	stage(lancin, {v(1): Vector2i(4, 3), v(3): Vector2i(5, 3), v(4): Vector2i(5, 4)})
	v(1).refresh()
	v(1).ap[0].amount = 99.0
	var lost := sturdy(v(3))
	lost.wisdom = 1
	var fire := lost.hp
	ok(b.cast(v(1), lunaire, lost) and lost.illusory > 0 and lost.illusory == fire - lost.hp and not lost.illusory_aware, "a failed save: Illusion Damage, unaware (%d)" % lost.illusory)
	ok(lost.illusory_turns == 2, "it lasts the skill's rank in rounds")
	var wise := sturdy(v(4))
	wise.wisdom = 60
	wise.refresh()
	var whole := lost.illusory
	b.cast(v(1), lunaire, wise)
	ok(wise.illusory > 0 and wise.illusory_aware and wise.illusory < whole, "a passed save: less of it (%d vs %d), and it knows what it is" % [wise.illusory, whole])


# Brave Face from a partial Persona front (F209): a reader whose own senses fall just short (net -1) but whom the persona's advertising fills in on
# HP is unsure of it, like the other sources; one that sees clearly (net 0 or more) reads it plain, and the knob turns the source off.
func test_partial_front_is_brave_face() -> void:
	var foe := sturdy(v(3))
	var reader := v(4)
	foe.afflict(effect("persona", 3), 9)
	var partial: Read = null
	var at := 0
	var clear: Read = null
	for d in range(-8, 9):
		reader.timed.clear()
		reader.afflict(effect("recon", d), 9)
		var r := Perception.unit(b, reader, foe)
		if r.net < 0 and r.net >= -1 and partial == null:
			partial = r
			at = d
		elif r.net >= 0 and clear == null:
			clear = r
	ok(partial != null and clear != null, "(both a half and a full read were found)")
	ok(partial.hp != null and partial.unsure, "a partial front: HP read from the persona, with a ?")
	ok(not clear.unsure, "a clear read is plain")
	var t := IllusionTuning.current()
	t.front_unsure = false
	reader.timed.clear()
	reader.afflict(effect("recon", at), 9)
	ok(not Perception.unit(b, reader, foe).unsure, "the knob turns it off")
	t.front_unsure = true
