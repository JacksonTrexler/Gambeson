extends Test

# Modular figures (docs/sprite-components.md section 13): rigs, pieces and the Tavern. Pieces stack by their rig's slot order and what a unit
# equips dresses a UV figure (UvDoll.takes, DollLook); a canine rig plays the unit states from its own file, its head swaps, its body
# types reshape it by seams; a look survives the save (UvDoll.to_dict, Unit.from_dict); the Tavern dresses a roster entry. Godot drawing
# the same pixels as Util/rig.py is uv_walk_test's (every figure spec, the wolves and the armoured ones among them).

const BREASTPLATE := "res://Assets/uv/pieces/humanoid/breastplate-ai.tres"
const CUIRASS := "res://Assets/uv/pieces/folk/cuirass-ai.tres"
const GAUNTLETS := "res://Assets/uv/pieces/humanoid/gauntlets-ai.tres"
const GREAT_HELM := "res://Assets/uv/parts/humanoid/great-helm-ai.tres"
const W49_PLATE := "res://Parts/armor/plate_harness-ai.tres"
const PUP_HEAD := "res://Assets/uv/parts/canine/pup-head-ai.tres"


func _same(a: Image, b: Image) -> bool:
	return a.get_size() == b.get_size() and a.get_data() == b.get_data()


func _opaque(img: Image) -> int:
	var n := 0
	for y in img.get_height():
		for x in img.get_width():
			if img.get_pixel(x, y).a8 != 0:
				n += 1
	return n


# A UV figure takes texture pieces and component parts, never the older plain parts; the older dolls the reverse. What it equips changes
# its frames, and the plain doll it wears them over stays as it was.
func test_equipping_dresses_a_uv_figure() -> void:
	var doll: UvDoll = load("res://Dolls/uv_journeyer.tres")
	var plate: SpritePart = load(BREASTPLATE)
	var helm: SpritePart = load(GREAT_HELM)
	var old: SpritePart = load(W49_PLATE)
	ok(doll.takes(plate) and doll.takes(helm) and not doll.takes(old), "a UV figure takes pieces and component parts, not a w49 part")
	var wolf: Paperdoll = load("res://Dolls/wolf.tres")
	ok(not wolf.takes(plate) and wolf.takes(old), "the older doll the reverse")
	var bare := doll.frames().get_frame_texture(&"walk", 0).get_image()
	var worn: Array[SpritePart] = [old, plate, helm]
	var dressed := doll.wearing(worn) as UvDoll
	ok(dressed != doll and dressed.worn.size() == 2, "a copy wears the two it takes: %d" % dressed.worn.size())
	var on := dressed.frames().get_frame_texture(&"walk", 0).get_image()
	ok(not _same(bare, on), "the breastplate and helm change its frames")
	ok(_same(bare, doll.frames().get_frame_texture(&"walk", 0).get_image()) and doll.signature() != dressed.signature(), "the doll itself is untouched")
	var spec := dressed.spec()
	ok(String(spec["helmet"]).ends_with("great-helm-ai.png") and String((spec["textures"] as Array)[-1]).ends_with("breastplate-ai.png"), "the helm takes the helmet slot, the plate stacks last: %s" % [spec["textures"]])
	var gl: SpritePart = load(GAUNTLETS)
	var order := UvDoll.dress(UvFigure.json(UvFigure.res(doll.figure)), [gl, plate])
	var tex: Array = order["textures"]
	ok(String(tex[-2]).ends_with("breastplate-ai.png") and String(tex[-1]).ends_with("gauntlets-ai.png"), "pieces stack in the rig's slot order (torso under gloves), whatever order they come in")


