class_name Bestiary

# The Library's bestiary, thin (the user, F286: "A thin bestiary for now"): the foes the player's side has met, each by its unit scene, with how
# many it has made out and how many it has beaten. Knowledge.watch() notes them as a battle goes (met, killed); the counts live in Game.library
# (`bestiary`, in the save), kept whether or not the Library is open. A foe Knowledge learned before the counts is listed with none counted.
# (It names no Battle or Unit class, as Knowledge: scripts that wait on each other to compile fail to load.)

const SCENES := "res://Scenes/%s.tscn"  # where a unit scene Knowledge names by file lives, for an entry with none kept


# Counts u (a foe's unit) once more under `what`: &"seen" or &"beaten".
static func note(u: Node, what: StringName) -> void:
	var id: String = u.scene_file_path.get_file().get_basename()
	if id == "":
		return
	if not Game.library.has("bestiary") or not Game.library.bestiary is Dictionary:
		Game.library.bestiary = {}
	var e: Dictionary = Game.library.bestiary.get(id, {scene = u.scene_file_path, seen = 0, beaten = 0})
	e[what] = int(e.get(what, 0)) + 1
	Game.library.bestiary[id] = e


# Every entry: {id, scene (path), seen, beaten}, the most beaten first, then by id.
static func entries() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var kept: Dictionary = Game.library.get("bestiary", {}) if Game.library.get("bestiary") is Dictionary else {}
	for id in kept:
		out.append({id = id, scene = str(kept[id].get("scene", SCENES % id)), seen = int(kept[id].get("seen", 0)), beaten = int(kept[id].get("beaten", 0))})
	for place in Game.knowledge:  # (known before it counted)
		for id in Game.knowledge[place].get(&"monsters", {}).get("seen", []):
			if not kept.has(id) and ResourceLoader.exists(SCENES % id) and not out.any(func(e: Dictionary) -> bool: return e.id == id):
				out.append({id = id, scene = SCENES % id, seen = 0, beaten = 0})
	out = out.filter(func(e: Dictionary) -> bool: return ResourceLoader.exists(e.scene))
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.beaten > b.beaten or (a.beaten == b.beaten and a.id < b.id))
	return out


# The entry's picture and name, read off a bare instance of its scene (as the Tower's monster list does).
static func look(e: Dictionary) -> Dictionary:
	var u: Node = (load(e.scene) as PackedScene).instantiate()
	var role: Variant = u.get("role")
	var pic: Variant = u.get("look") if u.get("look") else (role.look if role else null)
	var nick := str(u.get("nick"))
	u.free()
	return {icon = pic, name = nick if nick != "" else String(e.id).capitalize()}
