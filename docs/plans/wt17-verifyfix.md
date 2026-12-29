# wt17-verifyfix (?968, ?969)

## Task 1: verify mode (wt-verify-hangs)
Readings:
- [T1] No hang. `run.gd verify` (whole suite) ends `19156 checks, 0 failed (1890 tests)` = the normal run's count. forge_editor_test (~30 child Godots via OS.execute, ~9 s each: recipe.gd boots all scripts) and tooling_test (`Util/god build` = bash + godot; god re-imports when any gd/tscn/tres/png is newer than `.godot/god-import.stamp`, a fresh worktree does a full `--import` there) sit at 0% CPU for minutes in the parent, which looks hung. Children never get the `verify` word (OS.execute passes its own args). Whole suite is ~7 min wall (normal and verify alike) while another session's soak is running; ~10 min under load. No code change needed; the guard is a background kill at ~900 s, not 300.
- [T1] lent_test stale (2 STALE effects lines, `test_lent_prerequisites`, cause "traits suppressed"): the test appends/erases `&"trait"` on the shared Skill resource's `tags` (darkvision, astera). That decides `Unit.equipped()` (`slot_cost` 0 for a trait) but is no part of `Unit._fx_key()`, and no game path edits a skill's tags at runtime. So no source hook is missing; the test must tell the cache, as Snapshot.restore does: `Unit.invalidate()` (epoch + Slot.version) after each tag edit.
Calls:
- [T1] Test fix, not source: lent_test calls `Unit.invalidate()` after changing a skill's tags (brief said source; none of the lent/item paths is at fault: checked equip/unequip/disable/tick all call altered()/changed()).

## Task 2: Icon tab owner picker (w94-icon-owner)
