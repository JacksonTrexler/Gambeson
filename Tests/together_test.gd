extends Test

# F269's rest, allies resolving their orders together (Settings `allies_together`, off by default): the turn-end batch (Command.idle()) is one window
# (Battle.together) in which a fallen unit keeps its tile, so no ally's kill opens a path for the next; it falls as the window closes.


func test_allies_together() -> void:
	stage(lancin, {v(1): Vector2i(1, 2), v(2): Vector2i(4, 3), v(3): Vector2i(5, 3), v(4): Vector2i(9, 8)})  # (a second foe far off: the fight goes on)
	var h := await hud(v(1))
	var foe := v(3)
	ok(not Battle.allies_together(), "off by default")
	h.command.idle()
	foe.hp = 0
	ok(not b.together and b.unit_at(Vector2i(5, 3)) == null, "off: the batch opens no window, and a fall frees its tile at once")
	b.units[Vector2i(5, 3)] = foe  # (put back for the second half)
	foe.hp = 5
	Prefs.put("allies_together", true)
	ok(not h.command.idle().is_empty() and b.together, "on: the allies' batch opens the window")
	ok(b.plans.get(v(2)) == foe, "...and each of the batch has aimed (AI.plan()) before the first of them acts")
	foe.hp = 0
	ok(not foe.is_alive() and b.unit_at(Vector2i(5, 3)) == foe, "a unit that falls in it is out of the fight but still holds its tile")
	ok(b.spoils.is_empty() and b.members(nemes).find(foe) < 0, "no one aims at it, and nothing of its fall (loot, a side lost) has come yet")
	b.end_turn()
	ok(not b.together and b.plans.is_empty() and b.unit_at(Vector2i(5, 3)) != foe, "the turn's end closes the window: it falls then, its tile freed, the aims let go")
	Prefs.put("allies_together", false)
	h.free()


# w57: the Gameplay tab's checkbox is the opt-in: off for a new player (its HUD.SETTING_DEFAULTS entry), saved under the Prefs key Battle reads, and Reset puts it back.
func test_setting() -> void:
	stage(lancin, {v(1): Vector2i(1, 2), v(3): Vector2i(5, 3)})
	var h := await hud(v(1))
	var box: CheckButton = h.settings.get_node("%AlliesTogether")
	ok(HUD.SETTING_DEFAULTS.get("allies_together", true) == false and not box.button_pressed and not Battle.allies_together(), "off by default: the default entry, the box, the rule")
	box.button_pressed = true
	ok(Battle.allies_together() and Prefs.get_pref("allies_together", false), "ticked, it is the pref Battle reads")
	h.settings.reset_settings(&"Gameplay")
	ok(not box.button_pressed and not Battle.allies_together(), "Reset puts it back off")
	h.free()


# w58: plan, then resolve (AI.plan()). The batch aims from one board before any blow lands: v(1) wounds v(4) first, which on a live board turns v(2) to it
# (a foe it can now kill), but v(2) goes on for the foe it chose, v(3). Where that foe has fallen to v(1) it chooses afresh. Returns v(2)'s plan and its log.
func _resolve(together: bool, v4_hp: int) -> Array:
	stage(lancin, {v(1): Vector2i(4, 5), v(2): Vector2i(5, 4), v(3): Vector2i(5, 3), v(4): Vector2i(5, 5)})
	for u: Unit in [v(1), v(2), v(3), v(4)]:
		soak(u, 40)
	v(2).role = load("res://Roles/mage.tres")  # (not kin of v(1): its own pick)
	v(4).hp = v4_hp
	for u: Unit in [v(1), v(2)]:  # one blow each (a Strike is 3 AP)
		for p: AP in u.ap:
			p.amount = 0.0
		u.ap[0].amount = 3.0
	var batch: Array[Unit] = [v(1), v(2)]
	b.plans.clear()
	if together:
		b.plans = AI.plan(b, batch)
	var planned: Unit = b.plans.get(v(2))
	AI.act(b, v(1))
	return [planned, AI.act(b, v(2))]


