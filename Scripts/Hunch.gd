class_name Hunch
extends RefCounted

# What a unit makes of a skill whose worth hangs on the moment (the user, 2026-12-28: "units should have some level of awareness when a situational
# skill is a good or bad choice ... a skill that capitalizes on wounds should highlight in UI subtly with preferred target highlighted in same color ...
# if a unit is smart enough to know a skill is a bad idea for a given situation, it should mute in styling ... dumb / dense units may instinctually know
# it's not the right time to use part of their kit, but may be prone to making poor judgement calls as well (fail check miserably: false positives /
# negatives) ... implement only for situational skills (skills with if condition) in a manner where if a new skill would be eligible it'll get picked up
# by system automatically").
# A skill is situational (situational()) when what it does hangs on a test of the moment: a contingency (Skill.requires), a bane tag, wounds it clears
# (per_wound), an opening-only use, or a behaviour that overrides one of the hooks that read the moment (HOOKS: fits, fits_at, edge, guard, bonus,
# bonus_dice, rebate; Behaviour.overrides()). No list of skills: a new behaviour overriding one is picked up as it is.
# The truth (truth()): on each unit it could use it on now, what those hooks say - a payoff (a met contingency, an edge, a bonus, a rebate, a bane the
# target carries, a wound to clear) makes the moment good, with the unit it pays most on preferred; a refusal (fits) or a cost (a penalty contingency,
# disadvantage, a guard the target adds) on every one makes it bad; neither, nothing to say.
# The hunch (of()): what the unit makes of that, read once a turn by a die keyed to it, the skill and the turn (Battle.luck(): the HUD asks every frame,
# and a hunch must not flicker). Its odds of reading it right grow with its int and wis mods (HunchTuning); a misread turns a good moment bad or a bad
# one good, and a dense unit (int mod below 0) may see an opening or a trap where there is none. The HUD shows a player's unit's hunches that its
# leader would hear (HUD._hunch_slot()): a good one tinted, its preferred target ringed in the same colour; a bad one muted. Ordering a unit to use a
# skill it reads as a bad idea there makes the leader convince it (Command.convince()).

const GOOD := &"good"
const BAD := &"bad"
const HOOKS: Array[StringName] = [&"fits", &"fits_at", &"edge", &"guard", &"bonus", &"bonus_dice", &"rebate"]

static var _situational: Dictionary[Skill, bool] = {}  # cache: a skill's data and behaviours don't change in a run


class Take:
	var verdict := &""  # GOOD, BAD or &"": nothing to say
	var target: Unit  # GOOD: the unit it pays most on
	var score := 0.0  # how strongly: the payoff on target (GOOD), the worst cost (BAD)
	var right := true  # the hunch matches the truth (false: a misread)


# Whether s is situational: its worth hangs on a test of the moment (the header). Passives aren't: nothing to choose.
static func situational(s: Skill) -> bool:
	if s == null or s.passive:
		return false
	if _situational.has(s):
		return _situational[s]
	var out := s.requires != null or s.bane != &"" or s.per_wound > 0 or s.opening
	if not out:
		for bh: Behaviour in s.behaviours:
			if bh and HOOKS.any(func(h: StringName) -> bool: return bh.overrides(h)):
				out = true
				break
	_situational[s] = out
	return out


# The units u could use s on now: those it makes out in reach - foes for a hostile skill, allies and itself for a kindly one (both for one
# that goes either way). A tile skill on the cells they stand on.
static func candidates(b: Battle, u: Unit, s: Skill) -> Array[Unit]:
	var out: Array[Unit] = []
	for t: Unit in b.units.values():
		if not t.is_alive() and not s.behaviours.any(func(x: Behaviour) -> bool: return x and x.overrides(&"fits")):
			continue
		var foe := not b.teammates(u, t) and t.faction != u.faction
		if (foe and not s.for_foes()) or (not foe and not s.for_allies()) or (t == u and s.hostile):
			continue
		if s.self_only and t != u:
			continue
		if t != u and not b.read(u, t).located():
			continue
		if not s.on_tile() and not b.in_reach(u, s, t):
			continue
		out.append(t)
	return out


