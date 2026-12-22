# w80-undo-follow: follow-ups of w79-replay and w79-mindpalace

## As built
- Pad: `undo` joins the order layer (`Pad.LAYER`): LT/RT + Select ("LT+Select"), `HUD._layer` -> `undo_key()`. Select alone is still the log.
- Journal: Command's state changers (`join`, `leave`, `order`, `lock`, `basic`, `new_turn`) are `cmd` entries `[leader, method, args...]` (bodies `_x`; NEUTRAL: no snapshot, no seal). `Journal.replay` runs them on `journal.commander(leader)` (a Command made in the replay: no HUD). `Journal.digest` now reads each unit's directive (strategy, by, cell), overdriven and follows. `Journal.play(data, parent, dress)`: optional hook run before the entries (a test's unit edits, which a file does not hold).
- Bug fixed: `Strategy.want` compared a mission's target to a Unit even when it was a cell (the basic Attack's) -> script error in the ordered ally's AI turn. Now only a Unit target matches.
- Tests (`Tests/replay_test.gd`): test_undo_summon, test_undo_battle_end, test_replay_mindpalace, test_replay_orders; `Tests/pad_test.gd` layer line gains Undo.
- Mutation spot-checks (each fails, reverted): summon nodes not freed; `phase` in Snapshot.SKIP; Mindpalace replay via plain undo_last (strain missing); replay ignores `cmd`; (pad) none, the glyph check is the rule.

## Calls
- [T1] Pad: all fourteen buttons are taken, so Undo takes the layer (trigger + a button) like Hold/Hurry; Select (Back) because it reads as "back" and its own use (the log) stays when no trigger is held. Face buttons are all in the layer already.
- [T1] Command bookkeeping is logged, not snapshotted: Command lives in the HUD, outside Battle; the replay re-runs the same calls on its own Command, so caps, overdrive, `unheel`, party and standing orders come out the same.
- [T1] AI memories (plans cache meta, perception reads) are not logged: a replay re-runs concrete actions, not AI decisions, and nothing in the action methods reads them beyond what looks_done/look_ahead (logged) set. A commanded and a plain replay match.
- [T1] Undoing a battle-ending blow is allowed (phase and victor come back; the test proves it); the HUD's victory screen is the HUD's and is not tested here.
- [T1] Undoing a summon needs no fix: new units are freed, tiles, tether and raised_by come back (test).
- [T1] Cmd entries are neutral for undo: an order alone neither seals nor snapshots; Command's own `ordered`/`locked` are not restored by an undo (HUD-side, as before).

## Not done
- Command's `ordered`/`locked` after an undo; AI `auto_units`/`auto_party` toggles (HUD) are not logged; the victory screen's redraw on a battle-end undo; Stash/Knowledge in a replay's start.
