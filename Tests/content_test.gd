extends Test

# Player content (Scripts/Content.gd, docs/plans/forges.md 4.1): files in user://content/<kind>/ resolve beside the game's own, a save
# names them as "user:<id>" (an old save reads unchanged), a player file with a script of its own is refused before it loads, and a
# resource's hidden id (metadata/gid) is made once and kept with the file. Tests/run.gd points Content.ROOT at a folder of the run's own.


# A file written into the player's folder of `kind` (made if need be); the listing forgets what it had.
func _put(kind: StringName, file: String, res: Resource) -> String:
	DirAccess.make_dir_recursive_absolute(Content.user_dir(kind))
	var path := Content.user_dir(kind) + "/" + file
	ResourceSaver.save(res, path)
	Content.refresh()
	return path


func _text(kind: StringName, file: String, text: String) -> String:
	DirAccess.make_dir_recursive_absolute(Content.user_dir(kind))
	var path := Content.user_dir(kind) + "/" + file
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()
	Content.refresh()
	return path


func _clear() -> void:
	for kind in Content.KINDS:
		for d in [Content.user_dir(kind), Content.ROOT + "/" + str(Content.KINDS[kind].icons)]:
			if DirAccess.dir_exists_absolute(d):
				for f in DirAccess.get_files_at(d):
					DirAccess.remove_absolute(d + "/" + f)
				DirAccess.remove_absolute(d)
	for d in [Content.ROOT + "/icons", Content.ROOT]:
		DirAccess.remove_absolute(d)
	Content.refresh()


func test_player_skill_on_a_roster_bar() -> void:
	var mine: Skill = strike.duplicate()
	mine.name = "Ember Test"
	_put(&"skill", "ember_test.tres", mine)
	var s := Skill.by_id("user:ember_test")
	ok(s and s.name == "Ember Test" and Content.id_of(s) == "user:ember_test", "a player skill found by its user: id")
	var u := Battle.from_role(lancin, load("res://Roles/fighter.tres"), "Kiln")
	u.cell = b.free_near(Vector2i(0, 0))
	b.get_node("Units").add_child(u)
	b.move(u, u.cell)
	var x := Slot.new()
	x.skill = s
	x.rank = 1
	u.learned.append(x)
	u.sync_bar()
	u.set_equipped([s])
	var d := u.to_dict()
	ok("user:ember_test" in d.bar, "the bar saves it as user:<id> (%s)" % [d.bar])
	Game.hero = {faction = lancin, role = load("res://Roles/fighter.tres"), name = "Kiln"}
	Game.roster.assign([d])
	Game.equipped = [s, strike]
	ok(Save.save(), "written")
	Game.roster = []
	Game.equipped = []
	ok(Save.load_game() and Game.equipped.slice(0, 2) == [s, strike], "the starter's bar back, the player's skill beside the game's")
	var w := Battle.from_role(lancin, load(Game.roster[0].role), "Kiln")
	w.from_dict(Game.roster[0])
	b.get_node("Units").add_child(w)
	ok(s in w.get_equipped(), "the roster member's bar back with it (%s)" % [w.get_equipped()])
	_clear()


func test_player_unit_joins_the_pool() -> void:
	# as a Scenes/ unit is: an instance of unit.tscn at its root (PackedScene.pack() of an instantiated unit flattens it instead)
	var path := _text(&"unit", "hob_test.tscn", '[gd_scene load_steps=2 format=3]\n\n[ext_resource type="PackedScene" path="res://Scenes/unit.tscn" id="1"]\n\n[node name="HobTest" instance=ExtResource("1")]\ntags = Array[StringName]([&"forged"])\n')
	var img := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	img.fill(Color.RED)
	DirAccess.make_dir_recursive_absolute(Content.ROOT + "/icons/units")
	img.save_png(Content.icon_path(&"unit", "user:hob_test"))
	ok(Army.scenes().any(func(s: PackedScene): return s.resource_path == path), "a player unit is in the army pool")
	ok(Content.icon(&"unit", "user:hob_test") != null and Content.icon(&"unit", "olent_jelly") != null, "its icon found, as a game unit's")
	_clear()
	ok(not Army.scenes().any(func(s: PackedScene): return s.resource_path == path), "and leaves it when its file goes")


func test_player_script_refused() -> void:
	var head := '[gd_resource type="Resource" script_class="Skill" load_steps=3 format=3]\n\n[ext_resource type="Script" path="%s" id="1"]\n\n'
	_text(&"skill", "evil.tres", head % "res://Scripts/Skill.gd" + '[sub_resource type="GDScript" id="2"]\nscript/source = "extends Node"\n\n[resource]\nscript = ExtResource("1")\nname = "Evil"\n')
	_text(&"skill", "util.tres", head % "res://Util/paperdoll_bake.gd" + '[resource]\nscript = ExtResource("1")\nname = "Util"\n')
	_text(&"skill", "fine.tres", head % "res://Scripts/Skill.gd" + '[resource]\nscript = ExtResource("1")\nname = "Fine"\n')
	ok(Skill.by_id("user:evil") == null and Skill.by_id("user:util") == null, "an embedded script, or one outside Scripts/Behaviours/addons, is refused")
	ok(Content.all(&"skill").filter(func(p: String): return Content.is_player(p)).map(func(p: String): return p.get_file()) == ["fine.tres"], "and left out of the listing; a plain one loads")
	_clear()


const OLD := "res://Tests/fixtures/save_v2_fixture.json"


func test_old_save_unchanged() -> void:
	var text := FileAccess.get_file_as_string(OLD)
	var f := FileAccess.open(Save.PATH, FileAccess.WRITE)
	f.store_string(text)
	f.close()
	var d: Dictionary = JSON.parse_string(text)
	ok(Save.load_game(), "a save from before player content loads")
	var p := Save.pack()
	var again: Dictionary = JSON.parse_string(JSON.stringify(p))  # numbers as the file has them
	ok(["version", "equipped", "outfit", "stash", "roster"].all(func(k: String): return again[k] == d[k]), "and writes back as it was (%s, %s)" % [again.equipped, again.stash])


func test_gid_kept() -> void:
	var mine: Skill = strike.duplicate()
	var g := Content.gid(mine)
	ok(g.length() == 32 and Content.gid(mine) == g, "a gid made once")
	Content.mark_keyed(mine)
	var path := _put(&"skill", "gid_test.tres", mine)
	var back: Skill = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE)
	ok(Content.gid(back) == g and Content.is_keyed(back), "kept through save and load, Keyed too")
	_clear()


# A player's saved file is listed beside the shipped ones for the validators (ContentCheck.shipped(kinds, true)), and a skill it names
# like another player's is "name taken" with no `others` given: the names come from Content.
func test_validators_read_the_player_s_content() -> void:
	var mine: Skill = strike.duplicate()
	mine.name = "Zz Player Blow ??"
	var a := _put(&"skill", "zz_a.tres", mine)
	var b := _put(&"skill", "zz_b.tres", mine)
	var listed: Array = ContentCheck.shipped(["skill"], true).filter(func(kp: Array) -> bool: return kp[1].begins_with("user://"))
	var words := ContentCheck.problems("skill", Content.load_path(a), a).map(func(p: ContentCheck.Problem) -> String: return p.word)
	ok(listed.size() == 2 and ContentCheck.shipped(["skill"]).all(func(kp: Array) -> bool: return kp[1].begins_with("res://")), "the player's skills are listed only where asked (%s)" % [listed])
	ok("name taken" in words and b != a, "a twin among the player's own is taken by default (%s)" % [words])
	_clear()
