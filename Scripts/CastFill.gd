class_name CastFill
extends RefCounted

# Cast time (the user, 2026-12-23: "doing things in a turn takes time. Fill speed scales with the unit's stats. Clicking or fast tapping
# 'sticks' a target. Multiple targets are fine, but each extra target slows how fast each one fills"; docs/plans/cast-fill-feedback.md R1-R8).
# A player's cast fills before it commits: each target it is aimed at charges 0 -> 1 over seconds() (its stat mod; Tuning/cast_fill.tres),
# slower the more fill at once (rate()). The time is real time, so the turn clock (TurnClock) pays it as it runs. Charge is kept per unit and
# target for the turn: switching skills or wobbling the pointer costs nothing twice. The HUD owns one (HUD.fill) and drives it; the AI never
# fills (no clock). A commit before full is held and fires when every target is full; the turn's end (or the half_bake stat) resolves it at
# once, each target's payoff x impact() of its charge (Battle.cast()'s `charge`).
#   auto     the skill's own pick (quick cast's: Suggestion.aim_for(), a picking skill's defaults): provisional, the first click replaces it
#   stuck    targets the player stuck by click or tap, in order; reaching `limit` commits
#   hover    a valid target under the pointer, not stuck: it fills while there is room (with nothing stuck it fills in the auto's place)
# Targets are Units, or cells (Vector2i) for a tile skill.

signal event(kind: StringName, ctx: Dictionary)  # started, progress, ready (HUD.fill_event passes them on, with its own kinds)

var unit: Unit
var skill: Skill
var limit := 1  # stuck targets that commit (Battle.picks_of() for a picking skill, else 1)
var auto: Array = []
var stuck: Array = []
var hover: Variant = null
var held := false  # a commit waits for the fill
var commit := Callable()  # what a held commit runs once full (HUD builds it: the order as it would have run)
var _charge := {}  # [unit, target] -> 0..1, this turn
var _at := {}  # unit -> its rounds when its charges were made (a new turn clears them)
var _filling: Array = []  # what filled on the last tick (started fires as one joins)


# Seconds u's fill of s takes: base x decay^m clamped to [floor, cap], m its stat mod (stat_mod()), less with Relaxed target lock
# (the `lock_speed` pref multiplies the speed).
static func seconds(u: Unit, s: Skill) -> float:
	var t := CastFillTuning.current()
	var speed := maxf(float(Prefs.get_pref("lock_speed", 1.0)), 0.01)
	return clampf(t.base * pow(t.decay, stat_mod(u, s)), t.floor_seconds, t.cap_seconds) / speed


# The charge a second each of n targets filling at once gains: 1 / seconds(), / (1 + extra_slow x (n - 1)).
static func rate(u: Unit, s: Skill, n := 1) -> float:
	return 1.0 / maxf(seconds(u, s), 0.001) / (1.0 + CastFillTuning.current().extra_slow * maxi(n - 1, 0))


# The stat mod a fill runs on: s's own stats' (its stat tags, else Skill.stat(); a two-stat skill takes the better), or with
# stat_source "dex_wis" the better of dex and wis.
static func stat_mod(u: Unit, s: Skill) -> int:
	var on: Array[StringName] = [&"dexterity", &"wisdom"] if CastFillTuning.current().stat_source == "dex_wis" or s == null else stats_of(s)
	var best := -999
	for x in on:
		best = maxi(best, u.mod(x))
	return best


# The core stats s runs on: one per stat tag it carries, else the one Skill.stat() names.
static func stats_of(s: Skill) -> Array[StringName]:
	var out: Array[StringName] = []
	for t in s.tags:
		if t in Skill.STAT_TAGS and Skill.STAT_TAGS[t] not in out:
			out.append(Skill.STAT_TAGS[t])
	if out.is_empty():
		out.append(s.stat())
	return out


# Its reticle's colours: each stat's tag colour (Tags.color(): str red, wis teal...), two for a two-stat skill.
static func colors(s: Skill) -> Array[Color]:
	var out: Array[Color] = []
	for x in stats_of(s):
		out.append(Tags.color(Skill.STAT_TAGS.find_key(x) if Skill.STAT_TAGS.find_key(x) != null else x))
	return out


