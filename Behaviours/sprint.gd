extends Behaviour

# Sprint: its user gains rank dex AP this turn (no AP cost: Energy, and it wears the user out like Ramut's Ire does - the `exhausting`
# tag, Exhaustion.EXHAUSTING) and owes the same AP (ApTuning.sprint_debt) as its next turn opens: Sprint Debt, a winded stat, so the
# AP penalty path takes it (Unit.dock_ap()): a unit with Con AP pays it from that.

const DEBT: Effect = preload("res://Effects/sprint_debt.tres")


# The dex AP a cast gives: rank.
static func gain(c: Cast) -> int:
	return c.impact_rank()


# The AP it owes next turn for n gained.
static func owed(n: float) -> int:
	return roundi(n * ApTuning.current().sprint_debt)


func whole(_c: Cast) -> bool:
	return true


func apply(c: Cast) -> void:
	var u := c.caster
	var n := gain(c)
	u.ap.append(AP.new(float(n), &"move"))
	Unit.changed()
	var debt := owed(n)
	if debt > 0:
		c.target = u
		c.put(DEBT, 1).rank = debt


# The tiles of movement it would give (the AI's stretch, AI._stretch()).
func strides(c: Cast) -> int:
	return floori(c.caster.tiles_for([AP.new(float(gain(c)), &"move")]))


func terms(t: SkillTerms) -> void:
	t.add(&"rank_impact", "dex AP")
	t.impact = &"tame"
	t.penalty = &"major"



func describe_as(c: Cast) -> String:
	var n := gain(c)
	return "On itself: {r:%d} dex AP this turn, for no AP. It is {k:exhausting}, and {r:%d} AP comes off its next turn (Con AP takes it first)" % [n, owed(n)]


# Its part of its skill's gist (Gist.parts()).
func gist_parts(_c: Cast, p: Gist.Parts) -> void:
	p.verb = "Hastens"
	p.add("gaining dex AP at a cost of exhaustion")
