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


# The trees the stash holds studies of, and how many of each: {SkillTab: n}. `carried`: a unit's own pack (Unit.pack) too, so its study counts for
# its ideas where the stash's count for everyone's (w87: a unit takes a study by carrying it; none is used up).
static func studies(carried: Array = []) -> Dictionary:
	var out := {}
	for it: Item in Game.stash + carried:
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
	var r := start(i, host, trend)
	var out := r.whole()
	r.owned.free()
	return out


# The best count(wis_mod) of samples(int_mod) builds `plan` (a bare unit in the tree) tries out, best first, distinct. `studied` is studies(), `trend`
# Analytics.rates(). The plan is left holding its last draw. Whole at once: the chunked Run (below) to its end, so the two agree for a seed.
static func offer(plan: Unit, wis_mod: int, int_mod: int, seed: int, studied := {}, trend := {}) -> Array:
	return Run.new(plan, wis_mod, int_mod, seed, studied, trend).whole()


# The same search in slices, for a screen that must stay live: step(ms) works until the budget is spent (a purchase of a draw is the smallest piece,
# at least one per call), best() is what is found so far, best first. The result at the end is offer()'s, for the same seed.
class Run:
	var plan: Unit
	var wis := 0
	var tries := 0
	var seed := 0
	var studied := {}
	var trend := {}
	var pool: Array
	var found := {}  # a build's key -> {build, score, at}
	var k := 0  # the draw it is on
	var rng: RandomNumberGenerator
	var buying := false  # mid-draw
	var points := 0  # the draw's points to spend
	var todo: Variant = null  # the skills a purchase has yet to weigh (null: not begun)
	var opts := {}  # those it could learn so far
	var owned: Unit = null  # a plan it made itself (for_member), freed with the run

	func _init(p: Unit, wis_mod: int, int_mod: int, s: int, st := {}, tr := {}) -> void:
		plan = p
		wis = wis_mod
		tries = Ideas.samples(int_mod)
		seed = s
		studied = st
		trend = tr
		pool = Ideas._tags(p)

	func done() -> bool:
		return k >= tries

	# 0 to 1: the draws done, and the part of this one's points spent.
	func progress() -> float:
		var part := 0.0
		if buying and points > 0:
			part = clampf(float(points - plan.skill_points) / points, 0.0, 1.0)
		return clampf((k + part) / maxf(tries, 1), 0.0, 1.0)

	# One piece of work, none longer than `until` (a ticks_usec) allows past its next skill: a draw's start, a slice of the options a purchase weighs
	# (Unit.options(), the costly part: each skill's missing()), the purchase, or the draw's filing. True while there is more.
	func piece(until := INF) -> bool:
		if k >= tries:
			return false
		if not buying:
			rng = RandomNumberGenerator.new()
			rng.seed = seed * Ideas.DRAW_SEED + k + 1
			Ideas._begin(plan, rng, pool)
			buying = true
			points = plan.skill_points
			todo = null
		elif plan.skill_points <= 0:
			_file()
		else:
			if todo == null:  # a purchase's options start
				todo = []
				opts = {}
				var all := plan.sources()
				for key in all:
					opts[key] = [] as Array[Skill]
					for x: Skill in all[key]:
						todo.append([key, x])
			var first := true  # (at least one skill a piece, whatever the clock says)
			while not todo.is_empty() and (first or Time.get_ticks_usec() < until):
				first = false
				var kx: Array = todo.pop_front()
				var x: Skill = kx[1]
				if x and plan.rank(x) == 0 and plan.missing(x) == "":
					opts[kx[0]].append(x)
			if todo.is_empty():
				todo = null
				if not Ideas._buy(plan, rng, studied, opts):
					_file()
		return k < tries

	func _file() -> void:
		plan.bio = null
		var key := Ideas._key(plan)
		if key != "" and not found.has(key):
			found[key] = {build = Builds.record(plan.to_dict(), ""), score = Ideas.score(plan, studied, trend), at = found.size()}
		buying = false
		k += 1

	# Work for about `ms` (at least one piece). True while there is more.
	func step(ms: float) -> bool:
		var end := Time.get_ticks_usec() + int(ms * 1000.0)
		var more := piece(end)
		while more and Time.get_ticks_usec() < end:
			more = piece(end)
		return more

	func whole() -> Array:
		while piece():
			pass
		return best()

	# What is found so far, best first, the most it would offer.
	func best() -> Array:
		var out := found.values()
		out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.score > b.score or (a.score == b.score and a.at < b.at))
		return out.slice(0, Ideas.count(wis))


# A run for roster member i on a plan unit made on `host` (freed with the run: call release()).
static func start(i: int, host: Node, trend: Variant = null) -> Run:
	var e: Dictionary = Game.roster[i]
	var t := LibraryTuning.current()
	var plan := Builds.plan_unit(i)
	plan.hide()
	host.add_child(plan)
	var rates: Dictionary = trend if trend is Dictionary else Analytics.rates("res://reports/analytics", t.trend_days, t.trend_min_held)
	var seed := hash("%s|%s|%d" % [e.get("name", ""), e.get("role", ""), int(e.get("level", 1))])
	var pack: Array = []
	for d in e.get("pack", []):
		var it := Save.item_in(d)
		if it:
			pack.append(it)
	var r := Run.new(plan, Builds.mod(i, &"wisdom"), Builds.mod(i, &"intelligence"), seed, studies(pack), rates)
	r.owned = plan
	return r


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


# A draw's start: the plan's points unspent, a random bio of 0-2 preferences and a spec.
static func _begin(plan: Unit, rng: RandomNumberGenerator, pool: Array) -> void:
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


# One purchase of a draw: the best of what the bio weighs (its spec_options(), studied trees' skills leaned toward) less its cost, with noise; one that
# won't go (a skill past what it has met) is passed over. False when nothing more is bought (no points, or nothing to buy).
static func _buy(plan: Unit, rng: RandomNumberGenerator, studied: Dictionary, opts: Dictionary) -> bool:
	if plan.skill_points <= 0:
		return false
	var t := LibraryTuning.current()
	var weighed: Array = []  # [value, choice]
	for c in _choices(plan, studied, opts):
		if c[1] <= plan.skill_points:
			weighed.append([c[2] - t.cost_weight * c[1] + rng.randf() * t.sample_noise, c])
	weighed.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for w in weighed:
		var s: Skill = w[1][0]
		if plan.raise(s) if plan.own_rank(s) > 0 else plan.unlock(s, opts):
			return true
	return false


# [skill, cost, weight] of what a draw may buy now: what the plan's bio weighs (Unit.spec_options()), and every skill of a studied tree it could
# learn or raise, at the study weight times the studies held (added to its weight where it is there already).
static func _choices(plan: Unit, studied: Dictionary, opts: Dictionary) -> Array:
	var out: Array = plan.spec_options(opts)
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
