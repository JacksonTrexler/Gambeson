extends SceneTree

# Why the AI never casts a skill: per named skill, a unit of a class that offers it (level 1, that skill alone on its bar) stands 2 tiles
# from a foe with a hurt ally beside it; prints what gates it (afford, reach, fits, score) and what one AI turn did. Diagnostic, not in the suite.
#   godot --headless --path . -s Tests/sims/why_unused.gd -- skill_id ...

const FIELD_SCRIPT := "res://Tests/sims/field.gd"


func _initialize() -> void:
	var want: Array = OS.get_cmdline_user_args()
	var owner := {}
	for fn in DirAccess.get_files_at("res://Roles"):
		if fn.ends_with(".tres") and fn.get_basename() != "monster":
			var role: Resource = load("res://Roles/" + fn)
			for s in role.offered():
				if s and not owner.has(s.resource_path.get_file().get_basename()):
					owner[s.resource_path.get_file().get_basename()] = role
	var probe: Variant = load(FIELD_SCRIPT).new()
	probe.isolate()
	Stats.enabled = false
	var fighter: Resource = load("res://Roles/fighter.tres")
	for id in want:
		var s: Skill = load("res://Skills/%s.tres" % id)
		var role: Resource = owner.get(id)
		if role == null:
			print("%s: no class offers it" % id)
			continue
		var f: Variant = load(FIELD_SCRIPT).new()
		await f.open(self, 1, 16, 12)
		var u: Unit = f.add(f.lancin, role, Vector2i(4, 5), "Caster", 0)
		u.learned.append(f.slot(s)); f.roomy(u, 1); u.sync_bar(); u.refresh()
		var ally: Unit = f.add(f.lancin, fighter, Vector2i(4, 6), "Ally", 0)
		ally.hp = max(1, ally.max_hp / 3)
		var foe: Unit = f.add(f.nemes, fighter, Vector2i(6, 5), "Foe", 0)
		var foe2: Unit = f.add(f.nemes, fighter, Vector2i(7, 5), "Foe2", 0)
		for a: Unit in f.b.units.values():
			for t: Unit in f.b.units.values():
				if a.faction != t.faction:
					f.b.sighted(a.faction, t, t.cell)
		var r: Read = f.b.read(u, foe)
		var line := "%s (%s): actives=%s foe_active=%s hostile=%s self_only=%s ap=%.1f/%.1f cost=%d energy=%d/%d fund=%s afford=%s reach=%s(range %.1f) fits=%s" % [
			s.name, role.resource_path.get_file().get_basename(), s in u.actives, s in u.foe_actives(), s.hostile, s.self_only,
			u.ap_cost(s, u.funding(s)) if u.funding(s) != null else -1.0, u.ap_for(&"skill"), u.cost_from(s, u.funding(s)) if u.funding(s) != null else -1, u.energy, u.max_energy, u.funding(s),
			f.b.can_afford(u, s, foe, 0.0, true), f.b.in_reach(u, s, foe), f.b.skill_range(u, s, foe), s.behaviours.all(func(x: Behaviour): return x.fits(f.b, u, foe))]
		if s.hostile:
			line += " score=%.2f (strike %.2f, p %.2f, cc %.2f)" % [AI.score(u, s, r, f.b, foe), AI.score(u, u.actives.filter(func(x): return x.name == "Strike")[0], r, f.b, foe) if u.actives.any(func(x): return x.name == "Strike") else -1.0, Battle.hit_chance(u, s, foe, f.b), AI._afflicting(f.b, u, s, r, foe, f.b.foresee(u, s, foe))]
		print(line)
		f.b.used.connect(func(a: Unit, k: Skill, _t: Variant, _n: int): print("   used: %s %s" % [a.name, k.name]))
		var log: Array[String] = AI.act(f.b, u)
		print("   turn: %s" % " | ".join(log))
		f.close()
		await process_frame
	probe.clean_up()
	quit()