# A canine figure plays the unit states from its rig file (attacking a bite, heavy a pounce, downed lying down); a swapped head changes only
# what the head covers; a large body is longer and taller than a medium one.
func test_canine_rig() -> void:
	var wolf: UvDoll = load("res://Dolls/uv_wolf.tres")
	var f := wolf.frames()
	for n: String in ["default", "waiting", "walk", "attacking", "heavy", "agile", "hit", "cast", "downed", "defeated"]:
		ok(f.has_animation(n) and f.get_frame_count(n) > 0, "the wolf plays %s" % n)
	ok(f.get_frame_count(&"attacking") == UvRig.animation(UvRig.rig("canine"), "bite")["frames"].size(), "attacking plays its bite")
	ok(wolf.held_class() == &"unarmed" and DollLook.resolve(f, &"downed.unarmed") == &"downed", "unarmed; downed.<pose> finds its own downed")
	var pup := UvDoll.new()
	pup.figure = wolf.figure
	var heads: Array[SpritePart] = [load(PUP_HEAD)]
	pup.pieces = heads
	ok(String(pup.spec()["head"]).ends_with("pup-head-ai.png") and not _same(pup.still(), wolf.still()), "a pup head swaps onto the same body")
	var big := UvDoll.new()
	big.figure = wolf.figure
	big.body = &"large"
	ok(_opaque(big.still()) > _opaque(wolf.still()), "a large body is bigger: %d px over %d" % [_opaque(big.still()), _opaque(wolf.still())])
	var m := UvRig.derived("Assets/uv/canine/stand-canine-ai.png", &"medium")
	var l := UvRig.derived("Assets/uv/canine/stand-canine-ai.png", &"large")
	var mf: Dictionary = m[1]["frames"][0]
	var lf: Dictionary = l[1]["frames"][0]
	ok(PartData.v2(lf["neck"]) == PartData.v2(mf["neck"]) + Vector2i(1, -2) and PartData.v2(lf["paw_f"]).y == 0, "the neck rides the longer back and the taller legs and belly; the paws stay down: %s" % [lf["neck"]])


# A look keeps through the save: to_dict and back are the same doll (pieces, colours, bare slots, body), and a roster entry's look dresses
# the unit made from it.
func test_look_keeps() -> void:
	var d := UvDoll.new()
	d.figure = "res://Assets/uv/figures/t0-tavern-ai.json"
	d.body = &"stout"
	var ps: Array[SpritePart] = [load(BREASTPLATE), load(GREAT_HELM)]
	d.pieces = ps
	var cs: Dictionary[String, Color] = {"cloth": Color("#3a7bd5")}
	d.colors = cs
	var nb: Array[StringName] = [&"hair"]
	d.bare = nb
	var back := UvDoll.from_dict(JSON.parse_string(JSON.stringify(d.to_dict())))
	ok(back != null and back.signature() == d.signature(), "back from the save as it went in: %s" % (back.signature() if back else "null"))
	ok(not d.spec().has("hair") and d.spec()["ramps"]["cloth"] == "#3a7bd5", "a bare slot is empty; a colour is a dye")
	var u := Battle.from_role(lancin, load("res://Roles/fighter.tres"), "Tess")
	u.from_dict({"name": "Tess", "level": 1, "figure": d.to_dict()})
	ok(u.doll is UvDoll and (u.doll as UvDoll).signature() == d.signature(), "a roster entry's look dresses its unit")
	u.free()