# What a cast landing at charge c does, as a share of a full one: 1 when full; 0 (it fails) under fail_below; between, cap x
# ((c - t) / (1 - t))^p (about 0.78 at 0.99, 0.28 at 0.75). Rank adds rank_cap_bonus a rank past I to the cap (0: "even at high proficiency").
static func impact(c: float, rank := 1) -> float:
	var t := CastFillTuning.current()
	if c >= t.full_at:
		return 1.0
	if c < t.fail_below:
		return 0.0
	var cap := minf(t.impact_cap + t.rank_cap_bonus * maxi(rank - 1, 0), 1.0)
	return cap * pow((c - t.fail_below) / maxf(1.0 - t.fail_below, 0.0001), t.curve)


func _key(u: Unit, t: Variant) -> Array:
	if _at.get(u, -1) != u.rounds:  # a new turn: its charges start over
		for k in _charge.keys():
			if k[0] == u:
				_charge.erase(k)
		_at[u] = u.rounds
	return [u, t]


# u's charge on t this turn, 0..1.
func charge_of(u: Unit, t: Variant) -> float:
	return _charge.get(_key(u, t), 0.0)


func charge(t: Variant) -> float:
	return charge_of(unit, t) if unit else 0.0


# Aimed at s by u, `limit` targets to a commit: a new skill (or unit) lets go of what was stuck (its charge stays).
func aim(u: Unit, s: Skill, n := 1) -> void:
	if u != unit or s != skill:
		clear()
	unit = u
	skill = s
	limit = maxi(n, 1)


# Nothing aimed: no target stuck, no commit held. Charges stay.
func clear() -> void:
	auto.clear()
	stuck.clear()
	hover = null
	held = false
	commit = Callable()
	_filling.clear()


func active() -> bool:
	return unit != null and skill != null and not (auto.is_empty() and stuck.is_empty())


# What a commit casts at: the stuck targets, else the auto ones.
func targets() -> Array:
	return _live(stuck if not stuck.is_empty() else auto)


func _live(a: Array) -> Array:
	return a.filter(func(t: Variant) -> bool: return t is Vector2i or (is_instance_valid(t) and (t as Unit).is_alive()))


# What fills now: the stuck targets and the hovered one while there's room; with nothing stuck, the hovered one in the auto's place, else the auto.
func filling() -> Array:
	var out := _live(stuck)
	var h: Variant = hover if hover != null and hover not in out and (hover is Vector2i or (is_instance_valid(hover) and hover.is_alive())) else null
	if h != null and out.size() < limit:
		out.append(h)
	elif out.is_empty():
		out = _live(auto)
	return out


# Sticks t by hand; whether it now reaches the limit (a commit). The first stuck replaces the auto pick.
func stick(t: Variant) -> bool:
	if t not in stuck:
		stuck.append(t)
	if hover == t:
		hover = null
	return stuck.size() >= limit


# Lets go of the last stuck target (or t), or with none stuck the auto pick; what it let go of (null: nothing was).
func unstick(t: Variant = null) -> Variant:
	held = false
	commit = Callable()
	if t != null and t in stuck:
		stuck.erase(t)
		return t
	if not stuck.is_empty():
		return stuck.pop_back()
	if not auto.is_empty():
		var was: Variant = auto[0]
		auto.clear()
		return was
	return null


# Whether every target a commit takes is full.
func full() -> bool:
	var at := targets()
	return not at.is_empty() and at.all(func(t: Variant) -> bool: return charge(t) >= CastFillTuning.current().full_at)


# Time passes (s): each filling target gains rate() x delta. Emits started as a target joins the fill, progress for each, ready as one fills.
# Whether a held commit is now due (every target full).
func tick(delta: float) -> bool:
	if not active() and hover == null:
		return false
	var now := filling() if unit and skill else []
	var r := rate(unit, skill, now.size()) if not now.is_empty() else 0.0
	var full_at := CastFillTuning.current().full_at
	for t in now:
		var k := _key(unit, t)
		var was: float = _charge.get(k, 0.0)
		if was >= full_at:
			continue
		if t not in _filling:
			event.emit(&"started", _ctx(t, was))
		var c := minf(was + r * delta, 1.0)
		_charge[k] = c
		event.emit(&"progress", _ctx(t, c))
		if c >= full_at:
			event.emit(&"ready", _ctx(t, c))
	_filling = now
	return held and full()


func _ctx(t: Variant, c: float) -> Dictionary:
	return {unit = unit, skill = skill, target = t, progress = c, n = filling().size(), stat = skill.stat() if skill else &""}


# What each target of a commit resolving now lands at ({target: impact()}): those under the fail threshold left out.
func impacts() -> Dictionary:
	var out := {}
	var r := unit.rank(skill) if unit and skill else 1
	for t in targets():
		var k := impact(charge(t), r)
		if k > 0.0:
			out[t] = k
	return out
