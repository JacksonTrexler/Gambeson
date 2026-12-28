class_name TileHelp

# What the tiles that do something say in Help (the Ground page; docs/plans/wt6-tilehelp.md): the legend of the power sigils
# (TileCompose.power_words, tiles.d/25-sigils.json) and one line a tile: its effects as the tile pane lists them, and the marks
# it wears. Read from the terrains and the sigil table, so a new tile or sigil joins the page with no edit here.
# Entries are [name, kind, Glossary markup]; Guide.text() and Util/help.gd both draw them like Glossary terms.

const KIND := "tile"


static func entries() -> Array:
	var out: Array = legend()
	for t in powered():
		out.append([t.name, KIND, line(t)])
	return out


# One entry a side: where its sigils sit, their colour, and each shape with the word it stands for.
static func legend() -> Array:
	var k := TileCompose.knobs()
	var out := []
	for side in [["sigil_helpful", "Helpful marks"], ["sigil_harmful", "Harmful marks"]]:
		var words: Array = k.get(side[0], [])
		if words.is_empty():
			continue
		var part := TileCompose.dress_part(StringName(k.get("dress", {}).get(words[0], [""])[0]))
		var tint: String = k.get("sigil_tint", {}).get(String(part.slots.get(&"prop", "")), "")
		var where := "Bottom-right" if part.offset.x > 0 else "Bottom-left"
		out.append([side[1], KIND, "%s, %s: %s." % [where, tint, ", ".join(words.map(func(w: String) -> String: return "%s = %s" % [_shape(w), w]))]])
	return out


# The terrains with effects, afflicts or at_end, by name.
static func powered() -> Array[Terrain]:
	var out: Array[Terrain] = []
	for f in DirAccess.get_files_at("res://Terrain"):
		if f.ends_with(".tres"):
			var t: Terrain = load("res://Terrain/" + f)
			if not (t.effects.is_empty() and t.afflicts.is_empty() and t.at_end.is_empty()):
				out.append(t)
	out.sort_custom(func(a: Terrain, b: Terrain) -> bool: return a.name < b.name)
	return out


# "Heal: 10% each turn; Poison: 5% each turn (at turn end) · mark: plus": what it does as the tile pane words it (HUD._tile_effects), then its marks.
static func line(t: Terrain) -> String:
	var parts: PackedStringArray = []
	for group in Effect.conditions(t.effects):
		parts.append(Effect.summarize(group, true))
	for when in [[t.afflicts, &"on_enter", "on entering"], [t.at_end, &"turn_end", "at turn end"]]:
		for group in Effect.conditions(when[0]):
			parts.append("%s (%s)" % [Effect.summarize(group, true), Glossary.term(when[1], when[2])])
	var out := "; ".join(parts)
	var marks := TileCompose.power_words(t).map(_shape)
	return out if marks.is_empty() else "%s · mark: %s" % [out, ", ".join(marks)]


static func _shape(word: String) -> String:
	return TileCompose.knobs().get("sigil_shape", {}).get(word, word)
