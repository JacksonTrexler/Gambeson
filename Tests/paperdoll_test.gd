extends Test

# addons/paperdoll: slots layered in a fixed z-order, an armor set's defaults filling the slots a figure doesn't name,
# and the frames it makes playing the states Unit.ANIMS names (the ones Util/anim.py makes).


func part(slot: StringName, colour: Color, at := Vector2i.ZERO, behind := false, size := Vector2i(2, 2)) -> SpritePart:
	var img := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	img.fill(colour)
	var p := SpritePart.new()
	p.slot = slot
	p.texture = ImageTexture.create_from_image(img)
	p.anchor = at
	p.behind = behind
	return p


func test_z_order_and_slot_defaults() -> void:
	var s := ArmorSet.new()
	s.armor = part(&"armor", Color.GREEN)
	s.legs = part(&"legs", Color.RED)
	s.boots = part(&"boots", Color.BLUE)
	s.gloves = part(&"gloves", Color.YELLOW)
	var d := Paperdoll.new()
	d.cell = Vector2i(4, 4)
	d.armor_set = s
	ok(d.layers().map(func(p: SpritePart): return p.slot) == [&"legs", &"boots", &"armor", &"gloves"], "a set fills legs, boots, armor, gloves in z-order, and no helmet it lacks")
	ok(d.compose().get_pixel(0, 0) == Color.YELLOW, "gloves lie over armor, armor over boots, boots over legs")
	d.head = part(&"head", Color.WHITE)
	var hat := part(&"helmet", Color.BLACK)
	var staff := part(&"accessory", Color.PURPLE)
	var cape := part(&"accessory", Color.ORANGE, Vector2i.ZERO, true)
	d.parts = [staff, cape, hat]
	ok(d.layers().map(func(p: SpritePart): return p.slot) == [&"accessory", &"legs", &"boots", &"armor", &"gloves", &"head", &"helmet", &"accessory"], "a cape goes under every slot, a helmet over the head, an accessory over all")
	ok(d.layers()[0] == cape and d.layers()[-1] == staff, "behind accessories first, the others last")
	ok(d.compose().get_pixel(0, 0) == Color.PURPLE, "an accessory is drawn over the helmet and the rest")
	var own := part(&"armor", Color.CYAN)
	d.parts = [own]
	ok(d.layers().has(own) and not d.layers().has(s.armor) and d.layers().has(s.legs), "a part of its own for a slot beats the set's default; the other defaults stay")
	d.bare = [&"gloves", &"legs"]
	ok(d.layers().map(func(p: SpritePart): return p.slot) == [&"boots", &"armor", &"head"], "bare slots are left empty")
	s.helmet = hat
	d.bare = []
	d.parts = []
	ok(d.layers().has(hat), "a set with a helmet brings it")


func test_poses_and_states() -> void:
	var d := Paperdoll.new()
	d.cell = Vector2i(6, 6)
	d.parts = [part(&"head", Color.WHITE, Vector2i(2, 2), false, Vector2i(1, 1)), part(&"legs", Color.RED, Vector2i(2, 4), false, Vector2i(1, 1))]
	ok(d.compose(&"neutral").get_pixel(2, 2) == Color.WHITE and d.compose(&"left").get_pixel(1, 2) == Color.WHITE, "the upper body leans left a pixel")
	ok(d.compose(&"left").get_pixel(2, 4) == Color.RED and d.compose(&"idle2").get_pixel(2, 3) == Color.WHITE, "the feet stay, the idle breath lowers the head")
	var f := d.frames()
	var played: Array = Unit.ANIMS.values().map(func(x: StringName): return String(x))
	played.append("default")
	var made: Array = Array(f.get_animation_names()).map(func(x: String): return String(x))
	made.sort()
	played.sort()
	ok(made == played, "its animations are the ones Unit plays")
	ok(f.get_frame_count(&"waiting") == 2 and f.get_frame_count(&"attacking") == 2 and f.get_animation_loop(&"waiting") and not f.get_animation_loop(&"hit"), "waiting cycles two frames, an attack plays once")
	var demon: Paperdoll = load("res://Dolls/demonologist.tres")
	ok(demon.layers().size() == 7 and demon.compose().get_size() == demon.cell, "the Demonologist is seven layers on its cell")
	var shown: Array = demon.layers().map(func(p: SpritePart): return p.shown())
	ok(shown.all(func(t: String): return t.ends_with(" ??")), "AI-made parts are shown with ' ??'")


func test_quadruped_slots_and_rig() -> void:
	var d := Paperdoll.new()
	d.cell = Vector2i(6, 4)
	d.slots = [&"tail", &"body", &"head"]
	d.rig = {&"right": {&"head": Vector2i(2, 0)}}
	d.parts = [part(&"head", Color.WHITE, Vector2i(1, 1), false, Vector2i(1, 1)), part(&"body", Color.RED, Vector2i(1, 1), false, Vector2i(1, 1)), part(&"tail", Color.BLUE, Vector2i(1, 1), false, Vector2i(1, 1))]
	ok(d.layers().map(func(p: SpritePart): return p.slot) == [&"tail", &"body", &"head"], "a doll's own slots are its z-order")
	ok(d.compose().get_pixel(1, 1) == Color.WHITE and d.compose(&"right").get_pixel(3, 1) == Color.WHITE and d.compose(&"right").get_pixel(1, 1) == Color.RED, "its own rig moves the head and leaves the body")
	var dressed := d.wearing([part(&"body", Color.GREEN, Vector2i(1, 1), false, Vector2i(1, 1))])
	ok(dressed.layers().size() == 3 and dressed.parts.size() == 4 and d.parts.size() == 3, "wearing is a copy: a part for a slot beats the doll's own, the original is untouched")


func worn(colour: Color) -> Item:
	var it := Item.new()
	it.slot = "armor"
	it.parts = [part(&"armor", colour, Vector2i(6, 12), false, Vector2i(3, 3))]
	return it


func test_doll_unit_wears_what_it_equips() -> void:
	villagers_only()
	var u := v(1)
	u.doll = load("res://Dolls/demonologist.tres")
	u._show_look()
	var colour := Color8(26, 51, 77)
	var shown := func() -> Color: return u.sprite.sprite_frames.get_frame_texture(&"default", 0).get_image().get_pixel(7, 13)
	ok(u.sprite.sprite_frames.has_animation(&"attacking") and u.sprite.animation == &"waiting", "a doll unit plays the animations Unit does")
	ok(shown.call() != colour, "bare: its doll's own robe")
	u.equip(worn(colour))
	ok(shown.call() == colour and u.sprite.animation == &"waiting", "an equipped item's part dresses the doll, and it plays on")
	u.unequip("armor")
	ok(shown.call() != colour, "taken off, the part is gone")
	u.armor = worn(colour)
	ok(shown.call() == colour, "a slot set directly dresses it too")


func test_unit_without_a_doll_is_unchanged() -> void:
	villagers_only()
	var u := v(2)
	var was := u.sprite.sprite_frames
	u.equip(worn(Color.RED))
	ok(u.doll == null and u.sprite.sprite_frames == was, "no doll: equipping changes no frames")
