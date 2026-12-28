extends Test

# The Starnest scenario (docs/plans/starnest-scenario.md; Jackson: "turn demo scene into a scenario: what I see should be what the
# preparation screen looks like at full intel no UI"): it is listed and opens on its preparation screen with the demo's ground, cast and
# sides, its seven powered tiles under the units the demo puts on them; full intel reveals every unit; MapLight lights the battle with
# the demo's rig and the demo's tile-light rule.

const SCENE := "res://Scenes/starnest.tscn"


func _battle() -> Battle:
	var m: Node = (load(SCENE) as PackedScene).instantiate()
	for u: Node in m.get_node("Battle/Units").get_children():
		u.set("live_folk", true)  # on the live tree whatever the project setting (an earlier test may have switched it off)
	tree.root.add_child(m)
	return m.get_node("Battle")


func test_scenario() -> void:
	var s := Scenario.by_path(SCENE)
	ok(s != null and s.name == "Starnest" and Play.is_map(SCENE), "the Starnest scenario plays its map scene")
	var b := _battle()
	await tree.process_frame
	ok(b.phase == Battle.Phase.PREP, "it opens on its preparation screen")
	var demo := FolkDemoDark.new()
	var want := FolkDemoDark.space_map()
	for w: String in FolkDemoDark.POWERED:
		for c: Vector2i in demo.powered_cells(String(FolkDemoDark.POWERED[w][1])):
			want[c] = load(String(FolkDemoDark.POWERED[w][0]))
	var off := want.keys().filter(func(c: Vector2i) -> bool: return b.ground_of(c) != want[c])
	ok(off.is_empty(), "its ground is the demo's, powered tiles and all (%d cells off: run Util/starnest_scene.gd)" % off.size())
	var U := b.get_node("Units")
	var sides := {}
	for u: Unit in U.get_children():
		sides[u.faction.resource_path.get_file().get_basename()] = true
	ok(U.get_child_count() == 13 and sides.keys().size() == 4, "13 units on 4 sides (%s)" % [sides.keys()])
	var spirits := U.get_children().filter(func(u: Unit) -> bool: return u.nick == "Spirit of Lightning")
	ok(spirits.size() == 2, "two Spirits of Lightning")
	var on := {"heal": "Paladin", "empower": "Barbarian", "protect": "Fighter", "energize": "Wizard", "debuff": "Random1", "daze": "Random2", "damage": "Random3"}
	for w: String in on:
		var u: Unit = U.get_node(String(on[w]))
		ok(b.ground_of(u.cell).resource_path == String(FolkDemoDark.POWERED[w][0]), "%s stands on the %s tile" % [u.name, w])
	demo.free()
	b.get_parent().free()


func test_full_intel() -> void:
	var b := _battle()
	await tree.process_frame
	var o: Unit = b.get_node("Units/Wizard")
	var hidden := func() -> Array:
		return b.get_node("Units").get_children().filter(func(u: Unit) -> bool:
			var r := b.read(o, u)
			return u != o and (r.silhouette() or r.faction == null))
	ok(not hidden.call().is_empty(), "before: the glare of the powered tiles hides some (a light zone)")
	b.full_intel(o.faction)
	ok(hidden.call().is_empty() and not b.sight, "full intel: every unit made out, no fog (%s)" % [hidden.call().map(func(u: Unit) -> String: return u.name)])
	b.get_parent().free()


func test_lighting() -> void:
	var b := _battle()
	await tree.process_frame
	await tree.process_frame
	var ml := b.get_node_or_null("Light") as MapLight
	ok(ml != null and ml.rig != null and b.map.material == ml.rig.map_mat, "MapLight lights the battle's map with its rig")
	var trees := b.units.values().filter(func(u: Unit) -> bool: return u.folk_tree != null).size()
	ok(trees > 0 and ml.lit_count() == trees and b.units.values().all(func(u: Unit) -> bool: return u.folk_tree == null or u.folk_tree.lit_material != null),
		"every unit's live tree is lit (%d of %d)" % [ml.lit_count(), trees])
	var nest := b.get_node("Nest") as LitProp
	ok(ml.rig.statics.any(func(l: Dictionary) -> bool: return l["at"] == nest.global_position + nest.light_at), "the nest gives off its light")
	var same := true
	for c: Vector2i in b.map.get_used_cells():
		same = same and MapLight.tile_light(b.ground_of(c)) == FolkDemoDark.tile_light(b.ground_of(c))
	ok(same, "a tile lights the battle as it lights the demo")
	b.get_parent().free()
