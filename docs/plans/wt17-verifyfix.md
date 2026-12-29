# wt17-verifyfix (?968, ?969)

## Task 1: verify mode (wt-verify-hangs)
Readings:
- [T1] No hang. `run.gd verify` (whole suite) ends `19156 checks, 0 failed (1890 tests)` = the normal run's count. forge_editor_test (~30 child Godots via OS.execute, ~9 s each: recipe.gd boots all scripts) and tooling_test (`Util/god build` = bash + godot; god re-imports when any gd/tscn/tres/png is newer than `.godot/god-import.stamp`, a fresh worktree does a full `--import` there) sit at 0% CPU for minutes in the parent, which looks hung. Children never get the `verify` word (OS.execute passes its own args). Whole suite is ~7 min wall (normal and verify alike) while another session's soak is running; ~10 min under load. No code change needed; the guard is a background kill at ~900 s, not 300.
- [T1] lent_test stale (2 STALE effects lines, `test_lent_prerequisites`, cause "traits suppressed"): the test appends/erases `&"trait"` on the shared Skill resource's `tags` (darkvision, astera). That decides `Unit.equipped()` (`slot_cost` 0 for a trait) but is no part of `Unit._fx_key()`, and no game path edits a skill's tags at runtime. So no source hook is missing; the test must tell the cache, as Snapshot.restore does: `Unit.invalidate()` (epoch + Slot.version) after each tag edit.
Calls:
- [T1] Test fix, not source: lent_test calls `Unit.invalidate()` after changing a skill's tags (brief said source; none of the lent/item paths is at fault: checked equip/unequip/disable/tick all call altered()/changed()).

## Task 2: Icon tab owner picker (w94-icon-owner)
As built (`Scripts/Builders/IconBuilder.gd`): `owner_box` (`Form.chips` "Owner ??": Skill, Effect, Item, Unit, Terrain = `OWNER_KINDS`, the Content kinds with an icon file) over the body, and `who` ("Pick") lists the chosen kind's content (`Catalogue.of(class)` / `Catalogue.units()`, drafts left out) in the existing `Picker`. Picking calls `open(kind, id)`, so the `pen`/IconOps verb path, drafts and save are untouched. Shown only when embedded and no owner is given (nothing named) or one was picked by hand; a forge-given owner shows neither (no height spent). `_by_hand` makes the forge's `_open_tool` -> `clear()` leave a hand pick; `open()` from the forge replaces it. Note when nothing is named: "Name it first, or pick one ??".
Calls:
- [T2][taste] Chips + the existing Picker, not a new OptionButton: one reused helper pair (`Form.chips`, `Picker`).
- [T2][taste] Labels: "Owner ??" (new), note "Name it first, or pick one ??" (was "Name it first"). Kinds are Content's own words.
- [T1] Picker hidden for a forge-given owner: the Icon tab then draws what its tab makes (as before); shown spill otherwise (+15 px, wide had no room).
- [T1] Found by the new `allforge_icon_pick` ui_check state: with no owner the tab spilled 127 px past the wide screen (base too): `_relayout` chose portrait from its own size, which its content's minimum had already made tall. Now from `get_parent_area_size()`. Spill gone at wide and four_three, also the old four_three 14 px error of `allforge_icon`.
- [T0] ui_check gets state `allforge_icon_pick` (Util/ui_check.gd).
Test: `pixel_test.test_the_owner_picker_names_what_the_icon_is_for` (mutation: `_by_hand` guard off -> fails).
Shots: before `.ui-check/before` "8 errors, 297 warnings" (2 window, skillforge_icon unreachable, 1 offscreen + 4 more hits: all base); after `.ui-check/pick` "4 errors" (window x1 at portrait: OS size; skillforge_icon state unreachable) incl. new state. Left: skillforge_icon ui state cannot be reached (pre-existing); tap/text-small at portrait (known).
