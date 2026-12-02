# w28-dex-dodge (card 9, F124)

Goal: the dex part of armor only counts if the unit can Evade; Limbo, Blade Dance use the Evasion fields.

## Built
- `Behaviour.armor_dex()` (Behaviours/armor.gd computes the dex term; armor() reuses it), `Unit.armor_dex()` (positive dex part of armor, plates too; unarmored: dex mod).
- `Battle._dex_dodge()` in `roll_attack()`: a foe's miss short by <= armor_dex: `evasion_for(target, [its cell], DEX_REACH)` + `evade_moving()` (EVADE_DIFFICULTY at the attacker's skill rank). Share 1 (caught) or no Evade possible: dex part restricted (`dex_lost` of it stops counting): near miss -> `Roll.judge(HIT)`. Otherwise the miss stands (unit moved, or stayed for Limbo).
- Limbo (Skirmisher tree, so Rogue and Ranger too): reach rank range, `stay`, `slack` rank-1. Blade Dance (new `Dancer` flex tree, specialist, offered to Bard via role.py flex): `efficiency` +1. Names are the user's: no ??.
- Tests: `Tests/dex_dodge_test.gd` (4 tests; mutation: no judge(HIT) fails 2, no efficiency fails 1). `general_test.test_flex_cadence` rows add Dancer; `heavy_strike_test.test_forecast_pool` switches `Battle.dex_dodges` off for its sampling (forecast unaware).

## Calls
- DEX_REACH 1 tile for every unit; DC = standard at attacker's rank (guess); dex_lost 1.0 (all); lost part rounded down.
- Only foes' attack rolls (roll_attack); area saves unchanged (card 7). Caught while moving = hit even at dex_lost < 1.
- Limbo reach = rank range (own, not needing Evasive Technique); Limbo not on Rogue's own list separately: Rogue gets the Skirmisher tab.
- Dancer tree: category specialist, one skill, Bard flex only.
- `Battle.dex_dodges` static switch for sims/tests.

## Undone
- Forecast (hit_chance/attack_odds, HUD odds) ignores the restriction.
- AI doesn't know a dodge moves units; no HUD marker.
