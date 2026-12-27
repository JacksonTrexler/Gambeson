extends Test

# The Tavern and the looks it keeps (Scripts/Tavern.gd, UvDoll.to_dict/from_dict, Unit.to_dict/from_dict): a saved look comes back with
# every piece it wore (beard, hair and beard made for the face, garb, material tags, pieces made from images, garb:// parts, species and
# build), a roster look never replaces a unit's scene doll nor shares a dictionary with the screen, and a wizard, cleric or warlock is built
# from the beard, hair, hat and robe choices.

const CLERIC := "res://Assets/uv/folk/figures/j-cleric-sun-ai.json"
const TAVERN_FIG := "res://Assets/uv/folk/figures/t0-tavern-ai.json"
const BEARD := "res://Assets/uv/parts/folk/gen-beard-wizard-gray-ai.tres"
const HAIR := "res://Assets/uv/parts/folk/gen-hair-curly-auburn-ai.tres"
const SKIRT := "res://Assets/uv/pieces/folk/robe-long-ai.tres"
const ROBE_PNG := "Assets/uv/pieces/folk/gen-robe-fire-ai.png"  # a piece with no .tres: made in code over its image
const DUELIST := "res://Scenes/uv_duelist.tscn"


static func _roundtrip(d: UvDoll) -> UvDoll:
	return UvDoll.from_dict(JSON.parse_string(JSON.stringify(d.to_dict())))  # as Save writes and reads it


func _full_doll() -> UvDoll:
	var d := UvDoll.new()
	d.figure = TAVERN_FIG
	var ps: Array[SpritePart] = [load(BEARD), load(HAIR), load(SKIRT), UvFigure.part(ROBE_PNG)]
	d.pieces = ps
	d.dye = {"hair": "gray"}
	d.colors = {"skin": Color("#c89870")}
	d.material_tags = {"robe": ["soaked"], "hair": ["flowing"]}
	d.species = &"elf"
	d.build = {"arm_w": 1, "torso_len": 1.25}
	d.style = &"nimble"
	d.ears = {"type": "long", "length": 3}  # its ears over its kin's (docs/folk/facing.md)
	return d


# Bug (b), as reported: some pieces dropped when a doll was saved. The beard never reached the figure at all (UvDoll.dress knew only the
# rig's anchored slots), and a piece made in code over an image (no .tres) was left out of the save.
func test_saved_doll_keeps_every_piece() -> void:
	var d := _full_doll()
	var f := d.spec()
	ok(String(f.get("beard", "")).ends_with("gen-beard-wizard-gray-ai.png"), "a beard piece is worn: the figure's beard (%s)" % f.get("beard", "none"))
	ok(UvFolk.prepare(f).has("beard"), "and drawn (UvFolk.prepare has its beard)")
	var e := _roundtrip(d)
	ok(e != null and e.pieces.size() == 4, "all four pieces come back from the save (%d)" % (e.pieces.size() if e else -1))
	ok(e.signature() == d.signature(), "the same look after the save (signature)\n  %s\n  %s" % [d.signature(), e.signature()])
	ok(JSON.stringify(e.spec(), "", true) == JSON.stringify(f, "", true), "the same figure after the save: beard, hair, skirt, robe, tags, species, build")
	ok(e.species == &"elf" and int(e.build["arm_w"]) == 1 and is_equal_approx(float(e.build["torso_len"]), 1.25), "species and build survive")
	ok(e.material_tags.get("robe") == ["soaked"] and e.style == &"nimble", "material tags and style survive")
	ok(e.ears == {"type": "long", "length": 3} and f.get("ears") == {"type": "long", "length": 3}, "its ears survive and reach the figure")
	ok(UvFolk.sub_image(e.spec(), UvFolk.prepare(e.spec()), {"a": "idle", "k": 0}, 8).get_data()
			== UvFolk.sub_image(f, UvFolk.prepare(f), {"a": "idle", "k": 0}, 8).get_data(), "it draws the same pixels after the save")


