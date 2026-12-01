# w28-evade-core (card 7, F124)

Goal: Evade = moving out of an area for a dex check; Evasive Technique (user's name) under Rogue, Ranger, Skirmisher prowess.

## Built
- `Scripts/Evasion.gd`: one try (reach, ease, per_tile, stay, slack, efficiency; plan: cell, tiles, cost); `rungs()`.
- `Behaviour.evading(b, holder, rank, ev)` hook; `Behaviours/evasive_technique.gd` (reach = rank_range, ease = rank_impact).
- `Battle.evasion_for(u, danger, reach=0)`, `plan_evasion(ev)`, `evade_moving(ev, tag, rank, flat)` (-1 = can't), `area_difficulty()`, signal `evasion_moved`. `area_blow(.., danger)` tries Evade first on a foe; cones and Battle._detonate pass their footprint and now scale damage by the share.
- `Difficulty.shifted(tag, rank, rungs)`; `Unit.move_owed`, `owe_overage()`, refresh() starts `moved = move_owed`.
- Glossary tag `evade` (child of evadable), `Trees/skirmisher.tres` (Skirmisher, user's name), tabs on Ranger (Prowess choice) and Rogue.
- Card 9 reuse: `evasion_for(u, cells, base_reach)` then `evade_moving(...)`; Limbo sets `stay`/`slack`, Blade Dance `efficiency`.

## Calls (guesses)
- Reach = rank tiles; ease = rank rungs (user); per tile 1 rung (user).
- Area with no difficulty of its own: EVADE_DIFFICULTY standard. Bane: impossible.
- Move AP must cover the whole walk (movement allowance may be exceeded; overage owed). Failing miserably: AP paid, unit stays and takes it all; pass/half: it ends on the new tile.
- Owed movement beyond one turn's carries on turn by turn; left may be negative.
- Only foes' hostile areas; allies' areas and non-area skills unchanged. No traps as destinations.
- Skirmisher tree offered to Ranger (Prowess choice) and Rogue (plain tab), no god offers it yet.
- Efficiency: cost / (1 + efficiency).

## Tests
`Tests/evasive_technique_test.gd` (3 tests; mutation-checked: owe_overage no-op and area_blow skipping Evade both fail).
