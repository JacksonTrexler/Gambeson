extends SceneTree

# Writes the Starnest scenario's map scene (Scenes/starnest.tscn; docs/plans/starnest-scenario.md) from the Starnest demo's own data
# (Scripts/FolkDemoDark.gd: space_map(), POWERED, SHOWS, cast()), so the battle stands on the demo's ground with the demo's cast:
#   godot --headless --path . -s Util/starnest_scene.gd
# The randomized party is frozen at the demo's seed into Assets/uv/folk/scenario/starnest-random-<i>.json (a scene's doll names a file).
# Run again after the demo's layout or cast changes; Tests/starnest_test.gd checks the scene still matches the demo.

const OUT := "res://Scenes/starnest.tscn"
const FIGS := "res://Assets/uv/folk/scenario/"
const T := FolkDemoDark.T
const UNIT := "res://Scenes/unit.tscn"
const RUNTIME := FolkDemoDark.RUNTIME
const PLAYER := "res://Factions/lancin.tres"  # the classic party: the player's (with_player: a starter's side takes them)
const ALLIES := "res://Factions/wayfarers.tres"  # the randomized party and the villagers: beside the player's
const SPIRITS := "res://Factions/starmen.tres"
const LONE := "res://Factions/unaligned.tres"  # the death knight: against everyone
const SPAWN := Vector2i(2, 3)  # a starter's cell (the west platform, before the wizard)
const DRAINED_CELL := Vector2i(8, 5)  # the second villager, unconscious beside the nest (the Duet's kneeling pose: OpeningLooks hook)
# node name -> [scene, role or "", faction, level, nick]
const WHO := {
	"Wizard": [UNIT, "wizard", PLAYER, 7, "Wizard"],
	"Paladin": [UNIT, "paladin", PLAYER, 6, "Paladin"],
	"Rogue": [UNIT, "rogue", PLAYER, 6, "Rogue"],
	"Barbarian": [UNIT, "berserker", PLAYER, 6, "Barbarian"],
	"Fighter": [UNIT, "fighter", ALLIES, 6, "Fighter"],
	"Random1": [UNIT, "", ALLIES, 6, ""],
	"Random2": [UNIT, "", ALLIES, 6, ""],
	"Random3": [UNIT, "", ALLIES, 6, ""],
	"Villager": ["res://Scenes/villager.tscn", "", ALLIES, 1, ""],
	"Villager2": ["res://Scenes/villager.tscn", "", ALLIES, 1, ""],
	"SpiritW": ["res://Scenes/starman.tscn", "", SPIRITS, 6, "Spirit of Lightning"],
	"SpiritE": ["res://Scenes/starman.tscn", "", SPIRITS, 6, "Spirit of Lightning"],
	"DeathKnight": [UNIT, "paladin", LONE, 7, "Death Knight"],
}
# the demo's cast name -> node name here
const NODE := {"wizard": "Wizard", "paladin": "Paladin", "rogue": "Rogue", "barbarian": "Barbarian", "fighter": "Fighter",
	"random_1": "Random1", "random_2": "Random2", "random_3": "Random3", "villager": "Villager", "starman_w": "SpiritW",
	"starman_e": "SpiritE", "death_knight": "DeathKnight"}
# the randomized party's class by what it holds (its main item's part file)
const BY_ITEM := [["staff", "wizard"], ["wand", "mage"], ["tome", "wizard"], ["bow", "ranger"], ["symbol", "cleric"], ["lute", "bard"],
	["dagger", "rogue"], ["axe", "berserker"]]


