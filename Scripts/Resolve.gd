class_name Resolve
extends RefCounted

# Resolve, the mirror of anxiety (the user, 2026-12-10; docs/plans/w44-resolve.md). A counter status (Effects/resolve.tres: its rank is its stacks, held for
# the battle) that raises the weight of order and pro-social behaviours (Social.weigh(): boost()) and eases the exhaustion a skill used in service of an
# order or a pro-social target adds (Battle._settle_wear(): kept()). Resolute converts what would stack unease into it (convert(), called by Anxiety), and
# Leader Among Men shares a gain among the allies near its holder, each up to its rank less its distance (gain()). Owned by Battle (battle.resolved);
# numbers in Tuning/anxiety.tres (AnxietyTuning, "Resolve").

const COMMAND := preload("res://Behaviours/command.gd")

static var STATUS: Effect:
	get: return load("res://Effects/resolve.tres")

var battle: Battle


func _init(b: Battle) -> void:
	battle = b


# A battle begins for u: no Resolve, and Resolute's conversions are fresh.
func begin(u: Unit) -> void:
	u.timed.erase(STATUS)
	Unit.changed()
	u.remove_meta(&"resolved")


# u's stacks of Resolve.
static func stacks(u: Unit) -> int:
	return u.timed[STATUS].rank if STATUS in u.timed else 0


# What a pro-social weight (a temper tagged pro_social: helpful, loyal, compliant...) of u is multiplied by: 1 with no Resolve.
static func boost(u: Unit) -> float:
	var n := stacks(u)
	var t := AnxietyTuning.current()
	return 1.0 if n <= 0 else minf(1.0 + t.pro_per_stack * n, t.pro_most)


# The share of a use's wear u keeps when it served an order or a pro-social target: 1 with no Resolve.
static func easing(u: Unit) -> float:
	var n := stacks(u)
	var t := AnxietyTuning.current()
	return 1.0 if n <= 0 else maxf(1.0 - t.ease_per_stack * n, 1.0 - t.ease_most)


# Whether a use (Exhaustion.Wear) was in service: a command skill's, or one done for another (a non-hostile skill on an ally), or for an order
# (the target its leader is after: the same aim Social's orders weigh).
func serves(w: Exhaustion.Wear) -> bool:
	var u := w.caster
	if w.skill.behaviours.any(func(x: Behaviour): return x is COMMAND):
		return true
	var at := w.target
	if at == null or not is_instance_valid(at) or at == u:
		return false
	if not w.skill.hostile and Faction.friends(u.faction, at.faction):
		return true
	var l := AI._leader(u)
	return l != null and l.has_meta(&"aim") and l.get_meta(&"aim") == at


# The share of w's wear its caster keeps: easing() if it served, else all of it.
func kept(w: Exhaustion.Wear) -> float:
	return easing(w.caster) if serves(w) else 1.0


# The most u may hold, and what a Leader Among Men's rank leaves it at distance d from them: rank less distance, none past it.
static func room(rank: float, d: int) -> int:
	return maxi(roundi(rank) - d, 0)


# u gains n stacks (up to the cap) and, where a Leader Among Men holds the field, the allies within its rank of that leader share it. Returns what u gained.
func gain(u: Unit, n := 1) -> int:
	if not u.is_alive() or n <= 0:
		return 0
	var got := _add(u, n, AnxietyTuning.current().resolve_cap)
	for l: Unit in battle.members(u.faction):
		var r := l.stat(&"leader")
		if l.is_alive() and r > 0.0 and room(r, Command.tiles(l.cell, u.cell)) > 0:  # the source must stand in the leader's range to share
			for o: Unit in battle.members(u.faction):
				if o != u and o.is_alive():
					_add(o, n, mini(room(r, Command.tiles(l.cell, o.cell)), AnxietyTuning.current().resolve_cap))
	return got


# Resolute (Anxiety): what would stack unease on u. True if it is taken (u never gets anxious from it); up to its Resolute rank times a battle
# a stack of Resolve takes its place.
func convert(u: Unit) -> bool:
	var r := roundi(u.stat(&"resolute"))
	if r <= 0:
		return false
	var used: int = u.get_meta(&"resolved", 0)
	if used < r:
		u.set_meta(&"resolved", used + 1)
		gain(u, 1)
	return true


# Whether the next unease on u would be taken by Resolute (convert() would): the AI's price for what it would unsettle (Doom.foresee()).
static func shielded(u: Unit) -> bool:
	return roundi(u.stat(&"resolute")) > int(u.get_meta(&"resolved", 0))


# Puts up to n more stacks on u so it holds at most `cap`; returns how many went on.
func _add(u: Unit, n: int, cap: int) -> int:
	var have := stacks(u)
	var add := clampi(cap - have, 0, n)
	if add > 0:
		var a := u.afflict(STATUS, 1, have + add)
		a.rank = have + add
		a.lasting = true
	return add
