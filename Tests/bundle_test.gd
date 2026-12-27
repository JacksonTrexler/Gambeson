extends Test

# World bundles (Scripts/Tiles/Bundle.gd, docs/plans/wt4-share.md): a scenario exported with the player's tile, set piece (joined by tag) and map
# comes back after a wipe with the same hidden ids and the same files; a bundle that is unsafe (a script in it or named, a ".." path, a
# picture by path, a picture without the Worldkey) is refused with its reason and writes nothing. Tests/run.gd points Content.ROOT at the run's own.

var SCRATCH := "user://bundle_test_%d" % OS.get_process_id()


func _wipe() -> void:
	for kind in Content.KINDS:
		for d in [Content.user_dir(kind), Content.ROOT + "/" + str(Content.KINDS[kind].icons)]:
			if DirAccess.dir_exists_absolute(d):
				for f in DirAccess.get_files_at(d):
					DirAccess.remove_absolute(d + "/" + f)
	Content.refresh()


# Every file in the player's folders now.
func _written() -> Array:
	var out := []
	for kind in Content.KINDS:
		for d in [Content.user_dir(kind), Content.ROOT + "/" + str(Content.KINDS[kind].icons)]:
			if DirAccess.dir_exists_absolute(d):
				for f in DirAccess.get_files_at(d):
					out.append(d + "/" + f)
	return out


func _put(kind: StringName, id: String, r: Resource) -> String:
	Content.gid(r)
	var p := Builder.write(r, Content.user_dir(kind), id)
	Content.refresh()
	return p


# A scenario on the player's map, whose ground and set piece are the player's tile; a piece of another tag stays out.
func _world() -> Dictionary:
	_wipe()
	var t := Terrain.new()
	t.name = "Bundle Moss"
	t.enter = 2
	t.tags.assign([&"wet"])
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.2, 0.5, 0.3))
	t.look = ImageTexture.create_from_image(img)
	_put(&"terrain", "bundle_moss", t)
	var icon := Content.icon_path(&"terrain", "user:bundle_moss")
	DirAccess.make_dir_recursive_absolute(icon.get_base_dir())
	img.save_png(icon)
	var moss := Content.find(&"terrain", "user:bundle_moss") as Terrain
	var sp := SetPiece.new()
	sp.tags.assign([&"bundle_test"])
	sp.terrain = moss
	sp.share = 0.1
	_put(&"setpiece", "bundle_grove", sp)
	var other := SetPiece.new()
	other.tags.assign([&"bundle_elsewhere"])
	_put(&"setpiece", "bundle_other", other)
	var a := ArenaSetup.new()
	a.name = "Bundle Field"
	a.modifiers.assign([&"bundle_test"])
	var g := Locale.new()
	g.rows = PackedStringArray(["mm"])
	g.key = {"m": moss}
	a.ground = g
	_put(&"arena", "bundle_field", a)
	var s := Scenario.new()
	s.name = "Bundle Hold"
	s.objective = "Hold the grove"
	s.arena = Content.find(&"arena", "user:bundle_field") as ArenaSetup
	_put(&"scenario", "bundle_hold", s)
	var texts := {}
	for p in _written():
		if p.ends_with(".tres"):
			texts[p] = _plain(FileAccess.get_file_as_string(p))
	return texts


static func _plain(text: String) -> String:
	return RegEx.create_from_string("\\suid=\"[^\"]*\"").sub(text, "", true)


