@tool
extends EditorPlugin

# SpritePart, ArmorSet, Paperdoll, PrefabDoll, UvDoll and PaperdollSprite are global classes, found once the folder is in the project.
# Enabling the plugin adds a live preview to a PrefabDoll or a UvDoll in the Inspector: its animations on one sheet, or the one picked in
# `preview` playing at its own speed, redrawn as any field changes (a UvDoll's pieces, body, colours: a unit built without touching JSON).

var _inspector: EditorInspectorPlugin


func _enter_tree() -> void:
	_inspector = PrefabInspector.new()
	add_inspector_plugin(_inspector)


func _exit_tree() -> void:
	remove_inspector_plugin(_inspector)


class PrefabInspector:
	extends EditorInspectorPlugin

	func _can_handle(object: Object) -> bool:
		return object is PrefabDoll or object is UvDoll

	func _parse_begin(object: Object) -> void:
		var doll: Paperdoll = object
		var box := VBoxContainer.new()
		var player := TextureRect.new()  # the chosen animation (`preview`), playing at its fps
		var view := TextureRect.new()  # every animation, one row each
		for t: TextureRect in [player, view]:
			t.stretch_mode = TextureRect.STRETCH_KEEP
			t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			box.add_child(t)
		var timer := Timer.new()
		box.add_child(timer)
		var shown := {"frames": [], "at": 0}
		var step := func() -> void:
			var fr: Array = shown["frames"]
			if fr.is_empty():
				return
			shown["at"] = (int(shown["at"]) + 1) % fr.size()
			player.texture = fr[shown["at"]]
		var redraw := func() -> void:
			var name := String(doll.get("preview"))
			player.visible = name != ""
			view.visible = name == ""
			shown["frames"] = []
			if name == "":
				view.texture = ImageTexture.create_from_image(doll.call("sheet", 2 if doll is PrefabDoll else 3))
				timer.stop()
				return
			var fr: Array = []
			for img: Image in doll.call("animation_images", name):
				img.resize(img.get_width() * 4, img.get_height() * 4, Image.INTERPOLATE_NEAREST)
				fr.append(ImageTexture.create_from_image(img))
			shown["frames"] = fr
			shown["at"] = 0
			player.texture = fr[0] if not fr.is_empty() else null
			var fps := float(PartData.animation(name).get("fps", 5))
			if doll is UvDoll:
				var sf: SpriteFrames = (doll as UvDoll).frames()
				var an := DollLook.resolve(sf, StringName(name))
				fps = sf.get_animation_speed(an) if an != &"" else 5.0
			timer.wait_time = 1.0 / maxf(fps, 0.5)
			if timer.is_inside_tree():
				timer.start()
		timer.timeout.connect(step)
		box.ready.connect(func() -> void:
			if doll.get("preview") != &"":
				timer.start())
		redraw.call()
		doll.changed.connect(redraw)
		box.tree_exiting.connect(func() -> void:
			if doll.changed.is_connected(redraw):
				doll.changed.disconnect(redraw))
		add_custom_control(box)
