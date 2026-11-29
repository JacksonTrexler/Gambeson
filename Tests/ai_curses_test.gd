extends Test

# The AI casting Grievance and Paranoia (docs/plans/w26-ai-curses.md): neither does damage, so a behaviour says what it is worth
# (Behaviour.foresee() `worth`, summed by Battle.foresee(), added to AI.score()'s value). Grievance's is the bond rungs it would take off
# the foes it lands on, as likely as their saves fail; Paranoia's, an ambush each of the caster's side's loses to a foe made Wary.

var grievance: Skill = load("res://Skills/grievance.tres")
var paranoia: Skill = load("res://Skills/paranoia.tres")


# v(1) knows only `s` (rank 2), by v(3) and v(4) (nemes, wis `wis`); v(2) is its ally, a hider if `hid`.
func setup_curse(s: Skill, wis: int, hid := false) -> void:
	v(1).learned.clear()
	v(1).learned.append(slot(s, 2)); v(1).sync_bar()
	stage(lancin, {v(1): Vector2i(2, 3), v(2): Vector2i(1, 3), v(3): Vector2i(3, 3), v(4): Vector2i(3, 4)})
	v(1).allowed = {s: 2}  # (its only active: not a Strike to take its turn)
	v(1).refresh()
	v(1).charisma = 10
	v(1).energy = 10
	for u in [v(2), v(3), v(4)]:
		u.timed.clear()
	for u in [v(3), v(4)]:
		u.faction = nemes
		u.wisdom = wis
		soak(u)
	v(2).behaviour = &"sentry"  # out of step: no group aim adds to every blow v(1) weighs (AI._grouped())
	if hid:
		v(2).afflict(effect("concealment", 4), 9)


func test_worth() -> void:
	# Grievance: worth in the rungs it would take, by the chance a save fails; none where the bond is at the floor.
	setup_curse(grievance, -30)
	var w: float = b.foresee(v(1), grievance, v(3)).worth
	ok(w > 0.0, "Grievance II on two foes that can't save: worth the rungs it takes (%s)" % w)
	setup_curse(grievance, 60)
	ok(b.foresee(v(1), grievance, v(3)).worth < w * 0.1, "foes that always save: next to nothing (%s)" % b.foresee(v(1), grievance, v(3)).worth)
	setup_curse(grievance, -30)
	b.bonds.set_bond(v(3), v(4), -Bonds.MAX)
	ok(b.foresee(v(1), grievance, v(3)).worth == 0.0, "a pair already at the floor: nothing to sour")
	setup_curse(grievance, -30)
	var log := AI.act(b, v(1))
	ok(b.bonds.of(v(3), v(4)) < 0.0, "the AI casts it on foes with bonds to lose (%s)" % ", ".join(log))
	setup_curse(grievance, 60)
	AI.act(b, v(1))
	ok(b.bonds.of(v(3), v(4)) == 0.0, "and not on foes that shrug it off")
	# Paranoia: a Wary foe can't be ambushed, so it costs a hider's side what it would have taken.
	setup_curse(paranoia, 10)
	log = AI.act(b, v(1))
	ok(v(3).wary() and v(4).wary(), "Paranoia is cast where no ally ambushes (%s)" % ", ".join(log))
	setup_curse(paranoia, 10, true)
	ok(b.ambushes(v(2), v(3)) and b.foresee(v(1), paranoia, v(3)).worth < 0.0, "a hidden ally would ambush a foe: Paranoia's worth falls below nothing")
	log = AI.act(b, v(1))
	ok(not v(3).wary() and not v(4).wary(), "so the AI keeps it (%s)" % ", ".join(log))
