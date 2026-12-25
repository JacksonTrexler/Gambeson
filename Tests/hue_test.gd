extends Test

# The shared stat colouring (Hue.gd, the user 2026-12-23): a stat's hue by level and state, what a unit's effects put on a stat or skill, how
# much of a skill a stat brings, the flat-topped rainbow hexagon, the skill fill, and the Visual tab's colours.


func test_level_and_states() -> void:
	var red := Hue.stat_color(&"strength")
	var low := Hue.level(red, 0.1)
	var high := Hue.level(red, 1.0)
	ok(high.is_equal_approx(red) and low.s < high.s, "a high score is the stat's full hue; a low one drifts to neutral (%s, %s)" % [low, high])
	ok(Hue.paint(red, []) == red, "no state, no change")
	var up := Hue.paint(red, [Hue.BOOSTED])
	var down := Hue.paint(red, [Hue.CURSED])
	ok(up.get_luminance() > red.get_luminance() and down.s < red.s and down.get_luminance() < red.get_luminance(), "boosted brightens, cursed dulls")
	ok(Hue.paint(red, [Hue.BOOSTED], 0.0) != Hue.paint(red, [Hue.BOOSTED], 1.0 / (4.0 * HueTuning.current().layers[0].pulse_hz)) and Hue.pulses([Hue.BOOSTED]), "a boost pulses over time")
	ok(not Hue.pulses([Hue.CURSED]), "a curse holds still")
	ok(Hue.paint(red, [Hue.BOOSTED, Hue.CURSED]) != up, "the states compose: both layers apply")
	Hue.set_still(true)
	ok(not Hue.pulses([Hue.BOOSTED]) and Hue.paint(red, [Hue.BOOSTED], 0.0) == Hue.paint(red, [Hue.BOOSTED], 0.3), "Reduce motion: a boost holds still")
	Hue.forget()


func test_unit_states() -> void:
	var u := v(1)
	ok(Hue.states_of(u, &"strength").is_empty() and Hue.shift(u, &"strength") == 0.0, "nothing on it: no state")
	u.afflict(effect("strength", 3), 3)
	ok(Hue.shift(u, &"strength") == 3.0 and Hue.states_of(u, &"strength") == ([Hue.BOOSTED] as Array[StringName]), "+3 strength: boosted by 3")
	ok(Hue.skill_states(u, strike).has(Hue.BOOSTED), "and Strike, which leans on strength, reads boosted")
	var j := Judgement.own(u)
	ok(j.shifts == {&"strength": 3.0} and j.card().shifts == j.shifts, "its own judgement carries the shift to the card")
	u.afflict(effect("dexterity", -2), 3)
	ok(Hue.states_of(u, &"dexterity") == ([Hue.CURSED] as Array[StringName]), "-2 dexterity: cursed")
	u.afflict(effect("max_hp", 4), 3)
	u.refit()
	ok(Hue.states_of(u, &"hp") == ([Hue.BOOSTED] as Array[StringName]), "+4 max HP: the HP bar reads boosted")
	ok(Hue.bar(Unit.HP_COLOR, Hue.states_of(u, &"hp")) != Unit.HP_COLOR, "and its colour changes")


func test_impact() -> void:
	var shares := Hue.impact(strike, 1, {&"strength": 18})
	ok(is_equal_approx(shares.get(&"strength", 0.0), 0.8), "Strike (1 + str mod) at strength 18 (+4): four fifths of it is strength (%s)" % [shares])
	ok(Hue.impact(strike, 1, {&"dexterity": 18}).is_empty(), "a strength the viewer doesn't make out foresees nothing")
	ok(Hue.impact(strike, 1, {&"strength": 10}).is_empty(), "a mod of 0 brings nothing")
	ok(Hue.leans(strike) == ([&"strength"] as Array[StringName]), "Strike leans on strength")
	var heal := Skill.new()
	heal.heal_mods = [&"dexterity", &"wisdom"] as Array[StringName]
	heal.heal_split = 2
	var h := Hue.impact(heal, 1, {&"dexterity": 14, &"wisdom": 18})
	ok(is_equal_approx(h.get(&"dexterity", 0.0), 1.0 / 3.0) and is_equal_approx(h.get(&"wisdom", 0.0), 2.0 / 3.0), "a heal of dex and wis mods splits by them (%s)" % [h])


