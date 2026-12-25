extends Test

# Fogbank lays Brainfog (a top layer) over the tiles within rank range + the caster's mod of its target. A unit
# caught in it or stepping in saves with constitution (unfair, imposed at the rank) or has its information
# lowered by the rank, but never below the level that still reads emotes; the layer drains with its setter's turns.

var fogbank: Skill = load("res://Skills/fogbank.tres")


func test_fog() -> void:
	stage(nemes, {v(3): Vector2i(3, 1), v(1): Vector2i(1, 1), v(2): Vector2i(2, 5)})
	v(3).charisma = 10  # mod 0: reach and area are the rank (2)
	v(3).learned.append(slot(fogbank, 2)); v(3).sync_bar()
	v(3).refresh()
	for u: Unit in [v(1), v(2)]:
		u.intelligence = 20; u.wisdom = 20; u.charisma = 20; u.constitution = 1
	var r := 2
	ok(b.cast_at(v(3), fogbank, Vector2i(1, 1)), "cast at a tile")
	ok(&"brainfog" in b.terrain(Vector2i(1, 1)).tags and &"brainfog" in b.terrain(Vector2i(2, 2)).tags and not &"brainfog" in b.terrain(Vector2i(2, 5)).tags, "its area is fogged, not beyond")
	ok(v(1).information() == 20.0 - r or v(1).information() == 12.0 and r >= 8, "caught in it, it fails the save: information less rank (%s)" % v(1).information())
	v(1).afflict(effect("information", -30), 2)
	ok(is_equal_approx(v(1).information(), 0.0), "other clouding is not floored")
	v(1).timed.clear()
	v(1).afflict(b.terrain(Vector2i(1, 1)).afflicts[0].duplicate(), 2, 30)
	ok(v(1).information() == 12.0, "but Brainfog never takes it below emote-reading (%s)" % v(1).information())
	v(1).timed.clear()
	v(1).constitution = 60  # mod 25: saves
	b.ground_afflicts(v(1), b.terrain(Vector2i(1, 1)))
	ok(v(1).information() == 20.0, "a strong body saves: untouched")
	b.move(v(2), Vector2i(2, 2))
	for i in 3:  # (a save at con 1, unfair: it fails it nearly always; the rng's draws move with the rules before it, w76-perception-balance)
		b.ground_afflicts(v(2), b.terrain(Vector2i(2, 2)))
		if v(2).information() < 20.0:
			break
	ok(v(2).information() < 20.0, "a weak one stepping in fails it")
	for i in 6:
		b.end_turn()
	ok(&"brainfog" not in b.terrain(Vector2i(1, 1)).tags, "the fog drains with its caster's turns")


# The layer component (Behaviours/layer.gd): pattern (Scripts/Pattern.gd) and payload are separate data - Fogbank's skill re-shaped to a line of Flood
# floods across the caster's line, falling off a tile out, and puts out fire there; laid again it keeps the deeper (Battle.lay_ranked()).
func test_layer_data() -> void:
	stage(nemes, {v(3): Vector2i(3, 1), v(1): Vector2i(1, 5)})
	v(3).charisma = 10  # mod 0: reach is the rank (2)
	var s: Skill = fogbank.duplicate()
	var l: Behaviour = fogbank.behaviours[0].duplicate()
	l.terrain = Battle.FLOOD
	l.pattern = Pattern.of(&"wall", -1, 1)
	l.says = ""
	s.behaviours = [l] as Array[Behaviour]
	v(3).learned.append(slot(s, 2)); v(3).sync_bar()
	v(3).refresh()
	var at := Vector2i(3, 3)  # straight below: the line runs left to right
	b.flames[at + Vector2i(1, 0)] = Battle.Flame.new(v(3), 3)
	ok(b.cast_at(v(3), s, at), "cast at a tile")
	ok(b.depth(at) == 2 and b.depth(at + Vector2i(1, 0)) == 1 and b.depth(at - Vector2i(1, 0)) == 1 and b.depth(at + Vector2i(0, 1)) == 0,
			"a line across, rank deep at its centre and a rank less a tile out (%d %d)" % [b.depth(at), b.depth(at + Vector2i(1, 0))])
	ok(not b.flames.has(at + Vector2i(1, 0)), "its water puts out fire")
	b.flood(at, 1, 9)
	ok(b.depth(at) == 2 and b.layers[at].size() == 1, "a shallower flood over it keeps the deeper, one layer")
	ok("Lays Flood along a line" in l.describe(2), l.describe(2))
