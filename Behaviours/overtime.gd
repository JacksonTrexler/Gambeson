extends Behaviour

# Overtime (the user, 2026-12-28: "specialist skill passive Overtime: Reduced penalties from exhaustion, unit takes small to small
# moderate amounts of damage instead. extent based on rank, also small HP max % penalty based on rank (1 * rank %)"). Its effects do
# the first and last: wear_ease (a share off exhaustion's wear on its holder's costs and returns, Unit's exhaustion.penalty: Exhaustion.rate(),
# potency()) and hp_cut (1% of base and level HP a rank: Unit.refit()). This is the strain: a use it paid for worn (Exhaustion.begun: its
# costs raised) costs its holder HP as the cast settles (wearing()), a share of its max HP from SMALL at rank I toward SMALL_MODERATE,
# by how far past fresh the wear went (in STEPs, at most WORST), at least 1 - never its last HP (it works itself ragged, not to death).

const SMALL := 0.02  # of max HP, at rank I, for a use paid one STEP worn (Exhaustion.STEP: the 2nd cast of a skill)
const SMALL_MODERATE := 0.05  # ...toward this at the top rank (the user's "small to small moderate")
const WORST := 2.0  # the most STEPs of wear one use's strain counts


# The share of max HP one use worn by `steps` STEPs strains its holder at rank r (of max_rank m).
static func strain(r: int, m: int, steps: float) -> float:
	var t := clampf(float(r - 1) / maxf(float(m - 1), 1.0), 0.0, 1.0)
	return lerpf(SMALL, SMALL_MODERATE, t) * clampf(steps, 0.0, WORST)


func wearing(b: Battle, holder: Unit, rank: int, w: Exhaustion.Wear) -> void:
	if w.skill == null or w.skill.passive or not holder.is_alive():
		return
	var paid: float = holder.exhaustion.begun.get(w.skill, 1.0)  # what the use's costs were raised by, as it was paid
	if paid <= 1.0 + 0.0001:
		return
	var r := mods_on(holder).irank(rank, &"rank_impact")
	var steps := (paid - 1.0) / Exhaustion.STEP
	var n := mini(maxi(roundi(strain(r, maxi(w.skill.max_rank, 5), steps) * holder.max_hp), 1), holder.hp - 1)
	if n <= 0:
		return
	holder.damage(n)
	if b:
		b.passive(holder, skill_of(holder), -n, &"hp")  # signed over it: "Overtime -3 hp"


# The Overtime skill its holder carries (for its sign).
func skill_of(holder: Unit) -> Skill:
	for x in holder.on_passives:
		if self in x.skill.behaviours:
			return x.skill
	return null


# Its terms: rank eases more of exhaustion's wear (impact) and cuts more max HP; a strain on its user.
func terms(t: SkillTerms) -> void:
	t.add(&"rank_impact", "exhaustion eased, strain taken")
	t.impact = &"tame"


func describe_as(c: Cast) -> String:
	var r := c.impact_rank()
	return "{k:exhaustion} wears it {r:%d%%} less, but a skill used while worn costs it {r:%d%%} of its max HP for each step of wear (never its last HP). Its max HP is {r:%d%%} lower." \
			% [roundi(10.0 * r), roundi(100.0 * strain(r, 5, 1.0)), r]


# Its part of its skill's gist (Gist.parts()).
func gist_parts(_c: Cast, p: Gist.Parts) -> void:
	p.add("working through exhaustion at a cost in health")
