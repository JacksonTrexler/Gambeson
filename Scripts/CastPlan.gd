class_name CastPlan
extends RefCounted

# A cast that has landed, resolved to data before anything of it happens (docs/plans/review-cast-composition.md, Stage A;
# docs/plans/w80-cast-a.md): an ordered list of steps, each a component (Afflict, Mend, Blow) or a legacy step (a StringName
# Battle._apply() runs: its behaviours' landing and dealt(), the settling), or an Act (a behaviour's or a caster's passive's part at
# a moment: Behaviour.moments(), passive_moments()).
# Battle.plan_landing() builds it with no side effects (no rng draw, no state written); Battle._apply() runs it in order.
# The forecast reads the same planners (Battle.blow_of(), mend_of()) the steps come from, so the two can't drift.
# A step whose numbers an earlier step of the same cast can change (an effect or a behaviour lands before the damage; a hit's
# listeners act before the next hit) is planned here as it would land now, and planned again as it applies.

var battle: Battle
var caster: Unit
var skill: Skill
var target: Unit
var foe := false
var r := 1  # its rank as it lands (Check.NEAR_RANK on a near miss)
var ri := 1  # its rank impact (Modifiers rank_impact)
var m: Modifiers
var tags: Array[StringName] = []  # the hit's tags (Battle.hit_tags())
var stags: Array[StringName] = []  # its own and its modifiers' tags (Unit.skill_tags())
var zeal := 0  # Impassioned Fighter (Battle.passion())
var req: Array = [0, 0, 0, 0, 0.0]  # its contingency's payoff (Battle.requirement())
var strength := 1.0
var acts: Behaviour.Cast  # its behaviours' Cast (null: none)
var rolled: Check.Roll  # the attack roll that landed it (null: none)
var rolled_with := [0, 0, 0]  # that roll's bonus, defense and edge
var overage := 0  # what the roll beat Defense by (Irradiate)
var natural := false  # a natural crit (Jugular)
var before := 0  # the target's HP as it began to land
var saved_against := 0  # a save it failed (Haluca)
var held: Variant = null  # its caster's passives as it was planned (Unit.hooks(): [behaviour, rank]), read at the first moment
var bag := {}  # reads taken before it lands, for a legacy step (&"eyes", &"sights")
var steps: Array = []  # in order: Afflict, Mend, Blow, Act, or a StringName (a legacy step)

# What applying it left (read by later steps and by the caller).
var put: Array[Unit.Applied] = []
var gross := 0  # damage the blows dealt before mitigation


# A behaviour's part at a moment of the landing (Behaviour.moments(), act()): a one-skill rule as a component.
class Act:
	var by: Behaviour
	var moment := &""
	var rank := 0  # a caster's passive's (Behaviour.passive_act()) at its slot's rank; 0: the skill's own behaviour (act())


# An effect put on the target: everything Battle._apply() sets on its Applied, worked out up front.
class Afflict:
	var effect: Effect
	var turns := 0  # what it lasts (Applied.total)
	var extra := 0  # + 1 on the side whose turn it is (this one isn't among those counted)
	var rank := 1
	var scale := 1.0


# A heal of the target's HP, wounds and reserves (Battle.mend()).
class Mend:
	var hp := 0
	var power := 0  # the highest rank of wound it clears
	var per_wound := 0
	var rounded := 0  # luck's rounding of it, for the number's face
	var tags: Array[StringName] = []
	var restores := 0.0


# Damage, hit by hit: each hit's dice are rolled as it applies (behaviours' bonus dice first, then the tier's, the best of `kept`).
class Blow:
	var power := 0  # the tier's flat power
	var dice := Vector2i.ZERO  # the tier's dice (count, faces)
	var kept := 1  # rolls of them, the highest kept (Backstab)
	var extra: Array[Vector2i] = []  # its behaviours' bonus dice (Bludgeon: 1d4), rolled before the tier's
	var bonus := 0  # flat: stat, weapon, zeal, contingency, impact, behaviours' bonus()
	var mult := 1.0  # 1 + damage effects + betrayal + discipline
	var hits := 1
	var route := &"hit"  # &"hit" (mitigated), &"direct", &"siphon" (resources only), &"energy" (a drain)
	var adds := 0  # flat each landing hit adds after the roll (attackers' Behaviour.adds(): Intricacy); read with spare by landed()
	var spare: Array = []  # [Behaviour, rank] of the target's passives that cut a hit it takes (Behaviour.spared(): Long Night)
	var world: Battle  # the battle those read (null: none)
	var target: Unit  # whose passives spare
	var carry := 0.0  # a drain's carry (Skill.carry x (rank impact - 1)): the share past its Energy that goes on to HP

	# What one hit deals before the roll's crit or glance, its dice summing to `rolled`: at least 1. The one formula.
	func dealt(rolled: int) -> int:
		return maxi(roundi((power + rolled + bonus) * mult), 1)

	func _extra(lo: bool) -> int:
		var n := 0
		for d in extra:
			n += d.x if lo else d.x * d.y
		return n

	# What a hit of n (dealt()) lands for once the attacker's passives add and the target's spare: the same hooks resolution runs.
	func landed(n: int) -> int:
		n += adds
		for h: Array in spare:
			n = h[0].spared(world, target, h[1], n)
		return n

	func lo() -> int:
		return landed(dealt(dice.x + _extra(true))) * hits

	func hi() -> int:
		return landed(dealt(dice.x * dice.y + _extra(false))) * hits

	# The average over its hits: the middle of lo() and hi(), and what keeping the best of `kept` rolls adds (Battle.best_average()).
	func avg() -> float:
		var out := (lo() + hi()) / 2.0
		if kept > 1:
			out += (Battle.best_average(dice, kept) - Battle.best_average(dice, 1)) * mult * hits
		return out


# The first Blow among its steps (null: it deals no damage).
func blow() -> Blow:
	for s in steps:
		if s is Blow:
			return s
	return null


# The first Mend among its steps (null: it heals none).
func mend() -> Mend:
	for s in steps:
		if s is Mend:
			return s
	return null


# Its Afflict steps, in order.
func afflicts() -> Array[Afflict]:
	var out: Array[Afflict] = []
	for s in steps:
		if s is Afflict:
			out.append(s)
	return out


# Its legacy steps' names, in order: what Stage B lifts into components.
func legacy() -> Array[StringName]:
	var out: Array[StringName] = []
	for s in steps:
		if s is StringName:
			out.append(s)
	return out
