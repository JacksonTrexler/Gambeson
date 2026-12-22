# w81-undo-2: follow-ups of w80-undo-follow

## As built
- `Battle.commands`: every Command registers in `_init`; Snapshot walks it (generic reflection), so an undo restores `ordered`, `locked`, `party`, `linked`, `brought` with the board. No per-field list.
- `Snapshot.SKIP` gains `auto_units`, `auto_party` (player settings, not steps).
- HUD: `_on_undone` closes the end screen when the phase is no longer OVER (`_close_over()`: hides it, takes the spoils it paid (`_paid`) back out of `Game.stash`, saves, clears the spoils row, `_mark()` brings the End/Auto buttons back).
- Tests: `replay_test.test_undo_orders`, `hud_test.test_end_screen_undone`.
- Mutations (each fails, reverted): `commands.append` removed (orders not restored); `_close_over` call removed (screen stays); auto vars out of SKIP (toggles reverted).

## Calls
- [T1] Auto toggles are not journal entries: the units they act for do so through logged actions (`AI.act` casts/moves, `Command.lock`), so a replay reproduces the outcome; the toggle itself reads nothing in resolution. They are UI settings, so not snapshotted either (undoing a blow must not flip them).
- [T1] An undo takes back orders/locks given after the undone action too (the snapshot is the board before it), as it does every other state.
- [T1] Spoils are removed from the stash on close, else re-winning pays twice.

## Not done
- `_xp_won` (HUD end-screen XP summary) still counts the undone blow's XP if the battle is won again (display only; units' XP itself is restored).
