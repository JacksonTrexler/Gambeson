extends Test

# Mindpalace (Skills/mindpalace.tres). STUB(skill.py): what it does, and what these tests pin down.

var mindpalace: Skill = load("res://Skills/mindpalace.tres")


func test_mindpalace() -> void:
	v(1).learned.append(slot(mindpalace, 2))
	stage(lancin, {v(1): Vector2i(4, 3), v(3): Vector2i(5, 3)})
	ok(mindpalace.describe(2) != "", "STUB(skill.py): it says what it does: %s" % mindpalace.describe(2))
