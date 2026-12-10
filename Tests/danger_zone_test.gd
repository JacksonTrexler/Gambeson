extends Test

# Danger Zone and Hazard (Behaviours/danger_zone.gd, hazard.gd): Hazard raises an illusory hazard image (a Pitfall, or the battle's default nature)
# that a recast on it turns into the next nature; Danger Zone lays illusory ground (Mirage) over a Locale by rank, and aimed outside any Locale
# first makes a Point of Interest about the aim.

func test_danger_zone() -> void:
	var zone := sk("danger_zone")
	var caster := v(1)
	caster.learned.append(slot(zone, 2)); caster.learned.append(slot(sk("hazard"), 1)); caster.sync_bar()
	roomy(caster)
	stage(lancin, {caster: Vector2i(4, 5), v(3): Vector2i(10, 3)})
	var places := b.locales.size()
	ok(b.locale_at(Vector2i(5, 5)) == null, "no Locale where it is aimed")
	ok(b.cast_at(caster, zone, Vector2i(5, 5)), "Danger Zone cast")
	var poi := b.locale_at(Vector2i(5, 5))
	ok(b.locales.size() == places + 1 and poi != null and poi.name == "Point of Interest" and &"poi" in poi.tags, "aimed outside a Locale, it makes a Point of Interest about the aim")
	var tuning := IllusionTuning.current()
	var cells: Array[Vector2i] = []
	for l in b.layers:
		if not Mirage.mirages(b, l).is_empty():
			cells.append(l)
	ok(cells.size() > 0 and cells.size() <= tuning.danger_cap and cells.all(func(c: Vector2i) -> bool: return poi.covers(c)), "and fills it with illusory hazards laid as ground (%d of them)" % cells.size())
	var layer: Battle.Layer = Mirage.mirages(b, cells[0])[0]
	ok(layer.by == caster and layer.faction == lancin and layer.turns >= 2 and layer.rank >= 1, "each carries its caster, side, turns and trickery (rank + mod): %s %s %d %d" % [layer.by, layer.faction, layer.turns, layer.rank])
	caster.refresh()
	ok(b.cast_at(caster, zone, cells[0]) and b.locales.size() == places + 1, "aimed inside one, it makes none more")
	caster.refresh()
	ok(b.cast_at(caster, sk("hazard"), Vector2i(7, 5)), "Hazard still raises its image on a free tile")
	var image := b.members(lancin).filter(func(u: Unit): return u.illusion is Hazard)
	ok(image.size() == 1 and Hazard.nature_of(image[0]) == tuning.hazard_fallback, "a Pitfall by default")
	caster.refresh()
	caster.energy += 50.0
	ok(b.cast_at(caster, sk("hazard"), image[0].cell), "Hazard recast on one of its own images")
	ok(Hazard.nature_of(image[0]) != tuning.hazard_fallback and image[0].nick == Hazard.nature_of(image[0]), "turns it into the next nature (%s)" % Hazard.nature_of(image[0]))
