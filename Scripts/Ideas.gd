class_name Ideas

# A roster unit's own build ideas, at the Library desk (the user, F286: "wis: more ideas, int: better ideas. use statistics / trends if those become
# available to simulate units own research. librarium drops studies / papers to boost knowledge of certain skill trees for build purposes").
# A unit tries out builds by spending its points as an NPC does (Unit.spec_options(): its weights, with a random bio of preferences and a spec and
# some noise to vary the draws), scores each (score()), and offers the best few: its wis mod sets how many (count()), its int mod how many it tries
# (samples(), so the best of more is a better one: draw k is seeded by k alone, a longer search only adds to a shorter one's draws).
# A study in the stash (Item.study) is read for its tree: the draws lean toward its skills and the score pays for each one held. The sims'
# analytics, where reports exist (Analytics.rates()), add a little for skills the AI casts when it holds them. A build is a Builds record (no name).

const DRAW_SEED := 7919  # a draw's seed is the unit's times this, plus the draw's number


# How many ideas a unit with this wis mod offers.
static func count(wis_mod: int) -> int:
	var t := LibraryTuning.current()
	return clampi(t.ideas_base + maxi(wis_mod, 0) * t.ideas_per_wis, 1, maxi(t.ideas_max, 1))


# How many builds a unit with this int mod tries out.
static func samples(int_mod: int) -> int:
	var t := LibraryTuning.current()
	return maxi(t.samples_base + maxi(int_mod, 0) * t.samples_per_int, 1)


# The trees the stash holds studies of, and how many of each: {SkillTab: n}.
static func studies() -> Dictionary:
	var out := {}
	for it: Item in Game.stash:
		if it and it.study != &"" and ResourceLoader.exists("res://Trees/%s.tres" % it.study):
			var tab: SkillTab = load("res://Trees/%s.tres" % it.study)
			out[tab] = int(out.get(tab, 0)) + 1
	return out


# Every skill of a tree: its centre, core and roots'.
static func tab_skills(tab: SkillTab) -> Array[Skill]:
	var out: Array[Skill] = []
	for s in [tab.center] + tab.core:
		if s and s not in out:
			out.append(s)
	for r in tab.roots:
		for s in r.skills() if r else ([] as Array[Skill]):
			if s not in out:
				out.append(s)
	return out


# The ideas roster member i has, best first: [{build: a Builds record, score: float}], from a plan unit made on `host` and freed again. `trend` is
# Analytics.rates() (null: read the reports, if there are any).
static func for_member(i: int, host: Node, trend: Variant = null) -> Array:
	var e: Dictionary = Game.roster[i]
	var t := LibraryTuning.current()
	var plan := Builds.plan_unit(i)
	plan.hide()
	host.add_child(plan)
	var rates: Dictionary = trend if trend is Dictionary else Analytics.rates("res://reports/analytics", t.trend_days, t.trend_min_held)
	var seed := hash("%s|%s|%d" % [e.get("name", ""), e.get("role", ""), int(e.get("level", 1))])
	var out := offer(plan, Builds.mod(i, &"wisdom"), Builds.mod(i, &"intelligence"), seed, studies(), rates)
	host.remove_child(plan)
	plan.free()
	return out


# The best count(wis_mod) of samples(int_mod) builds `plan` (a bare unit in the tree) tries out, best first, distinct. `studied` is studies(), `trend`
# Analytics.rates(). The plan is left holding its last draw.
static func offer(plan: Unit, wis_mod: int, int_mod: int, seed: int, studied := {}, trend := {}) -> Array:
	var pool := _tags(plan)
	var found := {}  # a build's key -> {build, score, at}
	for k in samples(int_mod):
		var rng := RandomNumberGenerator.new()
		rng.seed = seed * DRAW_SEED + k + 1
		_draw(plan, rng, pool, studied)
		var key := _key(plan)
		if key != "" and not found.has(key):
			found[key] = {build = Builds.record(plan.to_dict(), ""), score = score(plan, studied, trend), at = found.size()}
	var out := found.values()
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.score > b.score or (a.score == b.score and a.at < b.at))
	return out.slice(0, count(wis_mod))


