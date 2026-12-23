class_name Suggestion
extends RefCounted

# What a player-side unit would prefer to do (the user, F184: "player unit should indicate their preferred course of action via pulsing,
# subtle glow on tiles they want to move to and units they'd prefer to use offensive/supportive skills on"). The AI's own planner
# (AI.score(), AI.want(), AI._approach() with Anticipation's depth and breadth) run for the unit as it reads the field now: only what it
# makes out, only what its skills reach, nothing of its turn's guesses spent (Prediction.snapshot()). The leader's own unit says all of it;
# a commanded unit says only as much as gets across (clarity(): its cha, the leader's command mod for it, the leader's wis). The HUD draws
# it (Overlay._draw_suggestion()); following a sound one earns the leader a little trust (follow()). Numbers: Tuning/suggestion.tres.

var unit: Unit
var tile: Variant = null  # the tile it would move to (a Vector2i), or null
var foe: Unit  # the foe it would use its offensive skills on
var friend: Unit  # the ally it would use its supportive skills on
var foe_skill: Skill
var friend_skill: Skill
var clarity := INF  # how much of it gets across (INF: its own say)
var share := 1.0  # of the glow's brightness, by clarity
var sound := {}  # what was sound to point at: &"tile", &"foe", &"friend" -> bool


# How much unit u gets across to its leader: its cha, the leader's command mod for it, the leader's wis. INF for the leader's own unit.
static func clarity_of(u: Unit, cmd: Command) -> float:
	if cmd == null or u == cmd.leader:
		return INF
	var t := SuggestionTuning.current()
	return t.clarity_base + t.clarity_per_own_cha * u.mod(&"charisma") + t.clarity_per_leader_cha * cmd.rank(u) + t.clarity_per_leader_wis * cmd.leader.mod(&"wisdom")


func empty() -> bool:
	return tile == null and foe == null and friend == null


# u's suggestion on the field as it is (a unit of cmd's side; cmd null: its own say).
static func make(b: Battle, u: Unit, cmd: Command = null) -> Suggestion:
	var t := SuggestionTuning.current()
	var s := Suggestion.new()
	s.unit = u
	s.clarity = clarity_of(u, cmd)
	s.share = 1.0 if is_inf(s.clarity) else clampf(s.clarity / t.full_clarity, t.min_share, 1.0)
	if not u.is_alive() or u.stopped() or s.clarity < minf(t.foe_clarity, minf(t.friend_clarity, t.tile_clarity)):
		return s
	var ledger := b.prediction.snapshot()
	var reads := AI._reads(b, u)
	Unit.begin_read()
	var strike := _strike(b, u, reads)
	if strike.is_empty():
		s.foe = AI._best_target(u, reads)  # none to strike from here: the one it would go after
	else:
		s.foe = strike.foe
		s.foe_skill = strike.skill
		s.sound[&"foe"] = strike.worth >= t.sound_worth
	var heal := _heal(b, u, reads)
	if not heal.is_empty():
		s.friend = heal.friend
		s.friend_skill = heal.skill
		s.sound[&"friend"] = heal.want >= t.sound_want
	else:
		var boon := _boon(b, u, reads)  # nobody to mend: an ally to give a boon to (AI._support())
		if not boon.is_empty():
			s.friend = boon.friend
			s.friend_skill = boon.skill
			s.sound[&"friend"] = true  # the planner's own pick: an ally without it, worth the energy
	if s.foe and strike.is_empty() and s.clarity >= t.tile_clarity:
		var dest := AI._approach(b, u, s.foe, reads)
		var w := b.walk(u, dest, true) if dest != u.cell else {}
		if not w.get("path", []).is_empty():
			s.tile = w.path[-1]
			var known := Anticipation.foes(b, u, reads)
			s.sound[&"tile"] = Anticipation.replies(u, s.tile, known) <= u.hp * t.sound_reply_share * AnticipationTuning.current().reply_weight
	Unit.end_read()
	b.prediction.restore(ledger)
	if s.foe and s.clarity < t.foe_clarity:
		s.foe = null
		s.foe_skill = null
	if s.friend and s.clarity < t.friend_clarity:
		s.friend = null
		s.friend_skill = null
	if s.foe == null:
		s.tile = null  # a tile it heads for goes with the foe it heads for
	return s


# The blow it would strike best from where it stands (AI._strike()'s own weighing): {foe, skill, worth}, empty for none worth striking.
static func _strike(b: Battle, u: Unit, reads: Dictionary[Unit, Read], only: Skill = null) -> Dictionary:
	var best := {}
	var best_v := 0.0
	for sk: Skill in u.foe_actives():
		if only != null and sk != only:
			continue
		for o: Unit in reads:
			var r: Read = reads[o]
			if not AI._foe(u, r) or not o.is_alive() or not b.in_reach(u, sk, o) or not b.can_afford(u, sk, o, 0.0, true):
				continue
			if not sk.behaviours.all(func(x: Behaviour): return x.fits(b, u, o)):
				continue
			var v := AI.score(u, sk, r, b, o)
			if v > best_v:
				best_v = v
				best = {foe = o, skill = sk, worth = v}
	return best


