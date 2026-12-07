# w33-armies (Wave 33 card 3)
Goal: reusable army = general + 3-5 squads (commander each), squad size scaled by unit strength, data templates + spawner, one random-encounter path (Meadows), Ranger partner control. User's text: docs/agents/answers-2026-12-07b.md.
## Plan
- `Scripts/Army.gd` (Resource, template), `Scripts/ArmyFocus.gd` (Resource, a focus = rule), `Scripts/ArmyTuning.gd` + `Tuning/army.tres` (numbers, role->kind/comp maps), `Armies/*.tres` + `Armies/focus_*.tres`.
- Squad: `keepers` (partner index), `army` id. Meadows: `armies` + `muster_army()`.
- `Scripts/Partners.gd` + `Tuning/partner.tres`: per side turn a partner rolls obedience (bond rungs, keeper wis mod, strength over keeper); fail -> Disturbed 1 turn (acts on its own).
- Units (unit.py): witch, witch_general, young_dragon, ranger_general, void_tamer, reach_paladin.
- Tests: army_test.gd (strength-scaled squad size, partner control).
## Calls
(filled as built)
## As built