# The tags of what its class offers, but the plain ones: what a draw's random preferences are of.
static func _tags(plan: Unit) -> Array:
	var seen := {}
	for s in plan.role.offered() if plan.role else ([] as Array[Skill]):
		for tg in s.tags:
			if tg not in Tags.PLAIN:
				seen[tg] = true
	var out := seen.keys()
	out.sort()
	return out


# One draw: the plan's points spent afresh, a purchase at a time on the best of what it weighs (its random bio's spec_options(), studied trees' skills
# leaned toward) less its cost, with noise.
static func _draw(plan: Unit, rng: RandomNumberGenerator, pool: Array, studied: Dictionary) -> void:
	var t := LibraryTuning.current()
	while plan.unspend() > 0:
		pass
	plan.bio = Bio.new()
	for _n in rng.randi_range(0, 2):
		if not pool.is_empty():
			var tg: StringName = pool[rng.randi_range(0, pool.size() - 1)]
			if tg not in plan.bio.prefers:
				plan.bio.prefers.append(tg)
	var specs: Array[StringName] = [&""]
	specs.append_array(Bio.SPECS)
	plan.bio.spec = specs[rng.randi_range(0, specs.size() - 1)]
	while plan.skill_points > 0:
		var weighed: Array = []  # [value, choice]
		for c in _choices(plan, studied):
			if c[1] <= plan.skill_points:
				weighed.append([c[2] - t.cost_weight * c[1] + rng.randf() * t.sample_noise, c])
		weighed.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
		var bought := false
		for w in weighed:  # the best it can buy: one that won't go (a skill past what it has met) is passed over
			var s: Skill = w[1][0]
			if plan.raise(s) if plan.own_rank(s) > 0 else plan.unlock(s):
				bought = true
				break
		if not bought:
			break
	plan.bio = null


# [skill, cost, weight] of what a draw may buy now: what the plan's bio weighs (Unit.spec_options()), and every skill of a studied tree it could
# learn or raise, at the study weight times the studies held (added to its weight where it is there already).
static func _choices(plan: Unit, studied: Dictionary) -> Array:
	var out: Array = plan.spec_options()
	if studied.is_empty():
		return out
	for tab: SkillTab in studied:
		var bonus: float = LibraryTuning.current().study_weight * studied[tab]
		for s in tab_skills(tab):
			var cost := 1
			if plan.own_rank(s) > 0:
				if not plan.can_raise(s):
					continue
				cost = plan.raise_cost(s)
			elif plan.missing(s) != "":
				continue
			var at := out.find_custom(func(c: Array) -> bool: return c[0] == s)
			if at >= 0:
				out[at][2] += bonus
			else:
				out.append([s, cost, bonus])
	return out


# What a build is worth: a posture it has an active for, a skill beyond the first on a tag it shares, a rank past the first, a skill on the bar, a skill
# the AI casts when it holds it (`trend`), a skill of a studied tree (each study of it).
static func score(plan: Unit, studied := {}, trend := {}) -> float:
	var t := LibraryTuning.current()
	var held: Array[Skill] = []
	for p in plan.purchases:
		if p[0] not in held:
			held.append(p[0])
	var s := 0.0
	var tags := {}
	for sk in held:
		s += t.depth_weight * maxi(plan.own_rank(sk) - 1, 0)
		s += t.trend_weight * float(trend.get(Analytics.skill_id(sk), 0.0))
		for tg in sk.tags:
			if tg not in Tags.PLAIN:
				tags[tg] = int(tags.get(tg, 0)) + 1
		for tab: SkillTab in studied:
			if tab.offers(sk):
				s += t.study_weight * studied[tab]
	for tg in tags:
		s += t.synergy_weight * (tags[tg] - 1)
	for p in Unit.POSTURES:
		if held.any(func(sk: Skill) -> bool: return not sk.passive and sk.serves(p, plan)):
			s += t.posture_weight
	return s + t.bar_weight * plan.hotbar.filter(func(x: Skill) -> bool: return x != null).size()


# A build's identity: the skills it bought, with ranks.
static func _key(plan: Unit) -> String:
	var parts: Array[String] = []
	for p in plan.purchases:
		var id := Analytics.skill_id(p[0])
		if not parts.any(func(x: String) -> bool: return x.begins_with(id + ":")):
			parts.append("%s:%d" % [id, plan.own_rank(p[0])])
	parts.sort()
	return ",".join(parts)
