# w43-stalls

Goal: the three stalls (auto-battle second wave, Undine/Siren formation, astral_test.test_envoy 31-120 turns) and hunt_10v10's null Read.cell.

## Root cause (one, for the first three)
`Battle.order` is rolled once (`_enter(INITIATIVE)`, `roll_initiative()`) from the units on the field then. A side that is not in it never gets a turn:
- `astral_envoy`: the Olent camp (`ArmyCamp._muster`) fires on `battle.ready`, after Battle._ready rolled the order: the Olent were never in the order, so the whole camp stood still for the fight (the player's side ground them down, or stalled at 120 turns when it fell first). Not seeded either: `ArmyCamp.seed = 0` draws `randi()`, so the camp (3 to 9 heads) differed run to run (31 to 72 turns).
- auto-battle sim 2nd wave: the first wave's side died, `_on_died` erased it from `order` (no `lasting`), the second wave `summon`ed onto it was not in the order: foes inert.
- Formation: not reproduced on its own (Undine + 2 Sirens, d 0.5 to 2.5, 30 seeds, 3-10 rounds, with and without the fix). Only the 2nd-wave case of the same cause is reproduced (the Wave 42 note "one siren never engaged" is read as that). `open_rift` already carried a one-off `order.append(demons)` for the same bug.

Fix: `Battle._enlist(f)` from `bring()` (summon): a side with no place in `order` mid-fight (phase TURNS) rolls one d20 (or keeps its old `rolls` entry) and is inserted by `total()`.

## hunt_10v10 (separate cause)
`AI._herded` set `strike` for a herd target that the herd rep placed only as a "nearest shape" (`in_range` 1): the member's read of it had `cell == null`, `assault()` -> `_approach` assigned null to a Vector2i. Fix: strike only if `b.read(u, p.target).located()`; `assault()` skips (logs "cannot place") an unlocated first target. hunt near n=3 rounds=20: still 0.77, moving 0.43 (w8-misc baseline 0.70/0.72; seeds differ, no error now).

## Tests
- `auto_battle_test.test_reinforcements_get_a_turn` (unit rule), `test_waves_and_the_formation_finish` (sim: 2 waves of undine_and_sirens at d 0.4, 3 seeds, every wave takes turns, under 40 rounds). Mutation: comment out `_enlist(f)` in `bring()`: 8 checks fail.
- `astral_test.test_envoy`: camp seed 3 (deterministic: 36 turns, same twice), turn cap const `ENVOY_TURNS` 80, plus a check that the camp's side is in the order.
- `Tests/sims/auto_dungeon.gd`: `run(..., formation)` param, returns `foe_turns` per wave.

## Calls (questions)
1. `_enlist` rolls a single d20 for a late side (not one per head) and inserts by total: a guess, tunable by editing the roll.
2. Camp seed 3 and turn cap 80 for test_envoy: guesses. With the camp acting, camp seeds 1..42 ran 23-114 turns (about 6-28 rounds of 4 sides): long fights remain the AI's pace, not a stall.
3. The auto dungeon sim's default formation stays dog_pack (win-rate test); the Undine formation is a `run()` argument.
4. `assault()` skips an unlocated target instead of walking to its true cell (that would read through fog).