func test_saved_doll_keeps_garb_and_made_hair() -> void:
	var d := UvDoll.new()
	d.figure = CLERIC
	d.garb = {"robe": {"id": "fire", "color": "#9a2e1e", "pattern": "sigils", "width": 2, "pattern_tags": ["radiating=#ff9a30"]}, "hat": {}}
	d.hair_spec = {"style": "curly", "ramp": "auburn", "seed": 2}
	d.beard_spec = {"length": "flowing", "ramp": "gray"}
	var f := d.spec()
	ok(not f.has("helmet"), "the cleric's mitre taken off by an empty hat (%s)" % f.get("helmet", ""))
	ok(f["garb"]["robe"]["pattern"] == "sigils" and f["hair_spec"]["style"] == "curly" and f["beard_spec"]["length"] == "flowing", "garb and made hair over the figure's")
	var e := _roundtrip(d)
	ok(e.garb == d.garb and e.hair_spec == d.hair_spec and e.beard_spec == d.beard_spec, "garb, hair_spec and beard_spec survive the save: %s" % e.garb)
	ok(typeof(e.garb["robe"]["width"]) == TYPE_INT, "whole numbers stay whole through JSON")
	var ef := e.spec()
	var ctx := UvFolk.prepare(ef)
	ok(String(ef.get("helmet", "")) == "" and ctx.has("beard"), "after the save: no hat, a beard made for the face")
	ok(UvFolk.sub_image(ef, ctx, {"a": "idle", "k": 0}, 8).get_data() == UvFolk.sub_image(f, UvFolk.prepare(f), {"a": "idle", "k": 0}, 8).get_data(), "the same pixels")
	# a garb:// part held in memory, worn as a piece, is named by its garb path (same session)
	var mem := {"rig": "folk", "head": "Assets/uv/parts/folk/smooth-face-ai.png", "garb": {"hat": {"color": "#123456", "tip": 7}}}
	FolkGarb.expand(mem)
	var gp := FolkGarb.part(String(mem["helmet"]))
	var g := UvDoll.new()
	g.figure = TAVERN_FIG
	var gps: Array[SpritePart] = [gp]
	g.pieces = gps
	ok(String(mem["helmet"]).begins_with("garb://") and g.to_dict()["pieces"] == [mem["helmet"]], "a garb:// part is saved by its path")
	ok(_roundtrip(g).pieces == gps, "and comes back while it is held")


# Bug (a), as reported: a saved roster look replaced the scene's doll. Unit.to_dict froze the scene's doll file into every save, so the
# roster entry's copy then replaced the scene's doll in every later battle (a change to the doll file never showed, and a copy that
# lost pieces lost them for good).
func test_roster_look_never_replaces_the_scene_doll() -> void:
	var u: Unit = load(DUELIST).instantiate()
	var file: UvDoll = u.doll
	ok(file != null and file.resource_path != "", "the duelist's scene holds a doll file")
	var d := u.to_dict()
	ok(not d.has("figure"), "its save keeps no copy of the scene's doll")
	var old := d.duplicate(true)
	old["figure"] = file.to_dict()  # an older save that kept it
	var v: Unit = load(DUELIST).instantiate()
	v.from_dict(old)
	ok(v.doll == file, "an older save's copy of the scene doll leaves the scene's own doll in place")
	var look := file.to_dict()
	look["body"] = "stout"
	look["dye"] = {"hair": "gray"}
	var w: Unit = load(DUELIST).instantiate()
	w.from_dict(old.merged({"figure": look}, true))
	ok(w.doll != file and w.doll.body == &"stout" and file.body == &"medium", "a look of its own (the Tavern's) dresses it; the doll file is untouched")
	ok(w.to_dict().get("figure", {}).get("body") == "stout", "and its look is kept by the next save")
	u.free()
	v.free()
	w.free()


func test_tavern_and_roster_keep_their_own_copies() -> void:
	var was := Game.roster.duplicate(true)
	Game.roster.assign([{"faction": lancin.resource_path, "role": "res://Roles/fighter.tres", "name": "Brann", "level": 1}])
	var t: Tavern = load(Tavern.SCENE).instantiate()
	t.travels = false
	tree.root.add_child(t)
	t.pick("beard", load(BEARD))
	t.save_look()
	var kept: Dictionary = Game.roster[0]["figure"]
	ok(BEARD in kept.get("pieces", []), "the beard is saved in the roster look")
	kept["body"] = "stout"  # something else changes the roster entry
	(kept["dye"] as Dictionary)["skin"] = "pale"
	t.reset_look()
	ok(t.doll.body == &"medium" and not t.doll.dye.has("skin"), "the Tavern's saved look is its own (Reset is unchanged by the roster)")
	t.doll.dye["eye"] = "black"
	ok(not (Game.roster[0]["figure"]["dye"] as Dictionary).has("eye"), "the look on screen never reaches the roster unsaved")
	t.choose_unit(0)
	ok(t.doll.body == &"stout" and t.holding("beard") != null, "choosing the member shows its roster look, beard and all")
	t.free()
	Game.roster.assign(was)