func test_round_trip_keeps_gids_and_files() -> void:
	var before := _world()
	var out := Bundle.export_bundle(&"scenario", "bundle_hold", SCRATCH)
	ok(out.ok and out.files == 4 and out.art == 1, "exported the scenario, map, tile and tagged piece, the tile's picture with the key open (%s)" % [out])
	_wipe()
	var r := Bundle.import_bundle(out.get("path", ""))
	ok(r.ok and r.root.id == "user:bundle_hold", "imported (%s)" % r.get("why", r.get("root")))
	for p: String in before:
		var back := _plain(FileAccess.get_file_as_string(p)) if FileAccess.file_exists(p) else ""
		if p.contains("bundle_other"):
			ok(back == "", "a piece of another tag stayed out")
		else:
			ok(back == before[p] and back.contains("metadata/gid"), "%s back as it was, its hidden id kept" % p.get_file())
	var s := Content.find(&"scenario", "user:bundle_hold") as Scenario
	var moss: Terrain = s.arena.ground.key["m"] if s and s.arena and s.arena.ground else null
	ok(moss and moss.name == "Bundle Moss" and moss.look and moss.look.get_width() == 32 and Content.id_of(moss) == "user:bundle_moss", "it loads, its map's ground the player's tile")
	ok(FileAccess.file_exists(Content.icon_path(&"terrain", "user:bundle_moss")), "the tile's picture is back")
	# Imported again over itself: the same hidden ids replace their files, no copies.
	var again := Bundle.import_bundle(out.path)
	ok(again.ok and _written().size() == r.written.size(), "importing again updates the same files (%d)" % _written().size())


# The good bundle as data, to spoil.
func _bundle() -> Dictionary:
	_world()
	var got := Bundle.gather(&"scenario", "user:bundle_hold")
	_wipe()
	return got.bundle


func _refused(data: Dictionary, why: String, what: String) -> void:
	_wipe()
	DirAccess.make_dir_recursive_absolute(SCRATCH)
	var p := SCRATCH + "/bad.gworld"
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_string(JSON.stringify(data))
	f.close()
	var r := Bundle.import_bundle(p)
	ok(not r.ok and str(r.get("why", "")).contains(why), "%s: refused (%s)" % [what, r.get("why", "imported")])
	ok(_written().is_empty(), "%s: nothing written" % what)


func _spoil(data: Dictionary, i: int, from: String, to: String) -> Dictionary:
	var d: Dictionary = data.duplicate(true)
	d.files[i].text = d.files[i].text.replace(from, to)
	return d


func test_unsafe_bundles_refused() -> void:
	var good := _bundle()
	var head: String = good.files[0].text.split("\n")[0]
	var embed := "%s\n\n[sub_resource type=\"GDScript\" id=\"x\"]\nscript/source = \"func _init(): pass\"\n" % head
	_refused(_spoil(good, 0, head, embed), "holds a GDScript", "an embedded script")
	_refused(_spoil(good, 0, "res://Scripts/Scenario.gd", "res://Util/recipe.gd"), "names the script", "a script outside the game's folders")
	_refused(_spoil(good, 0, "res://Scripts/Scenario.gd", "res://Scripts/Battle.gd"), "names the script", "a game script that is no Resource class")
	_refused(_spoil(good, 0, "bundle://arena/bundle_field", "bundle://arena/../bundle_field"), "names bundle://arena/../", "a .. path")
	var bad_id: Dictionary = good.duplicate(true)
	bad_id.files[1].id = "../evil"
	_refused(bad_id, "bad id", "a .. id")
	var pic := "%s\n[ext_resource type=\"Texture2D\" path=\"user://pic.png\" id=\"9_pic\"]" % head
	_refused(_spoil(good, 0, head, pic), "picture outside the game", "a picture by path")
	_refused(_spoil(good, 0, "Hold the grove", "Hold Object(GDScript, \\\"x\\\")"), "inline Object", "an object built inline")
	var was := Expanded.debug
	var stash := Game.stash.duplicate()
	Expanded.debug = false
	Game.stash.clear()
	_refused(good, "needs the Worldkey", "a picture without the Worldkey")
	Game.stash.append(load("res://Items/worldkey.tres"))
	var p := SCRATCH + "/bad.gworld"
	var r := Bundle.import_bundle(p)
	ok(r.ok, "the same bundle comes in with the Worldkey held (%s)" % r.get("why", ""))
	Expanded.debug = was
	Game.stash.assign(stash)
	_wipe()
