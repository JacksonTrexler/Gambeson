# w107-small: ?922 drafts mark per run, ?895 ideas budget by work

## Facts
- `Drafts.mark` (var, `user://forge/migrated`) -> `Drafts.mark()` = `root + "/migrated"`; only callers: Drafts.migrate_old and forge_kit_test (which no longer swaps it; it already swaps root). Player: root default `user://forge`, same path as before.
- ideas_test budget measured wall time (median frame vs ms*2+3, load_factor) -> flaked on busy machine.

## Calls
- [T1] mark() is a function like drafts()/dir() (a var could not follow root).
- [T1] Budget rule now by count: `step(0.0)` does one piece, so a search takes >= 20 slices per draw (observed ~440; broken clock check gives 3-9); `step(1e9)` finishes in one call; knob still spreads >= 5 frames. Desk frame check dropped its wall-time bound (mark strictly between 0 and 1 stays).
- [T0] 20 slices/draw threshold.

## Mutation checks
- Drop clock check in `Run.step` loop: budget test fails (0 slices). Drop it in `piece`'s weigh loop: fails (126 slices for 14 draws). Restored.

## Done
Both. Tests: forge drafts ideas crucible 0 failed.
