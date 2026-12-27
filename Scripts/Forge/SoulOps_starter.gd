class_name StarterOps
extends SoulOps

# The verbs of a new game's starter (docs/plans/ws3-starter.md): SoulOps' verbs that make a starter, in the same words and gates. Its side and class are
# the entry lineup's (Starter.lineup()); its level is free from 1 to the top (Entry's rule: a skill point a level past the first), so `level` is not the
# expanded one; its stats, HP and skills have no verb (a starter's stats are its class's). Persona is its temper.

const KEEP := [&"name", &"side", &"class", &"species", &"body", &"figure", &"style", &"build", &"tint", &"beard", &"wear", &"hair", &"garb", &"hold", &"temper", &"also", &"level"]


func verbs() -> Dictionary:
	var all := super()
	var out := {}
	for v: StringName in KEEP:
		out[v] = all[v]
	out[&"level"] = {args = ["level"], title = "Level", doc = "the level it starts at"}
	return out


func words_for(verb: StringName, arg: int, said: Array = []) -> PackedStringArray:
	match verb:
		&"side":
			return _of(Starter.lineup().sides)
		&"class":
			return _of(Starter.lineup().roles)
		&"level":
			return PackedStringArray(range(1, Unit.MAX_LEVEL + 1).map(func(i: int) -> String: return str(i)))
	return super(verb, arg, said)


func plan(verb: StringName, words: Array) -> Dictionary:
	var w0 := str(words[0]).to_lower() if words.size() > 0 else ""
	match verb:
		&"side", &"class":
			var r := _res(&"Faction" if verb == &"side" else &"Role", w0)
			if r == null or r.resource_path.get_file().get_basename() not in words_for(verb, 0):
				return refuse(&"bad_word", verb, 0, w0)
		&"level":
			if not w0.is_valid_int() or int(w0) < 1 or int(w0) > Unit.MAX_LEVEL:
				return refuse(&"bad_word", verb, 0, w0)
			return {writes = [["level", int(w0)]], shown = [w0]}
	return super(verb, words)


func _of(rows: Array) -> PackedStringArray:
	var out := PackedStringArray()
	for r: Resource in rows:
		out.append(r.resource_path.get_file().get_basename())
	return out
