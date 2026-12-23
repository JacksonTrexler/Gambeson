extends Test

# Turn flow in the HUD (w51): the turn ends by itself once no unit of the party can take another order (a short cancellable
# "Ending turn...": HUD.auto_end, HudTuning.auto_end_delay), and a unit that does nothing is no pause for the next (_act_alone()).


# Waits up to `secs` of real time for cond.
func until(cond: Callable, secs: float) -> void:
	var t := Time.get_ticks_msec()
	while not cond.call() and Time.get_ticks_msec() - t < secs * 1000.0:
		await tree.process_frame


func tap(u: Unit) -> void:
	u.ap = [AP.new(0.0, &"")] as Array[AP]


func test_auto_end() -> void:
	var tune := HudTuning.current()
	var delay := tune.auto_end_delay
	tune.auto_end_delay = 0.15
	stage(lancin, {v(1): Vector2i(1, 2), v(2): Vector2i(1, 3), v(3): Vector2i(8, 2)})
	var h := await hud(v(1))
	h.pace = 0.01  # watched, but the opening has been (a paced HUD opens on the initiative roll)
	ok(h.auto_end, "on by default")
	h._check_auto_end()
	ok(h._ending == 0 and h.my_turn(), "someone can still be ordered: nothing starts")
	tap(v(1))
	ok(not h.nothing_to_order(), "the ally can still be ordered")
	tap(v(2))
	ok(h.nothing_to_order(), "nobody can be ordered")
	h.auto_end = false
	h._check_auto_end()
	ok(h._ending == 0, "the setting off: nothing starts")
	h.auto_end = true
	h._check_auto_end()
	h._refresh_buttons()
	ok(h._ending != 0 and h.end_button.text.begins_with("Ending"), "the countdown shows, on End turn")
	var key := InputEventKey.new()
	key.keycode = KEY_A
	key.pressed = true
	h._input(key)
	await until(func(): return false, 0.3)
	ok(h._ending == 0 and b.turn == lancin, "a key cancels it: the turn stays the player's")
	h._check_auto_end()
	await until(func(): return b.turn != lancin, 1.5)
	ok(b.turn == nemes, "left alone, the turn ends")
	tune.auto_end_delay = delay
	h.free()


# AP left is not an order left: a unit with AP it can pay nothing with (no skill on its bar it affords, no step it can walk) is done, as a tapped one is.
func test_unspendable_ap_is_done() -> void:
	stage(lancin, {v(1): Vector2i(1, 2), v(2): Vector2i(1, 3), v(3): Vector2i(8, 2)})
	var h := await hud(v(1))
	h.pace = 0.01
	tap(v(2))
	ok(not h.nothing_to_order(), "the leader has its whole turn")
	v(1).ap = [AP.new(0.05, &"skill")] as Array[AP]  # a crumb only a skill could use: dearer than any skill, no walking
	ok(not v(1).tapped() and h.command.can_order(v(1)), "it still has AP and takes orders")
	ok(h.nothing_to_order(), "but nothing to spend it on: the turn is as good as over")
	v(1).ap = [AP.new(5.0, &"move")] as Array[AP]
	ok(not h.nothing_to_order(), "AP that walks is still something to do")
	h.free()


# Fast enemy turns: another side nothing of which can be seen gets no band (and no opening roll to watch when it goes first); else the band is as ever.
func test_fast_enemy_unseen() -> void:
	var t := HudTuning.current()
	stage(lancin, {v(1): Vector2i(1, 2), v(2): Vector2i(1, 3), v(3): Vector2i(8, 2)})
	for u: Unit in b.units.values():
		u.refresh()  # a side that has AP to act with (its turn would have refilled it: can_act)
	var h := await hud(v(1))
	ok(h._band_secs(nemes) == t.transition and h._side_seen(nemes), "in view: the band as ever")
	h.fast_enemy = true
	ok(h._band_secs(nemes) == t.transition, "Fast enemy turns: a side in view still gets its band")
	for u in b.members(nemes):
		u.afflict(effect("concealment", 4), 9)
	h._refresh()
	ok(not h._side_seen(nemes), "all of it concealed: unseen")
	ok(h._band_secs(nemes) == 0.0, "Fast enemy turns: no band for it")
	h.fast_enemy = false
	ok(h._band_secs(nemes) == minf(t.quiet_transition, t.transition), "off: the shorter band, as ever")
	h.free()


# Battle.can_act(side): a member neither stopped nor asleep with AP or a channel. The HUD skips another side's band, and ends the player's turn, on it.
func test_can_act() -> void:
	stage(lancin, {v(1): Vector2i(1, 2), v(2): Vector2i(1, 3), v(3): Vector2i(8, 2)})
	for u: Unit in b.units.values():
		u.refresh()
	var h := await hud(v(1))
	ok(b.can_act(lancin) and b.can_act(nemes), "both sides can act")
	for u in b.members(nemes):
		u.afflict(effect("sleep", 1), 9)
	ok(not b.can_act(nemes), "all asleep: it cannot")
	ok(h._band_secs(nemes) == 0.0, "its band is skipped, in view or not")
	ok(h._band_secs(lancin) == HudTuning.current().transition, "the player's own band is not")
	for u in b.members(lancin):
		u.afflict(effect("sleep", 1), 9)
	ok(not b.can_act(lancin) and h.nothing_to_order(), "the player's side asleep: nothing to order")
	h.free()