func test_plan_then_resolve() -> void:
	var held := _resolve(true, 3)
	ok(held[0] == v(3) and held[1][0].contains("on Villager3"), "together: v(2) aimed at v(3) from the board before v(1) struck, and keeps to it though v(1)'s blow has v(4) in its sights")
	var live := _resolve(false, 3)
	ok(live[0] == null and live[1][0].contains("on Villager4"), "off: no plan, and v(2) turns on v(4) once v(1) has wounded it, as it always did")
	var fallen := _resolve(true, 2)
	ok(fallen[0] == v(4) and not v(4).is_alive() and fallen[1][0].contains("on Villager3"), "its foe fell to v(1) first: v(2) chooses afresh among those in reach")
	Prefs.put("allies_together", false)


# w58: kin share one aim (AI.plan()): a keeper's pet, a pack, a kind go for the foe their run's first would, when they can strike it from where they stand.
func test_plan_kin() -> void:
	stage(lancin, {v(1): Vector2i(4, 3), v(2): Vector2i(5, 4), v(3): Vector2i(5, 3), v(4): Vector2i(5, 5)})
	v(4).hp = 1  # (the foe v(2) would pick alone: a kill it can make)
	v(3).hp = 40
	var batch: Array[Unit] = [v(1), v(2)]
	ok(AI.kin(v(1), v(2)) and AI.plan(b, batch)[v(2)] == v(3), "kin: v(2) takes v(1)'s foe (v(3)), which it can strike from where it stands")
	v(2).role = load("res://Roles/mage.tres")
	ok(not AI.kin(v(1), v(2)) and AI.plan(b, batch)[v(2)] == v(4), "not kin: it aims on its own")
	v(2).keeper = v(1)
	ok(AI.kin(v(1), v(2)) and AI.plan(b, batch)[v(2)] == v(3), "a pet is kin of its keeper whatever its class: the same seam")
	v(2).keeper = null
	v(2).tags.append(&"pack")
	v(1).tags.append(&"pack")
	ok(AI.kin(v(1), v(2)) and AI.plan(b, batch)[v(2)] == v(3), "so is a packmate (the pack tag): the same seam, no branch of its own")


# w59: an AI side resolves together too (HUD._act_alone() opens the window when the player's didn't): its pair aims from one board, its blows read as one beat.
# v(3) wounds v(2) to a kill range; v(4) (not its kin) planned v(1) and keeps to it; off, it turns on v(2) as it always did. Returns [window open at the first blow,
# v(4)'s plan, who v(4) struck, the log text].
func _enemy_pair(on: bool) -> Array:
	stage(nemes, {v(3): Vector2i(4, 5), v(4): Vector2i(5, 4), v(1): Vector2i(5, 3), v(2): Vector2i(5, 5)})
	for u: Unit in [v(1), v(2), v(3), v(4)]:
		soak(u, 40)
	v(4).role = load("res://Roles/mage.tres")
	v(2).hp = 3
	for u: Unit in [v(3), v(4)]:
		for p: AP in u.ap:
			p.amount = 0.0
		u.ap[0].amount = 3.0
	Prefs.put("allies_together", on)
	var h := await hud(v(1))
	var seen := {open = false, plan = null, hit = null}
	var watch := func(caster: Unit, _s: Skill, at: Variant, _d: int):
		if caster == v(3) and not seen.open:
			seen.open = b.together
			seen.plan = b.plans.get(v(4))  # (taken from the plans as v(3) strikes: v(4)'s own is spent as it acts)
		if caster == v(4):
			seen.hit = at
	b.used.connect(watch)
	await h._act_alone(nemes, [v(3), v(4)] as Array[Unit])
	b.used.disconnect(watch)
	var text: String = h.log_box.get_parsed_text()
	h.free()
	Prefs.put("allies_together", false)
	return [seen.open, seen.plan, seen.hit, text]


func test_enemy_side_together() -> void:
	var on := await _enemy_pair(true)
	ok(on[0] and on[1] == v(1) and on[2] == v(1), "on: the enemy pair's window is open at the first blow, v(4) aimed at v(1) before it, and strikes it though v(3) has v(2) in its sights")
	ok(on[3].count("↳") == 1 and on[3].contains("Villager3 Strike I") and on[3].contains("· Villager4 Strike I"), "...and what the side did reads as one line")
	var off := await _enemy_pair(false)
	ok(not off[0] and off[1] == null and off[2] == v(2) and off[3].count("↳") == 0, "off: no window, no plan: v(4) turns on v(2) once v(3) has wounded it, one line a blow")
	ok(not b.together and b.plans.is_empty(), "the window is closed behind the side")
