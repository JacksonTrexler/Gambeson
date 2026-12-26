class_name Pattern
extends Resource

# A targeting pattern (the user's "targeting patterns"; docs/plans/w93-pattern.md, forges plan 2.1, L3): the footprint an area skill
# lays, one atom every area behaviour reads (layer, zone, cone, fireball, flamewall; Blast), so a fog wall, a ring of fire or a cone
# of flood is a .tres. levels() is pure (no Battle): a forge previews it from a caster, an aim cell and a rank (PatternView).
# - kind: burst (a disk round the cell), square, ring (the burst's edge), line (from the caster toward the cell), wall (the cell and
#   its reach to either side, across the caster's line to it), cone (from the caster, `width` degrees), cross, chain (unit to nearest
#   unit within reach, `hops` times).
# - size: its reach in tiles; -1: what its behaviour says a rank reaches (by default the rank range + the skill's radius_mod's mod).
# - width: a cone's degrees at rank I; widen: degrees more a rank past I (rank range: Solar 15).
# - falloff: level lost a tile out (the level at the centre is the rank); 0 flat. A tile left at 0 or less is still in its footprint.
# - from_caster: a centred kind (burst, square, ring, cross, wall, chain) is laid round the caster, not the cell. Line and cone always
#   start at the caster.
# - caster_in: the caster's tile can be in it (a cone's never is).

const EPS := 0.0001
const KINDS := {&"burst": "Burst ??", &"square": "Square ??", &"ring": "Ring ??", &"line": "Line ??", &"wall": "Wall ??",
		&"cone": "Cone ??", &"cross": "Cross ??", &"chain": "Chain ??"}

@export_enum("burst", "square", "ring", "line", "wall", "cone", "cross", "chain") var kind: String = "burst"
@export var size := -1
@export var width := 0.0
@export var widen := 0.0
@export var falloff := 0
@export var hops := 0
@export var from_caster := false
@export var caster_in := true


static func of(k: StringName, n := -1, less := 0) -> Pattern:
	var p := Pattern.new()
	p.kind = k
	p.size = n
	p.falloff = less
	if k == &"cone":
		p.caster_in = false
	return p


# Its shown name: AI-made (" ??") until reviewed; the id stays plain.
func label() -> String:
	return KINDS.get(StringName(kind), kind)


# Whether its data is sound (the forge's validator; plan 4.3): a known kind, size >= -1, falloff >= 0.
func valid() -> bool:
	return StringName(kind) in KINDS and size >= -1 and falloff >= 0 and hops >= 0


