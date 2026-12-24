@tool
extends EditorPlugin

# The Crucible main screen (docs/plans/forges.md 4.2, docs/plans/w97-editor.md): the forges as dev tools in the editor. The forge scenes are runtime scripts
# (not @tool), so the screen plays them (play_custom_scene) instead of hosting them in place: there they are a source run (OS.has_feature("editor")), and
# Add to game writes res:// through the Util tools' rules (Builder, ForgeEditor). When the played scene stops the editor scans the file system, so what
# a forge wrote shows at once. Try it from a forge in the editor's own process goes through ForgeEditor.play_try (user://forge/try.tres).

const Screen := preload("screen.gd")

var screen: Control


func _enter_tree() -> void:
	screen = Screen.new()
	screen.interface = EditorInterface
	EditorInterface.get_editor_main_screen().add_child(screen)
	_make_visible(false)


func _exit_tree() -> void:
	if screen:
		screen.queue_free()
		screen = null


func _has_main_screen() -> bool:
	return true


func _make_visible(visible: bool) -> void:
	if screen:
		screen.visible = visible


func _get_plugin_name() -> String:
	return "Crucible"


func _get_plugin_icon() -> Texture2D:
	return EditorInterface.get_base_control().get_theme_icon(&"Edit", &"EditorIcons")
