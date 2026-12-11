class_name Partners
extends RefCounted

# Ranger partners (the user, 2026-12-07): a kept unit (Unit.keeper: Pet, or a general's summoned beast) stronger than its keeper
# (Army.strength_of(), PartnerTuning.over) does not simply obey. As its side's turn opens it does as it's bid with the chance
# control() gives: better with a keeper of high wisdom (what Command commands a kept unit by) and a good bond (Bonds), worse the
# more it outstrips its keeper. Failing, it is Disturbed (Effects/disturbed.tres, Unit.disturbed()) for PartnerTuning.turns: it
# takes no orders and plays itself by its own behaviour, and Battle.refused is emitted for the HUD. Battle holds one and it
# listens to the turn changing, so no skill or unit knows of it.

static var DISTURBED: Effect:
	get: return load("res://Effects/disturbed.tres")

var battle: Battle
var rng := RandomNumberGenerator.new()
var _seeded := false
var _pick: Dictionary[Unit, Suggestion] = {}  # a Mutual Respect pair's units' own planner pick (Suggestion), made before they act
var _followed: Dictionary[Unit, int] = {}  # unit -> the turns_begun it last took its pick in


func _init(b: Battle) -> void:
	battle = b
	b.turn_changed.connect(_on_turn)
	b.used.connect(_on_used)
	b.traveled.connect(_on_traveled)


# Whether u is a partner: kept by a living keeper (still its pet) and stronger than it by PartnerTuning.over.
static func is_partner(u: Unit) -> bool:
	var k := u.keeper
	return is_instance_valid(k) and k.is_alive() and k.pet == u and Army.strength_of(u) > Army.strength_of(k) * PartnerTuning.current().over


# Whether keeper k has earned p's temper (F187: loyalty is coveted and non-trivial): a bond of at least PartnerTuning.trust_rung and
# k's rank in trust_stat (its partner skills) at least trust_rank.
func trusts(k: Unit, p: Unit) -> bool:
	var t := PartnerTuning.current()
	return battle.bonds.mod(k, p) >= t.trust_rung and k.stat(t.trust_stat) >= t.trust_rank


# The cumulative Bond of a keeper and its pet (Unit.bond_points(): their worn gear and skills tagged bond, by rank).
static func bond(a: Unit, b: Unit) -> float:
	return a.bond_points() + b.bond_points()


# What u's keeper-and-pet pair adds to its defensive wisdom checks (and to perceiving what passes between them: Perception.noticed()):
# their Bond x PartnerTuning.bond_check, rounded. 0: it has no living mate.
static func bonded(u: Unit) -> int:
	var m := u.mate()
	return 0 if m == null else roundi(bond(u, m) * PartnerTuning.current().bond_check)


# The highest loyalty rank a pet of keeper k can reach: PartnerTuning.bond_free, and one more for each bond_per_rank of their Bond.
static func cap(k: Unit, p: Unit) -> int:
	var t := PartnerTuning.current()
	return t.bond_free + floori(bond(k, p) / maxf(t.bond_per_rank, 0.01))


# How much u's loyalty counts for: x1 at rank 1, PartnerTuning.bond_weight more for each rank above (its temper's control bonus; a loyal
# healer's regard for its party, AI.want()). A loyal unit that is not kept (follows) counts as rank 1.
static func weight(u: Unit) -> float:
	return 1.0 + PartnerTuning.current().bond_weight * maxf(maxf(u.loyalty, 1.0) - 1.0, 0.0)


# The chance partner p does as its keeper bids this turn.
func control(p: Unit) -> float:
	var t := PartnerTuning.current()
	var k := p.keeper
	var outstrips := Army.strength_of(p) / maxf(Army.strength_of(k), 1.0) - 1.0
	var temper := Bio.modifier(p.bio, &"control", p)  # weighed by its cha, wis and unease (Social)
	if temper > 0.0 and not trusts(k, p):
		temper = 0.0
	elif temper > 0.0 and p.devoted:
		temper *= weight(p)  # a deeper Bond: its good nature goes further
	var c := t.base + t.per_rung * battle.bonds.mod(k, p) + t.per_mod * k.mod(Command.stat_for(p)) - t.per_over * outstrips + temper
	return clampf(c, t.least, t.most)