func test_idle_units_do_not_wait() -> void:
	var icor: Unit = b.get_node("Units/Icor")  # not of v(3)'s kind: kin never wait on one another anyway (AI.kin())
	stage(nemes, {v(1): Vector2i(1, 2), v(3): Vector2i(8, 2), icor: Vector2i(8, 3)})
	v(3).afflict(effect("sleep", 1), 9)
	icor.afflict(effect("sleep", 1), 9)
	var h := await hud(v(1))
	h.pace = 0.15
	h.together = false
	var t := Time.get_ticks_msec()
	await h._act_alone(nemes, [v(3), icor] as Array[Unit])
	var took := (Time.get_ticks_msec() - t) / 1000.0
	ok(took < 0.15 + 0.1 * load_factor(), "two sleepers show nothing: one opening pause, no pause between them or at the end (%.2f s)" % took)
	h.free()


# A cause's follow-up blows (Pack Hunt's packmates) read as one log line, the view framed on their foe once (HUD._on_interrupt_began()).
func test_one_beat() -> void:
	var hunt: Skill = load("res://Skills/pack_hunt.tres")
	v(1).learned.append(slot(hunt, 2))
	v(1).sync_bar()
	v(1).dexterity = 40
	v(3).dexterity = 1
	soak(v(3), 5000)
	var wolf_scene: PackedScene = load("res://Scenes/wolf.tscn")
	var w1 := b.bring(wolf_scene.instantiate(), lancin, Vector2i(7, 3))  # out of reach: it steps up first (Battle.close_in())
	var w2 := b.bring(wolf_scene.instantiate(), lancin, Vector2i(6, 4))
	stage(lancin, {v(1): Vector2i(4, 3), v(3): Vector2i(5, 3), w1: Vector2i(7, 3), w2: Vector2i(6, 4)})
	w2.afflict(effect("reach", 1.0), 99)
	for u: Unit in b.units.values():
		u.refresh()
	var h := await hud(v(1))
	var framed := []
	h.beat_framed.connect(func(at: Unit): framed.append(at))
	b.cast(v(1), v(1).actives[0], v(3))
	var text: String = h.log_box.get_parsed_text()
	ok(text.count("↳") == 1 and " · " in text, "the packmates' blows are one line (%s)" % text)
	ok(not "acts out of turn" in text, "no 'acts out of turn' for each")
	ok(text.count("follows") == 1 and w1.cell == Vector2i(6, 3), "the packmate that closed in says so, in the same line (%s, %s)" % [w1.cell, text.replace("\n", "|")])
	ok(framed == [v(3)], "the view is framed on the foe once (%d)" % framed.size())
	ok(h._beat.is_empty(), "the beat is over")
	h.free()


# Why Hold or Invite is greyed is said on its tooltip (w77: no hint line).
func test_greyed_reasons_on_hint() -> void:
	stage(lancin, {v(1): Vector2i(1, 2), v(2): Vector2i(1, 3), v(3): Vector2i(8, 2)})
	var h := await hud(v(1))
	h.pace = 0.01
	h.select(v(2))
	ok(h._why_idle(v(2)) == "", "an ally Invite fits: nothing to explain")
	h.command.join(v(2))
	h.command.ordered[v(2)] = 1
	h.select(v(2))
	h._refresh_buttons()
	ok(h.get_node_or_null("%HoldButton") == null and h._why_idle(v(2)) == "%s has already been given an order" % h._name(v(2)),
			"no Hold button (Hold is a basic command on the ally's own bar: the user, 2026-12-22); an ordered member's reason is still said (%s)" % h._why_idle(v(2)))
	h.select(v(1))
	ok(h._why_idle(v(1)) == "", "the leader's reasons stay on tooltips: not said on every select")
	h.free()


# Fast enemy turns: a first side nothing of which can be seen opens with no Initiative roll to watch (a paced HUD); one in view, or the setting off, shows it.
func test_fast_enemy_skips_intro() -> void:
	stage(nemes, {v(1): Vector2i(1, 2), v(2): Vector2i(1, 3), v(3): Vector2i(8, 2)})
	for u: Unit in b.units.values():
		u.refresh()
	var h := await hud(v(1), 0.5)
	b.phase = Battle.Phase.TURNS
	b.roll_initiative()
	h.fast_enemy = true
	h._begin()
	ok(h.get_node("%Initiative").visible, "a side in view goes first: the roll is shown")
	h._end_intro()
	for u in b.members(nemes):
		u.afflict(effect("concealment", 4), 9)
	h._refresh()
	h._begin()
	ok(not h.get_node("%Initiative").visible and not h._opening, "unseen, with Fast enemy turns on: no roll to watch")
	h.fast_enemy = false
	h._begin()
	ok(h.get_node("%Initiative").visible, "off: it shows")
	h._end_intro()
	h.free()
