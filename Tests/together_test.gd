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
	foe.hp = 0
	ok(not foe.is_alive() and b.unit_at(Vector2i(5, 3)) == foe, "a unit that falls in it is out of the fight but still holds its tile")
	ok(b.spoils.is_empty() and b.members(nemes).find(foe) < 0, "no one aims at it, and nothing of its fall (loot, a side lost) has come yet")
	b.end_turn()
	ok(not b.together and b.unit_at(Vector2i(5, 3)) != foe, "the turn's end closes the window: it falls then, its tile freed")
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
