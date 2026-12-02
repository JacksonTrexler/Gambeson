# w29-names (F133, F136)
- Brainfog tile: already built as Terrain/brainfog.tres name "Brainfog" (no ??, user's name); skill Fogbank ?? kept distinct. Nothing to change.
- Temper id &"opportunist" -> &"opportunistic" (Bio.gd BEHAVIOURS/descriptions/GRANTS, AI.gd, meadows_dog.tscn, unit.py list, opportunist_test.gd). Skill Opportunist, Behaviours/opportunist.gd, TemperTuning opportunist_* fields and AI._opportunist kept (names only, not the id).
- Uniqueness: only skill.py check enforces shown-name uniqueness (among skills); tile.py/mechanic.py have no such check. No change.
- Tests: opportunist_test updated for the id. Suite 12395 checks, 0 failed (1167 tests).