# A wizard, cleric or warlock from the Tavern's choices: beard (generated and made for the face), hair made for the face, a hat and a
# robe with their pattern and colours; the look saved and worn by the unit.
func test_tavern_builds_a_cleric() -> void:
	var was := Game.roster.duplicate(true)
	Game.roster.assign([{"faction": lancin.resource_path, "role": "res://Roles/fighter.tres", "name": "Brann", "level": 1}])
	var t: Tavern = load(Tavern.SCENE).instantiate()
	t.travels = false
	tree.root.add_child(t)
	ok(t.cats.has_node("beard") and t.cats.has_node("hat") and t.cats.has_node("robe"), "beard, hat and robe slots")
	t.show_slot("beard")
	var beards := UvCatalog.options("folk", "beard").size()
	ok(beards >= 5 and t.grid.get_child_count() == 1 + beards + Tavern.BEARD_LENGTHS.size(), "beards: None, the %d generated, 4 made for the face (%d)" % [beards, t.grid.get_child_count()])
	t.show_slot("hair")
	ok(t.grid.get_child_count() >= 1 + 15 + Tavern.HAIR_STYLES.size() - 5, "hair: the generated set and 5 made for the face (%d)" % t.grid.get_child_count())
	var plain := t.doll.still().get_data()
	t.pick_spec("hair", t._spec_for("hair", "straight"))
	t.pick_spec("beard", {"length": "short", "ramp": "white"})
	t.show_slot("hat")
	var hats: int = (FolkGarb.samples("hats") as Dictionary).size() + (FolkGarb.samples("circlets") as Dictionary).size()
	ok(t.grid.get_child_count() == 1 + hats, "hats: None, every hat and circlet sample (%d)" % t.grid.get_child_count())
	var mitre: Dictionary = (FolkGarb.samples("hats")["mitre-white-gold"] as Dictionary).duplicate(true)
	mitre["id"] = "mitre-white-gold"
	t.pick_garb("hat", mitre)
	t.show_slot("robe")
	ok(t.grid.get_child_count() == 1 + (FolkGarb.samples("robes") as Dictionary).size(), "robes: None and every robe sample")
	ok(t.cats.get_children().filter(func(c: Node) -> bool: return c is Button and (c as Button).button_pressed).size() == 1, "one slot lit in the list")
	var alb: Dictionary = (FolkGarb.samples("robes")["cleric-white"] as Dictionary).duplicate(true)
	alb["id"] = "cleric-white"
	t.pick_garb("robe", alb)
	ok(t.colours.has_node("Garb_robe") and t.colours.has_node("robe_trim"), "the robe's choices and colours show over the colours")
	t.set_garb("robe", "pattern", "sun")
	t.set_garb("robe", "trim", "#d0a030")
	t.set_garb("hat", "pattern", "cross")
	var f := t.doll.spec()
	ok(String(f.get("helmet", "")) != "" or f["garb"]["hat"]["kind"] == "mitre", "a mitre on")
	ok(f["garb"]["robe"]["pattern"] == "sun" and f["garb"]["robe"]["trim"] == "#d0a030" and f["garb"]["hat"]["pattern"] == "cross", "pattern and trim set")
	var dressed := t.doll.still()
	ok(dressed.get_data() != plain, "the cleric looks different from the plain figure")
	t.save_look()
	var u := Battle.from_role(lancin, load("res://Roles/fighter.tres"), "Brann")
	u.from_dict(Game.roster[0])
	ok(u.doll is UvDoll and (u.doll as UvDoll).garb.get("robe", {}).get("pattern") == "sun", "the unit wears it from the next battle")
	ok((u.doll as UvDoll).still().get_data() == dressed.get_data(), "the same pixels on the unit as in the Tavern")
	u.free()
	t.show_slot("hat")
	(t.grid.get_child(0) as Button).pressed.emit()
	ok(t.doll.garb.get("hat") == {} and t.doll.garb.get("circlet") == {}, "None takes the hat off")
	t.free()
	Game.roster.assign(was)
