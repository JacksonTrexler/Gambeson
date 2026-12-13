@tool
extends EditorPlugin

# SpritePart, ArmorSet, Paperdoll, PrefabDoll and PaperdollSprite are global classes, found once the folder is in the project. Enabling the
# plugin adds a live preview to a PrefabDoll in the Inspector: its idle, walk, attack, hurt and cast frames, redrawn as any field changes.

var _inspector: EditorInspectorPlugin


func _enter_tree() -> void:
	_inspector = PrefabInspector.new()
	add_inspector_plugin(_inspector)


func _exit_tree() -> void:
	remove_inspector_plugin(_inspector)


class PrefabInspector:
	extends EditorInspectorPlugin

	func _can_handle(object: Object) -> bool:
		return object is PrefabDoll

	func _parse_begin(object: Object) -> void:
		var doll := object as PrefabDoll
		var view := TextureRect.new()
		view.stretch_mode = TextureRect.STRETCH_KEEP
		view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var redraw := func() -> void:
			view.texture = ImageTexture.create_from_image(doll.sheet(2, ["idle", "walk", "attack." + doll.attack_set(), "hurt", "cast"]))
		redraw.call()
		doll.changed.connect(redraw)
		view.tree_exiting.connect(func() -> void:
			if doll.changed.is_connected(redraw):
				doll.changed.disconnect(redraw))
		add_custom_control(view)
