extends Test

# Danger Zone and Hazard (Behaviours/danger_zone.gd, hazard.gd): Hazard raises an illusory hazard image (a Pitfall, or the battle's default nature)
# that a recast on it turns into the next nature; Danger Zone fills a Locale with them by rank, and aimed outside any Locale first makes a
# Point of Interest about the aim.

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
	ok(b.locales.size() == places + 1 and poi != null and poi.name == IllusionTuning.current().poi_name and &"poi" in poi.tags, "aimed outside a Locale, it makes a Point of Interest about the aim")
	var images := b.members(lancin).filter(func(u: Unit): return u.illusion is Hazard)
	var tuning := IllusionTuning.current()
	ok(images.size() > 0 and images.size() <= tuning.danger_cap and images.all(func(u: Unit): return poi.covers(u.cell) and Hazard.nature_of(u) == tuning.hazard_fallback),
			"and fills it with illusory hazards, a Pitfall by default (%d of them)" % images.size())
	images.sort_custom(func(x: Unit, y: Unit): return x.cell.distance_squared_to(caster.cell) < y.cell.distance_squared_to(caster.cell))
	var first: Unit = images[0]
	caster.refresh()
	ok(b.cast_at(caster, zone, first.cell) and b.locales.size() == places + 1, "aimed inside one, it makes none more")
	caster.refresh()
	ok(b.cast_at(caster, sk("hazard"), first.cell), "Hazard recast on one of its own images")
	var natures := b.members(lancin).filter(func(u: Unit): return u.illusion is Hazard).map(func(u: Unit): return Hazard.nature_of(u))
	ok(natures.all(func(n: String): return n == natures[0]) and natures[0] != tuning.hazard_fallback and first.nick == natures[0], "turns every image of its caster into the next nature (%s)" % natures[0])
