class_name Play
extends Node

# A battle with its HUD: the map to play (a scene whose root holds a Battle) and the HUD on it. One scene for every map, as the seven
# `*_play.tscn` wrappers were; `Play.go()` picks the map. Its key is what each wrapper's file name was, so stats, places and saves keep theirs.
const SCENE := "res://Scenes/play.tscn"
const HUD_SCENE := "res://Scenes/UI/hud.tscn"
const MUSEUM := "res://Scenes/museum.tscn"  # the map an unset Play opens (the first scenario)

static var map := MUSEUM  # the map the next Play lays


# Opens `scene` in a tree: a map (a scene with a Battle node at its root) through Play, any other scene as it is.
static func go(tree: SceneTree, scene: String) -> void:
	if is_map(scene):
		map = scene
		scene = SCENE
	tree.change_scene_to_file(scene)


static func is_map(scene: String) -> bool:
	var ps := load(scene) as PackedScene if ResourceLoader.exists(scene) else null
	if not ps:
		return false
	var st := ps.get_state()
	for i in st.get_node_count():
		if str(st.get_node_path(i)) == "./Battle":
			return true
	return false


# The name the wrapper of the current scene had (play for the Museum, <map>_play for the rest), for what files itself by scene.
static func key_of(root: Node) -> String:
	if root is Play:
		var m := (root as Play).played.get_file().get_basename()
		return "play" if m == "museum" else m + "_play"
	return root.scene_file_path.get_file().get_basename() if root else ""


var played := ""  # the map this one laid


func _init() -> void:  # built here, not in _ready: a test reaches the map and the HUD before the scene is in a tree, as in a wrapper
	if ForgeEditor.has_try():  # the editor's Try it plays the map it was made on (the arena takes the setup)
		map = ForgeEditor.try_map()
	played = map
	var m: Node = (load(map) as PackedScene).instantiate()
	add_child(m)
	var hud: Node = (load(HUD_SCENE) as PackedScene).instantiate()
	hud.set("battle", m.get_node("Battle"))
	add_child(hud)