# The ally it would give a boon (a grant or a kindly effect) to (AI._support()'s own order and test): {friend, skill}, empty for none lacking one.
static func _boon(b: Battle, u: Unit, reads: Dictionary[Unit, Read], only: Skill = null) -> Dictionary:
	var gives := AI._gives(u).filter(func(x: Skill): return only == null or x == only)
	var order := range(gives.size())
	order.sort_custom(func(i: int, j: int): return AI._fresh(u, gives[i]) > AI._fresh(u, gives[j]) or (AI._fresh(u, gives[i]) == AI._fresh(u, gives[j]) and i < j))
	for i in order:
		var sk: Skill = gives[i]
		var e: Effect = sk.grants.effects[0] if sk.grants else sk.effects[0]
		for o: Unit in reads:
			var r: Read = reads[o]
			if o != u and o.is_alive() and r.attitude(u) == &"ally" and e not in r.effects and b.in_reach(u, sk, o) \
					and sk.behaviours.all(func(x: Behaviour): return x.fits(b, u, o)):
				return {friend = o, skill = sk}
	return {}


# The ally it would mend or help most (AI._heal()'s weighing): {friend, skill, want}, empty for none that needs it.
static func _heal(b: Battle, u: Unit, reads: Dictionary[Unit, Read], only: Skill = null) -> Dictionary:
	var best := {}
	var best_v := 0.0
	for sk: Skill in u.actives.filter(func(x: Skill): return (only == null or x == only) and AI._mends(b, u, x) and u.can_afford(x)):
		for o: Unit in reads:
			var r: Read = reads[o]
			if not o.is_alive() or r.attitude(u) != &"ally" or not b.in_reach(u, sk, o) or not sk.behaviours.all(func(x: Behaviour): return x.fits(b, u, o)):
				continue
			var v := (AI.want(b, u, sk, o, r) + (AI.RESCUE if AI._revives(b, u, sk, o) else 0.0)) * AI._fresh(u, sk)
			if v > best_v:
				best_v = v
				best = {friend = o, skill = sk, want = v}
	return best


# Where u would use s, by the planner's own weighing of that one skill, as the Skills bar's second press casts it (HUD.quick_cast()): the Unit it
# would strike, mend or give it to, or the Vector2i tile of an area blow or a zone or trap it lays; null when it finds nothing worth casting it on (or a commanded u's say
# doesn't get across as far as that: clarity_of() against the glow's own thresholds). Nothing is cast and none of u's guesses are spent.
static func aim_for(b: Battle, u: Unit, s: Skill, cmd: Command = null) -> Variant:
	var t := SuggestionTuning.current()
	var clarity := clarity_of(u, cmd)
	if s == null or not u.is_alive() or u.stopped() or s.passive or clarity < minf(t.foe_clarity, t.friend_clarity):
		return null
	var ledger := b.prediction.snapshot()
	var reads := AI._reads(b, u)
	Unit.begin_read()
	var at: Variant = null
	if s.on_tile():
		var probe := []
		if clarity >= t.foe_clarity and (AI._blast(b, u, reads, [] as Array[String], 0.0, s, probe) or AI._lay(b, u, reads, [] as Array[String], 0.0, s, probe)):
			at = probe[1]  # an area blow's tile, or where a zone or trap goes (AI._lay())
	elif s.for_foes():
		if clarity >= t.foe_clarity:
			var hit := _strike(b, u, reads, s)
			at = hit.get("foe")
	elif clarity >= t.friend_clarity:
		var mend := _heal(b, u, reads, s)
		at = mend.get("friend") if not mend.is_empty() else _boon(b, u, reads, s).get("friend")
	Unit.end_read()
	b.prediction.restore(ledger)
	return at


# The leader followed this suggestion: walked to its tile (`dest`), or used a skill on its foe or friend (`at`). A sound one earns trust (Bonds,
# once a unit a turn); true if it did. Never for the leader's own unit: its own say is nothing to trust.
func follow(b: Battle, cmd: Command, dest: Variant = null, at: Variant = null) -> bool:
	if cmd == null or unit == cmd.leader or not is_instance_valid(unit) or unit.get_meta(&"trusted_at", -1) == b.turns_begun:
		return false
	var kind := &""
	if dest != null and tile != null and dest == tile:
		kind = &"tile"
	elif at != null and at == foe and at is Unit:
		kind = &"foe"
	elif at != null and at == friend and at is Unit:
		kind = &"friend"
	if kind == &"" or not sound.get(kind, false):
		return false
	unit.set_meta(&"trusted_at", b.turns_begun)
	b.bonds.add(cmd.leader, unit, SuggestionTuning.current().trust_bond)
	return true
