extends Behaviour

# Long Night ?? (Luun's, the patron of stall comps): the longer the fight runs, the less each hit hurts its holder.
# Every `rounds_per_step` rounds of the battle (Battle.round_now()) take `per_step` off each hit it takes, up to rank
# steps, never below `least`. The moon waxing as the night goes on is its flavour; the round count is the rule.
# Read through the generic `hurt` hook.

@export var rounds_per_step := 2  # battle rounds per step (Long Night: one step every 2 rounds)
@export var per_step := 1  # damage taken off each hit per step
@export var least := 1  # a hit that hurt still deals at least this much


# Steps it has grown by in battle b, at most rank (rank_impact).
func steps(b: Battle, holder: Unit, rank: int) -> int:
	return mini(b.round_now() / maxi(rounds_per_step, 1), holder_rank(holder, rank))


func hurt(b: Battle, holder: Unit, rank: int, d: int) -> int:
	return roundi(softens(b, holder, rank, d))


# (as hurt(), unrounded: the AI's reckoning of the blows it takes)
func softens(b: Battle, holder: Unit, rank: int, d: float) -> float:
	if d <= 0.0:
		return d
	return maxf(d - per_step * steps(b, holder, rank), minf(d, float(least)))


func terms(t: SkillTerms) -> void:
	t.add(&"rank_impact", "steps")
	t.impact = &"tame"


func describe_as(c: Cast) -> String:
	return "Each hit it takes deals %d less for every %d rounds the battle has run, up to {r:%d} less." \
			% [per_step, rounds_per_step, per_step * c.impact_rank()]


func gist_parts(_c: Cast, p: Gist.Parts) -> void:
	p.add("toughening as the battle drags on")
