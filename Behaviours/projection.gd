class_name ProjectionSpell
extends Illusion

# Projection: an image of the caster (its look, name and build), set `rank` tiles off in the direction aimed (a tile beside the caster
# picks it; its own tile, east), that does as the caster does: when the caster walks, the image goes the same way (Battle._mirror()).
# Where it can't (taken off the map or blocked) it stays; where it goes and the caster couldn't it is dissonant (Illusion.dissonance(): void,
# deep water), and a viewer sees through it more easily. A viewer that perceives either of the pair looks at it with an edge, a vibe that
# something is about (Battle.doubt()), and once it suspects either, both names end in a "?" (Illusion.named()). One image a caster: a new one replaces it.

@export var tiles_per_rank := 1  # tiles it is set off per rank


# The image standing for t: t's own if t is its caster, t itself if it is one (null: none).
static func of(b: Battle, t: Unit) -> Unit:
	if b == null or b.projections.is_empty():
		return null
	b.projections = b.projections.filter(func(u: Unit): return is_instance_valid(u) and u.is_alive() and not u.is_queued_for_deletion())
	for u: Unit in b.projections:
		if u == t or u.raised_by == t:
			return u
	return null


func offset(c: Cast, cell: Vector2i) -> Vector2i:
	var d := Vector2i((cell - c.caster.cell).sign())
	return (d if d != Vector2i.ZERO else Vector2i.RIGHT) * maxi(tiles_per_rank * c.impact_rank(), 1)


func apply_at(c: Cast, cell: Vector2i) -> void:
	var old := of(c.battle, c.caster)
	if old != null:
		c.battle.end_illusion(old)  # one image a caster: the new one replaces it
	super.apply_at(c, c.caster.cell + offset(c, cell))


# Its look, name and build are the caster's: it is a copy of it.
func spawn(c: Cast, cell: Vector2i) -> Unit:
	var u: Unit = scene.instantiate()
	u.look = c.caster.look
	u.nick = c.caster.nick if c.caster.nick else String(c.caster.name)
	for s in Unit.CORE.slice(0, 6):
		u.set(s, c.caster.get(s))
	u.max_hp = c.caster.max_hp
	u.hp = u.max_hp
	var made := c.battle.bring(u, c.caster.faction, cell)
	if made != null:
		c.battle.projections.append(made)
	return made


# The caster went by delta: the image does too, if it can (the map and an empty tile).
func mirror(b: Battle, image: Unit, delta: Vector2i) -> void:
	var to := image.cell + delta
	if delta != Vector2i.ZERO and b.on_map(to) and b.unit_at(to) == null:
		b.move(image, to)


func describe_as(c: Cast) -> String:
	return super.describe_as(c) + ". It stands %d tiles off toward the tile aimed at, and goes where its caster goes; where its caster couldn't follow it gives itself away. Viewers sense the pair and add a ? to their names" % maxi(tiles_per_rank * c.impact_rank(), 1)


# Its part of its skill's gist (Gist.parts()).
func gist_parts(_c: Cast, p: Gist.Parts) -> void:
	p.verb = "Projects"
	p.target = "image of itself"
	p.add("fooling foes that believe it")
