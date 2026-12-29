class_name Anxiety
extends RefCounted

# Anxiety, a behaviour modifier (the user, F184; docs/plans/w38-anxiety.md). A blow that does nothing (an immune foe, a defense it missed by a
# wide margin) or a support spell that restores nothing to a wounded ally tests its caster's composure: a check of cha, wis and its wellbeing
# (Wellbeing.mod()). Fail it and the unit gains unease (Unit.unease), shown as an emote. The more checks a unit has had to make and above all the
# more it has failed, the harder the next (per_check, per_unease), so the sound-minded keep their composure a good while. Unease takes points off
# its intelligence mod (Unit.mod(): prediction depth follows, Anticipation) and shrinks the weight of its good behaviours (damp()). Numbers:
# Tuning/anxiety.tres. Owned by Battle (battle.anxiety), which signals `anxious`.

var battle: Battle
var rng := RandomNumberGenerator.new()  # its own stream: a worry does not shift the battle's dice
var _seeded := false
var _rolls: Dictionary[Unit, Check.Roll] = {}  # each caster's latest attack roll, until its skill use is over


func _init(b: Battle) -> void:
	battle = b
	b.attack_rolled.connect(func(caster: Unit, _t: Unit, roll: Check.Roll): _rolls[caster] = roll)
	b.used.connect(_on_used)
	b.turn_changed.connect(_on_turn)


# What a unit feels, as intelligence mod it loses.
static func dulled(u: Unit) -> int:
	var t := AnxietyTuning.current()
	return mini(floori(u.unease * t.int_per_unease + 0.0001), t.int_cap)


# Plies of its planner's foresight an anxious unit loses outright (Anticipation.depth(): it cannot think ahead while it frets).
static func depth_lost(u: Unit) -> float:
	return u.unease * AnxietyTuning.current().depth_per_unease


# The weight v of a behaviour or feeling, shrunk if it is a good one (v above 0) by the unit's unease.
static func damp(u: Unit, v: float) -> float:
	if v <= 0.0 or u == null or u.unease <= 0.0:
		return v
	var t := AnxietyTuning.current()
	return v * maxf(1.0 - t.good_per_unease * u.unease, t.good_floor)


# The HP share of max (`share`: SwarmTuning.craven_hp_share, as its timid rank scales it) under which a craven unit takes its own turn, raised by its
# unease: the more it frets, the sooner it looks to its own skin (the one number of a craven's that unease did not yet scale).
static func craven_hp(u: Unit, share: float) -> float:
	return share + u.unease * AnxietyTuning.current().craven_hp_per_unease


# `reach`, the tiles a craven unit backs away from the aggressive within (AI._flee()), grown by its unease: it sees danger farther off.
static func fear_reach(u: Unit, reach: float) -> float:
	return reach * (1.0 + u.unease * AnxietyTuning.current().fear_reach_per_unease)


# The check's rank now: the checks it has made and the unease it carries, at least 1 (rank 0 is the ladder's flat DC, not the first rung of a ranked one).
static func rank_of(u: Unit) -> int:
	var t := AnxietyTuning.current()
	return maxi(roundi(u.unease_checks * t.per_check + u.unease * t.per_unease), 1)


# The check's bonus for u: its members' mods and its wellbeing, combined.
static func composure(u: Unit) -> int:
	var t := AnxietyTuning.current()
	var mods: Array = t.members.map(func(s: StringName): return u.check_mod(s, &"defensive"))
	mods.append(Wellbeing.mod(u))
	return Hybrid.combine(mods, Hybrid.WEAKEST if t.mode == "weakest" else Hybrid.MEAN, Callable(u, "rounded"))


# The DC it must meet now (every member past the first eases it a rung).
static func dc(u: Unit) -> int:
	var t := AnxietyTuning.current()
	return Difficulty.dc(t.difficulty, rank_of(u), t.members.size() + 1)


# The unease `amount` comes to for u: a Cool unit sheds a share of it, more the higher its rank (Bio.param, steps.cool_anxiety).
static func eased(u: Unit, amount: float, bonds: Bonds = null) -> float:
	amount *= worry(u, bonds)
	if not u.tempered(&"cool"):
		return amount
	return amount * maxf(1.0 - Bio.param(u.bio, &"cool", &"cool_anxiety", AnxietyTuning.current().cool_gain), 0.0)


# The share of unease an anxious unit (Temperament) gains over another's: unease_x, less slack_per_rung for each rung of the best bond with an ally within Bonds.NEAR.
static func worry(u: Unit, bonds: Bonds = null) -> float:
	if not u.has_tag(&"anxious"):
		return 1.0
	var tn := TemperamentTuning.current()
	var rungs := 0
	if bonds != null:
		for a: Unit in bonds.battle.units.values():
			if a != u and a.is_alive() and Faction.friends(a.faction, u.faction) and Command.tiles(a.cell, u.cell) <= Bonds.NEAR:
				rungs = maxi(rungs, bonds.mod(u, a))
	return 1.0 + maxf((tn.unease_x - 1.0) - tn.slack_per_rung * rungs, 0.0)