# A kept unit's devotion to its keeper over a turn of its side: up while trusts(), down faster while not; Loyal (Unit.devoted) from
# devote_at until it falls to devote_keep. A unit its keeper no longer keeps loses it.
func _devote(u: Unit) -> void:
	var t := PartnerTuning.current()
	var k := u.keeper
	var kept := is_instance_valid(k) and k.is_alive() and k.pet == u
	var top := t.devote_at * (cap(k, u) if kept else 1)  # Bond caps how deep it goes: a rank takes devote_at more
	u.rapport = clampf(u.rapport + (t.devote_gain if kept and trusts(k, u) else -t.devote_loss), 0.0, top)
	var rank := floori(u.rapport / t.devote_at)
	if rank >= 1:
		u.devoted = true
	elif u.rapport <= t.devote_keep:
		u.devoted = false
	u.loyalty = maxi(rank, 1 if u.devoted else 0)


func _on_used(caster: Unit, skill: Skill, at: Variant, dealt: int) -> void:
	var s: Suggestion = _pick.get(caster)
	if s != null and at is Unit and ((skill.hostile and at == s.foe and skill == s.foe_skill) or (not skill.hostile and at == s.friend and skill == s.friend_skill)):
		_followed_pick(caster)
	else:
		_refresh(caster)
	if at is Unit and dealt > 0 and skill.attacks() and not Faction.friends(caster.faction, at.faction):
		caster.landed_turn = caster.turns_taken  # a Friendship Disc's pet_ap reads it the turn after


# Mutual Respect (the user, 2026-12-10): Bond is earned each time a keeper and its pet both take their preferred action (their planner's top
# choice, Suggestion) in a side's turn, up to the skill's rank (Unit.bond_points()). Whichever of the two holds the skill earns it.
func _pair(u: Unit) -> Unit:
	var m := u.mate()
	return m if m != null and (u.stat(&"respect") > 0.0 or m.stat(&"respect") > 0.0) else null


# u's pick as the field stands (a free look: Suggestion.make() spends no guesses), for a unit of a Mutual Respect pair; else none.
func _refresh(u: Unit) -> void:
	_pick.erase(u)
	if battle.phase == Battle.Phase.TURNS and u.is_alive() and _pair(u) != null:
		_pick[u] = Suggestion.make(battle, u)


func _on_traveled(u: Unit, _from: Vector2i, path: Array[Vector2i]) -> void:
	var s: Suggestion = _pick.get(u)
	if s != null and not path.is_empty() and s.tile != null and path[-1] == s.tile:
		_followed_pick(u)
	else:
		_refresh(u)


# u took what it preferred; if its mate did already this turn, the pair earns Bond. Both then look again at the field as it is.
func _followed_pick(u: Unit) -> void:
	var m := _pair(u)
	_followed[u] = battle.turns_begun
	if m != null and _followed.get(m, -1) == battle.turns_begun:
		_followed.erase(u)
		_followed.erase(m)
		var holder := u if u.stat(&"respect") > 0.0 else m
		var cap := holder.stat(&"respect")
		holder.set_meta(&"bond_earned", minf(float(holder.get_meta(&"bond_earned", 0.0)) + PartnerTuning.current().respect_gain, cap))
	_refresh(u)
	if m != null:
		_refresh(m)


func _on_turn(_was: Faction, now: Faction) -> void:
	for u in battle.members(now):
		_refresh(u)
	if not _seeded:
		_seeded = true
		rng.seed = hash([battle.rng.seed, &"partners"])  # its own stream: a pet does not shift the battle's dice
	for u in battle.members(now):
		if u.is_alive() and (u.keeper != null or u.rapport > 0.0):
			_devote(u)
	for u in battle.members(now):
		if u.is_alive() and is_partner(u) and not u.disturbed() and rng.randf() >= control(u):
			u.afflict(DISTURBED, PartnerTuning.current().turns)
			battle.refused.emit(u, u.keeper)
