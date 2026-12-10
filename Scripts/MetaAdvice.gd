class_name MetaAdvice
extends RefCounted

# What a unit makes of the meta (Stats.meta(): win rates per skill, this patch's weeks or the shipped sim's) when it builds. A unit that
# keeps itself appraised (high int) recommends the unlocks and rank-ups that win most; one with a feel for it (wis, plus a stat that
# stands over its wis in the skill's own stat: Insight.over()) gets a hunch, a highlight on a choice that beats the average, from a smaller
# edge the more it has. The gate is the ability itself: too little and it says nothing. Numbers: Tuning/meta_advice.tres.
# docs/plans/w39-meta-advice.md.

static var snapshot := {}  # a test's meta ({"skill:id" -> {games, wins, rate}}); empty: the real one (source())


# The meta it reads: this patch's weeks when there are enough games, else the shipped sim's. {"skill:id" -> {games, wins, rate}}.
static func source() -> Dictionary:
	if not snapshot.is_empty():
		return snapshot
	var t := MetaAdviceTuning.current()
	var own := Stats.mine(t.weeks) if DirAccess.dir_exists_absolute(Stats.root) else {games = 0, rows = {}}
	return Stats.meta(own if own.games >= t.min_own_games else Stats.shipped(), 1)


# The average win rate of the skills in the meta (by games), or 0.5 with none.
static func average(m: Dictionary) -> float:
	var g := 0
	var w := 0
	for k: String in m:
		if k.begins_with("skill:"):
			g += m[k].games
			w += m[k].wins
	return float(w) / g if g > 0 else 0.5


# How well u keeps up with the meta: its int mod.
static func appraisal(u: Unit) -> int:
	return u.mod(&"intelligence")


# How strong a feel for the meta u has for s: its wis mod (0 at least) plus its mod in s's stat over that (Insight.over()).
static func feel(u: Unit, s: Skill) -> int:
	return maxi(0, u.mod(&"wisdom")) + Insight.over(u, s.stat())


# Whether choosing s now is a choice at all: an unlock it could take, or a rank-up it has.
static func how(u: Unit, s: Skill) -> StringName:
	if s == null or s.stub:
		return &""
	if u.base_rank(s) == 0:
		return &"unlock" if u.missing(s) == "" else &""
	return &"rank" if u.can_raise(s) else &""


# The row's win rate over the average, or null if the meta holds too little on it.
static func edge(s: Skill, m: Dictionary) -> Variant:
	var k := "skill:" + Stats.key_of(s)
	if not m.has(k) or m[k].games < MetaAdviceTuning.current().min_games:
		return null
	return m[k].rate - average(m)


# The win rate over average at which u feels s is a good choice: lower with more feel.
static func margin(u: Unit, s: Skill) -> float:
	var t := MetaAdviceTuning.current()
	return maxf(t.margin_min, t.margin_base - t.margin_per_point * feel(u, s))


# Whether u has a hunch that choosing s (unlock or rank-up) improves its win rate: it feels enough, the meta has enough on s, and the edge
# is past its margin.
static func hunch(u: Unit, s: Skill, m: Dictionary = {}) -> bool:
	var t := MetaAdviceTuning.current()
	if not t.enabled or how(u, s) == &"" or feel(u, s) < t.min_hunch:
		return false
	var e: Variant = edge(s, m if not m.is_empty() else source())
	return e != null and e >= margin(u, s)


# How many picks u names: none under min_int, else picks_base plus picks_per_int a mod above, up to picks_max.
static func picks(u: Unit) -> int:
	var t := MetaAdviceTuning.current()
	var a := appraisal(u)
	if not t.enabled or a < t.min_int:
		return 0
	return clampi(t.picks_base + floori((a - t.min_int) * t.picks_per_int), 0, t.picks_max)


# What u recommends among `choices` (skills): [{skill, how, edge, games}] best first, only those beating the average by min_edge.
static func recommend(u: Unit, choices: Array, m: Dictionary = {}) -> Array:
	var n := picks(u)
	var out: Array = []
	if n == 0:
		return out
	var mm := m if not m.is_empty() else source()
	for s: Skill in choices:
		var h := how(u, s)
		var e: Variant = edge(s, mm)
		if h != &"" and e != null and e >= MetaAdviceTuning.current().min_edge:
			out.append({skill = s, how = h, edge = e, games = mm["skill:" + Stats.key_of(s)].games})
	out.sort_custom(func(a: Dictionary, c: Dictionary): return a.edge > c.edge)
	return out.slice(0, n)


# The line the build screen shows: "Recommends: Unlock X +8%, Rank up Y +5%", empty when it has nothing to say.
static func line(u: Unit, choices: Array, m: Dictionary = {}) -> String:
	var parts: Array[String] = []
	for r in recommend(u, choices, m):
		parts.append("%s %s (%+d%%)" % ["unlock" if r.how == &"unlock" else "rank up", r.skill.title(), roundi(r.edge * 100.0)])
	return "" if parts.is_empty() else "Recommends: " + ", ".join(parts)


# The hunch pulse: its brightness now (0 to 1), by the suggestion glow's rate and floor.
static func pulse() -> float:
	var st := SuggestionTuning.current()
	var wave := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * TAU * st.pulse_rate)
	return MetaAdviceTuning.current().intensity * (st.floor_share + (1.0 - st.floor_share) * wave)