func _initialize() -> void:
	var demo := FolkDemoDark.new()
	var root := Node2D.new()
	root.name = "Starnest"
	_root = root
	var cam := Camera2D.new()
	cam.name = "Camera"
	cam.set_script(load("res://Scripts/BattleCamera.gd"))
	cam.position = Vector2(240, 135)  # the demo's frame: the world's top-left 480 x 270 (the project's viewport at zoom 1)
	cam.set("framed", true)  # held there through preparation
	_own(root, cam)
	var battle := Node2D.new()
	battle.name = "Battle"
	battle.set_script(load("res://Scripts/Battle.gd"))
	battle.set("prep", true)  # opens on its preparation screen
	var spawns: Dictionary[Faction, Vector2i] = {load(PLAYER): SPAWN, load("res://Factions/nemes.tres"): SPAWN}
	battle.set("spawns", spawns)
	battle.set("area_tags", [&"star", &"void"] as Array[StringName])
	_own(root, battle)
	var map := TileMapLayer.new()
	map.name = "Map"
	map.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_own(battle, map)
	_lay(demo, map)
	var nest := LitProp.new()
	nest.name = "Nest"
	nest.cell = FolkDemoDark.NEST_CELL
	_own(battle, nest)  # (after the map, before the units: its back under them, its front over its sitter)
	var units := Node2D.new()
	units.name = "Units"
	_own(battle, units)
	var party := FolkParty.party(demo.party_seed, 3)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(FIGS))
	var cast: Array = demo.cast()
	cast.insert(4, ["villager_2", "u-villager-tired-ai", DRAINED_CELL, true, []])  # (the Duet's drained look replaces the figure when it lands)
	var order := ["wizard", "paladin", "rogue", "barbarian", "fighter", "random_1", "random_2", "random_3", "villager", "villager_2",
		"starman_w", "starman_e", "death_knight"]  # the player's leader first (HUD._stand_in: the first of the highest level)
	cast.sort_custom(func(a: Array, b: Array) -> bool: return order.find(a[0]) < order.find(b[0]))
	var looks := {}
	for c: Array in cast:
		var nm := String(c[0])
		var node := String(NODE.get(nm, "Villager2"))
		var w: Array = WHO[node]
		var fig_path := ""
		if c[1] is String:
			fig_path = RUNTIME % c[1]
		else:
			var i := party.find(c[1]) + 1
			fig_path = FIGS + "starnest-random-%d.json" % i
			var f := FileAccess.open(fig_path, FileAccess.WRITE)
			f.store_string(JSON.stringify(c[1], " ", false))
			f.close()
			w = w.duplicate()
			w[1] = _role_of(c[1])
		var u: Node = (load(String(w[0])) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
		u.name = node
		u.set("cell", c[2])
		u.set("faction", load(String(w[2])))
		if String(w[1]) != "":
			u.set("role", load("res://Roles/%s.tres" % w[1]))
		u.set("level", int(w[3]))
		if String(w[4]) != "":
			u.set("nick", String(w[4]))
		if String(w[2]) == PLAYER:
			u.set("with_player", true)
		var d := UvDoll.new()
		d.figure = fig_path
		var shows: Dictionary = FolkDemoDark.SHOWS.get(FolkDemoDark.tile_of(nm), {})
		if shows.has("part_tags"):
			d.part_tags = (shows["part_tags"] as Dictionary).duplicate(true)
		if shows.has("modifiers"):
			var mods: Array[StringName] = []
			for m: Variant in shows["modifiers"]:
				mods.append(StringName(String(m)))
			d.modifiers = mods
		u.set("doll", d)
		_own(units, u)
		var look := {}
		if shows.has("emote"):
			look["emote"] = String(shows["emote"])
		if shows.has("injury"):
			look["injury"] = (shows["injury"] as Dictionary).duplicate()
		for step: Array in c[4]:  # the demo's opening emote (the villager's doze, then sleep: the looping one is what stays)
			if String(step[1]).begins_with("emote:"):
				var e := String(step[1]).substr(6)
				if bool(UvFolk.effect(e).get("loop", false)):
					look["emote"] = e
		if nm == "villager":
			look["sits_in"] = "Nest"
		if nm == "villager_2":
			look["emote"] = "sleep"  # HOOK: the Duet's kneeling, drained pose (unconscious) goes here once it exists
		if not look.is_empty():
			looks[node] = look
	var op := OpeningLooks.new()
	op.name = "Opening"
	op.looks = looks
	_own(battle, op)
	var ml := MapLight.new()
	ml.name = "Light"
	_own(battle, ml)
	var ps := PackedScene.new()
	var err := ps.pack(root)
	if err == OK:
		err = ResourceSaver.save(ps, OUT)
	print("STARNEST scene ", OUT, " ", error_string(err), " units ", units.get_child_count())
	root.free()
	demo.free()
	quit(0 if err == OK else 1)


var _root: Node


func _own(parent: Node, n: Node) -> void:
	parent.add_child(n)
	n.owner = _root


# The demo's ground (space_map with its powered tiles) as the map's cells: a source per terrain, its look, the terrain as custom data.
func _lay(demo: FolkDemoDark, map: TileMapLayer) -> void:
	var cells := FolkDemoDark.space_map()
	for w: String in FolkDemoDark.POWERED:
		var pt: Terrain = load(String(FolkDemoDark.POWERED[w][0]))
		for c: Vector2i in demo.powered_cells(String(FolkDemoDark.POWERED[w][1])):
			cells[c] = pt
	var ts := TileSet.new()
	ts.tile_size = Vector2i(T, T)
	ts.add_custom_data_layer()
	ts.set_custom_data_layer_name(0, "terrain")
	ts.set_custom_data_layer_type(0, TYPE_OBJECT)
	var ids := {}
	var placeholder: Texture2D = load("res://Tiles/placeholder.png")
	for tr: Terrain in cells.values():
		if ids.has(tr):
			continue
		var src := TileSetAtlasSource.new()
		src.texture = tr.look if tr.look and tr.look.resource_path != "" else placeholder
		src.texture_region_size = Vector2i(T, T)
		ids[tr] = ts.add_source(src)
		src.create_tile(Vector2i.ZERO)
		src.get_tile_data(Vector2i.ZERO, 0).set_custom_data("terrain", tr)
	map.tile_set = ts
	for c: Vector2i in cells:
		map.set_cell(c, ids[cells[c]], Vector2i.ZERO)


static func _role_of(fig: Dictionary) -> String:
	var held := String(fig.get("weapon", "")) + " " + String(fig.get("offhand", ""))
	for p: Array in BY_ITEM:
		if held.contains(String(p[0])):
			return String(p[1])
	return "fighter"
