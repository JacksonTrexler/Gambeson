class_name Hazard
extends Illusion

# Hazard: an illusory hazard on a tile, an image like any Illusion (foes it fools pay to pass it and the tiles round it by `bearing`'s
# placate, those who see through it walk through). Its nature (what it is shown as, a tag and its name: "Pitfall") is the battle's
# default (Battle.hazard_nature) or a Pitfall. Cast on one of its own images instead of a free tile, it turns every one of its
# caster's images into the next nature: the Pitfall, then each of `natures`, round again.

@export var natures: Array[Terrain] = []  # what a recast turns its images into, after the Pitfall


# Alive hazard images (from any Hazard spell, a Danger Zone too) `by` holds.
func images(b: Battle, by: Unit) -> Array[Unit]:
	var out: Array[Unit] = []
	for u: Unit in b.units.values():
		if u.illusion is Hazard and u.raised_by == by and u.is_alive():
			out.append(u)
	return out


static func nature_of(u: Unit) -> String:
	return u.get_meta(&"nature", "")


# Gives u this nature: its shown name and a tag of it (the old nature's tag goes).
static func set_nature(u: Unit, nature: String) -> void:
	var was := nature_of(u)
	if was != "":
		u.tags.erase(StringName(was.to_snake_case()))
	u.set_meta(&"nature", nature)
	u.nick = nature
	u.tags.append(StringName(nature.to_snake_case()))


func names() -> Array[String]:
	var out: Array[String] = [IllusionTuning.current().hazard_fallback]
	for t in natures:
		out.append(t.name)
	return out


func make(c: Cast, cell: Vector2i) -> Unit:
	var u := super.make(c, cell)
	if u != null:
		var base: Terrain = c.battle.hazard_nature
		set_nature(u, base.name if base else IllusionTuning.current().hazard_fallback)
	return u


func apply_at(c: Cast, cell: Vector2i) -> void:
	var mine := images(c.battle, c.caster)
	var on := c.battle.unit_at(cell)
	if on != null and on in mine:
		var all := names()
		var next := all[(maxi(all.find(nature_of(on)), -1) + 1) % all.size()]
		for u in mine:
			set_nature(u, next)
		return
	raise_at(c, cell)


# One image on the free tile nearest cell, as any illusion spell raises it.
func raise_at(c: Cast, cell: Vector2i) -> void:
	super.apply_at(c, cell)


func describe_as(c: Cast) -> String:
	return super.describe_as(c) + ". Cast on one of its own images instead, it turns them all into the next nature (a Pitfall unless the battle sets another)"


# Its part of its skill's gist (Gist.parts()).
func gist_parts(_c: Cast, p: Gist.Parts) -> void:
	p.verb = "Conjures"
	p.target = "illusory hazard"
	p.add("slowing foes it fools")
