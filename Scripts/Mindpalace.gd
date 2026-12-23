class_name Mindpalace
extends RefCounted

# Mindpalace (the user, F289; Skills/mindpalace.tres, docs/plans/w79-mindpalace.md): taking back the holder's last move or action. The skill, or
# the undo key (HUD, Backspace by default), undoes the unit's own last step (Battle.undo_last(): the battle as it began, the dice with it, so a
# retry rolls the same; refused once another unit acted). A holder's steps keep a snapshot (Battle.undo_for = keeps()); nobody else pays for one.
#   - Uses a battle: min(rank, wis mod, int mod), at least 0 (uses()).
#   - The turn clock: (rank x int mod)% of the time the undone step took comes back (share(); the HUD adds it, `rewound`).
#   - Every wis check the unit makes for the rest of the turn is a rung harder for each undo (Effects/strained.tres, put on after the restore).
# Held by Battle (`mind`) and kept out of every Snapshot (Snapshot.SKIP): taking a step back must not give the use back or the strain away.
# Any behaviour that answers rewinds() is such a skill (the verb of a time-travel item or spell later: same use, same costs).

signal rewound(u: Unit, entry: Dictionary, share: float)  # u took its last step back: the HUD refunds the clock

const STRAIN := preload("res://Effects/strained.tres")

var battle: Battle
var spent: Dictionary[Unit, int] = {}  # undos made this battle
var strain: Dictionary[Unit, Array] = {}  # u -> [turns_begun, undos]: this turn's


func _init(b: Battle) -> void:
	battle = b


# The skill u has that rewinds (a unit rarely has two), or null.
static func skill_of(u: Unit) -> Skill:
	for s: Skill in u.actives:
		for h in s.behaviours:
			if h.rewinds():
				return s
	return null


# Whether s rewinds (its behaviour says so: Battle.cast() routes it here).
static func rewinds_by(s: Skill) -> bool:
	return s.behaviours.any(func(h: Behaviour): return h.rewinds())


# Its undos a battle: min(rank, wis mod, int mod), at least 0.
static func uses(u: Unit) -> int:
	var s := skill_of(u)
	return maxi(mini(u.rank(s), mini(u.mod(&"wisdom"), u.mod(&"intelligence"))), 0) if s else 0


# The share of the time an undone step took that the clock gets back: rank x int mod, in percent.
static func share(u: Unit) -> float:
	var s := skill_of(u)
	return clampf(u.rank(s) * maxi(u.mod(&"intelligence"), 0) / 100.0, 0.0, 1.0) if s else 0.0


func left(u: Unit) -> int:
	return maxi(uses(u) - spent.get(u, 0), 0)


# Battle.undo_for: u's steps keep a snapshot while it has an undo to spend.
func keeps(u: Unit) -> bool:
	return left(u) > 0


# u takes its last step back, spending a use. `force`: a replay's (the use was spent when it was first played).
func rewind(u: Unit, force := false) -> bool:
	if not force and left(u) <= 0:
		return false
	var j := battle.journal
	if not battle.undo_last(u):
		return false
	j.entries.back().mind = true
	spent[u] = spent.get(u, 0) + 1
	var s: Array = strain.get(u, [])
	var n: int = s[1] + 1 if not s.is_empty() and s[0] == battle.turns_begun else 1
	strain[u] = [battle.turns_begun, n]
	u.afflict(STRAIN, 1, n)  # this turn's: its end ticks it off
	rewound.emit(u, j.undone_last, share(u))
	return true
