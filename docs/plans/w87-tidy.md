# w87-tidy
Cards: w86-hotbar-shared, w81-render-budget, w83-studies-sheet, w83-builds-merge.

## As built
- Hotbar: `SkillSlot.rebuild(row, n, square, on_drop, on_clear, on_press)` (shared row builder; HUD `_rebuild_bar` and `LibraryDesk._fill_bar` use it; slots named `Slot<i>`); `Unit.bar_refusal(s, i, who)` (the why-line HUD `_on_dropped` said inline; the desk can use it). No behaviour change; hud/library/defense/slots tests green.
- Render budget: `Tests/sims/render_fight.gd` sets `AiTuning` leader_ms = unit_ms = 0 (no planning limit), noted in its header.
- Studies: `Ideas.studies(carried)` counts the stash plus a unit's `pack`; `Ideas.start` passes the member's roster-entry pack. Test `ideas_test.test_ideas_study_carried`. Mutation: start passes no pack -> fails.
- Builds: kept apart, no code change (comment in `Builds.gd`).

## Calls
- [T1] w81: a fixed budget = none. Any ms limit, even on work time (`Pace.work_ms`, w80-cast-c-fix), still moves with CPU load; 0 is the only reproducible setting; AI turn costs now show whole in frame times.
- [T1] w83 studies: a unit "takes" a study by carrying it (its pack, the existing carried-items list); counts for its own ideas, the stash's for everyone's; kept, not used up (as before). "Learned" not used: no learn-an-item mechanic exists, and a study stays an item.
- [T1] w83 builds: named builds are a shared shelf (any member of the class, `fits`), letters are one member's own slots; folding would drop sharing or duplicate it per member, raising complexity. Kept apart on purpose; no save migration.
- [T2][taste] `bar_refusal` lives on Unit beside `bar_place`.
