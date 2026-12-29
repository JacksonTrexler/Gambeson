extends Test

# The pixel canvas and the icon editor (Scripts/Builders/PixelCanvas.gd, IconBuilder.gd; docs/plans/w94-pixel.md): a stroke is one ForgeLog
# event ("Pixel") so the kit's undo, redo and rewind walk it; the icon is saved at the path Content.icon_path() names for its owner (the
# game's, a source run, in a folder of the test's own: a shipped icon is never written) and starts from the thing's icon or its placeholder.


func canvas() -> PixelCanvas:
	var c := PixelCanvas.new()
	tree.root.add_child(c)
	c.setup(null, [&"fire"])
	return c


func test_paint_fill_undo() -> void:
	var c := canvas()
	c.set_color(Color("#e0705a"))
	c.paint_stroke(&"pencil", [Vector2i(1, 1), Vector2i(5, 1)])
	ok(c.image.get_pixel(3, 1) == Color("#e0705a") and c.image.get_pixel(3, 2).a == 0.0, "a pencil stroke paints the cells between its points")
	c.paint_stroke(&"pencil", [Vector2i(1, 3), Vector2i(2, 3)])
	ok(c.history.events.size() == 2 and c.history.events[0].t == "Pixel" and c.history.events[1].t == "Pixel", "each stroke is its own event, titled Pixel, even two in a moment")
	c.set_color(Color("#74b4e8"))
	c.paint_stroke(&"fill", [Vector2i(20, 20)])
	ok(c.image.get_pixel(30, 30) == Color("#74b4e8") and c.image.get_pixel(3, 1) == Color("#e0705a"), "fill takes the clear ground up to the strokes' edge")
	ok(c.history.events.size() == 3, "a fill is one event")
	c.undo()
	ok(c.image.get_pixel(30, 30).a == 0.0 and c.image.get_pixel(3, 1) == Color("#e0705a"), "undo takes back the fill and no more")
	c.redo()
	ok(c.image.get_pixel(30, 30) == Color("#74b4e8"), "redo puts it back")
	c.rewind(0)
	ok(c.image.get_pixel(3, 1).a == 0.0, "rewinding to the start is the blank image")
	c.rewind(2)
	ok(c.image.get_pixel(3, 1) == Color("#e0705a") and c.image.get_pixel(30, 30).a == 0.0, "rewinding to an event is the image after it")
	c.set_mirror(true)
	c.set_color(Color.WHITE)
	c.paint_stroke(&"pencil", [Vector2i(0, 8)])
	ok(c.image.get_pixel(0, 8) == Color.WHITE and c.image.get_pixel(31, 8) == Color.WHITE, "mirror paints the other side too")
	c.set_mirror(false)
	c.paint_stroke(&"line", [Vector2i(0, 20), Vector2i(10, 24)])
	ok(c.image.get_pixel(0, 20) == Color.WHITE and c.image.get_pixel(10, 24) == Color.WHITE and c.image.get_pixel(5, 22) == Color.WHITE, "a line runs from where it began to where it ended")
	c.paint_stroke(&"eyedrop", [Vector2i(3, 1)])
	ok(c.color == Color("#e0705a") and c.history.events.size() == 4, "the eyedrop takes the colour and leaves no event")
	c.paint_stroke(&"pencil", [Vector2i(3, 1)], true)
	ok(c.image.get_pixel(3, 1).a == 0.0, "an erasing stroke paints clear")
	ok(c.palette[0].a == 0.0 and Tags.color(&"fire") in c.palette and Ui.GOLD in c.palette and PartData.ramp("skin", "tan")[0] in c.palette, "the palette: clear, the owner's tag colours, the UI's, the ramps")
	c.free()


# A stroke made on the canvas is the line IconOps takes (the same image and the same event, so the same recipe line); a mirrored fill and a line too.
func test_a_stroke_is_its_typed_line() -> void:
	var made := canvas()
	var typed := canvas()
	var ops := IconOps.new(typed, typed.history)
	made.set_color(Color("#e0705a"))
	made.paint_stroke(&"pencil", [Vector2i(1, 1), Vector2i(5, 1), Vector2i(5, 5)])
	ops.say("pen e0705a 1,1 5,1 5,5")
	made.set_mirror(true)
	made.set_color(Color("#74b4e8"))
	made.paint_stroke(&"fill", [Vector2i(20, 20)])
	ops.say("fill mirror 74b4e8 20,20")
	made.set_mirror(false)
	made.set_color(Color.WHITE)
	made.paint_stroke(&"line", [Vector2i(0, 31), Vector2i(31, 0)])
	ops.say("line white 0,31 31,0")
	made.paint_stroke(&"pencil", [Vector2i(3, 1)], true)
	ops.say("pen clear 3,1")
	ok(made.pixels == typed.pixels and made.history.recipe_text("icon") == typed.history.recipe_text("icon") and made.history.events.size() == 4, "a stroke on the canvas is the typed line: one image, one recipe, one event each")
	var e := made.history.events[0]
	ok(e.t == "Pixel" and e.v == ["Pencil", "#e0705a"] and str(e.verb) == "pen" and e.w == ["e0705a", "1,1", "5,1", "5,5"], "the event reads as the verb said it")
	made.undo()
	ok(made.pixels != typed.pixels and made.image.get_pixel(3, 1).a > 0.0, "a stroke is one undo step")
	made.free()
	typed.free()


