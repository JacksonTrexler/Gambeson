extends Test

# How a unit leaves the map (Unit.death_fx(), Tuning/death_fx.tres, addons/sprite_fx): an item's death effect beats the unit's own,
# which beats its type's default (faction, then tag), which beats the plain fade (null). Effects compose: a group lasts its members'.

func fx(n: String) -> SpriteFXEffect:
	return load("res://addons/sprite_fx/effects/%s.tres" % n)


func test_resolution_order() -> void:
	var u := v(1)
	ok(u.death_fx() == null, "a plain villager has none: today's fade")
	u.tags.append(&"astral")
	ok(u.death_fx() == fx("supernova"), "an astral tag: supernova")
	u.faction = load("res://Factions/astral.tres")
	ok(u.death_fx() == fx("retrieved"), "the astral faction outranks the tag: retrieved")
	u.death_effect = fx("sink")
	ok(u.death_fx() == fx("sink"), "its own beats its type's")
	var it: Item = load("res://Items/gravedust_locket.tres")
	u.trinket = it
	ok(u.death_fx() == fx("dust"), "a worn item's beats its own")
	var jelly: Unit = load("res://Scenes/olent_jelly.tscn").instantiate()
	ok(jelly.death_fx() == fx("burst"), "an Olent Jelly bursts")
	jelly.free()


func test_composed() -> void:
	var nova: SpriteFXGroup = fx("supernova")
	var sum := 0.0
	for e in nova.effects:
		sum += e.total()
	ok(is_equal_approx(nova.total(), sum) and nova.effects[0] is SpriteFXGroup, "a sequence lasts its members' sum, and groups nest")
	ok(fx("burst").total() > 0.3 and fx("dust").total() > 1.0, "presets have a duration")


# The HUD plays it: a unit that falls with a shader effect has it on its sprite and its bars gone; one without keeps the plain fade.
func test_overlay_plays() -> void:
	var h: HUD = await hud()
	v(1).death_effect = fx("dust")
	h.overlay.fade(v(1))
	ok(v(1).sprite.material is ShaderMaterial and v(1).sprite.material.shader == (fx("dust") as SpriteFXShader).shader, "the sprite runs the dust shader")
	h.overlay.fade(v(2))
	ok(v(2).sprite.material.shader != (fx("dust") as SpriteFXShader).shader, "no effect: no shader swapped in")
