extends Behaviour

# Chaser: rolling a critical hit (the reaction trigger &"crit", from Battle.roll_attack()), its holder gets an
# interrupt of one action (Battle.grant_interrupt(), as Final Act's) in which it may use only one of its
# rightmost rank actives on its hotbar (the leftmost are harder to reach with many slotted), each at no more
# than Chaser's rank (Unit.allowed). The player picks it in the HUD, the AI as any interrupt (AI.interrupt()).
# Once per skill use (Battle.use_of(): a Strike's many crits chase once), and rank times a use chain: the chase
# is a use of its own (Heavy Strike pools it apart) that joins the critting use's chain (Volley.chain), so a crit
# in a chase may chase again until the chain has chased rank times. Tagged friction: chasing loops the chain
# (Battle.loops()), so its attack rolls past the first rank are at disadvantage, worse each roll.

const CHASED := &"chased"  # in the use's bag: it has chased already
const CHASES := &"chases"  # in the use chain: chases so far


func react(r: Reaction, holder: Unit, rank: int) -> bool:
	if r.trigger != &"crit" or r.by != holder:
		return false
	var v := r.battle.use_of(holder)
	if v == null or v.bag.has(CHASED):
		return false
	var n := holder_rank(holder, rank)
	var chased: int = v.chain.get(CHASES, 0)
	if chased >= n:
		return false
	var only := {}
	for s in reach(holder, n):
		only[s] = n
	if only.is_empty():
		return false
	v.bag[CHASED] = true
	v.chain[CHASES] = chased + 1
	r.battle.loops(holder, r.skill, n)
	r.battle.grant_interrupt(holder, 1, only, v.chain)
	return true


# For the AI: a crit chases, once a use and as often as its rank a chain, if anything is in reach to chase with; each chase is a use
# like the one that crit, in a chain that loops (its first n rolls free: Battle.loops()).
func forecasting(_b: Battle, holder: Unit, rank: int, f: Forecast) -> void:
	var n := holder_rank(holder, rank)
	if reach(holder, n).is_empty():
		return
	f.loops = maxi(f.loops, n)
	f.grace = n


# The actives a chase may use: the holder's usable actives on its hotbar, the rightmost n of them.
static func reach(holder: Unit, n: int) -> Array[Skill]:
	var row: Array[Skill] = []
	var have := holder.actives
	for s in holder.hotbar:
		if s and s in have:
			row.append(s)
	return row.slice(maxi(row.size() - n, 0))


# Its terms: rank reaches further left along the hotbar and lifts the cap on the chase's rank (impact).
func terms(t: SkillTerms) -> void:
	t.add(&"rank_impact", "actives in reach, their highest rank, and chases a chain")
	t.impact = &"impactful"



func describe_as(c: Cast) -> String:
	var n := c.impact_rank()
	return "{k:reaction|Reaction}: rolling a {k:critical} hit, it may use one of the rightmost {r:%d} active skill%s on its Skills bar out of turn, at no more than rank {r:%d}; once a skill use, {r:%d} time%s a chain of them ({k:friction})." % [n, Prep.s(n), n, n, Prep.s(n)]


# Its part of its skill's gist (Gist.parts()).
func gist_parts(_c: Cast, p: Gist.Parts) -> void:
	p.when = "it lands a critical"
	p.add("striking again")
