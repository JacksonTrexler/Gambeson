extends Test

# The HUD driving a battle: selecting, hover planning and moving, number keys arming skills and
# clicks landing them, toggles, orders to allies in range, the party, the spellbook and hotbar
# drops, allies acting on their own as the turn ends, and a whole battle played through the HUD.

var arcanist: Skill = load("res://Skills/arcanist.tres")


func unit(n: String) -> Unit:
	return b.get_node("Units/" + n)


func key(k: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.pressed = true
	return e


func test_select_and_move() -> void:
	stage(lancin, {v(1): Vector2i(1, 2), v(3): Vector2i(8, 2)})
	var h := await hud(v(1))
	ok(h.selected == v(1) and h.my_turn(), "the leader is selected as its turn starts")
	h.hover_cell(Vector2i(3, 2))
	ok(h.plan.path.back() == Vector2i(3, 2), "hovering a tile plans the walk there")
	ok(h.spend.get(&"move") == 3.0 and not h.tip.visible, "its cost drains off the bars, in no words (bramble 1, leaving it 1 + 1)")
	h._refresh()
	ok(Vector2i(3, 2) in h.reach and Vector2i(8, 7) not in h.reach, "reachable tiles are known")
	h.click(Vector2i(3, 2))
	ok(v(1).cell == Vector2i(3, 2) and v(1) in h.command.ordered, "clicking walks there")
	h.click(Vector2i(8, 2), false, true)
	ok(h.selected == v(3) and v(1).cell == Vector2i(3, 2), "shift-clicking a foe selects it rather than attacking")
	h.click(Vector2i(8, 3))
	ok(v(3).cell == Vector2i(8, 2) and h.selected == v(1), "an enemy takes no orders; clicking away returns the focus to your own unit")
	h.free()


# The left card at the design size (480x270): the selected unit's HP to DF and its hexagon show whole beside a five-slot Skills column (the menu icon row, w75, took the sixth's room at this tiny size), no scroll
# (the user, w36); a long skill name scrolls rather than shrinking.
func test_left_card_fits() -> void:
	stage(lancin, {v(1): Vector2i(1, 2)})
	var h := await hud(v(1))
	await tree.process_frame
	var rows := h.card.rows
	var labels: Array = rows.get_children().filter(func(c: Node) -> bool: return c is HBoxContainer).map(func(c: Node) -> String: return (c.get_child(0) as Label).text)
	ok(labels.slice(0, 5) == ["HP", "EN", "RE", "AP", "DF"] or (["HP", "EN", "AP", "DF"] == labels.slice(0, 4)), "the card's rows: HP, EN, (RE,) AP, DF: no MV bar (the user, 2026-12-23) (%s)" % [labels])
	ok(rows.get_children().any(func(c: Node) -> bool: return c is StatHexagon and c.tooltip_text == ""), "and the hexagon, with no hover box (its stats are on show: user 2026-12-12)")
	var column := h.get_node("Root/Left/Column") as Control
	var short := maxi(5 - h.get_node("%Hotbar").get_child_count(), 0)  # slots the test unit lacks of five
	var needs := column.get_combined_minimum_size().y + short * (SkillSlot.ROW + SlotColumns.GAP)
	var room := 270.0 - 6.0 - 6.0  # the design screen less the panel's offsets and its padding (3 and 3, HUD._ready)
	ok(needs <= room, "the whole card beside five slots fits the screen with no scroll (%s of %s; the card %s)" % [needs, room, h.card.get_combined_minimum_size().y])
	h.free()


# No MV bar (the user, 2026-12-23): where a walk runs past the unit's dex AP onto the shared AP, at its dearer rate, the walk line and the
# reachable tiles draw a little darker (HUD.dearer()).
func test_dearer_steps() -> void:
	stage(lancin, {v(1): Vector2i(1, 2), v(3): Vector2i(8, 7)})
	var h := await hud(v(1))
	var u := v(1)
	var cheap := u.cheap_moves()
	ok(cheap > 0.0 and cheap < u.move_left(), "it walks some tiles on dex AP and more on the shared AP (%s of %s)" % [cheap, u.move_left()])
	h._refresh()
	var near: Array = h.reach.keys().filter(func(c: Vector2i) -> bool: return not h.dearer(h.reach[c]))
	var far: Array = h.reach.keys().filter(func(c: Vector2i) -> bool: return h.dearer(h.reach[c]))
	ok(not near.is_empty() and not far.is_empty() and near.all(func(c: Vector2i) -> bool: return h.reach[c] <= cheap + 0.0001),
			"reachable tiles within its dex AP read cheap, the rest dearer (%d and %d)" % [near.size(), far.size()])
	h.free()


# A refused cast short of AP says what it needs against what's held: the price it really charges, Exhaustion's rise included.
func test_short_says_ap() -> void:
	stage(lancin, {v(1): Vector2i(4, 3)})
	var h := await hud(v(1))
	var u := v(1)
	Exhaustion.on = true
	var s: Skill = u.actives.filter(func(x: Skill): return Pricing.ap_for(u, x) > 0.0)[0]
	var fresh := u.ap_cost(s, u.funding(s))
	for i in 6:
		u.exhaustion.used(s)
	var worn := u.ap_cost(s, u.funding(s))
	var held := u.ap_for(s.pays_with if s.pays_with else &"skill")
	ok(worn > fresh, "exhaustion raised the price (%s > %s)" % [worn, fresh])
	u.ap = [AP.new((fresh + worn) / 2.0, &"")]
	held = u.ap_for(s.pays_with if s.pays_with else &"skill")
	var why: String = h._short(u, s)
	ok("needs %s" % snappedf(worn, 0.1) in why and "has %s" % snappedf(held, 0.1) in why, "it says the worn price against the pool: %s" % why)
	Exhaustion.on = false
	h.free()


func test_keys_and_targets() -> void:
	stage(lancin, {v(1): Vector2i(4, 3), v(3): Vector2i(5, 3)})
	var h := await hud(v(1))
	ok(h.slot == 0 and h.armed == strike, "a slot is always selected: the first, Strike")
	h._unhandled_input(key(KEY_1))
	ok(h.armed == strike and not h.aiming(), "1 selects it; a unit skill doesn't aim")
	ok(h.targets().size() == 1 and h.targets()[0] == v(3), "the enemy in reach is its one target")
	h.hover_cell(Vector2i(5, 3))
	h.tick_confirm(1.0)  # (a new guess waits out its hover confirm first: prediction_test)
	ok(h.spend.get(&"ap") == 3.0 and h.hurt.unit == v(3) and h.hurt.lo == 2 and h.hurt.hi == 2 and h.odds(h.hovered) == &"likely",
			"hovering it drains 3 AP off the bars, 2 HP off the foe's, and its brackets are solid (%s %s)" % [h.spend, h.hurt])
	h.click(Vector2i(5, 3))
	ok(v(3).hp == 8 and h.armed == strike and v(1) in h.command.ordered, "clicking it strikes (1 + str mod 1); the slot stays")
	ok(h.intent(Vector2i(6, 6)).kind == &"walk", "with Strike selected, an empty tile is still a walk")
	h.select(v(3))
	h._unhandled_input(key(KEY_ESCAPE))
	ok(h.selected == v(1), "Esc steps back to your own unit")
	h.free()


func test_toggle_from_bar() -> void:
	var icor := unit("Icor")
	stage(nemes, {icor: Vector2i(7, 3), v(1): Vector2i(1, 2)})
	var h := await hud(icor)
	h._unhandled_input(key(KEY_4))
	ok(not icor.is_on(arcanist) and not h.aiming(), "4 switches Arcanist Perspective off (Strike, Hex, then Mana, before it)")
	h.use_slot(3)
	ok(icor.is_on(arcanist), "and on again")
	h._unhandled_input(key(KEY_3))
	ok(icor.switching() == &"energy" and icor.is_on(load("res://Skills/mana.tres")), "3 begins switching off Mana: a channel, Mana still on meanwhile")
	h.use_slot(2)
	ok(icor.switching() == null and icor.runs_on() == &"energy" and icor.energy == 0, "again: done at once, no turn held, nothing carried")
	h.free()


func test_orders_in_range() -> void:
	var al := unit("Alabaster")
	stage(lancin, {v(1): Vector2i(1, 2), v(2): Vector2i(2, 3), al: Vector2i(5, 5), v(3): Vector2i(8, 2)})
	var h := await hud(v(1))
	v(1).charisma = 10  # +0: complexity 0, a move order (below it, only the basic commands)
	h.click(Vector2i(2, 3))
	h.click(Vector2i(3, 3))
	ok(v(2).cell == Vector2i(3, 3), "an ally a step from the leader takes orders")
	ok(v(2) in h.command.ordered and h.command_state(v(2)) == &"spent" and h.command_sat(v(2)) == 0.0,
			"...and, its one order given (charisma +0), reads as spent: grey")
	ok(h.command_state(v(1)) == &"ready" and h.command_sat(v(1)) == 1.0, "the leader, yet to act, reads as commandable (lit, full colour)")
	h.click(Vector2i(5, 5))
	h.click(Vector2i(5, 4))
	ok(al.cell == Vector2i(5, 5) and h.command_state(al) == &"spent" and not h._note.begins_with("Too far"),
			"one further off can't be ordered: grey, not lit as commandable, and no 'too far' nag")
	h.free()


func test_party() -> void:
	stage(lancin, {v(1): Vector2i(1, 2), v(2): Vector2i(2, 2), v(3): Vector2i(8, 2)})
	var h := await hud(v(1))
	h.select(v(2))
	h._unhandled_input(key(KEY_P))
	ok(v(2) in h.command.party, "P invites the selected ally")
	h.select(v(1))
	h.click(Vector2i(1, 0))
	h.select(v(2))
	ok(h._orders(v(2)), "2 tiles from the leader, a party member still takes orders")
	h._unhandled_input(key(KEY_P))
	ok(v(2) not in h.command.party and not h._orders(v(2)), "P again lets it go; now it's too far")
	h.free()


func test_spellbook_and_bar() -> void:
	var icor := unit("Icor")
	stage(nemes, {icor: Vector2i(7, 3), v(1): Vector2i(1, 2)})
	var h := await hud(icor)
	h._unhandled_input(key(KEY_B))
	ok(h.spellbook.visible and h.spellbook.unit == icor, "B opens the selected unit's spellbook")
	var actives := h.spellbook.actives.get_children()
	var passives := h.spellbook.passives.get_children()
	actives = actives.filter(func(x: SkillEntry): return x.skill != strike)
	ok(actives.size() == 1 and actives[0].skill == hex and passives.size() == 2 and passives[0].skill == arcanist and passives[1].skill.name == "Mana",
			"Hex under Active; Arcanist Perspective III, then the Wizard's Mana I, under Passive")
	ok(actives[0].get_child(0).get_child(0).text == "III", "ranks in numerals")
	ok(h.spellbook.detail.visible and h.spellbook.picked != null and not h.spellbook.detail.act.visible,
			"the first skill shown in full below, as the skills screen shows it, with nothing to buy")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	actives[0]._gui_input(click)
	ok(h.spellbook.picked == hex and h.spellbook.detail.title_label.text == "Hex III" and actives[0].lit
			and h.spellbook.detail.state_label.text.begins_with("T") and h.spellbook.detail.spec.get_child_count() > 0,
			"a click shows Hex in full: its rank, tier, spec (%s)" % h.spellbook.detail.title_label.text)
	ok(passives[0].draggable and passives[1].draggable, "toggled passives (Mana is one) can go on the bar")
	var slot: SkillSlot = h.bar.get_child(4)
	var data := {skill = arcanist, from = -1}
	ok(slot._can_drop_data(Vector2.ZERO, data), "a hotbar slot takes it")
	slot._drop_data(Vector2.ZERO, data)
	ok(icor.hotbar[4] == arcanist and icor.hotbar[3] == null, "dropped in slot 5, it leaves slot 4")
	var right := InputEventMouseButton.new()
	right.button_index = MOUSE_BUTTON_RIGHT
	right.pressed = true
	(h.bar.get_child(0) as SkillSlot)._on_gui_input(right)
	ok(icor.hotbar[0] == null, "right-clicking a slot empties it")
	h._unhandled_input(key(KEY_B))
	ok(not h.spellbook.visible, "B closes it")
	h.select(v(1))
	h._unhandled_input(key(KEY_B))
	ok(h.spellbook.unit == icor, "with an enemy selected, B opens your own unit's")
	h.free()
	var h2: HUD = await hud(v(1))
	h2._unhandled_input(key(KEY_B))
	ok((h2.spellbook.passives.get_child(0) as SkillEntry).draggable, "a passive without a toggle goes on the bar too: equipped, it works")
	ok((h2.bar.get_child(0) as SkillSlot)._can_drop_data(Vector2.ZERO, {skill = favour, from = -1}), "and drops there")
	h2.free()


func test_end_turn() -> void:
	var al := unit("Alabaster")
	stage(lancin, {v(1): Vector2i(1, 2), v(2): Vector2i(1, 3), al: Vector2i(2, 6), v(3): Vector2i(5, 6), v(4): Vector2i(9, 0)})
	var h := await hud(v(1))
	h.select(v(2))
	h._unhandled_input(key(KEY_H))
	ok(v(2) in h.command.ordered, "H holds an ally")
	h._unhandled_input(key(KEY_SPACE))
	ok(al.cell != Vector2i(2, 6) and v(2).cell == Vector2i(1, 3) and v(1).cell == Vector2i(1, 2), "on ending the turn the ally without orders acts; the held one and the leader don't")
	await tree.process_frame
	ok(b.turn == nemes and not h.my_turn(), "then the turn passes")
	h.free()


func test_what_shows() -> void:
	var siren := unit("Siren")
	stage(lancin, {v(1): Vector2i(5, 6), siren: Vector2i(6, 6), v(3): Vector2i(4, 6)})
	v(3).afflict(effect("concealment", 4), 9)
	var h := await hud(v(1))
	var info := h._info(siren)
	ok(info.chips[0][0] == "Friendly" and info.name != "Siren", "the Siren's persona: it shows as a friend, not by name")
	ok(not ("Siren" in h._tag(siren)), "nor does the log give it away")
	ok(h.view(siren).skills == [sk("sing")], "and it reads as presenting Sing (Sing's look: itself, a Songstress noun)")
	ok(info.name == siren.alias and info.face == siren.alias_face and siren.alias in h._tag(siren), "its card and the log use its made-up name (%s)" % siren.alias)
	h.card.set_info(info)
	ok(h.card.face.text == siren.alias_face and h.card.portrait.texture == null, "its card shows the stand-in sprite (%s)" % siren.alias_face)
	h.use_slot(0)
	ok(h.targets().is_empty(), "Strike offers neither the 'friend' nor a unit it can't make out")
	h.click(Vector2i(4, 6))
	ok(v(3).hp == 10, "clicking where the hidden one stands finds nothing: a walk, bumping into it")
	h.disarm()
	h.click(Vector2i(4, 6))
	ok(h.selected == v(1) and v(1).cell == Vector2i(5, 6), "nor selected: the click is a move, and bumps into it")
	h.free()


# A unit's card names every temper it has: its behaviour, then Bio.also (a Starman's), none twice.
func test_tempers_show() -> void:
	stage(lancin, {v(1): Vector2i(5, 6)})
	var s: Unit = b.summon(load("res://Scenes/starman.tscn"), v(1).faction, Vector2i(6, 6))
	var h := await hud(v(1))
	h.command.leader = s
	var names: Array = h._info(s).chips.map(func(c): return c[0])
	ok("Flippant" in names and "Vindictive" in names and "Power Hungry" in names, "its card lists its lead temper and Bio.also (%s)" % [names])
	ok(names.count("Flippant") == 1, "the lead temper once")
	h.free()


# A foe starman's card shows its tempers only as far as its temper is read (an insightful observer, tier 2).
func test_foe_tempers() -> void:
	stage(lancin, {v(1): Vector2i(5, 6)})
	var s: Unit = b.summon(load("res://Scenes/starman.tscn"), v(2).faction, Vector2i(6, 6))
	var h := await hud(v(1))
	var names := func() -> Array: return h._info(s).chips.map(func(c): return c[0])
	v(1).wisdom = 8
	ok(not v(1).insightful() and not "Vindictive" in names.call(), "an unreading observer sees no tempers (%s)" % [names.call()])
	v(1).wisdom = 18
	v(1).afflict(effect("recon", 2), 9)  # reads it at tier 2
	ok(v(1).insightful() and "Vindictive" in names.call() and "Power Hungry" in names.call() and not "Flippant" in names.call(),
			"an insightful one sees its further tempers (lead is in the note) (%s)" % [names.call()])
	h.free()


func test_drawn_as_seen() -> void:
	average_eyes()
	var icor := unit("Icor")
	var siren := unit("Siren")
	stage(lancin, {v(1): Vector2i(1, 1), icor: Vector2i(8, 1), v(3): Vector2i(5, 5), v(4): Vector2i(8, 6), siren: Vector2i(3, 6)})
	icor.afflict(effect("concealment", 4), 9)
	v(3).afflict(effect("concealment", 3), 9)
	v(4).afflict(effect("concealment", 1), 9)
	var h := await hud(v(1))
	var shadow := func(u: Unit) -> bool: return not u.hp_bar.visible and u.glow.visible and Color(u.glow.modulate, 1.0) == Unit.SHAPE_EDGE
	var edge := func(u: Unit) -> Color: return Color(u.glow.modulate, 1.0) if u.glow.visible else Color.TRANSPARENT
	ok(not icor.visible, "unlocated: not drawn at all")
	ok(not v(3).visible and not h.dubious.is_empty() and h.dubious.keys().all(func(c): return Vector2(c).distance_to(Vector2(5, 5)) < 3),
			"only suspected: not drawn, but the area it may be in is marked")
	ok(v(4).visible and shadow.call(v(4)) and v(4).sprite.modulate == Unit.SHAPE,
			"located, side unknown, and it hides: a black shape with a neutral glow and no bars")
	ok(h._info(v(4)).shape and h._info(v(4)).chips[0][0] == "Unknown", "the card shows a shape too")
	ok(siren.visible and not shadow.call(siren) and edge.call(siren) == lancin.primary, "the Siren wears the side its persona claims")
	ok(not siren.sprite.visible and siren._face.visible and siren._face.text == siren.alias_face, "...and the stand-in sprite of its made-up name")
	ok(v(1).sprite.visible and v(1)._face == null, "others look like themselves")
	ok(v(1).visible and edge.call(v(1)) == lancin.primary and not shadow.call(v(1)), "your own as they are")
	v(4).timed.clear()
	h._refresh()
	ok(not shadow.call(v(4)) and edge.call(v(4)) == nemes.primary and v(4).hp_bar.visible and v(4).sprite.modulate == Color.WHITE,
			"in the open again: its side shows, in its own colours")
	h.free()


# A black shape is what might be a monster in the brush: a unit the player's unit has placed but
# can't tell the side of, that hides, stands in concealment (darkness), is too far to make out, or is
# one it suspects. One in plain view it only can't identify keeps its colours with a neutral glow; so
# does every ally in ordinary conditions.
func test_silhouette() -> void:
	average_eyes()
	var al := unit("Alabaster")
	var icor := unit("Icor")
	stage(lancin, {v(1): Vector2i(1, 1), v(2): Vector2i(8, 2), al: Vector2i(1, 6), v(3): Vector2i(5, 1), v(4): Vector2i(8, 6), icor: Vector2i(8, 1)})
	var friends := Faction.new()
	friends.allies = [lancin]
	al.faction = friends
	v(4).afflict(effect("concealment", 1), 9)
	var dark: Dictionary[Vector2i, int] = {Vector2i(8, 1): 2, Vector2i(8, 2): 1}  # Icor, deep enough that a stack of suspicion leaves it some
	b.zones.append(Battle.Zone.new(&"dark", dark, 9, nemes))
	var h := await hud(v(1))
	var black := func(u: Unit) -> bool: return u.sprite.modulate == Unit.SHAPE
	var grey := func(u: Unit) -> bool: return not u.hp_bar.visible and u.glow.visible and Color(u.glow.modulate, 1.0) == Unit.SHAPE_EDGE
	ok(v(4).visible and black.call(v(4)) and grey.call(v(4)), "a hider it has placed but can't make out: a black shape")
	ok(h._info(v(4)).silhouette, "on its card too")
	h.card.set_info(h._info(v(4)))
	ok(h.card.portrait.modulate != Color.WHITE, "whose portrait is as black")
	ok(icor.visible and black.call(icor) and grey.call(icor), "so is one standing in darkness")
	ok(not black.call(v(3)) and not grey.call(v(3)), "a foe in plain view is itself")
	ok(not black.call(v(1)) and not black.call(v(2)) and not grey.call(v(2)), "its own side never is, even in that darkness")
	ok(not black.call(al) and not grey.call(al) and not h._info(al).silhouette, "nor an ally of another side, in ordinary conditions")
	v(1).afflict(effect("recon", -1), 9)
	h._refresh()
	ok(v(3).visible and grey.call(v(3)) and not black.call(v(3)) and not h._info(v(3)).silhouette,
			"in plain view but not identified (recon -1): its own colours, a neutral glow, no bars")
	ok(grey.call(al) and not black.call(al), "an ally of another side it can't identify, the same: in colour")
	v(1).suspicion[v(3)] = 1
	h._refresh()
	ok(grey.call(v(3)) and not black.call(v(3)), "one it suspects in plain view isn't a black shape: suspicion alone doesn't make one")
	ok(not is_instance_valid(v(3).mark), "nor does it pop a mark: it's no trick")
	v(1).suspicion[icor] = 1
	h._refresh()
	ok(black.call(icor) and not is_instance_valid(icor.mark), "one suspected in darkness stays a black shape, with no mark")
	stage(lancin, {v(1): Vector2i(1, 2), v(3): Vector2i(7, 2)})
	b.zones.clear()
	b.sight = true  # stage() calms, turning it off
	v(1).timed.clear()
	v(1).wisdom = 8
	h._refresh()
	ok(b.in_range(v(1), v(3)) == 1 and v(3).visible and black.call(v(3)), "where sight is limited, one too far to tell how it looks is a shape too")
	h.free()


# Suspicion on a trick in plain view (Read.mark()): when it lands a "?" pops and fades, and the trick
# shows as if unaffiliated (its own colours, a neutral glow); once the suspicion sees through it a "!"
# in its true side's colour, and it wears that side. Each pops once per change.
func test_suspicion_marks() -> void:
	stage(lancin, {v(1): Vector2i(1, 2), v(3): Vector2i(4, 2), v(4): Vector2i(9, 7)})
	v(3).afflict(effect("persona", 3), 99)
	v(3).afflict(effect("trickery", 3), 99)
	v(3).charisma = 14  # (Trickery rank 5: past v(1)'s recon rank 1 and the margin)
	v(3).stance = "Friendly"
	var h := await hud(v(1))
	var glow := func(u: Unit) -> Color: return Color(u.glow.modulate, 1.0)
	var r := h.view(v(3))
	ok(r.faction == lancin and glow.call(v(3)) == lancin.primary and not is_instance_valid(v(3).mark),
			"unsuspected, the trick passes as the player's side, with no mark")
	v(1).suspicion[v(3)] = 1
	h._refresh()
	r = h.view(v(3))
	ok(r.deceived and r.mark() == Read.Mark.DOUBT, "a stack of suspicion that doesn't see through it: doubt")
	ok(is_instance_valid(v(3).mark) and v(3).mark.text == "?", "a ? pops over it")
	ok(glow.call(v(3)) == Unit.SHAPE_EDGE and v(3).sprite.modulate == Color.WHITE, "and it shows as if unaffiliated: a neutral glow, its own colours")
	ok(h._info(v(3)).shape and not h._info(v(3)).silhouette, "its card can't tell its side either")
	v(3).mark.visible = false
	h._refresh()
	ok(not v(3).mark.visible, "redrawing doesn't pop it again")
	v(1).suspicion[v(3)] = 9
	h._refresh()
	r = h.view(v(3))
	ok(not r.deceived and r.faction == nemes and r.mark() == Read.Mark.CAUGHT, "enough suspicion sees through it: caught")
	ok(v(3).mark.visible and v(3).mark.text == "!" and v(3).mark.get_theme_color(&"font_color") == nemes.primary.lightened(0.15),
			"a ! pops, in its true side's colour")
	ok(glow.call(v(3)) == nemes.primary, "and it wears its true side")
	v(3).mark.visible = false
	h._refresh()
	ok(not v(3).mark.visible, "once")
	var old := v(3).mark
	await h.get_tree().create_timer(Unit.MARK_TIME + 0.2).timeout
	ok(not is_instance_valid(old), "a mark fades and goes within about a second")
	ok(b.read(v(4), v(3)).mark() == Read.Mark.NONE, "a unit that holds no suspicion of it makes nothing of it")
	h.free()


# The card's one read signal (Read.eyes()): the eye pips lit follow `net`; a "?" after them once doubted (never for a lie that works). The
# character sheet puts a Recon and a Trickery rank beside wisdom and charisma, their tips the user's one-liners for those stats.
func test_eye_pips() -> void:
	stage(lancin, {v(1): Vector2i(1, 2), v(3): Vector2i(4, 2)})
	var h := await hud(v(1))
	var seen := func() -> Array:  # [lit pips on the card, whether a "?" shows]
		h._refresh()
		h.card.set_info(h._info(v(3)))
		var eyes := h.card.find_child("Eyes", true, false)
		return [eyes.get_children().filter(func(c: Node) -> bool: return c is TextureRect and c.modulate == Color.WHITE).size(), eyes.find_child("Doubt", true, false) != null]
	var lit := {}
	for n in [-2, -1, 0, 1, 2, 3, 4]:
		v(1).timed.clear()
		v(1).afflict(effect("recon", n), 9)
		var got: Array = seen.call()
		lit[got[0]] = true
		ok(got[0] == clampi(h.view(v(3)).net + 1, 0, Read.EYES) and not got[1], "recon %d: the pips follow net %d (%d lit)" % [n, h.view(v(3)).net, got[0]])
	ok(lit.size() >= 3, "and they move with it: %s" % [lit.keys()])
	v(1).timed.clear()
	v(3).afflict(effect("persona", 3), 99)
	v(3).afflict(effect("trickery", 3), 99)
	v(3).charisma = 14  # (Trickery rank 5: past v(1)'s recon rank 1 and the margin)
	v(3).stance = "Friendly"
	ok(h.view(v(3)).deceived and not seen.call()[1], "a lie that works shows no ?")
	v(1).suspicion[v(3)] = 1
	ok(seen.call()[1], "suspected, a ? follows the pips")
	h.free()
	v(1).wisdom = 16
	v(1).charisma = 10
	v(1).afflict(effect("trickery", 2), 99)
	var sheet := CharacterSheet.new()
	sheet.open(v(1), false)
	for row: Array in [["ReconRank", &"wisdom", "Recon rank", Perception.recon_rank(v(1))], ["TrickeryRank", &"charisma", "Trickery rank", Perception.trick_rank(v(1))]]:
		var node := sheet.find_child(row[0], true, false)
		var text: String = node.get_child(-1).text if node else ""
		ok(node != null and node.tooltip_text == StatScale.MEANING[row[1]] and text.ends_with("%s %s" % [row[2], Skill.num(row[3])]), "%s on the sheet, its tip the stat's one-liner: %s" % [row[2], text])
	ok(Perception.recon_rank(v(1)) >= 3 and Perception.trick_rank(v(1)) >= 2, "from wisdom 16, and trickery 2 at cha 10")
	sheet.free()


# The player sees through the unit it commands (HUD.eyes()): one of its side, selected, on its turn.
# The same trick reads by that unit's suspicion - its look, card and marks - and by the leader's with
# nothing commanded. Switching eyes pops nothing; a change within one viewer's eyes does.
func test_sight_by_unit() -> void:
	stage(lancin, {v(1): Vector2i(1, 2), v(2): Vector2i(1, 4), v(3): Vector2i(4, 3), v(4): Vector2i(9, 7)})
	v(3).afflict(effect("persona", 3), 99)
	v(3).afflict(effect("trickery", 3), 99)
	v(3).charisma = 14  # (Trickery rank 5: past v(1)'s recon rank 1 and the margin)
	v(3).stance = "Friendly"
	v(2).suspicion[v(3)] = 9
	var h := await hud(v(1))
	var glow := func(u: Unit) -> Color: return Color(u.glow.modulate, 1.0)
	ok(h.commanding() and h.eyes() == v(1), "the leader, selected on its turn, is the one the player sees through")
	ok(h.view(v(3)).faction == lancin and glow.call(v(3)) == lancin.primary, "through the leader the trick passes as a friend")
	h.select(v(2))
	h._refresh()
	ok(h.eyes() == v(2), "commanding an ally: through its eyes")
	ok(h.view(v(3)).mark() == Read.Mark.CAUGHT and glow.call(v(3)) == nemes.primary, "it has seen through the trick: its true side shows")
	ok(not is_instance_valid(v(3).mark), "a first look through new eyes pops nothing")
	ok(h._info(v(2)).name == h.battle.read(v(1), v(2)).name, "the viewer's own card reads as the leader sees it")
	h.select(v(1))
	h._refresh()
	ok(h.view(v(3)).faction == lancin and not is_instance_valid(v(3).mark), "back to the leader: a friend again, and no pop")
	v(1).suspicion[v(3)] = 1
	h._refresh()
	ok(is_instance_valid(v(3).mark) and v(3).mark.text == "?", "a change within the leader's eyes pops a ?")
	ok(h._info(v(3)).chips[0][0] == "?", "its card reads just ?")
	v(3).mark.visible = false
	h.select(v(2))
	h._refresh()
	ok(not v(3).mark.visible and glow.call(v(3)) == nemes.primary, "switching back to the ally pops nothing: its read hasn't changed")
	h.select(v(1))
	h._refresh()
	ok(not v(3).mark.visible and glow.call(v(3)) == Unit.SHAPE_EDGE, "nor switching to the leader again")
	h.select(v(4))
	h._refresh()
	ok(not h.commanding() and h.eyes() == v(1), "selecting another side's unit commands nothing: the leader's eyes")
	h.select(v(2))
	b.turn = nemes
	h._refresh()
	ok(not h.commanding() and h.eyes() == v(1) and glow.call(v(3)) != nemes.primary, "off the player's turn, the leader's eyes too")
	h.free()

func test_unrestricted_click() -> void:
	stage(lancin, {v(1): Vector2i(4, 3), v(3): Vector2i(5, 3), v(4): Vector2i(9, 0)})
	v(3).afflict(effect("concealment", 4), 9)
	var h := await hud(v(1))
	h.use_slot(0)
	h.click(Vector2i(5, 3))
	ok(v(3).hp == 10 and h.armed == strike, "a plain click finds nothing to strike")
	h.click(Vector2i(5, 3), true)
	ok(v(3).hp == 8 and v(3).exposed == 1 and not h.aiming(), "Unrestricted-click strikes the tile and lands")
	h.click(Vector2i(4, 4), true)
	ok(is_equal_approx(v(1).ap_left(), 6.0) and h._note == "Nothing there", "without a skill armed, Unrestricted-click uses slot 1; at air, it's spent")
	h.free()


# A pointer click: where the cell is on screen, through the HUD's own handler (_unhandled_input).
func pointer(h: HUD, c: Vector2i, button := MOUSE_BUTTON_LEFT, mods := 0, double := false) -> void:
	var e := InputEventMouseButton.new()
	e.position = b.get_viewport().get_canvas_transform() * b.map.to_global(b.map.map_to_local(c))
	e.button_index = button
	e.pressed = true
	e.double_click = double
	e.shift_pressed = mods == KEY_SHIFT
	h._unhandled_input(e)


# Focusing: a plain left click targets after a short hold-off (HUD.TARGET_HOLD, a clock the test advances);
# a second click on it inside the wait, a right click or the OS's double click focuses instead (the card and
# tile pane show it, the aim stays); a focused tile targets at once; a key, another tile, a chord settle it.
func test_focus() -> void:
	stage(lancin, {v(1): Vector2i(4, 3), v(3): Vector2i(5, 3), v(4): Vector2i(9, 0)})
	var h := await hud(v(1))
	var foe := Vector2i(5, 3)
	ok(HUD.TARGET_HOLD > 0.0 and HUD.TARGET_HOLD < 0.25, "the hold-off is short")
	pointer(h, foe)
	ok(v(3).hp == 10 and not h._pending.is_empty(), "a left click waits")
	h.tick_press(HUD.TARGET_HOLD * 0.5)
	ok(v(3).hp == 10, "...through half the hold-off")
	h.tick_press(HUD.TARGET_HOLD * 0.6)
	ok(v(3).hp == 8 and h._pending.is_empty() and h.focus_cell == HUD.NOWHERE, "...then targets (strikes)")
	pointer(h, foe)
	h.tick_press(0.1)
	pointer(h, foe)
	h.tick_press(1.0)
	ok(v(3).hp == 8 and h.focus_cell == foe and h._pending.is_empty(), "a second click inside the wait focuses and never targets")
	ok(h.selected == v(1) and h.armed == strike and h.pane_cell() == foe, "the selected unit and its skill stay; the tile pane shows the tile")
	ok(h._card_info().get("name") == h._info(v(3)).get("name") and h._card_info().get("name") != h._info(v(1)).get("name"), "the card shows the foe")
	pointer(h, foe)
	ok(v(3).hp == 6 and h.focus_cell == HUD.NOWHERE and h._card_info().get("name") == h._info(v(1)).get("name"), "a focused tile targets with no delay; the card returns to the unit")
	pointer(h, foe)
	pointer(h, foe, MOUSE_BUTTON_RIGHT)
	ok(v(3).hp == 6 and h.focus_cell == foe and h._pending.is_empty(), "a right click cancels the click waiting and focuses")
	pointer(h, foe, MOUSE_BUTTON_RIGHT)
	ok(h.focus_cell == HUD.NOWHERE and h.selected == v(1), "a right click on the focused tile steps back")
	pointer(h, Vector2i(6, 6), MOUSE_BUTTON_RIGHT)
	ok(h.focus_cell == Vector2i(6, 6) and h.pane_cell() == Vector2i(6, 6) and h._card_info().get("name") == h._info(v(1)).get("name"), "a right click on a bare tile focuses it: the tile pane")
	h._unhandled_input(key(KEY_ESCAPE))
	ok(h.focus_cell == HUD.NOWHERE, "Esc clears the focus first")
	pointer(h, foe, MOUSE_BUTTON_LEFT, 0, true)
	ok(h.focus_cell == foe and v(3).hp == 6, "the OS's double click focuses")
	h.cancel()
	pointer(h, foe)
	pointer(h, Vector2i(6, 6))
	ok(v(3).hp == 4 and h._pending.cell == Vector2i(6, 6), "a click on another tile settles the one waiting, and waits itself")
	h._unhandled_input(key(KEY_1))
	h.tick_press(1.0)
	ok(v(1).cell == Vector2i(4, 3) and h._pending.is_empty(), "a key press drops the click waiting")
	pointer(h, foe, MOUSE_BUTTON_LEFT, KEY_SHIFT)
	ok(h._pending.is_empty() and h.selected == v(3), "a Shift click (inspect) needs no wait")
	h.free()


func test_click_attacks() -> void:
	stage(lancin, {v(1): Vector2i(1, 3), v(3): Vector2i(4, 3), v(4): Vector2i(9, 0)})
	var h := await hud(v(1))
	h.hover_cell(Vector2i(4, 3))
	ok(h.charge == Vector2i(4, 3) and h.plan.path.back() == Vector2i(3, 3), "hovering a foe plans the walk into reach")
	ok(h.spend.get(&"move") == 2.0 and h.spend.get(&"ap") == 3.0, "and the bars drain the walk and the Strike (%s)" % h.spend)
	h.click(Vector2i(4, 3))
	ok(v(1).cell == Vector2i(3, 3) and v(3).hp == 8 and v(1) in h.command.ordered, "clicking it walks up and strikes")
	stage(lancin, {v(1): Vector2i(0, 7), v(3): Vector2i(9, 0), v(4): Vector2i(9, 1)})
	h.select(v(1))
	h.click(Vector2i(9, 0))
	ok(v(1).cell != Vector2i(0, 7) and v(3).hp == 8 and h._note == "Out of reach", "too far: it closes in as far as it can")
	h.free()


# The player's own side, on its turn: one it can still command keeps its colour, draining only a
# little and mostly as its AP runs out; one it can't command any more is grey. Allies of another side,
# foes, and everyone off the player's turn keep their colours.
func test_command_colour() -> void:
	var al := unit("Alabaster")
	stage(lancin, {v(1): Vector2i(1, 2), v(2): Vector2i(2, 2), al: Vector2i(1, 3), v(3): Vector2i(8, 2)})
	v(1).charisma = 14  # two allies a turn, two orders each
	var h := await hud(v(1))
	var sat := func(u: Unit) -> float: return u.sprite.material.get_shader_parameter(&"saturation")
	ok(sat.call(v(2)) == 1.0 and h.command_state(v(2)) == &"ready", "a fresh ally: full colour, lit")
	for p in v(2).ap:
		p.amount *= 0.5
	h._refresh()
	ok(sat.call(v(2)) > 0.85 and sat.call(v(2)) < 1.0, "half its AP spent: barely drained (%.2f)" % sat.call(v(2)))
	for p in v(2).ap:
		p.amount *= 0.2
	h._refresh()
	ok(sat.call(v(2)) > HUD.SAT_LOW and sat.call(v(2)) < 0.8, "its last tenth: noticeably drained, still in colour (%.2f)" % sat.call(v(2)))
	for p in v(2).ap:
		p.amount = 0.0
	h._refresh()
	ok(sat.call(v(2)) == 0.0 and h.command_state(v(2)) == &"spent", "out of AP: it can't be commanded any further: grey")
	ok(sat.call(v(3)) == 1.0, "foes keep their colours")
	var friends := Faction.new()
	friends.allies = [lancin]
	al.faction = friends
	h._refresh()
	ok(Faction.friends(al.faction, lancin) and h.command_state(al) == &"idle" and sat.call(al) == 1.0, "so do allies of another side")
	al.faction = lancin
	b.end_turn()
	h._refresh()
	ok(sat.call(v(2)) == 1.0, "off the player's turn, its own side keeps its colours too")
	h.free()


# With a skill armed, every unit it's for glows by how reachable it is: fully in reach now, mostly
# when a walk it can count on gets there (a click walks, then uses it), somewhat when only a walk
# across unsure ground does, barely when out of reach this turn. The rest keep their plain glow.
func test_skill_glow() -> void:
	average_eyes()
	var icor := unit("Icor")
	var aid: Skill = load("res://Skills/first_aid.tres")
	v(1).learned.append(slot(aid)); v(1).sync_bar()
	v(1).hotbar[1] = aid
	stage(lancin, {v(1): Vector2i(1, 3), v(2): Vector2i(1, 6), v(3): Vector2i(0, 3), v(4): Vector2i(4, 3), icor: Vector2i(9, 0)})
	var h := await hud(v(1))
	var a := func(u: Unit) -> float: return u.glow.modulate.a
	h.use_slot(0)
	h._refresh()
	ok(h.armed == strike and h.skill_glow(v(1), strike, v(3)) == Unit.Intensity.FULLY, "Strike armed: a foe in reach glows fully")
	ok(h.skill_glow(v(1), strike, v(4)) == Unit.Intensity.MOSTLY, "one a sure walk reaches, mostly")
	ok(h.skill_glow(v(1), strike, icor) == Unit.Intensity.BARELY, "one out of reach this turn, barely")
	ok(h.skill_glow(v(1), strike, v(2)) == -1 and h.glow_of(v(2)) == h.command_glow(v(2)), "an ally isn't Strike's to glow: it glows for orders")
	ok(a.call(icor) < Unit.GLOW and Unit.GLOW < a.call(v(4)) and a.call(v(4)) < a.call(v(3)),
			"drawn so: %.2f < plain %.2f < %.2f < %.2f" % [a.call(icor), Unit.GLOW, a.call(v(4)), a.call(v(3))])
	ok(icor.glow.scale.x < v(4).glow.scale.x and v(4).glow.scale.x < v(3).glow.scale.x, "and larger the stronger")
	ok(h.targets() == ([v(3)] as Array[Unit]), "only the one in reach is marked as a target")
	var dark: Dictionary[Vector2i, int] = {}
	for dx in [-1, 0, 1]:
		for dy in [-1, 0, 1]:
			if dx != 0 or dy != 0:
				dark[Vector2i(4 + dx, 3 + dy)] = 1
	b.zones.append(Battle.Zone.new(&"dark", dark, 9, nemes))
	h._mark()
	h._refresh()
	ok(h.ground(Vector2i(3, 3)) == &"unsure" and h.skill_glow(v(1), strike, v(4)) == Unit.Intensity.SOMEWHAT,
			"every way to it across ground it can't make out: somewhat")
	ok(a.call(icor) < a.call(v(4)) and a.call(v(4)) < Unit.GLOW, "between barely and plain (%.2f)" % a.call(v(4)))
	h.hover_cell(Vector2i(4, 3))
	ok(h.plan.is_empty() and h.hovered.kind == &"refuse" and h.hovered.get("unsure", false), "a click won't do: only an unsure walk gets there")
	h.click(Vector2i(4, 3))
	ok(v(1).cell == Vector2i(1, 3) and h.armed == strike and v(4).hp == v(4).max_hp and h._note == "Out of reach", "and a click doesn't walk it there")
	b.zones.clear()
	h._mark()
	h._refresh()
	h.hover_cell(Vector2i(5, 5))
	h.hover_cell(Vector2i(4, 3))
	ok(h.plan.path.back() == Vector2i(3, 3) and h.hovered.kind == &"use" and h.hovered.dest == Vector2i(3, 3), "hovering a mostly-lit one plans the walk")
	h.click(Vector2i(4, 3))
	ok(v(1).cell == Vector2i(3, 3) and v(4).hp < v(4).max_hp and h.armed == strike and h.command.ordered.get(v(1), 0) == 1,
			"clicking it walks into reach and strikes: one order")
	stage(lancin, {v(1): Vector2i(1, 3), v(2): Vector2i(4, 3), v(3): Vector2i(9, 0)})
	v(2).hp = 3
	h.select(v(1))
	h.use_slot(1)
	h._refresh()
	ok(h.armed == aid and h.skill_glow(v(1), aid, v(2)) == Unit.Intensity.MOSTLY and h.skill_glow(v(1), aid, v(3)) == -1,
			"First Aid armed: the ally a walk away glows mostly, the foe not at all")
	b.zones.append(Battle.Zone.new(&"dark", dark, 9, nemes))  # every way to the ally across ground it can't make out
	h._mark()
	h._refresh()
	var plain: Dictionary = h.intent(Vector2i(4, 3))
	var forced: Dictionary = h.intent(Vector2i(4, 3), true)
	ok(h.skill_glow(v(1), aid, v(2)) == Unit.Intensity.SOMEWHAT and plain.kind == &"refuse" and forced.kind == &"use" and forced.ready and forced.dest == Vector2i(3, 3),
			"somewhat: a click refuses, Unrestricted-click walks the unsure way and uses it (%s)" % [forced])
	b.zones.clear()
	h._mark()
	h._refresh()
	h.click(Vector2i(4, 3))
	ok(v(1).cell == Vector2i(3, 3) and v(2).hp > 3 and h.slot == 0, "any selected skill walks up and is used, not only Strike; the slot goes back to the first")
	h.free()


# An aimed area skill: whoever it would catch at the hovered tile glows fully; hovering elsewhere moves it.
func test_area_glow() -> void:
	var solar: Skill = load("res://Skills/solar.tres")
	v(1).wisdom = 40  # Solar's reach is its wis mod
	v(1).learned.append(slot(solar)); v(1).sync_bar()
	v(1).hotbar[1] = solar
	v(1).refresh()
	stage(lancin, {v(1): Vector2i(1, 3), v(2): Vector2i(4, 4), v(3): Vector2i(4, 3), v(4): Vector2i(2, 7)})
	var h := await hud(v(1))
	h.use_slot(1)
	ok(h.aiming() and h.caught.is_empty(), "aimed, nowhere hovered: no one caught")
	h.hover_cell(Vector2i(4, 3))
	var a := func(u: Unit) -> float: return u.glow.modulate.a
	ok(h.caught.size() == 2 and v(2) in h.caught and v(3) in h.caught and not v(4) in h.caught, "the cone's units are caught (%s)" % [h.caught])
	ok(h.glow_of(v(3)) == Unit.Intensity.FULLY and a.call(v(3)) > Unit.GLOW and h.glow_of(v(4)) != Unit.Intensity.FULLY, "and glow fully, the rest as before")
	h.hover_cell(Vector2i(2, 7))
	ok(h.caught == ([v(4)] as Array[Unit]) and h.glow_of(v(3)) != Unit.Intensity.FULLY and is_equal_approx(a.call(v(3)), Unit.GLOW),
			"aimed elsewhere, it moves with the hover (%s %d %.3f)" % [h.caught, h.glow_of(v(3)), a.call(v(3))])
	h.free()


# F61: a right click disarms an aimed skill (no focus); with nothing aimed it focuses as before.
func test_right_click_disarms() -> void:
	var solar: Skill = load("res://Skills/solar.tres")
	v(1).learned.append(slot(solar)); v(1).sync_bar()
	v(1).hotbar[1] = solar
	v(1).refresh()
	stage(lancin, {v(1): Vector2i(1, 3), v(2): Vector2i(4, 4), v(3): Vector2i(4, 3), v(4): Vector2i(2, 7)})
	var h := await hud(v(1))
	h.use_slot(1)
	ok(h.aiming(), "Solar is aimed")
	pointer(h, Vector2i(6, 6), MOUSE_BUTTON_RIGHT)
	ok(not h.aiming() and h.focus_cell == HUD.NOWHERE, "a right click disarms it and focuses nothing")
	pointer(h, Vector2i(6, 6), MOUSE_BUTTON_RIGHT)
	ok(h.focus_cell == Vector2i(6, 6), "with none aimed, it focuses the tile as before")
	h.free()


# With no skill armed, on the player's turn, its own side glows by how ready each is for an order:
# fully in reach of the leader's orders; out of reach it stays in colour, glowing mostly when the
# leader's sure walk toward it brings it into reach, somewhat when only an unsure one does, barely
# when none does. One that can't take another order is grey and glows barely. Others glow plainly.
func test_command_glow() -> void:
	average_eyes()
	var al := unit("Alabaster")
	stage(lancin, {v(1): Vector2i(1, 3), v(2): Vector2i(2, 3), al: Vector2i(6, 3), v(3): Vector2i(9, 7)})
	v(1).charisma = 14  # orders reach 2 tiles
	var h := await hud(v(1))
	var sat := func(u: Unit) -> float: return u.sprite.material.get_shader_parameter(&"saturation")
	var a := func(u: Unit) -> float: return u.glow.modulate.a
	ok(h.command_state(v(2)) == &"ready" and h.command_glow(v(2)) == Unit.Intensity.FULLY and is_equal_approx(a.call(v(2)), Unit.GLOW * Unit.PROMINENCE),
			"an ally in reach of orders glows fully")
	ok(h.command_state(al) == &"far" and sat.call(al) == 1.0, "one only out of reach stays in colour")
	ok(h.command_glow(al) == Unit.Intensity.MOSTLY and a.call(al) < a.call(v(2)) and al.glow.scale.x < v(2).glow.scale.x,
			"its glow weaker: mostly, the leader's walk toward it bringing it into reach")
	ok(h.command_glow(v(3)) == -1 and h.glow_of(v(3)) == Unit.Intensity.BARELY, "a foe glows for the leader's first attack instead: barely, out of reach this turn")
	var dark: Dictionary[Vector2i, int] = {Vector2i(2, 3): 1, Vector2i(3, 3): 1, Vector2i(4, 3): 1}
	b.zones.append(Battle.Zone.new(&"dark", dark, 9, nemes))
	b.move(v(2), Vector2i(1, 4))
	h._mark()
	h._refresh()
	ok(h.command_glow(al) == Unit.Intensity.SOMEWHAT and a.call(al) < Unit.GLOW, "the way toward it unsure: somewhat (%.2f)" % a.call(al))
	b.zones.clear()
	tiles_left(v(1), 4.0)  # (AP buys the leader 4 tiles of walk now, not a cap of 5)
	b.move(al, Vector2i(9, 0))
	h._mark()
	h._refresh()
	ok(h.command_state(al) == &"far" and h.command_glow(al) == Unit.Intensity.BARELY and sat.call(al) == 1.0,
			"too far for the leader to walk into reach this turn: barely, still in colour")
	b.move(al, Vector2i(2, 3))
	h._mark()
	h._refresh()
	ok(h.command_state(al) == &"ready" and h.command_glow(al) == Unit.Intensity.FULLY, "closer: its glow strengthens, ready for orders")
	for p in v(2).ap:
		p.amount = 0.0
	h._refresh()
	ok(h.command_state(v(2)) == &"spent" and sat.call(v(2)) == 0.0 and h.command_glow(v(2)) == Unit.Intensity.BARELY,
			"out of AP: grey, and barely glowing")
	b.move(al, Vector2i(6, 3))
	for p in al.ap:
		p.amount = 0.0
	h._mark()
	h._refresh()
	ok(h.command_state(al) == &"spent" and sat.call(al) == 0.0, "out of reach and out of AP: grey like any other that can't be commanded")
	b.end_turn()
	h._refresh()
	ok(h.command_glow(v(2)) == -1 and is_equal_approx(a.call(v(2)), Unit.GLOW), "off the player's turn, everyone glows plainly")
	h.free()


# The command glow's walk goes by the reach the leader commands that ally by (a stand-in mod), as in_range() does.
func test_command_glow_stand_in() -> void:
	var al := unit("Alabaster")
	stage(lancin, {v(1): Vector2i(1, 3), al: Vector2i(7, 3), v(3): Vector2i(9, 7)})
	v(1).charisma = 8  # -1: orders reach 1
	v(1).wisdom = 18
	al.wisdom = 16
	var h := await hud(v(1))
	ok(h._into_command(al).dest == Vector2i(6, 3), "by charisma, the walk ends 1 tile off")
	v(1).learned.append(slot(load("res://Skills/word_to_the_wise.tres"), 2)); v(1).sync_bar()
	ok(h.command.reach_for(al) == 4 and h._into_command(al).dest == Vector2i(3, 3),
			"by wisdom (reach 4), it ends 3 tiles sooner")
	h.free()


# A charge - walking into reach, then striking - is one order.
func test_charge_one_order() -> void:
	stage(lancin, {v(1): Vector2i(2, 2), v(2): Vector2i(1, 3), v(3): Vector2i(4, 3)})
	v(1).charisma = 14
	var h := await hud(v(1))
	h.select(v(2))
	h.click(Vector2i(4, 3))
	ok(v(2).cell == Vector2i(3, 3) and v(3).hp < v(3).max_hp and h.command.ordered.get(v(2), 0) == 1 and h.command_state(v(2)) == &"ready",
			"it walks up and strikes: one of its two orders")
	h.free()


func test_command_slots() -> void:
	var al := unit("Alabaster")
	stage(lancin, {v(1): Vector2i(1, 2), al: Vector2i(2, 2), v(3): Vector2i(3, 2), v(4): Vector2i(9, 0)})
	var h := await hud(v(1))
	h.select(al)
	h.use_slot(0)
	ok(not h.aiming() and h._note.contains("only the basic commands"), "cha 8 (complexity -1): an ally can't be told to use a skill")
	h.click(Vector2i(3, 2))
	ok(h.selected == v(3) and v(3).hp == 10, "nor to attack: clicking the foe just selects it")
	h.select(al)
	h.click(Vector2i(2, 3))
	ok(al.cell == Vector2i(2, 2), "nor where to go: only the basic commands (Command.fine())")
	h.use_slot(al.hotbar.size() + 1)
	h.click(Vector2i(2, 3))
	ok(al.directive.get("strategy") == Strategy.find(&"hold") and al.directive.get("cell") == Vector2i(2, 3), "Hold, past its bar, then a tile: held there")
	v(1).charisma = 12
	h.command.new_turn()  # its one order spent (cha 8): a fresh turn's
	h.select(al)
	h._refresh()
	ok(not (h.bar.get_child(0) as SkillSlot).locked and (h.bar.get_child(1) as SkillSlot).locked, "cha 12: slot 1 open, slot 2 locked")
	h.use_slot(1)
	ok(h.slot == 0 and "slot 1" in h._note, "Stonegift, in slot 2, stays out of reach")
	h.use_slot(0)
	ok(h.armed == strike, "Strike, in slot 1, is armed")
	h.disarm()
	h.select(v(1))
	h._refresh()
	ok(not (h.bar.get_child(1) as SkillSlot).locked, "the leader's slots are never locked")
	h.free()


func test_ground() -> void:
	average_eyes()
	stage(lancin, {v(1): Vector2i(2, 4), v(3): Vector2i(8, 1)})
	v(3).afflict(effect("concealment", 3), 9)
	var h := await hud(v(1))
	ok(h.grounds[Vector2i(5, 4)] == &"unsure" and h.grounds[Vector2i(2, 2)] == &"safe" and h.grounds[Vector2i(5, 2)] == &"safe",
			"the hidden trap is unsure ground; bramble and the shrine are safe")
	ok(not h.dubious.is_empty() and h.dubious.keys().all(func(c): return h.grounds[c] == &"unsure"), "so is anywhere something may lurk")
	h.hover_cell(Vector2i(6, 4))
	ok(h.spend.get(&"move") == 4.0 and h.plan.path.any(func(c): return h.ground(c) == &"unsure"), "a walk across unsure ground (drawn dashed there): 4 off the bars")
	ok(h.pane.visible and h.get_node("%TileName").text == "Grass" and h.get_node("%TileCost").text == "" and not h.get_node("%TileCost").visible, "the tile pane shows the hovered tile; a Move 1 cost isn't shown")
	h.hover_cell(Vector2i(5, 4))
	var susp: Array = h.get_node("%TileLines").get_children().map(func(l): return l.get_parsed_text())
	ok(h.get_node("%TileCost").text == "" and h.get_node("%TileNotes").get_child(0).get_parsed_text() == "Disturbed earth?"
			and susp == ["?"], "the trap's tile: cost unknown, a hint, and a '?' marking it as something concealed")
	h._refresh()
	ok(Vector2i(5, 4) in h.suspect, "the map marks the suspected concealed tile with a ?")
	h.settings.get_node("%SuspiciousMarks").toggled.emit(true)
	h.settings.get_node("%HighContrast").toggled.emit(true)
	ok(h.suspicious_marks and h.high_contrast and h.get_node("%Guide").get_theme_color(&"default_color") == Color.WHITE,
			"accessibility: mark-suspicious and high-contrast toggles take, whitening body text")
	b.revealed[Vector2i(5, 4)] = true
	h._refresh()
	ok(h.grounds[Vector2i(5, 4)] == &"bad" and Vector2i(5, 4) not in h.suspect, "sprung, it's known bad ground - no longer suspect")
	h.hover_cell(Vector2i(6, 4))
	ok(h.plan.path.back() == Vector2i(5, 4) and h.spend.get(&"move") == 3.0 and (h.spend.has(&"hp") or &"hp" in h.spend.get("unsure", [])) == (v(1).mod(&"intelligence") >= 0),
			"the plan stops on it, and what it would do shows on HP as the unit's int lets it foresee (%s)" % h.spend)
	h.hover_cell(Vector2i(2, 2))
	var lines: Array = h.get_node("%TileLines").get_children().map(func(l): return l.get_parsed_text())
	ok(h.get_node("%TileName").text == "Bramble" and h.get_node("%TileCost").text == "" and lines == ["Sticky: +1 to leave"], "bramble: neutral, sticky (Move 1 hidden)")
	h._unhandled_input(key(KEY_B))
	ok(not h.pane.visible, "the spellbook hides the pane")
	h.free()


# The objective panel (top left, the map's objectives or the foes left, "?" while fog hides the count), the
# tile pane (always top right, faint while the view scrolls) and menus over them.
func test_corner_panels() -> void:
	stage(lancin, {v(1): Vector2i(2, 4), v(3): Vector2i(8, 1)})
	var h := await hud(v(1))
	var lines := func() -> Array: return h.get_node("%ObjectiveLines").get_children().map(func(l): return l.text)
	var left: Control = h.get_node("Root/Left")
	ok(h.objective.visible and lines.call() == ["Foes left: 1"], "without fog the panel counts the foes left (%s)" % [lines.call()])
	b.sight = true
	v(1).wisdom = 1
	h._refresh()
	ok(h.objective_lines()[0].ends_with("?") or h.objective_lines()[0].ends_with("+"), "with sight limited the unseen can't be counted: ? or N+ (%s)" % [h.objective_lines()])
	ok(HUD.foes_text(3, true) == "Foes left: 3" and HUD.foes_text(0, false) == "Foes left: ?" and HUD.foes_text(2, false) == "Foes left: 2+", "the wording")
	var tally := func(_f: Faction) -> String: return "Slain: 3 / 30\nPortal in 2"
	b.objectives.append(tally)
	b.objective_changed.emit()
	await tree.process_frame
	ok(lines.call().slice(1) == ["Slain: 3 / 30", "Portal in 2"], "a map's own objectives list under it, a line a line (%s)" % [lines.call()])
	b.lasting.append(nemes)
	h._refresh()
	ok(lines.call() == ["Slain: 3 / 30", "Portal in 2"], "foes that keep coming aren't counted: the map's objective stands alone")
	b.lasting.clear()
	b.objectives.clear()
	await tree.process_frame
	ok(h.pane.visible and h.objective.get_global_rect().position.x > left.get_global_rect().end.x and h.objective.position.y >= 3.0,
			"the objective panel sits top left of the map, clear of the side panel")
	h.hover_cell(Vector2i(2, 2))
	h._mouse = Vector2(100, 200)
	h._process(0.0)
	var corner := h.pane.position
	h._mouse = Vector2(380, 20)
	h._process(0.0)
	ok(h.pane.position == corner and h.pane.get_global_rect().end.x <= h.pane.get_viewport_rect().size.x - 3.0 and h.pane.position.x > h.objective.position.x + h.objective.size.x
			and h.pane.position.y == h.objective.position.y, "the tile pane stays in the top right whichever way the pointer lies")
	h.hover_cell(Vector2i(2, 2))
	h.hover_cell(HUD.NOWHERE)
	ok(h.pane.visible and h.get_node("%TileName").text == "Bramble", "the pointer over a panel keeps the last tile on show")
	var cam := Camera2D.new()
	b.get_parent().add_child(cam)
	cam.make_current()
	await tree.process_frame  # (a new camera is a view that moved: let it settle)
	h._fade_pane(0.1)
	h._fade_pane(3.0)
	h._fade_pane(0.1)
	h._fade_pane(0.1)
	ok(h.pane.modulate.a == 1.0, "a still view leaves the pane whole")
	cam.global_position += Vector2(40, 0)
	await tree.process_frame
	h._fade_pane(0.1)
	var faint: float = h.pane.modulate.a
	ok(faint < 1.0 and faint > HUD.PANE_FADED, "the view scrolls: the pane fades (%s)" % faint)
	h._still = 0.0  # (a frame ran between the move and this call, and saw it)
	h._fade_pane(HUD.PANE_REST - 0.01)
	ok(h.pane.modulate.a < faint, "it goes on fading while the view is only just still")
	h._fade_pane(0.1)
	h._fade_pane(2.0)
	ok(h.pane.modulate.a == 1.0, "and returns once the view has rested")
	ok(HUD.fade_step(1.0, true, 10.0) == HUD.PANE_FADED and HUD.fade_step(HUD.PANE_FADED, false, 10.0) == 1.0, "fade_step runs between faint and whole")
	cam.free()
	h._unhandled_input(key(KEY_B))
	h._process(0.0)
	ok(not h.objective.visible and not h.pane.visible, "a menu open: the objective panel and the tile pane give way")
	h.free()


func test_tile_effects() -> void:
	average_eyes()
	var shrine: Terrain = load("res://Terrain/shrine.tres")
	stage(lancin, {v(1): Vector2i(4, 2), v(3): Vector2i(8, 6)})
	var h := await hud(v(1))
	var lines := func() -> Array: return h.get_node("%TileLines").get_children().map(func(l): return l.get_parsed_text())
	h.hover_cell(Vector2i(5, 2))
	ok(lines.call() == ["Heal: 10% each turn"] and h.get_node("%TileLines").get_child(0).get_theme_color(&"default_color") == HUD.FRIEND,
			"the shrine's effect, in a helpful green")
	v(1).afflict(effect("recon", 1), 9)
	h._show_pane()
	ok(lines.call() == ["Beneficial", "Heal: 10% each turn"], "a closer look (recon 1) also tells it's beneficial")
	var extra: Array[Effect] = [effect("luck", 1), effect("mitigate", 0.1), effect("poison", 0.05), effect("movement", -1), effect("reach", 1)]
	var kept := shrine.effects.duplicate()
	shrine.effects.append_array(extra)
	h._show_pane()
	await tree.process_frame
	var scroll: ScrollContainer = h.get_node("%TileScroll")
	ok(lines.call().size() == 7 and scroll.size.y <= HUD.PANE_LIST + 0.5, "a long list is capped")
	ok("Poison: 5% each turn" in lines.call(), "harmful effects listed too")
	var list: Control = h.get_node("%TileLines")
	var span: float = list.get_combined_minimum_size().y - HUD.PANE_LIST
	var travel := maxf(span / HUD.SCROLL_SPEED, 1.0)
	h._scroll_t = 0.0
	h._auto_scroll(HUD.SCROLL_FADE / 2.0)
	ok(scroll.scroll_vertical == 0 and list.modulate.a < 1.0, "it fades in at the top")
	h._auto_scroll(HUD.SCROLL_FADE / 2.0 + HUD.SCROLL_HOLD - 0.05)
	ok(scroll.scroll_vertical == 0 and list.modulate.a == 1.0, "and holds there 3 seconds")
	h._auto_scroll(0.05 + travel / 2.0)
	var mid := scroll.scroll_vertical
	ok(mid > 0 and mid < roundi(span), "then scrolls down")
	h._auto_scroll(travel / 2.0 + HUD.SCROLL_HOLD - 0.05)
	ok(scroll.scroll_vertical == roundi(span) and list.modulate.a == 1.0, "holds at the bottom 3 seconds")
	h._auto_scroll(0.05 + HUD.SCROLL_FADE / 2.0)
	ok(scroll.scroll_vertical == roundi(span) and list.modulate.a < 1.0, "fades out")
	h._auto_scroll(HUD.SCROLL_FADE / 2.0 + 0.01)
	ok(scroll.scroll_vertical == 0 and list.modulate.a < 0.1, "and starts again from the top")
	var speed := func(u: float) -> float: return HUD.slow_middle(u + 0.01) - HUD.slow_middle(u)
	ok(speed.call(0.495) < speed.call(0.25) and speed.call(0.25) < speed.call(0.0) and HUD.slow_middle(1.0) == 1.0,
			"the scroll is slowest in the middle")
	h.hover_cell(Vector2i(5, 3))
	h.hover_cell(Vector2i(5, 2))
	ok(h._scroll_t == 0.0, "a newly hovered tile starts over")
	shrine.effects.assign(kept)
	var gone := Vector2i(5, 3)
	h.hover_cell(gone)
	b.map.erase_cell(gone)  # a pocket ending: the hovered tile's cell is gone
	h._show_pane()
	ok(not h.pane.visible and h._tile_icon(gone) == null, "a hovered tile that has gone shows no pane (and no atlas error)")
	h.free()


func test_party_help() -> void:
	stage(lancin, {v(1): Vector2i(1, 2), v(2): Vector2i(2, 2), v(3): Vector2i(8, 2)})
	var h := await hud(v(1))
	h._refresh()
	var tip: String = h.party_title.tooltip_text
	ok(tip.begins_with("Orders ") and "party" in tip and not tip.ends_with("."), "the party header's tooltip is a numbers readout, no instruction (%s)" % tip)
	ok(not h.party_title.text.contains("?"), "the title carries no (?) pointing at a how-to")
	ok(h.party_title.mouse_filter != Control.MOUSE_FILTER_IGNORE, "and the header can be hovered for it")
	ok(h.prep_button.tooltip_text == "" and h.end_button.tooltip_text == Pad.hint("End turn", &"end_turn"), "Prep says nothing on hover; End turn only names its key (%s)" % h.end_button.tooltip_text)
	var open: Array = h.roster.get_children().filter(func(c): return c is Label)
	ok(open.size() == 1 and open[0].tooltip_text == "", "an open party slot shows, with no tooltip of its own")
	ok(not h.has_node("%Reach"), "the description is off the panel")
	h.free()


func test_stew_pane() -> void:
	stage(lancin, {v(1): Vector2i(3, 0), v(2): Vector2i(2, 0), v(3): Vector2i(8, 6)})
	var h := await hud(v(1))
	h.hover_cell(Vector2i(4, 0))
	var lines: Array = h.get_node("%TileLines").get_children().map(func(l): return l.get_parsed_text())
	ok(h.get_node("%TileName").text == "Magic Stew" and h.get_node("%TileCost").text == "Mv -4", "the magic stew: Mv -4 to enter")
	ok(lines == ["Heal: 15% each turn",
			"Poison: 5% each turn · 3 turns · at turn end",
			"Sleep: can't act · 1 turn · at turn end",
			"Haste: AP +10%, Dex AP +20% · 3 turns · at turn end",
			"Moist"], "its effects, Haste as one condition (%s)" % [lines])
	h.click(Vector2i(4, 0))
	ok(v(1).cell == Vector2i(4, 0) and not v(1).asleep(), "wading in, the leader's still awake")
	b.end_turn()
	b.end_turn()
	await tree.process_frame
	h._refresh()
	ok(v(1).asleep() and v(1) in h.sleepers and h._info(v(1)).chips.any(func(c): return c[0] == "Asleep"), "it ended the turn there: asleep, and it shows")
	h.select(v(1))
	h.click(Vector2i(4, 1))
	ok(v(1).cell == Vector2i(4, 0) and h._note.begins_with("Asleep"), "a sleeper can't be ordered, and the hint says why")
	h.free()


func test_play_scene() -> void:
	Game.starter = {faction = lancin, role = load("res://Roles/fighter.tres"), name = "Tess"}
	var scene: Node = load("res://Scenes/play.tscn").instantiate()
	var pb: Battle = scene.get_node("Museum/Battle")
	pb.rng.seed = 3
	var h: HUD = scene.get_node("HUD")
	h.pace = 0.0
	tree.root.add_child(scene)
	ok(h.command.leader == pb.player and pb.player.nick == "Tess", "the starter leads")
	var frames := 0
	while pb.phase == Battle.Phase.TURNS and frames < 500:
		await tree.process_frame
		frames += 1
		if h.my_turn():
			h.end_turn()
	await tree.process_frame
	ok(pb.phase == Battle.Phase.OVER and h.over.visible, "ending every turn, the battle plays out and says who won (%d frames)" % frames)
	scene.free()


func test_skills_screen() -> void:
	var u := b.starter({faction = lancin, role = load("res://Roles/paladin.tres"), name = "Pip"})
	b.get_node("Units").add_child(u)
	stage(lancin, {u: Vector2i(1, 2), v(1): Vector2i(1, 3), v(3): Vector2i(8, 2)})
	var h := await hud(u)
	var relay: Skill = load("res://Skills/relay.tres")
	h._unhandled_input(key(KEY_S))
	ok(h.skills.visible and h.skills.unit == u and not h.spellbook.visible, "S opens the leader's skills")
	var tabs: HFlowContainer = h.get_node("%WheelTabs")
	var names: Array = tabs.get_children().map(func(x: Button): return x.text)
	ok(names[0] == "CLASS · PALADIN" and h.skills.view() is SkillGrid and load("res://Skills/favour.tres") in h.skills.view().skills(),
			"a class without a tree: its options as one, growing from the bottom")
	ok(names.slice(1) == ["DIVINITY · EROS", "SPECIES · HALFLING", "GENERAL", "GENERAL · MARTIAL", "GENERAL · CASTER", "GENERAL · JOURNEYMAN"],
			"no Prowess tab until it's picked, its Domain (Eros's one Divinity) open with no pick; its species, then the general trees a Paladin gets: %s" % [names])
	var grid: SkillGrid = h.skills.view()
	var boxed := func(c: TreeChoice) -> Array: return grid._entries.keys().filter(func(t: SkillTab): return grid._entries[t][1] == c).map(func(t: SkillTab): return t.name)
	ok(boxed.call(u.role.choices[0]) == ["Protector", "Vanguard"] and grid._choice_boxes[0][1] == "PROWESS · PICK UP TO 1",
			"its class tab: a box of the Prowess trees that suit Eros, pick up to 1 (%s)" % [boxed.call(u.role.choices[0])])
	ok(boxed.call(u.role.choices[1]) == ["Eros"] and boxed.call(u.role.choices[2]) == ["Protector", "Vanguard"],
			"its Domain, Eros, picked already; its Flex: what Eros offers that isn't open yet (%s)" % [boxed.call(u.role.choices[2])])
	h.skills.choose(u.role.choices[0], grid._entries.keys()[0])
	ok(h.skills.detail.title_label.text == "Prowess: Protector" and not h.skills.act.disabled, "Protector in the footer, free to pick")
	h.skills.act.pressed.emit()
	names = tabs.get_children().map(func(x: Button): return x.text)
	ok(names[1] == "PROWESS · PROTECTOR" and u.taken("Prowess").name == "Protector", "picked: its tab opens beside the class's (%s)" % [names])
	(tabs.get_child(3) as Button).pressed.emit()
	ok(h.skills.view().skills() == [relay] and h.skills.picked == relay, "Relay on offer from its species")
	var unlock: CostButton = h.skills.detail.act
	ok(unlock.text == "Unlock" and unlock.cost == 1 and unlock.disabled, "but there's no point to spend: Unlock, 1 in its square, not lit")
	h.skills.leveled.emit()
	h._refresh()
	ok(u.skill_points == 1 and h.get_node("%SkillsIcon").badge == 1, "a level up: a point, and the dock's branch lights up with its number")
	ok(not h._info(u).chips.any(func(c): return "skill point" in c[0]), "the card has no badge for it (the button says so)")
	h.skills.unlocked.emit(relay)
	h._refresh()
	ok(u.rank(relay) == 1 and u.skill_points == 0 and h.get_node("%SkillsIcon").badge == 0, "unlocking Relay spends it")
	h._unhandled_input(key(KEY_B))
	ok(h.spellbook.visible and not h.skills.visible, "the spellbook and skills don't overlap")
	h._unhandled_input(key(KEY_ESCAPE))
	ok(not h.spellbook.visible, "Esc closes it")
	h.get_node("%SkillsIcon").pressed.emit()
	ok(h.skills.visible, "the dock's branch opens skills")
	h.get_node("%CogIcon").pressed.emit()
	ok(h.settings.visible and not h.skills.visible, "the cog opens Settings, closing skills")
	var edge: CheckButton = h.settings.get_node("%EdgePan")
	ok(edge.button_pressed and BattleCamera.edge_pan, "Settings: edge-pan is on by default")
	edge.button_pressed = false
	ok(not BattleCamera.edge_pan and Prefs.get_pref("edge_pan", true) == false, "switched off, it's saved")
	edge.button_pressed = true
	ok(not h.settings.get_node("%Tabs").has_node("Guide") and not h.has_node("Root/Left/Column/Hint"), "the Guide is not in Settings; no instructions sit on screen")
	h.get_node("%HelpIcon").pressed.emit()
	ok(h.help.visible and not h.settings.visible and h.guide_page == &"index", "the ? opens Help (closing Settings), at its contents")
	ok("Unrestricted Targeting) and click a tile" in Guide.text(&"play") and h.get_node("%GuidePages").get_child_count() == Guide.ids().size(), "a menu button for every page")
	h.get_node("%HelpIcon").pressed.emit()
	h.get_node("%SkillsIcon").pressed.emit()
	h.get_tree().call_group(&"guide", &"open_guide", &"skills")
	ok(h.help.visible and not h.skills.visible and h.guide_page == &"skills" and "1 + r²" in h.get_node("%Guide").text,
			"a panel's link to its page (GuideLink): the Help's Skills page")
	h.open_guide(&"checks", &"save")
	ok(h.guide_page == &"checks" and "Save" in h.get_node("%Guide").get_parsed_text() and "d20" in h.get_node("%Guide").get_parsed_text(),
			"a term's page: Checks, where the d20s are")
	h._on_guide_link("page:play")
	ok(h.guide_page == &"play" and "Selecting" in h.get_node("%Guide").get_parsed_text(), "a page link in a page opens that page")
	h.guide_back()
	ok(h.guide_page == &"checks", "Back to the page before")
	h.get_node("%HelpIcon").pressed.emit()
	ok(not h.help.visible, "and the ? closes it")
	h.toggle_skills()
	h.select(v(1))
	h._refresh()
	ok(h.skills.unit == v(1) and not h.get_node("%LevelUp").visible, "another ally's skills show, but aren't yours to spend")
	h.select(u)
	h._close_panels()
	h.hover_cell(Vector2i(1, 3))
	var notes: Array = h.get_node("%TileNotes").get_children().map(func(l): return l.get_parsed_text())
	ok(notes.has("Walking through Villager1 costs 2.4 more movement"), "the tile pane gives the cost of moving through a unit: 3 x (1 - 0.1 dex - 0.1 Relay) (%s)" % [notes])
	h.free()


func test_snare_ui() -> void:
	var snare: Skill = load("res://Skills/snare.tres")
	v(1).learned.append(slot(snare, 2)); v(1).sync_bar()
	v(1).hotbar[1] = snare
	stage(lancin, {v(1): Vector2i(2, 3), v(3): Vector2i(8, 6)})
	var h := await hud(v(1))
	h.use_slot(1)
	h.hover_cell(Vector2i(3, 3))
	ok(h.armed == snare and h.aiming() and h.hovered.kind == &"use" and h.tip_label.text == snare.name, "aimed, a tile in reach is a place for it")
	h.click(Vector2i(3, 3))
	h._refresh()
	ok(Vector2i(3, 3) in b.snares and h.traps.get(Vector2i(3, 3)) == true, "laid, and marked as your own")
	h.hover_cell(Vector2i(4, 3))
	h.hover_cell(Vector2i(3, 3))
	var lines: Array = h.get_node("%TileLines").get_children().map(func(l): return l.get_parsed_text())
	var notes: Array = h.get_node("%TileNotes").get_children().map(func(l): return l.get_parsed_text())
	ok("Trap: 1d4 x2 +1 pierce" in lines and "Set by Villager1" in notes, "the pane gives its damage and who set it (%s %s)" % [lines, notes])
	h.free()


# The battle ends mid-aim: nothing aimed, hovered or foreseen stays drawn behind the end screen (a laid trap, the hover, targets, the plan),
# and the spoils chips lay out alike (icon, name, then a trim banner only if it has one: no blank gap).
func test_over_clears_markers() -> void:
	var snare: Skill = load("res://Skills/snare.tres")
	v(1).learned.append(slot(snare, 2)); v(1).sync_bar()
	v(1).hotbar[1] = snare
	stage(lancin, {v(1): Vector2i(2, 3), v(3): Vector2i(8, 6)})
	var h := await hud(v(1))
	h.use_slot(1)
	h.hover_cell(Vector2i(3, 3))
	h.click(Vector2i(3, 3))
	h._refresh()
	h.use_slot(1)
	h.hover_cell(Vector2i(4, 3))
	ok(h.aim and h.hover != HUD.NOWHERE and not h.traps.is_empty(), "aiming over a known trap")
	v(3).damage(999)
	await tree.process_frame  # (the HUD hears the phase deferred)
	await tree.process_frame
	h._refresh()
	ok(b.phase == Battle.Phase.OVER and h.over.visible, "the last foe down: over")
	ok(not h.aim and h.hover == HUD.NOWHERE and h.traps.is_empty() and h.hovered.is_empty() and h.plan.is_empty() and h.marked.is_empty() and h.reach.is_empty(),
			"nothing aimed, hovered or known stays on the map")
	h.hover_cell(Vector2i(4, 3))
	ok(h.hover == HUD.NOWHERE, "and the pointer over the map behind the end screen does not hover it")
	var plain := load("res://Items/quartz_ring.tres") as Item
	var trimmed := load("res://Items/burning_blade.tres") as Item
	for it: Item in [plain, trimmed]:
		var chip: Node = UnitCard.item_row([it], UnitCard.CARD_ICON, true).get_child(0)
		ok(chip.get_child_count() == 2 + (1 if it.trim().a > 0.0 else 0) and chip.get_child(1) is Label, "%s's chip: icon, name%s" % [it.name, ", banner" if it.trim().a > 0.0 else " (no blank banner)"])
	h.free()


func test_initiative_and_turns() -> void:
	var icor := unit("Icor")
	icor.afflict(effect("concealment", 4), 9)
	var h := await hud(v(1))
	var rows := h.initiative_rows()
	ok(rows.size() == 2 and rows[0][0] == b.order[0], "sides in turn order")
	for row in rows:
		var sum: int = row[1].reduce(func(t, d): return t + d[1], 0)
		ok(sum + row[2] == row[3], "%s: the dice and bonus make the total" % row[0].name)
	var nemes_row: Array = rows.filter(func(r): return r[0] == nemes)[0][1]
	ok(nemes_row.any(func(d): return d[0] == null) and not nemes_row.any(func(d): return d[0] == icor), "a unit you can't make out rolls as '?'")
	ok(not nemes_row.any(func(d): return d[0] == unit("Siren")), "nor does the Siren's persona slip: its side isn't shown")
	h._transition(nemes, false)
	ok(h.get_node("%BandTitle").text == "Nemes" and h.get_node("%BandSub").text.begins_with("Their turn"), "the turn change names the side")
	h.free()


func test_clover_bar() -> void:
	stage(lancin, {v(1): Vector2i(1, 2), v(3): Vector2i(8, 2)})
	var h := await hud(v(1))
	h.select(v(1))
	h._refresh()
	var c := h.bar.get_child(4) as SkillSlot
	ok(h.bar.get_child_count() == 5 and c.clover and c.works, "a lucky leader: 4 slots and a working clover fifth")
	ok(not (h.bar.get_child(3) as SkillSlot).clover and "Clover slot" in c.tooltip_text, "only the fifth; it says what it is")
	v(1).afflict(effect("luck", -1), 3)
	h._refresh()
	ok(h.bar.get_child_count() == 4, "luck gone, nothing in it: hidden")
	v(1).timed.clear()
	ok(v(1).bar_place(strike, 4), "Strike moved into it")
	v(1).afflict(effect("luck", -1), 3)
	h._refresh()
	ok(h.bar.get_child_count() == 4 and v(1).hotbar[4] == strike, "luck gone with a skill in it: the slot's gone too, but remembers it")
	h.use_slot(4)
	ok(h.armed == null and h._note == SkillSlot.NO_LUCK, "and it can't be used: %s" % h._note)
	v(1).timed.clear()
	h._refresh()
	c = h.bar.get_child(4) as SkillSlot
	ok(h.bar.get_child_count() == 5 and c.clover and c.works and c.skill == strike, "lucky again: back, with Strike in it")
	v(1).bar_clear(4)
	b.end_turn()
	h._on_dropped(4, strike, -1)
	ok(v(1).hotbar[4] == null and "own turn" in h._note, "filled only on its own turn: %s" % h._note)
	h.free()


func test_attack_feedback() -> void:
	stage(lancin, {v(1): Vector2i(4, 3), v(3): Vector2i(5, 3)})
	v(3).armor = bulwark()
	var h := await hud(v(1))
	h.select(v(1))
	h._refresh()
	ok(h._info(v(1)).rows.any(func(r): return r[0] == "DF" and r[1] == "2") and h._info(v(1)).trims.is_empty(), "the card shows Defense: 2, the number alone (no armor, no icon for it)")
	ok(h._info(v(3)).rows.any(func(r): return r[0] == "DF" and r[1] == "20") and h._info(v(3)).trims.any(func(t): return t[1] == "Bulwark"), "...and a foe's it can make out: 20, the Bulwark an icon of its own (not repeated in the number's line)")
	h.use_slot(0)
	h.hover_cell(Vector2i(5, 3))
	h.tick_confirm(1.0)
	ok(h.odds(h.hovered) == &"unlikely" and "to hit" not in h.tip_label.text, "faint brackets against Defense 20, no number")
	h.show_odds = true
	h._update_tip()
	ok("10% to hit" in h.tip_label.text, "Alt held: the exact chance, 10%% (%s)" % h.tip_label.text)
	h.show_odds = false
	var rolled := []
	b.attacked.connect(func(_c, _t, d20: int, _total, _def): rolled.append(d20))
	h.click(Vector2i(5, 3))
	var text := h.log_box.get_parsed_text()
	ok(rolled.size() == 1, "one attack roll")
	if rolled[0] == 20:
		ok("(nat 20)" in text, "a natural 20 is logged: %s" % text)
	else:
		ok("(%d vs 20)" % (rolled[0] + 1) in text, "the roll is logged against Defense: %s" % text)
		ok((" -x> " in text) == (rolled[0] < 19), "and whether it missed: -x> or -->")
	h.free()


# The forecast says when a planned attack lands on a foe's flank or rear, by the way it faces and where the
# attacker would stand (HUD.aspect; docs/plans/facing.md): nothing from the front, nothing for a skill that
# doesn't attack.
func test_forecast_side() -> void:
	stage(lancin, {v(1): Vector2i(4, 3), v(3): Vector2i(5, 3)})
	var h := await hud(v(1))
	v(3).facing = Vector2(-1, 0)  # toward the striker
	h.hover_cell(Vector2i(5, 3))
	ok(h.aspect.is_empty(), "from the front: no cue (%s)" % h.aspect)
	v(3).facing = Vector2(0, 1)
	h._replan()
	ok(h.aspect.get("side") == &"flank" and h.aspect.unit == v(3), "from its side: flank (%s)" % h.aspect)
	v(3).facing = Vector2(1, 0)
	h._replan()
	ok(h.aspect.get("side") == &"rear", "from behind: rear (%s)" % h.aspect)
	var it := {kind = &"use", ready = true, unit = v(1), skill = strike, target = v(3), dest = Vector2i(6, 3)}
	ok(h._aspect(it).is_empty(), "walking round to its front first: no cue")
	it.skill = load("res://Skills/first_aid.tres")
	it.dest = v(1).cell
	ok(h._aspect(it).is_empty(), "a skill that doesn't attack: no cue")
	h.free()


# A save in place of the roll (Haluca): its brackets and Alt's number are the chance it wins its check
# (Battle.hit_chance() -> skill_odds(), the one check helper; docs/plans/checks.md).
func test_check_odds() -> void:
	var haluca: Skill = load("res://Skills/haluca.tres")
	stage(lancin, {v(1): Vector2i(4, 3), v(3): Vector2i(5, 3)})
	v(1).charisma = 20
	v(1).learned.append(slot(haluca, 1)); v(1).sync_bar()
	v(1).refresh()
	v(3).wisdom = 1
	var h := await hud(v(1))
	var it := {kind = &"use", unit = v(1), skill = haluca, target = v(3)}
	var p := Battle.hit_chance(v(1), haluca, v(3), b)
	ok(p > 0.9 and p < 1.0 and is_equal_approx(p, Battle.skill_odds(v(1), haluca, v(3), b)), "its chance is its save's odds: cha 5 + rank 1 vs wis -5 (%.3f)" % p)
	ok(h.odds(it) == &"likely", "solid brackets (%s)" % h.odds(it))
	v(3).wisdom = 30
	v(1).charisma = 4
	ok(h.odds(it) == &"unlikely", "faint against a wise foe (%.3f)" % Battle.hit_chance(v(1), haluca, v(3), b))
	h.hovered = it
	h.hover = Vector2i(5, 3)
	h.show_odds = true
	h._update_tip()
	ok("to win" in h.tip_label.text and "to hit" not in h.tip_label.text, "Alt: the chance to win its check (%s)" % h.tip_label.text)
	h.free()


# Level Down's bar and investigating are forecast too (Behaviours/level_drain.gd odds(), seen_odds()): brackets and Alt's
# "N% to win" on a foe; "N% to be seen through" over the unit a hiding skill is used on, by the foes in sight.
func test_forecast_bar_and_sight() -> void:
	var down: Skill = load("res://Skills/level_down.tres")
	var hide: Skill = load("res://Skills/hide.tres")
	stage(lancin, {v(1): Vector2i(4, 3), v(3): Vector2i(5, 3)})
	v(1).learned.append(slot(down, 2)); v(1).sync_bar()
	v(1).learned.append(slot(hide, 1)); v(1).sync_bar()
	v(1).charisma = 20
	v(1).refresh()
	var h := await hud(v(1))
	var it := {kind = &"use", unit = v(1), skill = down, target = v(3)}
	ok(h.odds(it) != &"" and h.odds(it) != &"unknown", "a bracket for Level Down (%s)" % h.odds(it))
	h.hovered = it
	h.hover = Vector2i(5, 3)
	h.show_odds = true
	h._update_tip()
	ok("to win" in h.tip_label.text, "Alt: its chance (%s)" % h.tip_label.text)
	ok(not ("seen through" in h.tip_label.text), "no sight line on a foe")
	v(3).wisdom = 20
	var eyes := {kind = &"use", unit = v(1), skill = hide, target = v(1)}
	h.hovered = eyes
	h.hover = v(1).cell
	h._update_tip()
	var seen := h._seen(eyes, v(1))
	ok(seen > 0 and seen == roundi(Battle.seen_odds(v(1), hide, v(1), [v(3)] as Array[Unit], b) * 100.0) and "%d%% to be seen through" % seen in h.tip_label.text, "the foe it can make out: %d%% (%s)" % [seen, h.tip_label.text])
	h.free()


func test_hidden_defense() -> void:
	average_eyes()
	stage(lancin, {v(1): Vector2i(4, 3), v(3): Vector2i(5, 3)})
	v(3).afflict(effect("concealment", 1), 9)
	var h := await hud(v(1))
	h.select(v(1))
	h._refresh()
	ok(h.view(v(3)).net < 0 and not h._info(v(3)).rows.any(func(r): return r[0] == "DF"), "a foe it can't identify: no Defense on the card")
	ok(h.odds({kind = &"use", unit = v(1), skill = strike, target = v(3)}) == &"unknown", "nor a chance to hit: its brackets waver")
	h.free()


# docs/plans/ai-tuning.md. A liar's Defense is mirrored in its Read (Perception._lie()); the AI's hit chance, the HUD's
# odds (HUD.odds(): through Read.believed(), and a lied faction takes no odds at all), its card and its log's roll all read that one number, so they agree on what is believed.
func test_a_lied_defense_is_believed() -> void:
	stage(lancin, {v(1): Vector2i(4, 3), v(3): Vector2i(5, 3)})
	v(3).afflict(effect("trickery", 20), 99)
	var h := await hud(v(1))
	var truth := v(3).defense()
	var r := h.view(v(3))
	var lie := maxi(Perception.MIRROR - truth, 0)
	ok(r.twist == 1.0 and lie != truth and r.defense == lie, "the read has the mirrored Defense (%s, true %d)" % [r.defense, truth])
	var chance := AI._chance(v(1), strike, r, b, v(3))
	ok(is_equal_approx(chance, Battle.hit_chance(v(1), strike, v(3), b, lie, v(1))) and not is_equal_approx(chance, Battle.hit_chance(v(1), strike, v(3), b)), "the AI's chance is the liar's: %.2f, not the true %.2f" % [chance, Battle.hit_chance(v(1), strike, v(3), b)])
	ok(h._info(v(3)).rows.any(func(x): return x[0] == "DF" and str(x[1]) == str(lie)), "the card shows it")
	ok(h._roll_text({total = 15, defense = truth + 1, crit = false}, v(3)).contains("15 vs %d" % (lie + 1)), "and the log's roll, with the roll's own tags carried over")
	h.free()


# A roll made under friction (Unit.friction: a use that loops, Battle.loops()) is named on its log line and floats a note over its caster; one
# made without it is as it was. (A chase's chain is seeded by hand: the first roll is already past its free rolls.)
func test_friction_named() -> void:
	stage(lancin, {v(1): Vector2i(4, 3), v(3): Vector2i(5, 3)})
	soak(v(3))
	var h := await hud(v(1))
	var rubs := []
	b.attack_rolled.connect(func(_c, _t, r: Check.Roll): rubs.append(r.friction))
	b.interrupter = v(1)
	b._interrupt_chain = {Battle.FRICTION: [0, 1]}
	b.cast(v(1), strike, v(3))
	b.interrupter = null
	b._interrupt_chain = {}
	var text := h.log_box.get_parsed_text()
	ok(rubs == [2] and "(friction: disadvantage, -2)" in text, "a roll at friction 2 says so in the log (%s, %s)" % [rubs, text])
	ok(h.overlay.top.get_children().any(func(f): return f is Label and f.text == "Friction -2"), "and floats it")
	b.cast(v(1), strike, v(3))
	ok(rubs[1] == 0 and text.count("friction") == 1 and h.log_box.get_parsed_text().count("friction") == 1, "a plain roll doesn't")
	h.free()


func shrike() -> Unit:
	var u := b.starter({faction = lancin, role = load("res://Roles/adventurer.tres"), name = "Shrike"})
	b.get_node("Units").add_child(u)
	return u


func test_adventurer_skills_screen() -> void:
	var u := shrike()
	stage(lancin, {u: Vector2i(1, 2), v(3): Vector2i(8, 2)})
	var h := await hud(u)
	var igna: Skill = load("res://Skills/igna.tres")
	var sola: Skill = load("res://Skills/sola.tres")
	var hazard: Skill = load("res://Skills/hazard_expert.tres")
	h.toggle_skills()
	await tree.process_frame
	var w: SkillWheel = h.get_node("%Wheel")
	ok(w.is_visible_in_tree() and not h.get_node("%TreeScroll").visible and h.skills.detail.visible,
			"the Adventurer's own tab: a wheel")
	h.skills.show_tab(2)  # a grid tab: its scroll keeps a height of its own (the VScroll'd column gave it none: blank tree)
	await tree.process_frame
	await tree.process_frame
	ok(h.get_node("%TreeScroll").visible and h.get_node("%TreeScroll").size.y >= 100.0, "a grid tab shows its tree (%s)" % h.get_node("%TreeScroll").size)
	ok(h.skills.grid.custom_minimum_size.y - h.skills.grid.row_y(0) - SkillGrid.BOX.y >= SkillGrid.BASE + SkillGrid.PAD + SkillGrid.BAR, "the grid keeps room under its T1 row for the scroll bar")
	var sc: ScrollContainer = h.get_node("%TreeScroll")
	ok(sc.scroll_vertical == 0 and h.skills.grid.open_y() < 0.0, "nothing learned on it: opens at the top (%d)" % sc.scroll_vertical)
	h.skills.show_tab(0)
	await tree.process_frame
	ok(w.tab.roots.reduce(func(all: Array, r: SkillRoot): return all + r.skills(), [w.tab.center] + w.tab.core).all(func(s: Skill): return s in w.skills()) and w.spot(load("res://Skills/skill_slot.tres")).is_equal_approx(w.size / 2.0),
			"every skill on it (%d), Skill Slot +1 at the centre; Strike is the General tree's" % w.skills().size())
	ok(h.get_node("%WheelTabs").get_children().map(func(x: Button): return x.text) == ["CLASS · ADVENTURER", "PATH · ACTUALIZATION", "CLASS · STARBUILDING ??", "SPECIES · HUMAN", "GENERAL", "GENERAL · MARTIAL", "GENERAL · SPECIALIST", "GENERAL · CASTER", "GENERAL · JOURNEYMAN"],
			"its own tab, its species', then all three general trees and the base one, on the far right")
	ok(h.skills.picked == load("res://Skills/skill_slot.tres") and h.skills.detail.title_label.text == "Skill Slot +1" and h.skills.detail.state_label.text == "T1",
			"Skill Slot +1 shows first: the centre, the first it can learn")
	h.skills.pick(hex)
	ok(h.skills.picked == hex and h.skills.detail.title_label.text == "Hex" and h.skills.detail.state_label.text == "T1", "Hex next")
	var act: CostButton = h.skills.detail.act
	ok(act.text == "Unlock" and act.cost == 1 and act.disabled and act.tooltip_text == "", "no point yet: greyed, its square unlit, no sentence saying so (%s)" % act.text)
	var spec: Array = h.skills.detail.spec.get_children().map(func(c: Control): return (c.get_child(0) as RichTextLabel).get_parsed_text())
	ok(spec == ["Foe", "range 5", "4 AP", "2 cost"], "its spec as chips: target, range, AP, cost (%s)" % [spec])
	u.skill_points = 3
	h._refresh()
	ok(not act.disabled, "a point: it can be unlocked")
	act.pressed.emit()
	h._refresh()
	ok(u.rank(hex) == 1 and u.skill_points == 2 and "learns Hex" in h.log_box.get_parsed_text(), "unlocked from the detail column")
	ok(h.skills.detail.title_label.text == "Hex I" and act.text == "Rank II" and act.cost == 2 and not act.disabled, "then it can go up a rank, for 2")
	act.pressed.emit()
	h._refresh()
	ok(u.rank(hex) == 2 and u.skill_points == 0 and "raises Hex to rank II" in h.log_box.get_parsed_text(), "rank II")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = w.spot(sola)
	w._gui_input(click)
	ok(h.skills.picked == sola and w.selected == sola and h.skills.detail.title_label.text == "Sola", "clicking a skill on the wheel shows it")
	ok("On an ally" in h.skills.detail.text_label.get_parsed_text() and "Ally or foe" not in h.skills.detail.text_label.get_parsed_text(),
			"with what it does - its spec shown apart")
	ok("[color=#eba25e]int mod[/color]" in h.skills.detail.text_label.text, "Sola's damage mod is the caster's: offense, orange")
	h.skills.pick(hazard)
	ok(h.skills.detail.state_label.text == "T2 · Learn Snare first" and act.disabled, "Hazard Expert: tier 2, after Snare")
	var stub: Skill = load("res://Skills/trade_skills.tres")
	h.skills.pick(stub)
	ok(h.skills.detail.state_label.text == "T1 · Not built yet. Waits on open questions 2 and 11 (todo.md)" and not act.visible
			and h.skills.detail.text_label.get_parsed_text() == stub.plan, "a stub: the question it waits on, and its plan (%s)" % h.skills.detail.state_label.text)
	ok(w._get_tooltip(w.spot(stub)).begins_with("Trade Skills · T1\n") and "Waits on open questions 2 and 11" in w._get_tooltip(w.spot(stub)) and w._get_tooltip(Vector2(-50, -50)) == "", "the wheel's tooltips")
	ok(w.state_of(stub) == &"stub" and w.state_of(hex) == &"learned" and w.state_of(sola) == &"open" and w.state_of(hazard) == &"locked",
			"how each is drawn")
	h._refresh()
	ok(h.skills.picked == stub, "the pick survives a refresh")
	h.skills.show_tab(2)
	await tree.process_frame
	var first: Skill = h.skills.grid.skills().filter(func(s: Skill): return h.skills.grid.state_of(s) == &"open").front()
	u.skill_points = 9
	ok(u.unlock(first), "learned %s" % first.name)
	h.skills.show_tab(0)
	h.skills.show_tab(2)
	await tree.process_frame
	await tree.process_frame
	ok(h.skills.grid.open_y() > 0.0 and sc.scroll_vertical == clampi(ceili(h.skills.grid.open_y() + SkillGrid.BAR - sc.size.y), 0, int(sc.get_v_scroll_bar().max_value)),
			"a learned skill: opens with its tier row at the bottom of the view (%d)" % sc.scroll_vertical)
	h.free()


func test_dual_spell_ui() -> void:
	var u := roomy(shrike())
	stage(lancin, {u: Vector2i(4, 3), v(1): Vector2i(5, 3), v(3): Vector2i(4, 4)})
	var sola: Skill = load("res://Skills/sola.tres")
	u.skill_points = 1
	u.unlock(sola)
	var h := await hud(u)
	h.select(u)
	h._refresh()
	h.use_slot(1)
	h._refresh()
	ok(h.armed == sola and v(1) in h.marked and v(3) in h.marked, "Sola armed: an ally and a foe in reach are both targets")
	h.hover_cell(Vector2i(5, 3))
	ok(h.spend.get(&"ap") == 3.0 and h.spend.get(&"energy") == 2.0 and h.hurt.is_empty() and h.odds(h.hovered) == &"", "on the ally: its cost drains, no odds or harm (%s)" % h.spend)
	h.hover_cell(Vector2i(4, 4))
	h.tick_confirm(1.0)
	ok(h.odds(h.hovered) != &"" and h.hurt.lo == 4 and h.hurt.hi == 7, "on the foe: odds brackets, and 4-7 off its HP (1d4 + int mod 3) (%s)" % h.hurt)
	h.click(Vector2i(5, 3))
	ok(v(1).stat(&"persona") == 1.0 and h.slot == 0, "clicked on the ally: it gets the persona")
	h.free()


func test_typed_slot_bar() -> void:
	var u := shrike()
	stage(lancin, {u: Vector2i(4, 3), v(3): Vector2i(8, 6)})
	var sola: Skill = load("res://Skills/sola.tres")
	u.skill_points = 10
	for i in [1, 2, 3]:
		u.bar_clear(i)  # its starting passives off, for room
	for k in ["sola", "nadira", "astera"]:
		u.unlock(load("res://Skills/%s.tres" % k))
	u.bar_clear(3)  # Astera too: the capstone takes the last sure slot, and auto-equip puts Astera in its Magic slot
	u.unlock(load("res://Skills/magic_slot.tres"))
	var h := await hud(u)
	h.select(u)
	h._refresh()
	var m := h.bar.get_child(4) as SkillSlot
	ok(h.bar.get_child_count() == 5 and m.kind == &"magical" and "Magic slot: holds only magic skills" in m.tooltip_text,
			"a Magic slot on the bar; the unlucky clover slot after it is hidden")
	h._on_dropped(4, strike, 0)
	ok(u.hotbar[4] != strike and h._note == "Magic slots hold only magic skills", "Strike won't go in (%s)" % h._note)
	h._on_dropped(4, sola, 1)
	ok(u.hotbar[4] == sola and u.hotbar[1] == load("res://Skills/astera.tres"), "Sola will, swapping with Astera")
	h.free()


# The leader is selected from the first frame (preparation too); Esc steps back to it, then deselects, and the left bar fades;
# the reset key (backslash): a short press asks the camera for the battle view, a long one closes every window first.
func test_default_selection_and_reset_key() -> void:
	stage(lancin, {v(1): Vector2i(1, 2), v(3): Vector2i(8, 2)})
	var h := await hud(v(1))
	ok(h.selected == v(1), "the leader is selected by default (in preparation, before any click)")
	h.select(v(3))
	h.cancel()
	ok(h.selected == v(1), "Esc from another unit goes back to the leader")
	h.cancel()
	ok(h.selected == null, "Esc again unselects")
	var left := h.get_node("Root/Left") as Control
	var rest := h.left_rect()
	for i in 60:
		h._fade_left(0.1)
	var half: Array[Control] = h.unit_half()
	ok(half.has(h.get_node("%Hotbar")) and not half.has(h.end_button) and half.all(func(c: Control) -> bool: return c.modulate.a < 0.01 and c.mouse_behavior_recursive == Control.MOUSE_BEHAVIOR_DISABLED),
			"with nothing selected the bar's unit half fades out and takes no clicks")
	ok(left.modulate.a == 1.0 and h.left_rect() == rest and h.end_button.is_visible_in_tree(), "the bar stays; End turn and the turn order, in their own corner, stay too")
	h.select(null)
	h._fade_left(0.1)
	ok(h.selected == v(1) and half[0].modulate.a > 0.0 and half[0].modulate.a < 1.0, "select(null) is the leader; the half fades back in")
	for i in 40:
		h._fade_left(0.1)
	ok(is_equal_approx(half[0].modulate.a, 1.0) and half[0].mouse_behavior_recursive == Control.MOUSE_BEHAVIOR_INHERITED, "then settles opaque")
	var asked := []
	h.view_reset_asked.connect(func() -> void: asked.append(1))
	h.reset_key(true)
	h._tick_reset(0.1)
	h.reset_key(false)
	ok(asked.size() == 1, "a short press asks for the battle view")
	h.toggle_settings()
	h.aim = true
	h.reset_key(true)
	h._tick_reset(CameraTuning.current().reset_hold)
	ok(asked.size() == 2 and not h._panel_open() and not h.aiming(), "held long: every window closed, the aim stepped back from, the view asked for")
	h.reset_key(false)
	ok(asked.size() == 2, "...and the release after a long press asks for nothing more")
	h.free()


func test_hide_ui() -> void:
	var hide: Skill = load("res://Skills/hide.tres")
	v(1).learned.append(slot(hide)); v(1).sync_bar()
	v(1).hotbar[1] = hide
	stage(lancin, {v(1): Vector2i(1, 1), v(3): Vector2i(8, 6)})
	var h := await hud(v(1))
	h.select(v(1))
	h.use_slot(1)
	ok(hide.effects[0] not in v(1).timed and h.armed == hide, "Hide's key selects it, previewed")
	h.use_slot(1)
	ok(hide.effects[0] in v(1).timed and h.slot == 0, "the key again uses it: no target to pick")
	var text := h.log_box.get_parsed_text()
	var look := text.find(" investigates ")
	ok(text.find(" Hide I\n") >= 0 and look > text.find(" Hide I\n") and (" investigates --> " in text or " investigates -x> " in text),
			"logged, then the watcher's investigation (%s)" % text)
	ok(h.why_not(v(1), hide, v(2)) == "Hide is used on oneself", "not on others")
	h.free()


func test_self_evaluation_ui() -> void:
	var clever: Skill = load("res://Skills/clever_disguise.tres")
	v(1).learned.append(slot(clever)); v(1).sync_bar()
	v(1).hotbar[1] = clever
	v(1).intelligence = 16  # its own numbers: Perception.details()
	stage(lancin, {v(1): Vector2i(1, 1), v(3): Vector2i(8, 6)})
	var h := await hud(v(1))
	h.select(v(1))
	h.use_slot(1)
	h.click(v(1).cell)  # a click on itself uses the selected self skill, as a second press does
	ok(RegEx.create_from_string(r"investigates -[-x]> \S+ \(\d+\)").search(h.log_box.get_parsed_text()) != null, "its own roll stays unknown: dropped (%s)" % h.log_box.get_parsed_text())
	var icons := h.effect_icons(v(1))
	ok(icons.size() == 1 and icons[0][0] == "CD" and icons[0][1] == HUD.FRIEND and icons[0][3] == "" and "Clever Disguise\nTrickery: +1 · 2 turns left" in icons[0][2],
			"an icon for the disguise, with no roll on it (%s)" % [icons])
	v(1).learned.append(slot(load("res://Skills/self_evaluation.tres"))); v(1).sync_bar()
	v(1).refresh()
	var floats := h.overlay.top.get_child_count()
	h.use_slot(1)
	h.use_slot(1)
	var a: Unit.Applied = v(1).timed[clever.effects[0]]
	ok(h.overlay.top.get_child_count() == floats + 1, "with Self-evaluation, the roll pops up over it")
	ok(" vs %d)" % a.roll in h.log_box.get_parsed_text(), "and the log has it")
	icons = h.effect_icons(v(1))
	ok(icons[0][3] == str(a.roll) and "Rolled %d" % a.roll in icons[0][2], "and its icon is labelled with it (%s)" % [icons])
	h._refresh()
	var card: UnitCard = h.card
	var marks := card.effects.get_children().filter(func(c: Node) -> bool: return c is PanelContainer)  # (the chips' row: effects follow the chips)
	ok(card.effects.visible and marks.size() == 1 and marks[0].get_child(0).get_child(1).text == str(a.roll),
			"on the card: the disguise's icon, its roll in the corner")
	v(1).afflict(load("res://Effects/jammed.tres"), 2)
	var jm: Array = h.effect_icons(v(1)).filter(func(i: Array) -> bool: return not i[0].begins_with("C"))
	ok(jm.size() == 1 and jm[0][0] == "Ja ??", "a made-up condition's chip keeps its ?? (%s)" % [jm])
	h.free()


func test_tabbed_skills_screen() -> void:
	var rogue: Role = load("res://Roles/rogue.tres")
	var hide: Skill = load("res://Skills/hide.tres")
	var u := b.starter({faction = lancin, role = rogue, name = "Wren"})
	b.get_node("Units").add_child(u)
	stage(lancin, {u: Vector2i(1, 2), v(3): Vector2i(8, 2)})
	var h := await hud(u)
	h.toggle_skills()
	await tree.process_frame
	var g: SkillGrid = h.get_node("%Grid")
	var tabs: HFlowContainer = h.get_node("%WheelTabs")
	var names: Array = tabs.get_children().map(func(x: Button): return x.text)
	ok(names.size() == h.skills.tabs().size() and names[0].begins_with("CLASS") and names.any(func(n: String): return n.begins_with("SPECIES")) and "GENERAL" in names and names.size() >= 5,
			"browser tabs: a tab per part of its tree, its species', then the general trees a Rogue gets (%s)" % [names])
	ok(h.skills.view() == g and g.skills().size() >= 3 and load("res://Skills/wary.tres") in g.skills() and load("res://Skills/backstab.tres") in g.skills() and strike not in g.skills(), "its own tab holds its class's skills (Strike is on the General tab)")
	(tabs.get_child(1) as Button).pressed.emit()
	var snare: Skill = load("res://Skills/snare.tres")
	var hazard: Skill = load("res://Skills/hazard_expert.tres")
	var move: Skill = load("res://Skills/move_plus_one.tres")
	ok(h.skills.tab == 1 and hide in g.skills() and snare in g.skills() and move in g.skills(), "Calling: Freedom: Hide, Snare, Move +1...")
	ok(g.spot(move).y > g.spot(snare).y and g.spot(snare).y > g.spot(hazard).y, "tier 0 (Move +1, a starting skill) at the bottom, then up: Snare (I), Hazard Expert (II)")
	ok(h.skills.picked in g.skills() and (tabs.get_child(1) as Button).button_pressed, "picking from the tab shown")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = g.spot(snare)
	g._gui_input(click)
	ok(h.skills.picked == snare and h.skills.detail.title_label.text == "Snare", "clicking a skill shows it in the footer")
	ok(g._get_tooltip(g.spot(snare)).begins_with("Snare · T1"), "with a tooltip")
	h._refresh()
	ok(h.skills.tab == 1, "the tab holds through a refresh")
	h.free()


func test_default_orders() -> void:
	var icor := unit("Icor")
	var u := v(1)  # leader
	var ally := v(2)
	u.charisma = 10  # cha mod 0: can't convey complex strategy -> intent orders
	for i in ally.hotbar.size():
		ally.hotbar[i] = null
	if ally.rank(strike) == 0:
		ally.learned.append(slot(strike)); ally.sync_bar()
	ally.hotbar[0] = strike
	stage(lancin, {u: Vector2i(2, 2), ally: Vector2i(2, 3), icor: Vector2i(3, 3)})
	var h := await hud(u)
	ok(h.uses_intents(ally) and not h.uses_intents(u), "a cha-0 leader directs the ally only by intent; itself it commands fully")
	ok(h.intent_options(ally).map(func(o: Array): return o[0]) == [&"attack"],
			"only ATTACK shows: the ally has an offensive skill, no defensive or support")
	var hp := icor.hp
	ok(h.issue_intent(ally, &"attack") and icor.hp < hp and ally in h.command.ordered,
			"ATTACK: the ally takes its turn striking the nearby foe, and is now commanded")
	u.wisdom = 2  # wis mod -4
	ally.charisma = 4  # cha mod -3: read -7, the commander is guessing
	ally.refresh()  # a fresh turn's AP, so ATTACK is affordable again
	h.command.new_turn()  # and orders: a cha-0 leader gives an ally one a turn
	var opts := h.intent_options(ally)
	ok(opts.size() == 3 and opts.all(func(o: Array): return o[2]), "guessing (read <= -5): all three intents show, each with a '?'")
	ok(opts[0][0] == &"attack" and opts[0][1] and not opts[1][1] and not opts[2][1], "...ATTACK eligible (it has Strike), DEFEND and HELP not")
	ok(not h.issue_intent(ally, &"defend") and ally in h.command.locked and not h.command.can_order(ally),
			"picking one it can't carry out wastes the order and locks commanding it this turn")
	h.free()


func test_layer_pane() -> void:
	stage(lancin, {v(1): Vector2i(1, 2)})
	b.lay_layer(Vector2i(4, 3), load("res://Terrain/leaves.tres"))
	var h := await hud(v(1))
	h.hover_cell(Vector2i(4, 3))
	var lines: Array = h.get_node("%TileLines").get_children().map(func(l): return l.get_parsed_text())
	ok(h.get_node("%TileName").text == "Leaves" and lines[0] == "Leaves: Lets through, Obscuring, Cover, Flammable, Windswept" and lines[-1] == "?",
			"leaves: their traits by term, and a '?' - what's under them can't be made out (%s)" % [lines])
	b.lay_layer(Vector2i(6, 3), Battle.STARTILE)
	b.expose(Vector2i(6, 3), [&"blunt"] as Array[StringName], v(1))
	b.top_layer(Vector2i(6, 3)).repair_goal = 3
	b.top_layer(Vector2i(6, 3)).repairing = 1
	h.hover_cell(Vector2i(6, 3))
	lines = h.get_node("%TileLines").get_children().map(func(l): return l.get_parsed_text())
	ok(lines.has("Repairing: 1/3") and lines[0].begins_with("Cracked Startile: Lets through, Brittle, Unstable"), "a cracked startile mending (%s)" % [lines])
	var src := Vector2i(7, 3)
	b.lay_star(src, Battle.STARTILE, v(1), 1)
	h.hover_cell(src)
	var notes: Array = h.get_node("%TileNotes").get_children().map(func(l): return l.get_parsed_text())
	ok(notes.size() == 1 and not "% full" in notes[0], "an uncharged source isn't '0%% full' (%s)" % [notes])
	var dust := Vector2i(8, 3)
	var plain := h._tile_icon(dust)
	b.lay_layer(dust, load("res://Terrain/stardust.tres"))
	ok(h._tile_icon(dust).get_image().get_data() != plain.get_image().get_data(), "a Stardust tile's swatch is the ground with the stardust on it")
	h.free()


# Signal on the hovered tile (shown on star flooring or where it reaches), and a sealed pool's locked end: a row on
# the info card and a share of its bar.
func test_signal_and_lock() -> void:
	stage(lancin, {v(1): Vector2i(1, 2)})
	var g := Vector2i(6, 6)
	b.lay_layer(g, load("res://Terrain/generator.tres"))
	b.charge[g] = Battle.STAR_CAPACITY
	var h := await hud(v(1))
	var read := func(c: Vector2i) -> Array:
		h.hover_cell(c)
		return h.get_node("%TileLines").get_children().map(func(l): return l.get_parsed_text())
	ok(read.call(Vector2i(8, 6)).has("Signal: 3"), "in signal: its strength (%s)" % [read.call(Vector2i(8, 6))])
	ok(not read.call(Vector2i(1, 1)).any(func(x: String): return x.begins_with("Signal")), "out of reach: no line")
	var c := Vector2i(6, 3)
	b.lay_layer(c, Battle.STARTILE)
	b.charge.erase(g)
	ok(not read.call(c).any(func(x: String): return x.begins_with("Signal")), "a star tile with no signal reaching it: none (signal -1)")
	v(1).seal(&"energy", 4)
	h._refresh()
	var rows: Array = h._info(v(1)).rows.filter(func(x: Array): return x[0] == "LK")
	ok(rows.size() == 1 and rows[0][1] == "locked 4", "the info row says what is locked (%s)" % [rows])
	ok(is_equal_approx(v(1).energy_bar.get_meta(&"lock"), 4.0 / v(1).max_energy), "the bar marks that share of its end")
	h.free()


# The hover table: a tile walks, a foe is attacked with the first attack from the selected slot
# (wrapping), an ally out of order range plans the leader's walk into range, a support skill selected
# walks up to an ally and uses it, and clicking yourself rests (only that unit's turn) or keeps a channel.
func test_hover_rows() -> void:
	var al := unit("Alabaster")
	var aid: Skill = load("res://Skills/first_aid.tres")
	v(1).learned.append(slot(aid)); v(1).sync_bar()
	v(1).hotbar[1] = aid
	stage(lancin, {v(1): Vector2i(1, 3), v(2): Vector2i(2, 3), al: Vector2i(6, 3), v(3): Vector2i(4, 5), v(4): Vector2i(9, 0)})
	v(1).charisma = 14  # orders reach 2 tiles
	var h := await hud(v(1))
	ok(h.intent(Vector2i(1, 5)).kind == &"walk", "a tile: walk")
	h.use_slot(1)
	var it := h.intent(Vector2i(4, 5))
	ok(it.kind == &"use" and it.skill == strike, "First Aid selected, a foe: the first attack from the slot, wrapping round to Strike")
	ok(h.support_view() and h.glow_of(v(3)) == Unit.Intensity.BARELY, "the support view: foes fall back")
	al.hp = 3
	it = h.intent(Vector2i(6, 3))
	ok(it.kind == &"use" and it.skill == aid and it.dest != v(1).cell and not it.walk.is_empty(), "an ally hurt and out of reach: walk up and use First Aid")
	h.use_slot(0)
	it = h.intent(Vector2i(6, 3))
	ok(h.command_state(al) == &"far" and it.kind == &"command_walk" and Command.tiles(it.dest, al.cell) <= 2, "Strike selected: the leader's walk into order range of it")
	h.click(Vector2i(6, 3))
	ok(h.command.in_range(al) and h.selected == v(1), "clicking it walks there")
	ok(h.intent(Vector2i(6, 3)).kind == &"select", "now in range: a click selects it for orders")
	h.select(v(2))
	ok(h.intent(v(2).cell).kind == &"rest", "an ally yet to act, clicking itself: rest")
	h.click(v(2).cell)
	ok(v(2) in h.command.locked and v(2).activity() == &"rest" and h.command.can_order(v(1)), "it rests: only its own turn ends")
	h.select(v(1))
	ok(h.intent(v(1).cell).kind == &"done", "the leader, having walked: standing down")
	h.free()


# Allies of another faction glow green (HUD.ally_glow), keep full colour and their own faction's trim;
# foes and the player's own side glow in their side's colours. All of it decided in look_of().
func test_allied_glow() -> void:
	var al := unit("Alabaster")
	stage(lancin, {v(1): Vector2i(1, 2), al: Vector2i(1, 4), v(3): Vector2i(8, 2)})
	var friends := Faction.new()
	friends.primary = Color("#3060c0")
	friends.secondary = Color("#203040")
	friends.allies = [lancin]
	al.faction = friends
	var h := await hud(v(1))
	h._refresh()
	var look := h.look_of(al)
	ok(look.tint == h.ally_glow and look.sat == 1.0, "an ally of another faction: green glow, full colour")
	ok(Color(al.glow.modulate, 1.0).is_equal_approx(Color(HUD.ALLY_GLOW, 1.0)), "drawn green (%s)" % al.glow.modulate)
	ok(h.look_of(v(3)).tint == null and h.look_of(v(1)).tint == null, "a foe and your own side keep their side's glow")
	h.free()


# Which way a unit faces shows only to eyes with high wisdom (Unit.HEADING_SIGHT: 14), as its glow leaning
# that way (the glow shader's `heading`), never as a mark drawn on it; the glow's targeting strengths unchanged.
func test_facing_in_the_glow() -> void:
	stage(lancin, {v(1): Vector2i(1, 2), v(3): Vector2i(8, 2)})
	v(3).facing = Vector2(-1, 0)
	var h := await hud(v(1))
	var lean := func(u: Unit) -> Vector2: return u.glow.material.get_shader_parameter(&"heading")
	v(1).wisdom = Difficulty.stat_at(Unit.HEADING_SIGHT) - 1
	h._refresh()
	ok(lean.call(v(3)) == Vector2.ZERO and lean.call(v(1)) == Vector2.ZERO, "a viewer short of high wisdom reads no facing (%s)" % lean.call(v(3)))
	v(1).wisdom = Difficulty.stat_at(Unit.HEADING_SIGHT)
	h._refresh()
	ok(lean.call(v(3)).is_equal_approx(Vector2(-Unit.HEADING, 0)), "at high wisdom the foe's glow leans the way it faces (%s)" % lean.call(v(3)))
	v(3).facing = Vector2(0, 1)
	ok(lean.call(v(3)).is_equal_approx(Vector2(0, Unit.HEADING)), "and follows when it turns (%s)" % lean.call(v(3)))
	ok(v(3).sprite.get_node_or_null("Facing") == null and v(1).sprite.get_node_or_null("Facing") == null, "no arrow on anyone")
	h.free()


# "Will consume": a planned walk drains its movement off the bars and, for a known trap on the way, its
# estimated damage off HP - while the unit has foresight left (its move guesses a turn, spent only by acting on an
# estimate). Out of it the estimate still shows, blurrier (no hard cap for the player: Prediction.spread()); below 0, nothing: it plans as if safe.
func test_will_consume() -> void:
	stage(lancin, {v(1): Vector2i(2, 4), v(3): Vector2i(8, 1)})
	b.revealed[Vector2i(5, 4)] = true  # the trap there, known
	v(1).intelligence = 12  # +1: one estimate a turn
	var h := await hud(v(1))
	h._refresh()
	h.hover_cell(Vector2i(5, 4))  # onto the trap itself: a route would steer round it on the way (path_test)
	ok(h.spend.get(&"unsure") == [&"hp"] and not h.spend.has(&"hp") and h.spend.get(&"move") == 3.0, "a new path's hazard waits on the hover confirm: '?' on HP, the walk's own cost sure (%s)" % h.spend)
	h.tick_confirm(1.0)
	var t := b.terrain(Vector2i(5, 4))
	var avg := t.times * t.dice.x * (t.dice.y + 1) / 2.0 + t.bonus
	ok(h.spend.get(&"move") == 3.0 and is_equal_approx(h.spend.get(&"hp", 0.0), avg) and h.spend.get("estimated", false), "a trap on the way: its average damage drains off HP (%s)" % h.spend)
	var card_hp: Array = h._card_info().rows.filter(func(r): return r[0] == "HP")[0]
	ok(card_hp.size() == 5 and is_equal_approx(card_hp[4], avg), "the card's HP row drains too")
	var sharp: float = h.spend.read.hp.spread
	h.click(Vector2i(5, 4))
	ok(h.foresight(v(1)) == 0 and v(1).cell == Vector2i(5, 4), "acting on it spends its one estimate")
	var plain := h.drain({kind = &"walk", unit = v(1), walk = {path = [Vector2i(5, 4)], costs = [1.0]}})
	ok(plain.get(&"move") == 1.0 and is_equal_approx(plain.get(&"hp", 0.0), avg) and not plain.has("unsure") and plain.read.hp.spread > sharp, "out of foresight: the estimate stays, blurrier (%.2f > %.2f), no '?'" % [plain.read.hp.spread, sharp])
	h.spend = plain
	var info := h._card_info()
	ok(is_equal_approx(info.rows.filter(func(r): return r[0] == "HP")[0][4], avg), "the card's HP row drains the same")
	v(1).intelligence = 8  # -1
	plain = h.drain({kind = &"walk", unit = v(1), walk = {path = [Vector2i(5, 4)], costs = [1.0]}})
	ok(not plain.has(&"hp") and not plain.has("unsure"), "below 0: not even a '?'; the walk looks safe")
	h.free()


func test_forecast_fire_and_wounds() -> void:
	stage(lancin, {v(1): Vector2i(2, 4), v(3): Vector2i(8, 1)})
	b.revealed[Vector2i(5, 4)] = true  # the trap there, known
	var wound := effect("bleed", 1.0)
	wound.dice = Vector2i(1, 4)
	var winded := effect("winded", 2.0)
	var spike: Terrain = b.terrain(Vector2i(5, 4)).duplicate()
	spike.wounds = [wound, winded] as Array[Effect]
	b.snares[Vector2i(5, 4)] = Battle.Snare.new(spike, v(3))
	b._views.clear()
	b.flames[Vector2i(4, 4)] = Battle.Flame.new(v(3), 2)  # fire on the way
	v(1).intelligence = 12
	var h := await hud(v(1))
	var here := h.hazard(v(1), Vector2i(5, 4))
	var dice := spike.times * spike.dice.x * (spike.dice.y + 1) / 2.0 + spike.bonus
	ok(is_equal_approx(here.get(&"hp", 0.0), dice + 2.5) and here.get(&"ap") == 2.0, "a known trap: its dice and its bleed's first tick on HP, winded on AP (%s)" % here)
	var fire := h.hazard(v(1), Vector2i(4, 4))
	ok(is_equal_approx(fire.get(&"hp", 0.0), maxf(4.5 + b.flames[Vector2i(4, 4)].bonus, 1.0)) and fire.size() == 1, "fire: 1d8's average on HP (%s)" % fire)
	ok(h.hazard(v(1), Vector2i(3, 4)).is_empty(), "plain ground: nothing")
	var walk := {path = [Vector2i(3, 4), Vector2i(4, 4), Vector2i(5, 4)], costs = [1.0, 1.0, 1.0]}
	var d := h.drain({kind = &"walk", unit = v(1), walk = walk})
	ok(is_equal_approx(d.get(&"hp", 0.0), here.hp + fire.hp) and d.get(&"ap") == 2.0 and d.estimated and d.move == 3.0, "the walk sums fire and the trap through the one estimate (%s)" % d)
	b.prediction.guess(v(1), Prediction.MOVE, &"another walk")  # its one guess a turn gone
	var blurred := h.drain({kind = &"walk", unit = v(1), walk = walk})
	ok(is_equal_approx(blurred.get(&"hp", 0.0), d.hp) and blurred.ap == 2.0 and not blurred.has("unsure") and blurred.read.hp.spread > d.read.hp.spread and blurred.move == 3.0,
			"out of foresight: the same numbers, blurrier (%s)" % blurred.read.hp)
	h.free()


func test_foresight_stat() -> void:
	stage(lancin, {v(1): Vector2i(2, 4), v(3): Vector2i(8, 1)})
	var u := v(1)
	u.intelligence = 10  # +0
	var h := await hud(u)
	ok(u.stat(&"foresight") == 0.0 and h.foresight_allowance(u) == 0 and h.foresight(u) == 1, "the gate is the int mod; the guesses a turn, the move budget's floor of 1")
	u.afflict(effect("foresight", 2.0), 9)
	ok(h.foresight_allowance(u) == 2 and h.foresight(u) == 3, "an effect raises both")
	b.prediction.guess(u, Prediction.MOVE, &"a walk", 2)
	ok(h.foresight(u) == 2, "and what it has acted on comes off")
	u.intelligence = 6  # -2: the stat lifts the gate to 0, not below
	ok(h.foresight_allowance(u) == 0, "added to the int mod, so it can lift a negative one")
	h.free()


func test_help_order_reads_restores() -> void:
	var heal: Skill = load("res://Skills/heal.tres")
	var u := v(2)
	u.charisma = 10
	for i in u.hotbar.size():
		u.hotbar[i] = null
	u.learned.append(slot(heal, 1)); u.sync_bar()
	u.hotbar[0] = heal
	stage(lancin, {v(1): Vector2i(2, 2), u: Vector2i(2, 3), v(3): Vector2i(8, 1)})
	u.refresh()
	var h := await hud(v(1))
	ok(not heal.serves(&"supportive") and heal.serves(&"supportive", u), "Skill.serves() sees Heal as help, asked of the unit that would cast it")
	ok(u.intent_skill(&"supportive") == heal and u.intent_skill(&"offensive") == null, "so HELP finds it through what it restores")
	ok(h.intent_options(u).any(func(o: Array): return o[0] == &"help" and o[1]), "HELP is offered")
	h.free()


# Every role's skills screen, every tab: the view draws each skill its tab lays out (centre, core, roots)
# once, and nothing else - no tab shows a stale or short count.
func test_every_tab_draws_its_skills() -> void:
	var n := 0
	for f in DirAccess.get_files_at("res://Roles"):
		if not f.ends_with(".tres"):
			continue
		var u := b.starter({faction = lancin, role = load("res://Roles/" + f), name = "T" + f.get_basename()})
		b.get_node("Units").add_child(u)
		stage(lancin, {u: Vector2i(1, 2), v(1): Vector2i(1, 3), v(3): Vector2i(8, 2)})
		var h := await hud(u)
		h.toggle_skills()
		await tree.process_frame
		for i in h.skills.tabs().size():
			h.skills.show_tab(i)  # as a click on its tab does: just the skills screen redraws, not the whole HUD
			var t: SkillTab = h.skills.tabs()[i]
			var want: Array = [t.center] + t.core
			for r: SkillRoot in t.roots:
				if r:
					want += r.skills()
			var seen := {}
			for s in want:
				if s:
					seen[s] = true
			var shown: Array = h.skills.view().skills()
			ok(shown.size() == seen.size() and shown.all(func(s: Skill): return seen.has(s)), "%s / %s: %d skills drawn, %d laid out" % [f, t.name, shown.size(), seen.size()])
			if t.general() and t.grant == &"student":
				ok(load("res://Skills/discipline.tres") in shown and load("res://Skills/cram.tres") in shown, "%s / %s: Student's skills are drawn" % [f, t.name])
			n += 1
		h.free()
	ok(n >= 13, "tabs swept (%d)" % n)


# A glow's size follows the unit's level against the viewer's side's average (Unit.level_reach(), HUD.level_reach()),
# only while the glow isn't targeting; a level up flashes it to Unit.FLASH x.
func test_glow_by_level() -> void:
	for row in [[5, 5.0, 1.0], [10, 5.0, 1.15], [1, 5.0, 0.88], [1, 20.0, 1.0 - Unit.REACH_MAX], [6, 5.0, 1.03], [4, 5.0, 0.97]]:
		ok(is_equal_approx(Unit.level_reach(row[0], row[1]), row[2]), "level %s vs %s: %s" % [row[0], row[1], Unit.level_reach(row[0], row[1])])
	stage(lancin, {v(1): Vector2i(1, 2), v(3): Vector2i(8, 2)})
	v(1).level = 2
	v(3).level = 8
	var h := await hud(v(1))
	var size := func(u: Unit) -> float: return u.glow.material.get_shader_parameter(&"reach")
	var strike: Skill = h.armed
	h.selected = null  # nobody commanded: the foes' glows say nothing but their level
	h.armed = null
	h._refresh()
	var mine := float(b.members(h.command.faction()).map(func(m: Unit): return m.level).reduce(func(a, c): return a + c, 0)) / b.members(h.command.faction()).size()
	ok(is_equal_approx(size.call(v(3)), Unit.level_reach(8, mine)) and size.call(v(3)) > 1.0, "a high-level foe's glow is larger (%s)" % size.call(v(3)))
	h.select(v(1))  # commanding with a skill armed: the foe glows by reach, at its plain size
	h.armed = strike
	h._refresh()
	ok(h.glow_of(v(3)) >= 0 and size.call(v(3)) == 1.0, "while it shows targeting, the size is plain (%s)" % size.call(v(3)))
	v(3).level_up()
	await tree.process_frame
	ok(v(3).glow.material.get_shader_parameter(&"flash") > 1.5, "a level up flashes the glow (%s)" % v(3).glow.material.get_shader_parameter(&"flash"))
	h.free()


# The left panel keeps one column of slots, however many skills and long names there are (it scrolls instead, and names marquee): at
# 16:9 (the 480x270 design) neither the bar nor the band wraps into more columns, and the panel stays slim (the user: "UI is a bit too wide on left side").
func test_left_one_column() -> void:
	stage(lancin, {v(1): Vector2i(4, 3), v(3): Vector2i(5, 3)})
	var u := roomy(v(1), 6)
	var ring := Item.new()
	ring.name = "Ring ??"
	ring.slot = "trinket"
	for lent in ["Hollow Bones ??", "Darkvision ??", "Night Sight ??", "A Very Long Lent Name ??"]:
		var t: Skill = load("res://Skills/darkvision.tres").duplicate()
		t.name = lent
		ring.skills.append(t)
	u.equip(ring)
	var was := tree.root.size
	tree.root.size = Vector2i(480, 270)
	var h := await hud(u)
	h._refresh_bar()
	for i in 4:
		await tree.process_frame
	var band: SlotColumns = h.get_node("%Traits")
	ok(band.get_child_count() >= 4 and h.bar.get_child_count() >= 6, "there is a bar and a band to hold (%d, %d)" % [h.bar.get_child_count(), band.get_child_count()])
	ok(h.bar._plan(h.bar._slots(), 13.0).size() == 1 and band._plan(band._slots(), 13.0).size() == 1, "each stands in one column")
	ok(((h.get_node("Root/Left") as Control)).size.x <= 480.0 * 0.5, "and the panel stays well under half the window (%s of 480)" % (h.get_node("Root/Left") as Control).size.x)
	h.free()
	tree.root.size = was


# F250: the card of a unit its side knows shows its unease as a chip, and its Resolve as a status icon (rank on the corner).
func test_card_unease_and_resolve() -> void:
	stage(lancin, {v(1): Vector2i(5, 6), v(2): Vector2i(6, 6)})
	var h := await hud(v(1))
	var chips := func(u: Unit) -> Array: return h._info(u).chips.map(func(c): return c[0])
	ok(chips.call(v(1)).all(func(c: String): return not c.begins_with("Uneasy")), "calm: no chip")
	v(1).unease = 3.0
	v(2).unease = 2.0
	ok("Uneasy 3" in chips.call(v(1)) and "Uneasy 2" in chips.call(v(2)), "unease shows on the leader's card and an ally's (%s, %s)" % [chips.call(v(1)), chips.call(v(2))])
	b.resolved.gain(v(1), 2)
	var icons: Array = h._info(v(1)).effects
	ok(icons.any(func(i: Array) -> bool: return "Resolve" in i[2] and i[3] == "2"), "Resolve is an icon with its stacks on the corner (%s)" % [icons.map(func(i: Array): return [i[0], i[3]])])
	h.free()


# F239: a hovered siphon lays a loss band on its target's Energy bar, its bounds the lo and hi of Battle.foresee().taken: the sure part, then
# the part it might take on top, off the bar's end and no more than the bar holds; a plain strike lays none.
func test_siphon_band() -> void:
	var transfer: Skill = load("res://Skills/energy_transfer.tres")
	stage(lancin, {v(1): Vector2i(3, 3), v(3): Vector2i(5, 3)})
	v(1).learned.append(slot(transfer, 1))
	v(1).sync_bar()
	sharp(v(1))
	v(3).max_energy = 30
	v(3).energy = 30
	v(3).refresh()
	var h := await hud(v(1))
	h.select(v(1))
	h._refresh()
	h.use_slot(h.selected.hotbar.find(transfer))
	h.hover_cell(Vector2i(5, 3))
	h.tick_confirm(1.0)
	var taken: Dictionary = b.foresee(v(1), transfer, v(3)).taken
	ok(not taken.is_empty() and h.hurt.get("taken") == taken, "the hover carries foresee's taken (%s vs %s)" % [h.hurt.get("taken"), taken])
	var bar := v(3).energy_bar
	bar.size.x = 30.0  # (a bar a pixel an Energy)
	var bands := h.overlay.taken_bands()
	var sure: float = taken.lo
	ok(bands.size() == (2 if taken.hi > taken.lo else 1) and is_equal_approx(bands[0].size.x, sure) and is_equal_approx(bands[0].end.x, v(3).position.x + bar.position.x + bar.value),
			"its band is %s px of the sure part off the bar's end (%s)" % [sure, bands])
	if bands.size() > 1:
		ok(is_equal_approx(bands[1].size.x, taken.hi - taken.lo) and is_equal_approx(bands[1].end.x, bands[0].position.x), "and the rest of the range beside it")
	v(3).energy = 1
	v(3).refresh()
	bands = h.overlay.taken_bands()
	ok(bands.is_empty() or bands[0].size.x <= 1.0 + 0.001, "never more band than the Energy it holds")
	h.use_slot(0)
	h.hover_cell(Vector2i(5, 3))
	h.tick_confirm(1.0)
	ok(h.overlay.taken_bands().is_empty(), "a plain strike lays no band")
	h.free()


# w57: a siphon's band covers every pool it draws on (Energy, then the reserves, by Unit.siphon_order()): one HUD.taken_split() is read by the map's
# bars (Overlay.taken_bands(key)) and by the card of the unit it aims at (a text row, a foe's Energy, gets the numbers).
func test_siphon_reserves() -> void:
	var transfer: Skill = load("res://Skills/energy_transfer.tres")
	var mana: Reserve = load("res://Reserves/mana.tres")
	stage(lancin, {v(1): Vector2i(3, 3), v(3): Vector2i(5, 3)})
	v(1).learned.append(slot(transfer, 1))
	v(1).sync_bar()
	sharp(v(1))
	v(3).max_energy = 30
	v(3).energy = 1
	v(3).reserves[mana] = 20
	v(3).set_store(mana, 10)
	v(3).refresh()
	var h := await hud(v(1))
	h.select(v(1))
	h._refresh()
	h.use_slot(h.selected.hotbar.find(transfer))
	h.hover_cell(Vector2i(5, 3))
	h.tick_confirm(1.0)
	var taken: Dictionary = h.hurt.get("taken", {})
	var split: Dictionary = h.taken_split(v(3))
	ok(not taken.is_empty() and taken.hi > 1 and split.has(&"energy") and split.has(mana), "its Energy goes first, the rest spills to Mana (%s of %s)" % [split, taken])
	ok(split[&"energy"].y == 1.0 and is_equal_approx(split[mana].y, taken.hi - 1.0) and split[mana].x == maxf(taken.lo - 1.0, 0.0), "the most it takes sums to hi, the sure part to lo (%s)" % [split])
	var bar := v(3).reserve_bar
	bar.size.x = 30.0
	var bands: Array[Rect2] = h.overlay.taken_bands(mana)
	ok(not bands.is_empty() and bar.visible and is_equal_approx(bands.back().position.x, v(3).position.x + bar.position.x + (bar.value - split[mana].y) * bar.size.x / bar.max_value), "the Mana bar has its band off its end (%s)" % [bands])
	h.focus(Vector2i(5, 3))
	var rows: Array = h._card_info().rows
	var en: Array = rows.filter(func(r: Array): return r[0] == "EN")[0]
	ok(en.size() > 4 and en[4] == split[&"energy"], "the card of the unit it aims at has the same loss on its Energy row (%s)" % [en])
	h.free()


# w58: once the battle is over the HUD keeps no End turn or Auto (nothing to end or hand over), and the initiative panel's foot says how to skip.
func test_over_hides_orders() -> void:
	stage(lancin, {v(1): Vector2i(3, 3), v(3): Vector2i(5, 3)})
	var h := await hud(v(1))
	h._refresh()
	ok(h.end_button.visible and h.auto_button.visible, "in the fight they show")
	h.battle.phase = Battle.Phase.OVER
	h._refresh()
	ok(not h.end_button.visible and not h.auto_button.visible, "over, they go")
	h.free()


# w59: the end screen names the result, what was gained (XP by unit, spoils named by their icons, one signal) and offers one action: Main menu, the Primary button, focused.
func test_end_screen() -> void:
	stage(lancin, {v(1): Vector2i(3, 3), v(2): Vector2i(3, 4), v(3): Vector2i(5, 3)})
	var h := await hud(v(1))
	var rewards: Array[Item] = [load("res://Items/plate.tres")]
	b.rewards = rewards
	b.gained_xp.emit(v(1), 9, 1, v(3), false)
	b.gained_xp.emit(v(1), 5, 0, v(3), false)
	b.gained_xp.emit(v(2), 3, 0, v(3), false)
	b.gained_xp.emit(v(3), 99, 0, v(1), false)  # (the other side's: not its to see)
	soak(v(3), 1)
	v(3).damage(5)  # the last foe falls: the phase change (deferred) is the HUD's cue
	await tree.process_frame
	await tree.process_frame
	ok(b.phase == Battle.Phase.OVER and h.over.visible, "the end screen opens")
	ok(h.get_node("%OverTitle").text == "Victory" and h.get_node("%OverText").text.contains("XP (level %d) · Villager2 +" % v(1).level) and h.get_node("%OverText").text.begins_with("Lancin holds") and not h.get_node("%OverText").text.contains("Villager3"), "the result, and the XP each of its side's units earned, most first, a level-up marked (%s)" % h.get_node("%OverText").text)
	var row: Node = h.get_node("%OverText").get_parent().get_node_or_null("Spoils")
	ok(row != null and not h.get_node("%OverText").text.contains("Spoils") and row.get_child(0).get_child(row.get_child(0).get_child_count() - 1) is Label, "the spoils are the icons with their names, not a text list as well")
	var go: Button = h.get_node("%MenuButton")
	ok(go.theme_type_variation == &"Primary" and go.has_focus(), "Main menu is the Primary button and holds the focus (a pad has no pointer)")
	h.free()


# Undoing the blow that ended the battle closes the end screen and the battle HUD returns; the spoils it paid go back.
func test_end_screen_undone() -> void:
	b.undo_for = func(_u: Unit) -> bool: return true
	var a := v(1)
	var t := v(3)
	stage(lancin, {a: Vector2i(4, 3), t: Vector2i(5, 3)})
	for u: Unit in b.get_node("Units").get_children():
		if u != a and u != t and u.is_alive():
			u.hp = 0
	var rewards: Array[Item] = [load("res://Items/plate.tres")]
	b.rewards = rewards
	var h := await hud(a)
	var stashed := Game.stash.size()
	for i in 12:
		if not t.is_alive():
			break
		t.hp = 1
		a.ap[0].amount = 99.0
		b.cast(a, strike, t)
	await tree.process_frame
	await tree.process_frame
	ok(b.phase == Battle.Phase.OVER and h.over.visible and Game.stash.size() > stashed, "the last foe fell: the end screen opens, the spoils paid (%s %s %d/%d)" % [Battle.Phase.keys()[b.phase], h.over.visible, Game.stash.size(), stashed])
	var xp_won := 0
	for n: String in h._xp_won:
		xp_won += h._xp_won[n][0]
	ok(xp_won > 0, "the felling credited XP (%d)" % xp_won)
	ok(b.undo_last(a), "the blow is taken back (%s)" % [Battle.Phase.keys()[b.phase]])
	await tree.process_frame
	var xp_left := 0
	for n: String in h._xp_won:
		xp_left += h._xp_won[n][0]
	ok(xp_left < xp_won, "?839: the undone blow's XP leaves the end screen's tally (%d -> %d)" % [xp_won, xp_left])
	ok(b.phase == Battle.Phase.TURNS and not h.over.visible and Game.stash.size() == stashed and h.end_button.visible, "the end screen closes, the spoils go back, the battle HUD returns (%s %s %d %s)" % [Battle.Phase.keys()[b.phase], h.over.visible, Game.stash.size(), h.end_button.visible])
	h.free()


# w57: the unit tip stands beside its tile and never over the left bar, wherever the pointer was last; it keeps no HP line.
func test_tip_place() -> void:
	stage(lancin, {v(1): Vector2i(3, 3), v(3): Vector2i(5, 3)})
	var h := await hud(v(1))
	h.select(v(1))
	h.left_shown = 1.0
	h._mouse = Vector2.ZERO  # (a hover from a look-over or a pad: the pointer is wherever it was)
	h.hover_cell(Vector2i(5, 3))
	h._update_tip()
	h._process(0.0)
	ok(h.tip.visible and "HP" not in h.tip_label.text, "the tip names the unit and leaves its HP to the bar (%s)" % h.tip_label.text)
	var card: Rect2 = h.left_rect()
	var tip := Rect2(h.tip.position, h.tip.size)
	ok(not tip.intersects(card), "it clears the bar (%s): %s" % [card, tip])
	ok(tip.position.x >= h._tile_rect(Vector2i(5, 3)).end.x, "and stands by its tile (%s)" % [tip])
	var under := HUD.tip_place(Rect2(Vector2(10, 100), Vector2(16, 16)), Vector2(40, 20), h._free_rect())
	ok(not Rect2(under, Vector2(40, 20)).intersects(card), "a tile under the card puts its tip at the card's edge (%s)" % [under])
	var tile: Rect2 = h._tile_rect(Vector2i(5, 3))
	var phase: Battle.Phase = h.battle.phase
	h.battle.phase = Battle.Phase.PREP  # (the study cursor is a preparation's)
	h._process(0.0)
	h.battle.phase = phase
	ok(h.study_cursor.visible and tile.grow(16).has_point(h.study_cursor.position), "w58: the study cursor stands by the hovered tile, not the stale pointer (%s, tile %s)" % [h.study_cursor.position, tile])
	h._waits = {1: {t = 0.0, need = 9.0}}
	h._show_ring()
	ok(h.confirm_ring.visible and tile.grow(16).has_point(h.confirm_ring.position), "and so does the confirm ring (%s)" % [h.confirm_ring.position])
	ok(HUD.pointer_at(tile, tile.position + Vector2(2, 2)) == tile.position + Vector2(2, 2), "a pointer over its tile keeps its place")
	h.free()


# F227: a keeper's card chips its Bond and its pet's its loyalty against the cap that Bond sets.
func test_bond_chips() -> void:
	stage(lancin, {v(1): Vector2i(3, 3), v(2): Vector2i(4, 3), v(3): Vector2i(8, 3)})
	v(1).pet = v(2)
	v(2).keeper = v(1)
	v(2).loyalty = 2
	var h := await hud(v(1))
	var chips := func(u: Unit) -> Array: return h._info(u).chips.map(func(c): return c[0])
	ok("Bond 0" in chips.call(v(1)) and "Loyalty 2/%d" % Partners.cap(v(1), v(2)) in chips.call(v(2)), "keeper: Bond; pet: loyalty over its cap (%s | %s)" % [chips.call(v(1)), chips.call(v(2))])
	v(3).keeper = null
	ok(not chips.call(v(3)).any(func(c: String) -> bool: return c.begins_with("Bond") or c.begins_with("Loyalty")), "a unit with no mate has neither")
	h.free()


# F228: a chart in the stash shows the place it is of, and its button says Read (the stash screen in battle); pressing it adds the rank.
func test_chart_in_stash() -> void:
	stage(lancin, {v(1): Vector2i(3, 3), v(3): Vector2i(8, 3)})
	var saved := Game.stash.duplicate()
	var k := "infernal_meadows"
	var chart := Knowledge.chart(load("res://Items/exploration_guide.tres"), k)
	Game.stash.assign([chart, load("res://Items/heart.tres")])
	Game.knowledge = {}
	var h := await hud(v(1))
	h.select(v(1))
	h.toggle_sheet()
	await tree.process_frame
	var labels: Array = h.sheet.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	var buttons: Array = h.sheet.find_children("*", "Button", true, false).map(func(x: Button) -> String: return x.text)
	ok(chart.title() in labels and "Heart" in labels, "the stash names the chart with its place (%s)" % [labels])
	ok(buttons.any(func(t: String) -> bool: return t.begins_with("Read")) and buttons.any(func(t: String) -> bool: return t.begins_with("Use")), "a chart is read, a heart used (%s)" % [buttons])
	h.sheet.find_children("*", "Button", true, false).filter(func(x: Button) -> bool: return x.text.begins_with("Read"))[0].pressed.emit()
	ok(chart not in Game.stash and Knowledge.rank(k, &"monsters") == 1, "pressing Read spends it and adds the rank (%s)" % [Knowledge.rank(k, &"monsters")])
	Game.knowledge = {}
	Game.stash.assign(saved)
	h.free()