# Each tile of it -> the level laid there (rank less falloff a tile out), in the order it lays them. from: the caster's tile; at: the
# cell aimed at; reach: what size -1 means here (its behaviour's rank reach); on_map(cell) -> bool keeps a tile (empty: all); wide: the
# rank a cone widens by (-1: rank); occupied(cell) -> bool: a unit there (chain's hops).
func levels(from: Vector2i, at: Vector2i, rank: int, reach: float, on_map := Callable(), wide := -1.0, occupied := Callable()) -> Dictionary[Vector2i, int]:
	var out: Dictionary[Vector2i, int] = {}
	var n: float = float(size) if size >= 0 else reach
	var o := from if from_caster else at
	var k := floori(n + EPS)
	match StringName(kind):
		&"burst", &"ring":
			var box := ceili(n)
			for dx in range(-box, box + 1):
				for dy in range(-box, box + 1):
					var d := Vector2(dx, dy).length()
					if d <= n + EPS and (kind == "burst" or d > n - 1.0 + EPS):
						out[o + Vector2i(dx, dy)] = rank - falloff * floori(d)
		&"square":
			for dx in range(-k, k + 1):
				for dy in range(-k, k + 1):
					out[o + Vector2i(dx, dy)] = rank - falloff * maxi(absi(dx), absi(dy))
		&"cross":
			out[o] = rank
			for i in range(1, k + 1):
				for s: Vector2i in [Vector2i(i, 0), Vector2i(-i, 0), Vector2i(0, i), Vector2i(0, -i)]:
					out[o + s] = rank - falloff * i
		&"wall":
			var d := Vector2i(signi(at.x - from.x), signi(at.y - from.y))
			var across := Vector2i(-d.y, d.x) if d != Vector2i.ZERO else Vector2i(1, 0)
			out[o] = rank
			for i in range(1, k + 1):
				out[o + across * i] = rank - falloff * i
				out[o - across * i] = rank - falloff * i
		&"line":
			var step := Vector2(at - from) / maxf(maxi(absi(at.x - from.x), absi(at.y - from.y)), 1)  # a tile a step along the longer axis
			for i in range(1, k + 1):
				var t := from + Vector2i((step * i).round())
				if not out.has(t):
					out[t] = rank - falloff * (i - 1)
		&"cone":
			var half := deg_to_rad(width + widen * ((wide if wide >= 0.0 else float(rank)) - 1.0)) / 2.0
			var aim := Vector2(at - from).angle()
			var box := ceili(n)
			for dx in range(-box, box + 1):
				for dy in range(-box, box + 1):
					var to := Vector2(dx, dy)
					if to.length() <= n + EPS and absf(angle_difference(aim, to.angle())) <= half + EPS:
						out[from + Vector2i(dx, dy)] = rank - falloff * floori(to.length())
		&"chain":
			out[o] = rank
			var cur := o
			for h in hops:
				var best := Vector2i.MAX
				var near := INF
				var box := ceili(n)
				for dx in range(-box, box + 1):
					for dy in range(-box, box + 1):
						var t := cur + Vector2i(dx, dy)
						var d := Vector2(dx, dy).length()
						if d <= n + EPS and d < near and not out.has(t) and not occupied.is_null() and occupied.call(t):
							best = t
							near = d
				if best == Vector2i.MAX:
					break
				out[best] = rank - falloff * (h + 1)
				cur = best
	if not caster_in:
		out.erase(from)
	if not on_map.is_null():
		for t: Vector2i in out.keys():
			if not on_map.call(t):
				out.erase(t)
	return out


# What size -1 reaches for the cast c: its rank range, plus the caster's mod in the skill's radius_mod past 0 (Fogbank: charisma).
func reach(c: Behaviour.Cast) -> float:
	if size >= 0:
		return size
	return c.range_rank() + (maxi(c.caster.mod(c.skill.radius_mod), 0) if c.skill and c.skill.radius_mod else 0)


# levels() for the cast c on cell: from its caster, at its rank impact, on its battle's map. reach -1: reach(c).
func cells(c: Behaviour.Cast, cell: Vector2i, how_far := -1.0, wide := -1.0) -> Dictionary[Vector2i, int]:
	var b := c.battle
	return levels(c.caster.cell, cell, c.impact_rank(), how_far if how_far >= 0.0 else reach(c), b.on_map, wide,
			func(t: Vector2i) -> bool: return b.unit_at(t) != null)


# Its reach grows with rank (rank range) unless its size is fixed.
func terms(t: SkillTerms, term: String) -> void:
	if size < 0:
		t.add(&"rank_range", term)


# Where it lands at a rank, in describe markup: "on every tile within {r:2} of the tile".
func describe(rank: int) -> String:
	var n := size if size >= 0 else rank
	var s: String = {
		&"wall": "along a line {r:%d} to either side of the tile" % n,
		&"square": "on the tiles within {r:%d} of the tile either way" % n,
		&"ring": "on the tiles {r:%d} out from the tile" % n,
		&"line": "along a line {r:%d} tiles long from the caster toward the tile" % n,
		&"cone": "in a {r:%d} degree cone {r:%d} long from the caster" % [roundi(width + widen * (rank - 1)), n],
		&"cross": "on the tile and {r:%d} out from it in each straight line" % n,
		&"chain": "on the unit and up to {r:%d} more, each the nearest within {r:%d} of the last" % [hops, n],
	}.get(StringName(kind), "on every tile within {r:%d} of the tile" % n)
	if from_caster and kind not in ["line", "cone"]:
		s = s.replace("the tile", "the caster")
	return s