# What the moment truly says of u using s on t: > 0 a payoff, < 0 a cost, -INF it won't work on t at all.
static func moment(b: Battle, u: Unit, s: Skill, t: Unit) -> float:
	var foe := t != u and not b.teammates(u, t)
	if s.on_tile():
		if not s.behaviours.all(func(x: Behaviour) -> bool: return not x or x.fits_at(b, u, t.cell)):
			return -INF
	elif not s.behaviours.all(func(x: Behaviour) -> bool: return not x or x.fits(b, u, t)):
		return -INF
	var tune := HunchTuning.current()
	var v := 0.0
	var req := b.requirement(u, s, t, u.rank(s))
	if s.requires != null:
		v += (float(req[0] - u.mods(s).check) + float(req[1]) + float(req[3])) * tune.point + float(req[2]) * tune.edge + float(req[4]) * tune.strength
	if s.bane != &"" and t.has_tag(s.bane):
		v += tune.bane
	if s.per_wound > 0 and t.timed.keys().any(func(e: Effect) -> bool: return e.wound):
		v += tune.point * s.per_wound
	if not s.behaviours.is_empty():
		var c := b.cast_of(u, s, t, u.rank(s), foe)
		for bh: Behaviour in s.behaviours:
			if bh == null:
				continue
			if bh.overrides(&"edge"):
				v += float(bh.edge(c)) * tune.edge
			if bh.overrides(&"guard"):
				v -= float(bh.guard(c)) * tune.point
			if bh.overrides(&"bonus"):
				v += float(bh.bonus(c)) * tune.point
			if bh.overrides(&"bonus_dice"):
				var d := bh.bonus_dice(c)
				v += float(d.x) * (float(d.y) + 1.0) / 2.0 * tune.point
			if bh.overrides(&"rebate"):
				var r := bh.rebate(c)
				v += (r.x + r.y * 0.5) * tune.rebate
	return v


# The truth of the moment for u's s (the header): GOOD on the unit it pays most on, BAD when it won't work or costs on every unit in reach (or,
# with none in reach, on every unit it makes out), else nothing.
static func truth(b: Battle, u: Unit, s: Skill) -> Take:
	var out := Take.new()
	if b == null or u == null or not situational(s):
		return out
	var them := candidates(b, u, s)
	var best := -INF
	var worst := INF
	for t: Unit in them:
		var m := moment(b, u, s, t)
		if m > best:
			best = m
			out.target = t
		worst = minf(worst, m)
	if them.is_empty():
		return out
	if best > 0.0001:
		out.verdict = GOOD
		out.score = best
	elif best < -0.0001:
		out.verdict = BAD
		out.score = maxf(best, -99.0)
		out.target = null
	else:
		out.target = null
	return out


# u's odds (0-1) of reading a moment right: HunchTuning.right plus per_mod a point of its int and wis mods, within least..most.
static func odds(u: Unit) -> float:
	var tune := HunchTuning.current()
	return clampf(tune.right + tune.per_mod * float(u.mod(&"intelligence") + u.mod(&"wisdom")), tune.least, tune.most)


# What u makes of s now (the header): the truth, read through its odds by a die fixed for u, s and the battle's turn. A misread flips GOOD and BAD
# (a misread GOOD aims at the first unit it could use it on); a dense unit (int mod < 0) may also read nothing as GOOD or BAD (HunchTuning.imagined).
static func of(b: Battle, u: Unit, s: Skill) -> Take:
	var real := truth(b, u, s)
	if b == null or u == null or not situational(s):
		return real
	var die := Battle.luck([u.name, s.name, b.turns_begun, "hunch"])
	if die < odds(u):
		return real
	var out := Take.new()
	out.right = false
	var them := candidates(b, u, s)
	var fits := them.filter(func(t: Unit) -> bool: return moment(b, u, s, t) > -INF)
	match real.verdict:
		GOOD:
			out.verdict = BAD
			out.score = -real.score
		BAD:
			if not fits.is_empty():
				out.verdict = GOOD
				out.target = fits[0]
				out.score = -real.score
		_:
			if u.mod(&"intelligence") < 0 and Battle.luck([u.name, s.name, b.turns_begun, "imagined"]) < HunchTuning.current().imagined and not them.is_empty():
				out.verdict = GOOD if not fits.is_empty() and Battle.luck([u.name, s.name, b.turns_begun, "which"]) < 0.5 else BAD
				out.target = fits[0] if out.verdict == GOOD else null
				out.score = 1.0
	return out


# Whether u reads using s on t as a bad idea now (an order it must be convinced of: Command.convince()): its hunch on s is BAD, or GOOD on
# another unit while t's own moment, as it reads it, costs.
static func doubts(b: Battle, u: Unit, s: Skill, t: Unit) -> bool:
	var h := of(b, u, s)
	if h.verdict == BAD:
		return true
	if h.verdict == GOOD and t != null and t != h.target and h.right:
		return moment(b, u, s, t) < -0.0001
	return false
