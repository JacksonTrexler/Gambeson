# w42-auto-battle (F189, last paragraph)
Goal: auto battle toggle, units defer to AI; per unit + party; hold "." (rebindable, hold knob); headless sim of an auto party clearing a low-difficulty fight.

## As built
- `Command.auto_units` / `auto_party` / `autoed(u)`; `idle()` includes an autoed unit unless held (locked), orders or none.
- HUD: `toggle_auto(u)` (an ally: `AI.act` now, then locked for the turn; acts each later turn via `idle()`), `toggle_auto_party()`, `auto_key()`/`_tick_auto()` (hold), buttons `AutoButton` (Orders row) and `AutoParty` (above the dock). `autopilot()` is also true when the leader is autoed (leader's own Auto = the party): the side plays itself through the existing `_act_alone` path.
- `auto_battle` input action (period), listed in KeyBinds (rebindable); `HudTuning.auto_hold`.
- Sim: `Tests/sims/auto_dungeon.gd` (library, run by `Tests/auto_battle_test.gd.test_party_clears_low_dungeon`; `AUTO_N=30` env for more seeds).
- Tests: `Tests/auto_battle_test.gd` (2 tests). Mutation: removing `AI.act` in `toggle_auto` fails "it acted as the AI would".

## Calls (questions for the user)
1. Hold time 0.6 s ("medium hold"), `HudTuning.auto_hold`. Guess.
2. Hold key toggles the PARTY; the per-unit toggle is the Auto button (selected unit). Leader's Auto = party.
3. Auto state is per battle (Command), not saved across battles. Guess.
4. Auto ally acts at once and as each turn ends; held (Hold) allies stay held.
5. Button texts "Auto" / "Auto battle: on|off (hold .)" are plain words, no ??.
6. Sim party: Fighter/Cleric/Ranger/Mage lvl 1, 4 skills each, vs dog_pack at difficulty 1.0 (4 dogs), one wave, 9 tiles apart, 25 rounds cap. Win = all dogs down and someone standing. Result 25 of 30 seeds (83%); a lost seed is the whole party dead.
7. Harness limits found: a SECOND wave on the same field stalls (foes inert, nobody attacks), and the Meadows siren/undine formation stalls too (one siren never engaged). Not chased; sim is one wave. Standalone `-s` sims (ai_sim, meta_sim, hunt_10v10) already hit a script load cycle on main (Effect/Partners/AI, illusion.gd); this sim runs inside the suite runner to avoid it.