# The Tavern: its slots and grids come from the rig and the pieces there are; a pick and a colour change the look; Save puts it in the
# roster entry.
func test_tavern() -> void:
	var was := Game.roster.duplicate(true)
	Game.roster.assign([{"faction": lancin.resource_path, "role": "res://Roles/fighter.tres", "name": "Brann", "level": 1}])
	var t: Tavern = load(Tavern.SCENE).instantiate()
	t.travels = false
	tree.root.add_child(t)
	ok(t.who == 0 and t.rig == "folk" and t.cats.has_node("presets") and t.cats.has_node("torso") and t.cats.has_node("helmet"), "it dresses the leader as a folk figure, slot by slot")
	ok(t.colours.get_child_count() == 10, "ten colour slots: eyes, skin, three armour, boots, pants, shirt, hair, accessories (%d)" % t.colours.get_child_count())
	var need: Vector2 = t.get_child(1).get_combined_minimum_size()  # the margin holding the screen: it must fit the 480x270 design
	ok(need.x <= 480 and need.y <= 270, "the Tavern's least size fits 480x270 (%s)" % need)
	ok(t.find_children("*", "ScrollContainer", true, false).filter(func(c: Node) -> bool: return "Popup" not in str(c.get_path())).all(func(c: ScrollContainer) -> bool: return c.follow_focus), "a pad walking down a list scrolls to what it focuses")
	ok(Pad.first_focus(t) == t.cats.get_node(t.category), "a pad starts on the slot list")
	t.show_slot("torso")
	ok(t.grid.get_child_count() >= 1 + UvCatalog.options("folk", "torso").size(), "the torso grid: Own and every torso piece")
	t.show_slot("hair")
	ok(t.heading.text == "Hair" and (t.cats.get_node("hair") as Button).button_pressed, "a slot's heading is its name once, and the list follows the grid")
	var hair: SpritePart = UvCatalog.options("folk", "hair")[0]
	ok(t._thumb("hair", hair).get_size() == Vector2(Tavern.THUMB, Tavern.THUMB) and t._thumb("hair", hair).get_image().get_data() != t._thumb("shirt", null).get_image().get_data(), "a hair cell is the head close up, not the figure shrunk")
	t.show_slot("head")
	ok(t.grid.get_child_count() >= UvCatalog.options("folk", "head").size() and UvCatalog.options("folk", "head").size() >= 10, "heads: the ones taken from the unit art and the older ones")
	var plate: SpritePart = load(CUIRASS)
	t.pick("torso", plate)
	t.pick("hair", null)
	t.set_colour("armor", Color("#b03a2e"))
	t.style_pick.select(1)
	t.style_pick.item_selected.emit(1)
	t.save_look()
	var kept: Dictionary = Game.roster[0].get("figure", {})
	ok(CUIRASS in kept.get("pieces", []) and "hair" in kept.get("bare", []) and kept.get("colors", {}).get("armor") == "#b03a2e" and kept.get("style") == "nimble", "Save keeps the cuirass, no hair, the red armour and the nimble style: %s" % kept)
	t.pick("torso", null)
	ok(t.holding("torso") == null, "Own empties the slot")
	t.reset_look()
	ok(t.holding("torso") == plate, "Reset goes back to the saved look")
	t.use_preset(Tavern.PRESETS + "dwarf-warrior-ai.json")
	ok(t.doll.body == &"stout" and t.doll.style == &"heavy" and t.doll.pieces.is_empty(), "a preset starts over: a stout dwarf moving heavily")
	t.wince("spike")
	ok(not t._wince.is_empty() or t.preview.texture != null or (t.live_shown() and not t._fx_steps.is_empty()), "the flinch preview plays over the animation")
	t.free()
	Game.roster.assign(was)


# Overlays (Assets/rigs/<rig>.d/*.json) lay over the rig by name order: a dict in both merges key by key, anything else replaces, a later
# file over an earlier. (The derived-base cache is keyed on the parameters a body gives, so bodies alike share one: test_canine_rig.)
func test_overlays() -> void:
	var p := "res://Assets/rigs/folk.d/zz-test-%d.json" % OS.get_process_id()
	var R := UvFolk.R()
	var styles: int = (R["styles"] as Dictionary).size()
	var anims: int = (R["styles"]["steady"].get("anims", {}) as Dictionary).size()
	FileAccess.open(p, FileAccess.WRITE).store_string(JSON.stringify({"_about": "later", "styles": {"steady": {"_probe": [1, 2]}}}))
	UvRig._rigs.erase(UvFolk.RIG)
	var M := UvFolk.R()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	UvRig._rigs.erase(UvFolk.RIG)
	ok(M["styles"]["steady"].get("_probe") == [1.0, 2.0], "an overlay adds a key deep in the rig")
	ok((M["styles"] as Dictionary).size() == styles and (M["styles"]["steady"].get("anims", {}) as Dictionary).size() == anims, "dicts merge: every style and animation kept")
	ok(String(M.get("_about", "")) == "later", "a later file replaces an earlier one's value (00-about, then zz-test)")
	ok(not UvFolk.R()["styles"]["steady"].has("_probe"), "gone with its file")
