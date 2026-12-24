# w103-forge-load (card w101-forge-load, ?910)

## Facts
- Cause: concurrent suites share one `user://` (same project name). Tests used fixed folders (`user://forge_editor_test/`, `ForgeEditor.TRY` = `user://forge/try.tres`, also crucible_test, sound_lab_test, stats_test, forge_shell_test, worldforge_test, `Picker.recent_path`); a second run's `_clean` / writes removed the first's files mid-test.
- `Tests/run.gd` already isolated Prefs, Save, Content, KeyBinds, Drafts per pid; these were missed.
- Repro: 3 concurrent `run.gd -- forge_editor`: before 4/3/3 failed (recipe rebuilds, Try it used up, unit recipe crash); after 40/0 x3.

## Fix
- `ForgeEditor.try_path()` = `Drafts.root/try.tres` (same file in play: Drafts.root is `user://forge`; a test run's is per-pid); `TRY` const removed.
- Test scratch folders get `_<pid>` (const -> var): forge_editor, crucible, sound_lab, stats, forge_shell, worldforge. `run.gd` points `Picker.recent_path` per pid.

## Calls
- [T1] Per-pid folders in each test over a global user-dir switch (Godot has no runtime user-dir override).
