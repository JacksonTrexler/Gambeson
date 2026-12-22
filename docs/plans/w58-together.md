# w58-together (track G): plan, then resolve; the order leak

Card: the user (2026-12-12) "polish turn flow including simultaneous / coordinated turns"; "wolves are coordinated ... Pack Hunt"; "if it improves the code quality / game or play experience, it's approved". Reads: w56-perf-and-tools (F269 `together` = deferred falls only), w50-battle-flow, backlog "plan-then-resolve split of AI.act".

## Readings
- AI.act is not splittable by phase: it interleaves deciding and doing (strike, walk, strike again, heal, summon ...), re-reading the board after each. A literal plan() that mirrors act() without casting would be a second copy of 3000 lines. What a blow changes for the *next ally* is its choice of foe. So the seam is the aim, not the whole turn.
- Baseline before any edit: `busy_fight 15 n=2 rounds=10` DIGEST 2800718563 (OUTCOME ok). Unchanged after (off = the same bytes of behaviour).

## Calls (each a question for the user)
1. **The plan is an aim** (`AI.plan(b, units) -> {unit: foe}`), not a whole turn: per unit, what it would strike from where it stands (the best `[skill, foe]`, new `AI._pick()`, `_strike`'s scoring lifted out, side-effect free), else the foe it would walk at (`_best_target`). Held in `Battle.plans`; `AI.act` takes its unit's as meta `fixed_aim` for that turn only; `_strike`/`_pick(only)` and `_best_target` use it while it lives (`AI._fixed()`). Nothing else in act changed: walk, heal, support, summons still read the live board.
2. **Retarget when the aim has fallen or is no longer a foe it can make out: the ordinary choice** (best-scoring skill/foe in reach, or walk at `_best_target`), not "nearest foe in reach". Same code path as an unplanned unit, so no new rule; "lost" happens only when nothing is in reach, as always. (Card offered nearest-or-lost; scoring is what the AI already does for every other blow.)
3. **A blow that only wounds changes nobody's aim** (the card's rule). A kill does (the aim is dead). Test: v(1) wounds v(4) to a kill range; live v(2) turns on v(4), planned v(2) keeps v(3).
4. **Order = the order the HUD already acts in** (`Command.cognizant_first(AI.in_groups(units))`: kin back to back, Pack Hunt leaders first in their run, the Disturbed last). No separate initiative (initiative is per side). `plan()` plans in that order so the run's first sets the run's aim. `HUD._act_alone` is unchanged: `Command.idle()` already hands `battle.together_begin(out)` the batch, which plans.
5. **Kin share the aim of the run's first** if they can strike it from where they stand or have no strike of their own to weigh it against (else they keep their own). One rule for a pack (`pack` tag, `PackTuning.as_one`), a keeper and its pet(s), and a kind (same faction/role/race): `AI.kin()` is the definition, so no branch per group. Pack Hunt's blows then land on the leader's foe both by plan and by reaction (`_struck`). Note this makes any same-class allies focus fire with `allies_together` on (a kind is kin): intended ("coordinated"), the knob is the setting itself.
6. **Assault** (`AI.assault`) already is plan-then-resolve (targets fixed by the caller; each unit takes the nearest living one, re-filtering the dead as it goes) so it was left as it is: not routed through `plan()` (a second path would change its tested behaviour for no gain).
7. **Scope: the player's idle batch only** (`allies_together` is "allies resolve together"); enemy sides act via `HUD._act_alone(battle.members(now))` which does not open a window (HUD.gd is sibling territory). Any side can use the seam: `together_begin(batch)` then act each. Backlog (HUD half): open the window for AI sides too (one line at `_act_alone`), and one beat/frame while a together batch resolves; Help line (docs/help/play.md) and the Settings tooltip (settings.tscn) could add "each aims before any blow lands".
8. Off is untouched: `Battle.plans` empty, `fixed_aim` never set; `_pick` is `_strike`'s loop moved. Digest equal.

## Order leak (`reverse quick` failed autoend_test.test_one_beat, also pre-w57)
Cause: `PackTuning.current()` is a shared Resource (cached by `load`); `pack_hunt_test._pack(r, close := 0)` sets `close_in = 0` and its sequence tests never put it back, so a test run after them (reverse order) found packmates that no longer close in. Fix: `Tests/run.gd` snapshots the knob resources it lists (`_tuned`, PackTuning) and `_untune()` sets them back before every test. Mutation: reverting the call makes `reverse quick` fail that test again (it did, before). Other tuning resources are not listed: add one when a test leaks it.

## As built
- Scripts/AI.gd: `_pick` (from `_strike`), `plan`, `_fixed`; `act` takes/clears `fixed_aim`; `_best_target` honours it.
- Scripts/Battle.gd: `plans`, `together_begin(batch)` plans, `together_end` clears.
- Scripts/Command.gd: `idle()` passes its batch.
- Tests/together_test.gd: `test_plan_then_resolve` (held / off / fallen aim), `test_plan_kin` (kind, pet, pack; not kin = own pick), plus plans filled and cleared in `test_allies_together`. Mutations done: `_fixed` returns null -> test_plan_then_resolve fails; kin sharing off -> test_plan_kin fails.
- Tests/run.gd: `_untune`.