# u meets something that didn't work: the composure check. Fail: its unease grows (Battle.anxious). Returns whether it kept its composure.
func note(u: Unit) -> bool:
	if not u.is_alive():
		return true
	var t := AnxietyTuning.current()
	if not _seeded:
		_seeded = true
		rng.seed = hash([battle.rng.seed, &"anxiety"])
	var won := rng.randf() < Battle.odds(u, &"", null, dc(u), {role = &"defensive", kind = Check.Kind.SAVE, bonus = composure(u)})
	u.unease_checks += 1
	if not won and not battle.resolved.convert(u):  # Resolute: no unease, a stack of Resolve in its place
		u.unease = minf(u.unease + eased(u, t.gain, battle.bonds), t.cap)
		Unit.altered()
		battle.anxious.emit(u, u.unease)
		judge(u)
	return won


# u is unsettled by `amount` unease with no check made (an order it did not want: Marshal), up to the cap.
func unsettle(u: Unit, amount: float) -> void:
	if not u.is_alive() or amount <= 0.0 or battle.resolved.convert(u):
		return
	u.unease = minf(u.unease + eased(u, amount, battle.bonds), AnxietyTuning.current().cap)
	Unit.altered()
	battle.anxious.emit(u, u.unease)
	judge(u)


# u is hit (Unit.taking_hit): a blow of partner_hit of its max HP or more tests the composure of its mate, its keeper or its pet - unless either has Mutual Respect.
func on_hit(u: Unit, blow: Dictionary) -> void:
	var t := AnxietyTuning.current()
	var m := u.mate()
	if m == null or t.partner_hit <= 0.0 or blow.damage < t.partner_hit * u.max_hp or u.stat(&"respect") > 0.0 or m.stat(&"respect") > 0.0:
		return
	note(m)


func _on_used(caster: Unit, skill: Skill, at: Variant, dealt: int) -> void:
	var roll: Check.Roll = _rolls.get(caster)
	_rolls.erase(caster)
	if not at is Unit or not is_instance_valid(at) or not caster.is_alive():
		return
	var t := AnxietyTuning.current()
	if skill.hostile and skill.attacks() and _damaging(caster, skill) and roll:
		if (roll.hit and dealt <= 0) or (not roll.hit and -roll.margin() >= t.wide_margin):
			note(caster)
	elif t.heal_fails and not skill.hostile and skill.heals() and dealt >= 0 and at != caster and Faction.friends(at.faction, caster.faction) and at.hp < at.max_hp:
		note(caster)


static func _damaging(caster: Unit, skill: Skill) -> bool:
	var tier := skill.tier(caster.rank(skill))
	return tier != null and (tier.power > 0 or tier.dice != Vector2i.ZERO)


# The unease above which u panics: the higher of its wis and con mods (the user, F255: "more anxiety than their higher wis or con"; unease is on the
# mod scale, as it takes from the int mod), at least panic_floor.
static func panic_at(u: Unit) -> float:
	return maxf(float(maxi(u.mod(&"wisdom"), u.mod(&"constitution"))), AnxietyTuning.current().panic_floor)


# The unease a panicked u must rest down to: the lower of its wis and con mods, at least 0 and never above panic_at().
static func calm_at(u: Unit) -> float:
	return minf(maxf(float(mini(u.mod(&"wisdom"), u.mod(&"constitution"))), 0.0), panic_at(u))


# u's panic attack begins above panic_at() and lasts, resting (the `panicked` status: Unit.rest_blocks), until its unease is down to calm_at().
func judge(u: Unit) -> void:
	var status: Effect = load("res://Effects/panicked.tres")
	if not u.is_alive():
		return
	if status not in u.timed and u.unease > panic_at(u):
		u.afflict(status, 99)
	elif status in u.timed and u.unease <= calm_at(u):
		u.timed.erase(status)
		Unit.altered()


# Each of a side's turns begins: its units' unease eases, then what frets them (the `fret` stat: Unnerved ??) unsettles them anew.
func _on_turn(_was: Faction, now: Faction) -> void:
	var t := AnxietyTuning.current()
	for u in battle.members(now):
		if u.unease > 0.0:
			u.unease = maxf(u.unease - t.calm - (t.panic_calm if u.panicked() else 0.0), 0.0)
			Unit.altered()
		var fret := u.stat(&"fret")
		if fret > 0.0:
			unsettle(u, fret)
		judge(u)
