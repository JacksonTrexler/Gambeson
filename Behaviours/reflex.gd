extends Behaviour

# Reflex: a martial reaction to casters. When a foe it notices (Perception.noticed(): a `subtle` cast it fails to make out is no
# one's to answer) begins a cast of a magical skill (the reaction trigger &"cast", Battle._cast_moment(), before the cast lands),
# its holder answers at once with its leftmost active on the hotbar, used on the caster (Battle.react_cast()), paid from its
# reserve dex AP alone (the unspent &"move" pool). If that skill is not for foes, doesn't reach the caster or costs more than the
# reserve, nothing happens. Jam as that skill breaks the caster's concentration (Battle.interrupt()) and the cast fizzles. Rank:
# it answers that many casts a foe's turn. A cast made in answer is no cast to answer (no chain, Battle._cast_moment()).

const CASTING := &"magical"  # the tag that makes a cast a caster's (Situation.casting() reads the same word)
const PER_RANK := 1  # answers a turn (a turn of any side: Battle.turns_begun) a rank
const CAST_FOIL := 0.7  # the AI's guess: the share of a cast an answer that breaks its caster's concentration is likely to cost it (its hit is no sure thing)


func react(r: Reaction, holder: Unit, rank: int) -> bool:
	var s := answer(r, holder, rank)
	return s != null and r.battle.react_cast(holder, s, r.by)


# The skill it would use on r's caster, or null: a magical cast it notices (a foe's: its leftmost skill must be for foes, and nothing here raises a hand against an ally) and can see, within its answers for the turn, and the leftmost
# active of its hotbar is for foes. (Reach and the reserve to pay are react_cast()'s to say.) Pure.
func answer(r: Reaction, holder: Unit, rank: int) -> Skill:
	if r.trigger != &"cast" or r.cast == null or r.by == null or r.by == holder or not r.by.is_alive():
		return null
	if CASTING not in r.by.skill_tags(r.cast.skill):
		return null
	if not Perception.noticed(holder, r.by, r.cast.skill) or not r.battle.read(holder, r.by).located():
		return null
	if r.battle.reacted_this_turn(holder, r.skill) >= PER_RANK * holder_rank(holder, rank):
		return null
	var s := leftmost(holder)
	return s if s != null and s.hostile and s.for_foes() and not s.on_tile() else null


# How much of a magical cast the AI plans (r: its cast moment) this holder's answer would likely take (AI._foiled()): CAST_FOIL x the best chance a behaviour
# of its leftmost skill breaks the caster's concentration (Behaviour.breaks(): Jam, Stun), when it would answer (answer()), the caster is within that skill's
# reach and its reserve pays the AP. Pure.
func foils(r: Reaction, holder: Unit, rank: int) -> float:
	var s := answer(r, holder, rank)
	if s == null or not r.battle.in_reach(holder, s, r.by) or reserve(holder) < holder.ap_cost(s, holder.funding(s)):
		return 0.0
	var c := r.battle.cast_of(holder, s, r.by, holder.rank(s), true)
	var most := 0.0
	for bh in s.behaviours:
		most = maxf(most, bh.breaks(c))
	return most * CAST_FOIL


# The unspent dex AP u holds (its reserve: the pool react_cast() pays from).
static func reserve(u: Unit) -> float:
	var n := 0.0
	for p in u.ap:
		if p.only == &"move":
			n += p.amount
	return n


# The first active on its hotbar, left to right (what the hotbar's number keys call 1), or null.
static func leftmost(holder: Unit) -> Skill:
	var live := holder.actives
	for s in holder.hotbar:
		if s != null and s in live:
			return s
	return null


# Its terms: rank adds to the answers it gets a turn (impact).
func terms(t: SkillTerms) -> void:
	t.add(&"rank_impact", "answers a turn")
	t.impact = &"impactful"


func describe_as(c: Cast) -> String:
	var n := PER_RANK * c.impact_rank()
	return "{k:reaction|Reaction}: when a foe it notices begins a cast, it uses its leftmost skill on the caster at once, before the cast lands, paid from its unspent dex AP alone. It does nothing if that skill can't reach or hit a foe, or costs more than it has left. Up to {r:%d} a turn." % n


# Its part of its skill's gist (Gist.parts()).
func gist_parts(_c: Cast, p: Gist.Parts) -> void:
	p.when = "a foe it notices begins a cast"
	p.add("answering with its first skill")