# The hexagon is flat on top: its top two points level, its side points level with the centre; every icon centred on its spoke's own line
# (a perfect star), each inside the control at the card's size.
func test_hexagon_shape() -> void:
	ok(is_equal_approx(StatHexagon.spoke(0).y, StatHexagon.spoke(1).y) and is_zero_approx(StatHexagon.spoke(2).y) and is_zero_approx(StatHexagon.spoke(5).y), "flat top: STR and DEX level, CON and CHA the side points")
	var hx := StatHexagon.new()
	hx.size = Vector2(80, hx.custom_minimum_size.y)
	var f := hx._frame()
	var c: Vector2 = f[0]
	var r: float = f[1]
	var box := Rect2(Vector2.ZERO, hx.size)
	for i in 6:
		var at := StatHexagon.icon_at(c, r, i)
		ok(is_zero_approx((at - c).normalized().cross(StatHexagon.spoke(i))), "icon %d sits on its spoke's line" % i)
		ok(box.grow(0.01).encloses(Rect2(at - Vector2.ONE * StatHexagon.ICON / 2.0, Vector2.ONE * StatHexagon.ICON)), "icon %d fits the control (%s)" % [i, at])
	ok(r >= 10.0, "the hexagon keeps a readable size in 36 px (radius %s)" % r)
	var full := {&"strength": 16, &"dexterity": 12, &"constitution": 12, &"intelligence": 10, &"wisdom": 10, &"charisma": 10}
	ok(hx.tone(0, 16).s > hx.tone(3, 10).s or not hx.tone(0, 16).is_equal_approx(hx.tone(3, 10)), "each stat its own hue, stronger as it is higher")
	hx.set_stats(full, {&"strength": 2})
	ok(hx.is_processing(), "a boosted stat keeps it redrawing (the pulse)")
	hx.set_stats(full)
	ok(not hx.is_processing(), "nothing boosted: still")
	hx.free()


func test_skill_fill() -> void:
	var u := v(1)
	u.strength = 18
	var slot := SkillSlot.new()
	slot.set_hue(Hue.impact(strike, u.rank(strike), Judgement.own(u).stats), Judgement.own(u).stats, Hue.skill_states(u, strike))
	ok(slot.impact.get(&"strength", 0.0) > 0.5, "a strong unit's Strike fills mostly with strength (%s)" % [slot.impact])
	u.afflict(effect("strength", 2), 3)
	slot.set_hue(slot.impact, slot.scores, Hue.skill_states(u, strike))
	ok(slot.states.has(Hue.BOOSTED) and slot.is_processing(), "boosted: its slot pulses")
	slot.free()


func test_visual_tab() -> void:
	var h := await hud(v(1))
	var tabs := h.settings.get_node("%Tabs") as TabContainer
	var tab := tabs.get_node_or_null("Visual")
	ok(tab != null and tab.get_index() == tabs.get_node("Display").get_index() + 1, "a Visual tab, after Display")
	var pick: ColorPickerButton = h.settings.stat_pickers[&"strength"]
	ok(pick.color.is_equal_approx(Hue.stat_color(&"strength")), "each stat's button shows its colour")
	pick.color = Color.CYAN
	pick.color_changed.emit(Color.CYAN)
	ok(Hue.stat_color(&"strength") == Color.CYAN and Prefs.get_pref(Hue.PREF % &"strength", null) == Color.CYAN, "a pick is the stat's colour, and saved")
	h.settings.reset_settings(&"Visual")
	ok(Hue.stat_color(&"strength").is_equal_approx(Hue.default_color(&"strength")) and Prefs.get_pref(Hue.PREF % &"strength", null) == null, "Reset puts the rainbow back")
	Hue.forget()
	h.free()


# One source of stat colours (the Feature branch merges review, 2026-12-23): a stat tag's colour, its full name's, and a cast's reticle all
# come from Hue, and follow a pick in Settings > Visual.
func test_one_source() -> void:
	ok(Tags.color(&"dex") == Hue.stat_color(&"dexterity") and Tags.color(&"dexterity") == Hue.stat_color(&"dexterity"), "a stat tag and its full name take Hue's colour")
	ok(CastFill.colors(strike) == ([Hue.stat_color(&"strength")] as Array[Color]), "Strike's reticle is strength's colour")
	ok(Tags.COLOR[&"dex"] == Hue.default_color(&"dexterity"), "Tags.COLOR keeps the same default, for the tools that read it")
	Hue.set_stat_color(&"dexterity", Color.RED)
	ok(Tags.color(&"dex") == Color.RED, "a colour picked in Settings > Visual reaches the tag colour too")
	Hue.set_stat_color(&"dexterity", null)
	Hue.forget()
	ok(Tags.color(&"fire") == Tags.COLOR[&"fire"], "other tags keep their own")