func test_saved_at_the_owners_path() -> void:
	var was_source := IconBuilder.source
	var was_root := IconBuilder.res_root
	var b := IconBuilder.new()
	b.back_scene = ""
	tree.root.add_child(b)
	IconBuilder.source = false
	b.open(&"skill", "user:pixel_probe", [&"fire"], "Px")
	b.canvas.set_color(Color("#e0705a"))
	b.canvas.paint_stroke(&"pencil", [Vector2i(2, 2)])
	var path := b.save()
	ok(path == Content.icon_path(&"skill", "user:pixel_probe") and path.begins_with(Content.ROOT) and FileAccess.file_exists(path), "a player's icon lands in the player's folder")
	var tex := Content.icon(&"skill", "user:pixel_probe")
	ok(tex != null and tex.get_image().get_pixel(2, 2).is_equal_approx(Color("#e0705a")), "the game reads it back by the owner's id")
	IconBuilder.source = true
	IconBuilder.res_root = "user://pixel_test_res/"
	var shipped := FileAccess.get_md5("res://Icons/Skills/kick.png")
	b.open(&"skill", "kick")
	var first: Image = load("res://Icons/Skills/kick.png").get_image()
	first.convert(Image.FORMAT_RGBA8)
	ok(b.canvas.image.get_data() == first.get_data(), "it starts from the icon the thing has")
	b.canvas.set_color(Color("#74b4e8"))
	b.canvas.paint_stroke(&"pencil", [Vector2i(0, 0)])
	var res_path := b.save()
	ok(res_path == "user://pixel_test_res/Icons/Skills/kick.png" and FileAccess.file_exists(res_path), "a source run writes the game's fixed path (under the test's root)")
	ok(Image.load_from_file(res_path).get_pixel(0, 0).is_equal_approx(Color("#74b4e8")) and FileAccess.get_md5("res://Icons/Skills/kick.png") == shipped, "the saved PNG has the stroke and the shipped icon is as it was")
	b.free()
	IconBuilder.source = was_source
	IconBuilder.res_root = was_root
	Drafts._remove("user://pixel_test_res")


func test_a_saved_res_icon_shows_without_import() -> void:
	var p := "res://Icons/Skills/zz_fresh_probe.png"  # (no .import beside it: the importer has not run)
	var img := Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
	img.set_pixel(3, 4, Color("#e0705a"))
	img.save_png(p)
	Content.refresh()
	var tex := Content.icon(&"skill", "zz_fresh_probe")
	ok(tex != null and tex.get_image().get_pixel(3, 4).is_equal_approx(Color("#e0705a")), "a res:// icon saved this run is read off disk, no god import")
	DirAccess.remove_absolute(p)
	Content.refresh()


func test_placeholder_and_draft() -> void:
	for id in ["mindpalace", "phantom_pain"]:
		var s: Skill = load("res://Skills/%s.tres" % id)
		var shipped := s.icon().get_image()
		shipped.convert(Image.FORMAT_RGBA8)
		ok(IconBuilder.placeholder(s.mark()).get_data() == shipped.get_data(), "%s: the placeholder is the one Util/icon.py draws for its mark" % id)
	var was_source := IconBuilder.source
	IconBuilder.source = false
	var b := IconBuilder.new()
	b.back_scene = ""
	tree.root.add_child(b)
	b.open(&"skill", "user:pixel_draft", [], "Dr")
	ok(b.canvas.image.get_pixel(0, 0).a == 0.0 and b.canvas.palette.size() > 20, "an icon with no art starts as its placeholder")
	b.canvas.paint_stroke(&"pencil", [Vector2i(4, 4)])
	b.flush()
	var again := IconBuilder.new()
	again.back_scene = ""
	tree.root.add_child(again)
	again.open(&"skill", "user:pixel_draft", [], "Dr")
	ok(again.canvas.history.events.size() == 1 and again.canvas.image.get_pixel(4, 4).a > 0.0, "the next open resumes the strokes the screen was left with")
	again.canvas.undo()
	ok(again.canvas.image.get_pixel(4, 4).a == 0.0, "and they still undo")
	b.free()
	again.free()
	IconBuilder.source = was_source


# The owner picker (embedded in a forge, nothing named): a kind's chips, then the id from that kind's content; the pick stays when the forge's tab switch clears an owner-less tab.
func test_the_owner_picker_names_what_the_icon_is_for() -> void:
	var b := IconBuilder.new()
	b.embedded = true
	b.back_scene = ""
	tree.root.add_child(b)
	b.clear()
	ok(b.owner_box.visible and b.owner_box.get_child_count() == 1 and b.kind == &"", "an embedded tab with nothing named shows the picker, not an owner")
	var chips: Array[String] = []
	for kind in IconBuilder.OWNER_KINDS:
		ok(IconBuilder.OWNER_CLASSES.has(kind) or kind == &"unit", "%s lists its content (a Catalogue class, or the units)" % kind)
		b._kind_picked(kind)
		for p in tree.root.get_children().filter(func(n: Node) -> bool: return n is Picker):
			p.free()  # (picking a kind opens its list)
		chips.append(String(b._pick_kind))
	ok(chips == Array(IconBuilder.OWNER_KINDS).map(func(k: StringName) -> String: return String(k)), "each chip sets the kind the list is of")
	b._pick_kind = &"effect"
	var e: Catalogue.Entry = Catalogue.of(&"Effect")[0]
	b._picked(e)
	ok(b.kind == &"effect" and b.id == e.id and b.canvas.image != null and not b.save_button.disabled, "an effect picked is the owner: its icon is up to draw (%s)" % b.id)
	b.clear()
	ok(b.kind == &"effect", "the forge's tab switch does not take a hand-picked owner away")
	b.open(&"skill", "kick")
	ok(not b.owner_box.visible and not b.who.visible, "a forge-given owner needs no picker")
	b.clear()
	ok(b.kind == &"" and b.save_button.disabled, "a forge-given owner goes when the tab it came from has none")
	b.free()
