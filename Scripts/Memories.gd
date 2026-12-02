class_name Memories
extends RefCounted

# Long-term memory (F127): what a unit has learned of tricks, and who played them. One list, Unit.memories, of
# {sign: what a trick looked like (signature()), who: [the names that played it], settled: false}. A lesson is learned as
# a check against a trick is won (Battle.doubt(), suspect()) and is only pending: it settles when the unit
# rests (settle(), as its side's turn ends having rested), so a hurried fight teaches nothing lasting.
# A settled lesson makes the same unit, or the same kind of trick, easier to see through: familiar().
# slots() is the one cap on the list (-1: none) for whatever limits memory to bound.

const SLOTS := -1  # how many memories a unit keeps; -1: unlimited. The oldest go first when a new one needs room.
const EASIER := 1  # rungs easier a check against a known trick is (Battle.doubt(), Difficulty.shifted())
const RUNG_AT := &"difficult"  # the rung the easing is measured on: the check's DC at the trick's rank
const DEFEATED := 1.0  # ranks of a known trick's trickery that a viewer sees through outright (Perception.trickery())


static func slots(_u: Unit) -> int:
	return SLOTS


# What a unit's trick looks like, in lowercase words: the vibe and identity it advertises, and the kinds of cover it holds
# (a rock that hides, foliage). The same words in another unit's trick are "the same strategy".
static func signature(t: Unit) -> String:
	var words: Array[String] = []
	for w in t.shows_vibe:
		words.append(w.to_lower())
	for w in t.shows_tags:
		words.append(String(w).to_lower())
	if t.stat(&"concealment", [&"dark", &"light", &"sound", &"sight"]) > 0:
		words.append("hides")
	words.sort()
	return ",".join(words)


# Whether t's trick was seen through before (a settled lesson names it, or its sign) by u.
static func familiar(u: Unit, t: Unit) -> bool:
	if u.memories.is_empty():
		return false
	var sign := signature(t)
	for m in u.memories:
		if m.settled and ((sign != "" and m.sign == sign) or String(t.name) in m.who):
			return true
	return false


# u learned of t's trick: a pending lesson (one per sign, with the names that played it), the oldest dropped past slots().
static func learn(u: Unit, t: Unit) -> void:
	var sign := signature(t)
	if sign == "":
		return
	for m in u.memories:
		if m.sign == sign:
			if String(t.name) not in m.who:
				m.who.append(String(t.name))
			return
	u.memories.append({sign = sign, who = [String(t.name)], settled = false})
	var cap := slots(u)
	while cap >= 0 and u.memories.size() > cap:
		u.memories.pop_front()


# u has rested: what it learned since stays.
static func settle(u: Unit) -> void:
	for m in u.memories:
		m.settled = true


# What a known trick costs the one who knows it, in check points: the DC gap of EASIER rungs at `rank` (Difficulty.shifted()), taken off the trick's
# side of a contest. 0 when u has no lesson on t's trick.
static func ease(u: Unit, t: Unit, rank: int) -> int:
	if not familiar(u, t):
		return 0
	return Difficulty.dc(RUNG_AT, rank) - Difficulty.shifted(RUNG_AT, rank, EASIER)
