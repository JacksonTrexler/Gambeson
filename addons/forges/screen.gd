@tool
extends VBoxContainer

# The Crucible's main screen: a button for the hub and one for each forge in Crucible.FORGES (a forge whose scene exists), each playing its scene in the editor.
# `interface` is the editor's EditorInterface (a test passes a stand-in with play_custom_scene(), is_playing_scene() and get_resource_filesystem().scan()).

const CRUCIBLE := "res://Scripts/Forges/Crucible.gd"
const HUB := "res://Scenes/Forges/crucible.tscn"

var interface: Object
var buttons := {}  # forge id -> its Button
var scanned := 0  # file system scans after a played forge stopped
var _was_playing := false
var _timer: Timer


func _ready() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	var row := HFlowContainer.new()
	add_child(row)
	row.add_child(_button(&"crucible", "Crucible", HUB))
	for f: Dictionary in forges():
		row.add_child(_button(f.id, f.name, f.scene))
	_timer = Timer.new()
	_timer.wait_time = 0.5
	_timer.timeout.connect(watch)
	add_child(_timer)
	_timer.start()


# The forges in the hub's table whose scene exists now.
func forges() -> Array[Dictionary]:
	var table: Variant = (load(CRUCIBLE) as GDScript).get_script_constant_map().get("FORGES", [])
	var out: Array[Dictionary] = []
	for f: Dictionary in table:
		if ResourceLoader.exists(f.scene):
			out.append(f)
	return out


func _button(id: StringName, title: String, scene: String) -> Button:
	var b := Button.new()
	b.name = String(id)
	b.text = title
	b.pressed.connect(open.bind(scene))
	buttons[id] = b
	return b


# Plays a forge's scene in the editor.
func open(scene: String) -> void:
	interface.play_custom_scene(scene)


# When a played forge has stopped, has the editor look for what it wrote (a forge's Add to game writes res:// from a process that is not the editor).
func watch() -> void:
	var playing: bool = interface.is_playing_scene()
	if _was_playing and not playing:
		interface.get_resource_filesystem().scan()
		scanned += 1
	_was_playing = playing
